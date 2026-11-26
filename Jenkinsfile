pipeline {
    agent any

    triggers {
        pollSCM('H/5 * * * *')
    }

    environment {
        // ID of the "Username with password" credential configured in Jenkins
        // Username = GitHub username, Password = GitHub Personal Access Token (PAT)
        GIT_CREDENTIALS_ID = '572d6bba-f5ce-4a18-9b67-613bb6018483'
        REPO_URL           = 'https://github.com/9mAhmad/nexora-opsflow-rigel'
        BRANCH_NAME        = 'main'
        
        FRONTEND_IMAGE     = 'opsflow-frontend'
        BACKEND_IMAGE      = 'opsflow-backend'
        TRIVY_SEVERITY     = 'HIGH,CRITICAL'
        KUBECONFIG         = '/var/lib/jenkins/.kube/config'
        K8S_NAMESPACE      = 'opsflow-dev'
        CI                 = 'true'
    }

    stages {
        stage('Checkout') {
            steps {
                echo "Checking out ${BRANCH_NAME} from private GitHub using credentials: ${GIT_CREDENTIALS_ID}"
                checkout([
                    $class: 'GitSCM',
                    branches: [[name: "*/${BRANCH_NAME}"]],
                    userRemoteConfigs: [[
                        credentialsId: "${GIT_CREDENTIALS_ID}",
                        url: "${REPO_URL}"
                    ]]
                ])
                script {
                    env.GIT_SHORT_COMMIT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.IMAGE_TAG = env.GIT_SHORT_COMMIT
                }
            }
        }

        stage('Test') {
            steps {
                dir('backend') {
                    echo "Running backend tests..."
                    sh '''
                        npm i --quiet
                        npm test
                    '''
                }
            }
        }

        stage('Build Images') {
            parallel {
                stage('Build Frontend Image') {
                    steps {
                        dir('frontend') {
                            echo "Building frontend image: ${FRONTEND_IMAGE}:${IMAGE_TAG}"
                            sh """
                                docker build -t ${FRONTEND_IMAGE}:${IMAGE_TAG} -t ${FRONTEND_IMAGE}:latest .
                            """
                        }
                    }
                }
                stage('Build Backend Image') {
                    steps {
                        dir('backend') {
                            echo "Building backend image: ${BACKEND_IMAGE}:${IMAGE_TAG}"
                            sh """
                                docker build -t ${BACKEND_IMAGE}:${IMAGE_TAG} -t ${BACKEND_IMAGE}:latest .
                            """
                        }
                    }
                }
            }
        }

        stage('Update Trivy DB') {
            steps {
                echo "Downloading/updating Trivy vulnerability DB...from alternate links if timeout happens"
                sh '''
                    trivy image --download-db-only --no-progress --timeout 5m --db-repository ghcr.io/aquasecurity/trivy-db || \
                    trivy image --download-db-only --no-progress --timeout 5m --db-repository public.ecr.aws/aquasecurity/trivy-db
                '''
            }
        }

        stage('Trivy Security Scan') {
            steps {
                echo "Scanning ${FRONTEND_IMAGE}:${IMAGE_TAG} for ${TRIVY_SEVERITY} vulnerabilities..."
                sh """
                    trivy image --skip-db-update --no-progress --timeout 15m --severity ${TRIVY_SEVERITY} --format json -o trivy-frontend-${IMAGE_TAG}.json ${FRONTEND_IMAGE}:${IMAGE_TAG}
                    set +e
                    trivy image --skip-db-update --no-progress --timeout 15m --severity ${TRIVY_SEVERITY} --exit-code 1 --format table -o trivy-frontend-${IMAGE_TAG}.txt ${FRONTEND_IMAGE}:${IMAGE_TAG}
                    EXIT_CODE=\$?
                    set -e
                    if [ \$EXIT_CODE -eq 1 ]; then
                        echo "ERROR: Trivy scan exited with code 1 because ${TRIVY_SEVERITY} vulnerabilities were detected in ${FRONTEND_IMAGE}:${IMAGE_TAG}. Check workspace artifacts for vuln report."
                        exit 1
                    elif [ \$EXIT_CODE -ne 0 ]; then
                        echo "ERROR: Trivy scan failed with unexpected exit code \$EXIT_CODE."
                        exit \$EXIT_CODE
                    fi
                """

                echo "Scanning ${BACKEND_IMAGE}:${IMAGE_TAG} for ${TRIVY_SEVERITY} vulnerabilities..."
                sh """
                    trivy image --skip-db-update --no-progress --timeout 15m --severity ${TRIVY_SEVERITY} --format json -o trivy-backend-${IMAGE_TAG}.json ${BACKEND_IMAGE}:${IMAGE_TAG}
                    set +e
                    trivy image --skip-db-update --no-progress --timeout 15m --severity ${TRIVY_SEVERITY} --exit-code 1 --format table -o trivy-backend-${IMAGE_TAG}.txt ${BACKEND_IMAGE}:${IMAGE_TAG}
                    EXIT_CODE=\$?
                    set -e
                    if [ \$EXIT_CODE -eq 1 ]; then
                        echo "ERROR: Trivy scan exited with code 1 because ${TRIVY_SEVERITY} vulnerabilities were detected in ${BACKEND_IMAGE}:${IMAGE_TAG}."
                        cat trivy-backend-${IMAGE_TAG}.txt || true
                        exit 1
                    elif [ \$EXIT_CODE -ne 0 ]; then
                        echo "ERROR: Trivy scan failed with unexpected exit code \$EXIT_CODE."
                        exit \$EXIT_CODE
                    fi
                """
            }
        }

        stage('Deploy to DEV (k3s)') {
            steps {
                echo "Importing scanned images into k3s and deploying to namespace: ${K8S_NAMESPACE}..."
                sh """
                    
                    if k3s ctr version >/dev/null 2>&1; then
                        CTR="k3s ctr"
                    else
                        CTR="sudo -n k3s ctr"
                    fi

                    docker save ${FRONTEND_IMAGE}:${IMAGE_TAG} | \$CTR images import -
                    docker save ${BACKEND_IMAGE}:${IMAGE_TAG} | \$CTR images import -
                """

                    withCredentials([file(credentialsId: 'dev-k8-secret-yaml-file', variable: 'K8s_SECRET_YAML')]) {
                        sh """    
                            cp "$K8s_SECRET_YAML" k8s/overlays/dev/secret.yaml
                            kubectl apply -k k8s/overlays/dev
                       """

                    }
                sh """    
                    kubectl -n ${K8S_NAMESPACE} set image deployment/opsflow-backend backend=${BACKEND_IMAGE}:${IMAGE_TAG}
                    kubectl -n ${K8S_NAMESPACE} set image deployment/opsflow-frontend frontend=${FRONTEND_IMAGE}:${IMAGE_TAG}

                    kubectl -n ${K8S_NAMESPACE} rollout status deployment/opsflow-backend --timeout=180s
                    kubectl -n ${K8S_NAMESPACE} rollout status deployment/opsflow-frontend --timeout=180s
                """
             }
        }

        stage('Smoke Test (DEV)') {
            steps {
                echo "Running liveness, readiness, and API smoke tests in ${K8S_NAMESPACE}..."
                sh """
 
                    kubectl -n ${K8S_NAMESPACE} port-forward service/opsflow-backend 13000:3000 >/tmp/pf-backend.log 2>&1 &
                    PF_BACKEND_PID=\$!
                    kubectl -n ${K8S_NAMESPACE} port-forward service/opsflow-frontend 18080:80 >/tmp/pf-frontend.log 2>&1 &
                    PF_FRONTEND_PID=\$!

                    cleanup() {
                        kill \$PF_BACKEND_PID \$PF_FRONTEND_PID 2>/dev/null || true
                    }
                    trap cleanup EXIT

                    echo "Checking backend liveness..."
                    curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:13000/health/live
                    echo ""

                    echo "Checking backend readiness..."
                    curl -fsS --retry 5 --retry-delay 2 --retry-connrefused http://127.0.0.1:13000/health/ready
                    echo ""

                    echo "Checking API smoke endpoints..."
                    curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/version
                    echo ""
                    curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/products >/dev/null
                    curl -fsS --retry 3 --retry-delay 2 http://127.0.0.1:13000/api/dashboard >/dev/null

                    echo "Checking frontend..."
                    curl -fsS --retry 5 --retry-delay 2 --retry-connrefused -o /dev/null http://127.0.0.1:18080/
                    echo "All DEV smoke checks passed."
                """
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'trivy-*.json, trivy-*.txt', allowEmptyArchive: true
            echo "Pipeline execution finished for ${IMAGE_TAG ?: BUILD_NUMBER}."
            sh 'rm -f k8s/overlays/dev/secret.yaml'

        }
        success {
            echo "Checkout, tests, builds, Trivy scan, DEV k3s deploy, and smoke tests succeeded!"
        }
        failure {
            echo "Pipeline failed! Please check console logs and archived Trivy reports."
        }
    }
}
