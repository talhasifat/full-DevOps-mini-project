# OpsFlow Operations Runbook

## 1. System Overview & Environments
- DEV: Local VM / K3s (`opsflow-dev`)
- PROD: AWS EC2 / K3s (`opsflow-prod`)

## 2. Start Procedures (Cold Start & Daily Startup)
- 2.1 Starting AWS EC2 PROD instance
- 2.2 Verifying K3s service and cluster health
- 2.3 Starting monitoring tunnels / external scrapers
- 2.4 Smoke check application health

## 3. Stop Procedures (Cost Saving & Maintenance)
- 3.1 Pre-stop checks
- 3.2 Stopping AWS EC2 PROD instance (preserving EBS storage)
- 3.3 Verifying stopped state to prevent billing overrun

## 4. Release & Promotion Procedures
- 4.1 Prerequisites (DEV tests passed, Trivy scans clean)
- 4.2 Git tag creation (`git tag -a v1.0.0 -m "Release v1.0.0" && git push origin v1.0.0`)
- 4.3 Jenkins promotion approval step
- 4.4 Verifying image immutable digests (DEV digest == PROD digest)
- 4.5 Rollout verification (`kubectl rollout status`)
- 4.6 Quick rollback procedure