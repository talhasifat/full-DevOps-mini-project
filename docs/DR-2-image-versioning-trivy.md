

**Image versioning** is done via a short commit hash. See Jenkins DEV pipeline codeblock, line 35:

```
script {
    env.GIT_SHORT_COMMIT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
    env.IMAGE_TAG = env.GIT_SHORT_COMMIT
}
```

**Trivy gate policy** has been decided, If there are HIGH or CRITICAL vulnerabilities, the pipeline will halt.

```

... ...
TRIVY_SEVERITY     = 'HIGH,CRITICAL'
... ...

trivy image --skip-db-update --no-progress --timeout 15m --severity ${TRIVY_SEVERITY} --exit-code 1 --format table -o trivy-frontend-${IMAGE_TAG}.txt ${FRONTEND_IMAGE}:${IMAGE_TAG}

```

**Total 6 CVE detected**

- CVE-2026-102276
- CVE-2026-102278
- CVE-2026-109383
- CVE-2026-109869
- CVE-2026-19534
- CVE-2026-87018


