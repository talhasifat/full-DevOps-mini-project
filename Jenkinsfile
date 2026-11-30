pipeline {
    agent any

    triggers {
        pollSCM('H/5 * * * *')
    }

    parameters {
        string(
            name: 'RELEASE_TAG',
            defaultValue: '',
            description: 'Optional release tag (e.g. v1.0.0) when triggering PROD promotion manually on a single-branch job.'
        )
    }

    environment {
        // Jenkins Credential Store IDs (no secrets in Jenkinsfile, repo, or logs)
        GIT_CREDENTIALS_ID       = '572d6bba-f5ce-4a18-9b67-613bb6018483'
        AWS_CREDENTIAL_ID        = 'aws-prod-accesskey-secretkey'
        DEV_KUBECONFIG_CRED_ID   = 'dev-kubeconfig'
        PROD_KUBECONFIG_CRED_ID  = 'prod-kubeconfig'
        DEV_K8S_SECRET_CRED_ID   = 'dev-k8-secret-yaml-file'
        PROD_K8S_SECRET_CRED_ID  = 'prod-k8-secret-yaml-file'

        REPO_URL                 = 'https://github.com/9mAhmad/nexora-opsflow-rigel'

        AWS_REGION               = 'us-east-2'
        AWS_ACCOUNT_ID           = '072262450408'
        ECR_REGISTRY             = '072262450408.dkr.ecr.us-east-2.amazonaws.com'
        FRONTEND_ECR_REPO        = '072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-frontend'
        BACKEND_ECR_REPO         = '072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-backend'

        TRIVY_SEVERITY           = 'HIGH,CRITICAL'
        DEV_NAMESPACE            = 'opsflow-dev'
        PROD_NAMESPACE           = 'opsflow-prod'
        CI                       = 'true'
    }

    stages {
        stage('Checkout & Resolve Mode') {
            steps {
                script {
                    // Determine whether this run is a PROD release tag (v1.0.x) or a DEV main build
                    def tag = env.TAG_NAME ?: params.RELEASE_TAG?.trim()
                    if (tag) {
                        if (!(tag ==~ /^v1\.0\.[0-9]+$/)) {
                            error("Tag '${tag}' does not match required release tag format 'v1.0.x'. Stopping pipeline.")
                        }
                        env.PIPELINE_MODE = 'PROD'
                        env.RELEASE_TAG   = tag
                        echo "Running PROD promotion pipeline for release tag: ${env.RELEASE_TAG}"

                        checkout([
                            $class: 'GitSCM',
                            branches: [[name: "refs/tags/${env.RELEASE_TAG}"]],
                            userRemoteConfigs: [[
                                credentialsId: env.GIT_CREDENTIALS_ID,
                                url: env.REPO_URL,
                                refspec: '+refs/heads/main:refs/remotes/origin/main +refs/tags/*:refs/tags/*'
                            ]]
                        ])
                    } else {
                        env.PIPELINE_MODE = 'DEV'
                        echo "Running DEV build & deploy pipeline for branch: ${env.BRANCH_NAME ?: 'main'}"

                        if (env.BRANCH_NAME && env.BRANCH_NAME != 'main') {
                            error("DEV deployments only run on merges to 'main' (current branch: ${env.BRANCH_NAME}).")
                        }

                        checkout([
                            $class: 'GitSCM',
                            branches: [[name: '*/main']],
                            userRemoteConfigs: [[
                                credentialsId: env.GIT_CREDENTIALS_ID,
                                url: env.REPO_URL
                            ]]
                        ])
                    }

                    env.GIT_SHORT_COMMIT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.IMAGE_TAG        = env.GIT_SHORT_COMMIT
                    echo "Resolved commit: ${env.GIT_SHORT_COMMIT} (mode: ${env.PIPELINE_MODE})"
                }
            }
        }

        // ==================== DEV PIPELINE (merges to main) ====================

        stage('Test') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                dir('backend') {
                    echo 'Running backend tests...'
                    sh '''
                        
                        npm i --quiet
                        npm test
                    '''
                }
            }
        }

        stage('Build Images') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            parallel {
                stage('Build Frontend Image') {
                    steps {
                        dir('frontend') {
                            echo "Building frontend image: ${FRONTEND_ECR_REPO}:${IMAGE_TAG}"
                            sh '''
                                
                                docker build -t "${FRONTEND_ECR_REPO}:${IMAGE_TAG}" .
                            '''
                        }
                    }
                }
                stage('Build Backend Image') {
                    steps {
                        dir('backend') {
                            echo "Building backend image: ${BACKEND_ECR_REPO}:${IMAGE_TAG}"
                            sh '''
                                
                                docker build -t "${BACKEND_ECR_REPO}:${IMAGE_TAG}" .
                            '''
                        }
                    }
                }
            }
        }

        stage('Update Trivy DB') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                echo 'Downloading/updating Trivy vulnerability DB...'
                sh '''
                    
                    trivy image --download-db-only --no-progress --timeout 5m --db-repository ghcr.io/aquasecurity/trivy-db || \
                    trivy image --download-db-only --no-progress --timeout 5m --db-repository public.ecr.aws/aquasecurity/trivy-db
                '''
            }
        }

        stage('Trivy Security Scan') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                echo "Scanning ${FRONTEND_ECR_REPO}:${IMAGE_TAG} for ${TRIVY_SEVERITY} vulnerabilities..."
                sh '''
                    
                    trivy image --skip-db-update --no-progress --timeout 15m --severity "${TRIVY_SEVERITY}" --format json -o "trivy-frontend-${IMAGE_TAG}.json" "${FRONTEND_ECR_REPO}:${IMAGE_TAG}"
                    set +e
                    trivy image --skip-db-update --no-progress --timeout 15m --severity "${TRIVY_SEVERITY}" --exit-code 1 --format table -o "trivy-frontend-${IMAGE_TAG}.txt" "${FRONTEND_ECR_REPO}:${IMAGE_TAG}"
                    EXIT_CODE=$?
                    set -e
                    if [ "$EXIT_CODE" -eq 1 ]; then
                        echo "ERROR: Trivy detected ${TRIVY_SEVERITY} vulnerabilities in ${FRONTEND_ECR_REPO}:${IMAGE_TAG}."
                        cat "trivy-frontend-${IMAGE_TAG}.txt" || true
                        exit 1
                    elif [ "$EXIT_CODE" -ne 0 ]; then
                        echo "ERROR: Trivy scan failed with exit code $EXIT_CODE."
                        exit "$EXIT_CODE"
                    fi
                '''

                echo "Scanning ${BACKEND_ECR_REPO}:${IMAGE_TAG} for ${TRIVY_SEVERITY} vulnerabilities..."
                sh '''
                    
                    trivy image --skip-db-update --no-progress --timeout 15m --severity "${TRIVY_SEVERITY}" --format json -o "trivy-backend-${IMAGE_TAG}.json" "${BACKEND_ECR_REPO}:${IMAGE_TAG}"
                    set +e
                    trivy image --skip-db-update --no-progress --timeout 15m --severity "${TRIVY_SEVERITY}" --exit-code 1 --format table -o "trivy-backend-${IMAGE_TAG}.txt" "${BACKEND_ECR_REPO}:${IMAGE_TAG}"
                    EXIT_CODE=$?
                    set -e
                    if [ "$EXIT_CODE" -eq 1 ]; then
                        echo "ERROR: Trivy detected ${TRIVY_SEVERITY} vulnerabilities in ${BACKEND_ECR_REPO}:${IMAGE_TAG}."
                        cat "trivy-backend-${IMAGE_TAG}.txt" || true
                        exit 1
                    elif [ "$EXIT_CODE" -ne 0 ]; then
                        echo "ERROR: Trivy scan failed with exit code $EXIT_CODE."
                        exit "$EXIT_CODE"
                    fi
                '''
            }
        }

        stage('Push Images to ECR & Record Digests') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]]) {
                    script {
                        sh '''
                            set +x
                            aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
                            
                            # Push frontend if not already present (ECR tag immutability check)
                            if aws ecr describe-images --region "$AWS_REGION" --repository-name opsflow-rigel-frontend --image-ids "imageTag=${IMAGE_TAG}" >/dev/null 2>&1; then
                                echo "Notice: Image opsflow-rigel-frontend:${IMAGE_TAG} already exists in ECR. Skipping push."
                            else
                                docker push "${FRONTEND_ECR_REPO}:${IMAGE_TAG}"
                            fi

                            # Push backend if not already present (ECR tag immutability check)
                            if aws ecr describe-images --region "$AWS_REGION" --repository-name opsflow-rigel-backend --image-ids "imageTag=${IMAGE_TAG}" >/dev/null 2>&1; then
                                echo "Notice: Image opsflow-rigel-backend:${IMAGE_TAG} already exists in ECR. Skipping push."
                            else
                                docker push "${BACKEND_ECR_REPO}:${IMAGE_TAG}"
                            fi
                        '''

                        env.FRONTEND_DIGEST = sh(
                            script: '''
                                set -x
                                aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name opsflow-rigel-frontend \
                                    --image-ids "imageTag=${IMAGE_TAG}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text
                            ''',
                            returnStdout: true
                        ).trim()

                        echo "DEBUG: FRONTEND_DIGEST='${env.FRONTEND_DIGEST}'"

                        env.BACKEND_DIGEST = sh(
                            script: '''
                                set -x
                                aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name opsflow-rigel-backend \
                                    --image-ids "imageTag=${IMAGE_TAG}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text
                            ''',
                            returnStdout: true
                        ).trim()

                        echo "DEBUG: BACKEND_DIGEST='${env.BACKEND_DIGEST}'"

                        if (!env.FRONTEND_DIGEST?.startsWith('sha256:') || !env.BACKEND_DIGEST?.startsWith('sha256:')) {
                            error("Failed to resolve valid ECR image digests for tag ${env.IMAGE_TAG}. Got Frontend: '${env.FRONTEND_DIGEST}', Backend: '${env.BACKEND_DIGEST}'")
                        }

                        env.FRONTEND_IMAGE_REF = "${env.FRONTEND_ECR_REPO}:${env.IMAGE_TAG}@${env.FRONTEND_DIGEST}"
                        env.BACKEND_IMAGE_REF  = "${env.BACKEND_ECR_REPO}:${env.IMAGE_TAG}@${env.BACKEND_DIGEST}"

                        echo "DEV Frontend image: ${env.FRONTEND_IMAGE_REF}"
                        echo "DEV Backend image:  ${env.BACKEND_IMAGE_REF}"

                        sh '''
                            
                            cat <<EOF > "image-manifest-dev-${IMAGE_TAG}.json"
{
  "environment": "dev",
  "buildNumber": "${BUILD_NUMBER}",
  "gitCommit": "${GIT_SHORT_COMMIT}",
  "tag": "${IMAGE_TAG}",
  "frontend": "${FRONTEND_IMAGE_REF}",
  "backend": "${BACKEND_IMAGE_REF}"
}
EOF
                        '''
                    }
                }
            }
        }

        stage('Deploy to DEV (k3s)') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                echo "Deploying immutable ECR images to DEV namespace ${DEV_NAMESPACE}..."
                withCredentials([
                    file(credentialsId: env.DEV_KUBECONFIG_CRED_ID, variable: 'KUBECONFIG'),
                    file(credentialsId: env.DEV_K8S_SECRET_CRED_ID, variable: 'K8S_SECRET_YAML'),
                    [$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]
                ]) {
                    sh '''
                        set +x
                        
                        cp "$K8S_SECRET_YAML" k8s/overlays/dev/secret.yaml
                        kubectl apply -k k8s/overlays/dev

                        ECR_PASS=$(aws ecr get-login-password --region "$AWS_REGION")
                        kubectl -n "$DEV_NAMESPACE" create secret docker-registry ecr-pull-secret \
                            --docker-server="$ECR_REGISTRY" \
                            --docker-username=AWS \
                            --docker-password="$ECR_PASS" \
                            --dry-run=client -o yaml | kubectl apply -f -
                        unset ECR_PASS

                        kubectl -n "$DEV_NAMESPACE" patch serviceaccount default \
                            -p '{"imagePullSecrets": [{"name": "ecr-pull-secret"}]}'

                        kubectl -n "$DEV_NAMESPACE" set image deployment/opsflow-backend  "backend=${BACKEND_IMAGE_REF}"
                        kubectl -n "$DEV_NAMESPACE" set image deployment/opsflow-frontend "frontend=${FRONTEND_IMAGE_REF}"

                        kubectl -n "$DEV_NAMESPACE" rollout status deployment/opsflow-backend  --timeout=180s
                        kubectl -n "$DEV_NAMESPACE" rollout status deployment/opsflow-frontend --timeout=180s
                    '''
                }
            }
        }

        stage('Smoke Test (DEV)') {
            when {
                expression { env.PIPELINE_MODE == 'DEV' }
            }
            steps {
                echo "Running liveness, readiness, and API smoke tests in ${DEV_NAMESPACE}..."
                withCredentials([file(credentialsId: env.DEV_KUBECONFIG_CRED_ID, variable: 'KUBECONFIG')]) {
                    sh '''
                        
                        kubectl -n "$DEV_NAMESPACE" port-forward service/opsflow-backend 13000:3000 >/tmp/pf-dev-backend.log 2>&1 &
                        PF_BACKEND_PID=$!
                        kubectl -n "$DEV_NAMESPACE" port-forward service/opsflow-frontend 18080:80 >/tmp/pf-dev-frontend.log 2>&1 &
                        PF_FRONTEND_PID=$!

                        cleanup() {
                            kill "$PF_BACKEND_PID" "$PF_FRONTEND_PID" 2>/dev/null || true
                        }
                        trap cleanup EXIT

                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:13000/health/live
                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:13000/health/ready
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/version
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/products >/dev/null
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/dashboard >/dev/null
                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused -o /dev/null http://127.0.0.1:18080/
                        echo "All DEV smoke checks passed."
                    '''
                }
            }
        }

        // ==================== PROD PROMOTION (release tag v1.0.x) ====================

        stage('Verify DEV Image & Tag Release in ECR') {
            when {
                expression { env.PIPELINE_MODE == 'PROD' }
            }
            steps {
                script {
                    // Ensure the tagged commit was merged to main (never promote unmerged branch commits)
                    sh '''
                        
                            if ! git merge-base --is-ancestor HEAD origin/main; then
                                echo "ERROR: Release tag ${RELEASE_TAG} (${GIT_SHORT_COMMIT}) is not an ancestor of origin/main."
                                exit 1
                            fi
                    '''

                    withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]]) {
                        env.FRONTEND_DIGEST = sh(
                            script: '''
                                set +x
                                
                                aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name opsflow-rigel-frontend \
                                    --image-ids "imageTag=${GIT_SHORT_COMMIT}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text
                            ''',
                            returnStdout: true
                        ).trim()

                        env.BACKEND_DIGEST = sh(
                            script: '''
                                set +x
                                
                                aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name opsflow-rigel-backend \
                                    --image-ids "imageTag=${GIT_SHORT_COMMIT}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text
                            ''',
                            returnStdout: true
                        ).trim()

                        if (!env.FRONTEND_DIGEST?.startsWith('sha256:') || !env.BACKEND_DIGEST?.startsWith('sha256:')) {
                            error("No DEV-tested ECR image found for commit ${env.GIT_SHORT_COMMIT}. Merge to main and pass DEV before tagging ${env.RELEASE_TAG}.")
                        }

                        // Attach the release tag to the exact existing ECR manifest without rebuilding
                        sh '''
                            set +x
                            
                            for REPO in opsflow-rigel-frontend opsflow-rigel-backend; do
                                EXISTING=$(aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name "$REPO" \
                                    --image-ids "imageTag=${RELEASE_TAG}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text 2>/dev/null || true)
                                EXPECTED=$(aws ecr describe-images \
                                    --region "$AWS_REGION" \
                                    --repository-name "$REPO" \
                                    --image-ids "imageTag=${GIT_SHORT_COMMIT}" \
                                    --query 'imageDetails[0].imageDigest' \
                                    --output text)

                                if [ -z "$EXISTING" ] || [ "$EXISTING" = "None" ]; then
                                    MANIFEST=$(aws ecr batch-get-image \
                                        --region "$AWS_REGION" \
                                        --repository-name "$REPO" \
                                        --image-ids "imageTag=${GIT_SHORT_COMMIT}" \
                                        --accepted-media-types "application/vnd.docker.distribution.manifest.v2+json" "application/vnd.oci.image.manifest.v1+json" \
                                        --query 'images[0].imageManifest' \
                                        --output text)
                                    aws ecr put-image \
                                        --region "$AWS_REGION" \
                                        --repository-name "$REPO" \
                                        --image-tag "$RELEASE_TAG" \
                                        --image-manifest "$MANIFEST" >/dev/null
                                elif [ "$EXISTING" != "$EXPECTED" ]; then
                                    echo "ERROR: ${REPO}:${RELEASE_TAG} already points to ${EXISTING}, expected ${EXPECTED}."
                                    exit 1
                                fi
                            done
                        '''

                        env.FRONTEND_IMAGE_REF = "${env.FRONTEND_ECR_REPO}:${env.RELEASE_TAG}@${env.FRONTEND_DIGEST}"
                        env.BACKEND_IMAGE_REF  = "${env.BACKEND_ECR_REPO}:${env.RELEASE_TAG}@${env.BACKEND_DIGEST}"

                        echo "Verified immutable PROD promotion candidates:"
                        echo "  Frontend: ${env.FRONTEND_IMAGE_REF}"
                        echo "  Backend:  ${env.BACKEND_IMAGE_REF}"

                        sh '''
                            
                            cat <<EOF > "image-manifest-prod-${RELEASE_TAG}.json"
{
  "environment": "prod",
  "buildNumber": "${BUILD_NUMBER}",
  "releaseTag": "${RELEASE_TAG}",
  "sourceCommit": "${GIT_SHORT_COMMIT}",
  "frontend": "${FRONTEND_IMAGE_REF}",
  "backend": "${BACKEND_IMAGE_REF}"
}
EOF
                        '''
                    }
                }
            }
        }

        stage('Manual Approval (PROD)') {
            when {
                expression { env.PIPELINE_MODE == 'PROD' }
            }
            steps {
                timeout(time: 24, unit: 'HOURS') {
                    input(
                        message: "Approve PROD deployment for ${env.RELEASE_TAG} (commit ${env.GIT_SHORT_COMMIT})?",
                        ok: 'Promote to PROD',
                        parameters: [
                            text(
                                name: 'PROMOTION_IMAGES',
                                defaultValue: "Frontend: ${env.FRONTEND_IMAGE_REF}\nBackend: ${env.BACKEND_IMAGE_REF}",
                                description: 'Immutable ECR images (tag + digest) verified in DEV'
                            )
                        ]
                    )
                }
            }
        }

        stage('Deploy to PROD (k3s)') {
            when {
                expression { env.PIPELINE_MODE == 'PROD' }
            }
            steps {
                echo "Deploying verified ECR images to ${PROD_NAMESPACE}..."
                withCredentials([
                    file(credentialsId: env.PROD_KUBECONFIG_CRED_ID, variable: 'KUBECONFIG'),
                    file(credentialsId: env.PROD_K8S_SECRET_CRED_ID, variable: 'K8S_SECRET_YAML'),
                    [$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]
                ]) {
                    sh '''
                        set +x
                        
                        cp "$K8S_SECRET_YAML" k8s/overlays/prod/secret.yaml
                        kubectl apply -k k8s/overlays/prod 

                        ECR_PASS=$(aws ecr get-login-password --region "$AWS_REGION")
                        kubectl -n "$PROD_NAMESPACE" create secret docker-registry ecr-pull-secret \
                            --docker-server="$ECR_REGISTRY" \
                            --docker-username=AWS \
                            --docker-password="$ECR_PASS" \
                            --dry-run=client -o yaml | kubectl apply  -f -
                        unset ECR_PASS

                        kubectl -n "$PROD_NAMESPACE" patch serviceaccount default \
                            -p '{"imagePullSecrets": [{"name": "ecr-pull-secret"}]}'

                        kubectl -n "$PROD_NAMESPACE" set image deployment/opsflow-backend  "backend=${BACKEND_IMAGE_REF}"
                        kubectl -n "$PROD_NAMESPACE" set image deployment/opsflow-frontend "frontend=${FRONTEND_IMAGE_REF}"

                        kubectl -n "$PROD_NAMESPACE" rollout status deployment/opsflow-backend  --timeout=180s
                        kubectl -n "$PROD_NAMESPACE" rollout status deployment/opsflow-frontend --timeout=180s
                    '''
                }
            }
        }
        
        stage('Verify PROD Deployment') {
            when {
                expression { env.PIPELINE_MODE == 'PROD' }
            }
            steps {
                echo "Running automated liveness, readiness, and API verification in ${PROD_NAMESPACE}..."
                withCredentials([file(
                    credentialsId: env.PROD_KUBECONFIG_CRED_ID,
                    variable: 'KUBECONFIG'
                )]) {
                    sh '''
                        set -e

                        kubectl -n "$PROD_NAMESPACE" port-forward service/opsflow-backend 23000:3000 >/tmp/pf-prod-backend.log 2>&1 &
                        PF_BACKEND_PID=$!
                        kubectl -n "$PROD_NAMESPACE" port-forward service/opsflow-frontend 28080:80 >/tmp/pf-prod-frontend.log 2>&1 &
                        PF_FRONTEND_PID=$!

                        cleanup() {
                            kill "$PF_BACKEND_PID" "$PF_FRONTEND_PID" 2>/dev/null || true
                        }
                        trap cleanup EXIT

                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:23000/health/live
                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:23000/health/ready
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:23000/api/version
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:23000/api/products >/dev/null
                        curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:23000/api/dashboard >/dev/null
                        curl -fsS --retry 5 --retry-delay 2 --retry-connrefused -o /dev/null http://127.0.0.1:28080/
                        echo "All PROD verification checks passed."
                    '''
                }
            }
            post {
                failure {
                    echo "PROD verification failed; attempting to roll back both deployments."
                    withCredentials([file(
                        credentialsId: env.PROD_KUBECONFIG_CRED_ID,
                        variable: 'KUBECONFIG'
                    )]) {
                        sh '''
                            set +e

                            kubectl -n "$PROD_NAMESPACE" rollout undo deployment/opsflow-backend
                            BACKEND_UNDO=$?

                            kubectl -n "$PROD_NAMESPACE" rollout undo deployment/opsflow-frontend
                            FRONTEND_UNDO=$?

                            kubectl -n "$PROD_NAMESPACE" rollout status deployment/opsflow-backend --timeout=180s
                            BACKEND_STATUS=$?

                            kubectl -n "$PROD_NAMESPACE" rollout status deployment/opsflow-frontend --timeout=180s
                            FRONTEND_STATUS=$?

                            if [ "$BACKEND_UNDO" -ne 0 ] || [ "$FRONTEND_UNDO" -ne 0 ] ||
                            [ "$BACKEND_STATUS" -ne 0 ] || [ "$FRONTEND_STATUS" -ne 0 ]; then
                                echo "Rollback or rollback verification failed; inspect the deployment and Jenkins logs."
                                exit 1
                            fi

                            echo "Both deployments rolled back and are available."
                        '''
                    }
                }
            }
        }
    }        

    post {
        always {
            archiveArtifacts artifacts: 'trivy-*.json, trivy-*.txt, image-manifest-*.json', allowEmptyArchive: true
            sh 'rm -f k8s/overlays/dev/secret.yaml k8s/overlays/prod/secret.yaml'
            echo "Pipeline execution finished (${env.PIPELINE_MODE ?: 'UNKNOWN'}) for ${env.RELEASE_TAG ?: env.IMAGE_TAG ?: env.BUILD_NUMBER}."
        }
        success {
            echo "Pipeline (${env.PIPELINE_MODE}) succeeded and all verification checks passed."
        }
        failure {
            echo "Pipeline (${env.PIPELINE_MODE}) failed! Check console logs and archived evidence."
        }
    }
}
