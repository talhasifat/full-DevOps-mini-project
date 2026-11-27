# DR-3: Secure PROD Access, Promotion Gate & Deployment Verification

## 1. Overview & Architecture

Production deployments for Nexora OpsFlow (Team Rigel) follow a strict zero-rebuild promotion workflow. Deployments are triggered strictly for release tags adhering to `v1.0.x` pattern. Images deployed to PROD are identical bit-for-bit to those verified in the DEV environment, promoted by digest directly within Amazon ECR.

---

## 2. Secure Jenkins PROD Access Architecture

All credentials, access keys, and cluster configurations are stored securely in the **Jenkins Credential Store**; zero secrets or tokens are stored in source code.

| Credential Purpose | Jenkins Credential ID | Type | Target Scope / Usage |
| :--- | :--- | :--- | :--- |
| **PROD Kubeconfig** | `prod-kubeconfig` | Secret file | K3s PROD cluster access (`~/.kube/config`) |
| **PROD K8s Secret** | `prod-k8-secret-yaml-file` | Secret file | Production environment database/app secrets |
| **AWS Credentials** | `aws-prod-accesskey-secretkey` | AWS Credentials | ECR image tag promotion and pull-secret generation |
| **Git Credentials** | `572d6bba-f5ce-4a18-9b67-613bb6018483` | Secret text / SSH | SCM checkout and tag polling |

### Secure Access Code Snippet
From `Jenkinsfile` (lines 17–24, 485–489):

```groovy
environment {
    PROD_KUBECONFIG_CRED_ID  = 'prod-kubeconfig'
    PROD_K8S_SECRET_CRED_ID  = 'prod-k8-secret-yaml-file'
    AWS_CREDENTIAL_ID        = 'aws-prod-accesskey-secretkey'
}

// In stage('Deploy to PROD (k3s)')
withCredentials([
    file(credentialsId: env.PROD_KUBECONFIG_CRED_ID, variable: 'KUBECONFIG'),
    file(credentialsId: env.PROD_K8S_SECRET_CRED_ID, variable: 'K8S_SECRET_YAML'),
    [$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]
]) {
    cp "$K8S_SECRET_YAML" k8s/overlays/prod/secret.yaml
    kubectl apply -k k8s/overlays/prod
}
```

---

## 3. Tag `v1.0.x` Promotion by Digest (Zero Rebuild)

To guarantee software supply chain integrity, PROD artifacts are never rebuilt. Instead, the release tag is attached to the existing DEV-verified commit digest via the ECR API.

---

## 4. Manual Approval Gate

Before modifying the PROD environment, the pipeline enforces a manual gate:

### Approval Gate Code Snippet
From `Jenkinsfile` in `stage('Manual Approval (PROD)')`:

```groovy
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
```

---

## 5. PROD Smoke Check & Verification

Once rollout finishes (`kubectl rollout status deployment/... --timeout=180s`), the pipeline performs automated smoke tests:

1. **Port-Forward Isolation**: Jenkins agent temporarily port-forwards services:
   - Backend: `service/opsflow-backend` (port `23000:3000`)
   - Frontend: `service/opsflow-frontend` (port `28080:80`)
2. **Automated Smoke Test Suite**:
   - Liveness Probe: `GET http://127.0.0.1:23000/health/live` (HTTP 200)
   - Readiness Probe: `GET http://127.0.0.1:23000/health/ready` (HTTP 200)
   - API Version Check: `GET http://127.0.0.1:23000/api/version`
   - Data & Product Endpoint: `GET http://127.0.0.1:23000/api/products`
   - Dashboard Endpoint: `GET http://127.0.0.1:23000/api/dashboard`
   - Frontend Root Availability: `GET http://127.0.0.1:28080/`
3. **Cleanup**: Traps and terminates background port-forwarding processes on job exit.
