# Nexora OpsFlow v1.0 — Complete Operations Runbook (Team Rigel · T04)

| Document Control Field | Value | 
| ----- | ----- | 
| **Document Version** | **V2.0** (Industry-Standard SRE/DevOps Walkthrough & Post-Freeze Consolidation) | 
| **Client & Product** | Nexora Distribution Ltd. — **OpsFlow v1.0** (React + Vite, Node.js/Express API, MySQL 8.4) | 
| **Engineering Team** | **T04 — Rigel**: Mahin Ahmad Mahfuz (MA · 30249), Md. Sabbir Ahmed (SA · 30253), Talha Hossain Sifat (TS · 30260) | 
| **Repository** | `9mAhmad/nexora-opsflow-rigel` (Private GitHub Repository) | 
| **Target Deliverable** | `docs/runbook.md` (Handbook Deliverable #13 · Story `#656431` / Task `#656433` D5-04.2) | 
| **PROD Release Baseline** | `v1.0.3` (Jenkins Build `#85`, PR `#38`, commit `b4fb241`) · **Freeze Tag:** `v1.0-prr` | 
| **Environments** | **DEV:** `opsflow-dev` (Vagrant/VirtualBox Ubuntu 24.04 + K3s) · **PROD:** `opsflow-prod` (AWS `us-east-2` EC2 `t3a.medium` + K3s) | 
| **Budget Guardrail** | Hard cap **USD 10.00** total across engagement (Tue 24 Nov 14:00 – Tue 1 Dec 12:00) | 
| **Last Updated** | Friday, 27 November 2026 | 

> **POST-FREEZE GOVERNANCE NOTICE (Handbook Sec. 11.3):**
> This refined V2.0 runbook was consolidated after the **Friday 27 November 16:30 (`v1.0-prr`) release freeze**.
>
> * **DO NOT** move, delete, re-tag, or force-push `v1.0-prr`.
>
> * **DO NOT** merge post-freeze code, manifest, or Terraform modifications into the assessed freeze commit.
>
> * **Infrastructure Rule:** Between the freeze and Monday's PRR, only **Stop** and **Start** actions documented in **Section 13** are permitted.
>
> * **Living Document Rule:** Iterate on this V2.0 runbook in Google Drive (or on a dedicated post-freeze documentation branch without altering `v1.0-prr`) until all `[VERIFY WITH TEAMMATE]` identifiers are locked in.

> **GOLDEN SECURITY RULE (Handbook Sec. 5.2 & AWS Guidelines Sec. 9.1):**
> **NEVER** paste AWS access keys, MySQL passwords, Grafana credentials, GitHub PATs, Jenkins tokens, SSH private keys (`.pem` / `ed25519`), raw kubeconfigs, or confidential Team Access Sheet CIDR tables into Git, Redmine, Teams, screenshots, or this runbook. All environment-specific values are parameterized (`<PLACEHOLDER>`) and resolved at runtime from local secret stores, Kubernetes Secrets, or `terraform output`.

### Verification Status Legend

Every section in this runbook carries an explicit audit badge for full transparency during PRR:

| Badge | Meaning | 
| ----- | ----- | 
| **`[VERIFIED]`** | Executed live on Team Rigel's DEV or PROD platform with captured PRs, terminal output, and Redmine evidence. | 
| **`[VERIFY WITH TEAMMATE]`** | Architecture and workflow confirmed live; specific static identifiers (e.g., exact Jenkins credential IDs, CloudWatch log group/alarm names, Dockerfile user/base line details) are flagged for teammate lock-in (MA / TS) in V2.1. | 
| **`[TARGET / DEFERRED]`** | Industry-standard procedure fully engineered and ready to execute, but live execution (`D5-03` off-instance MySQL backup/restore and `D5-04.1` Drill 4 timed rebuild) remained open/deferred at the Friday 16:30 freeze. | 

### Quick-Navigation Role Guide

| Your Role / Goal | Start Here | 
| ----- | ----- | 
| **New Developer Onboarding / Walkthrough** | Read **Section 1** (Topology, Repo Map, Naming, Secrets) -> Follow **Sections 2–5** to run DEV locally -> Review **Sections 7–11** to understand CI/CD, AWS, and Monitoring. | 
| **Full Platform Rebuild From Zero** | Export runtime variables in **Section 1.4** -> Execute **Layer A (Sections 2–12)** strictly in numerical order. | 
| **Day-2 Operator / Weekend Cost Control** | Jump directly to **Layer B: Section 13** (Stop/Start) and **Section 14** (SOPs 1–4: Release, Rollback, Scale, Drills). | 
| **On-Call Responder / PRR Incident Drill** | Jump directly to **Section 15** (Incident Triage Playbook covering all 6 Handbook drill categories + Credential Leak response). | 
| **Post-PRR Cloud Clean-Up (Due Tue 1 Dec 12:00)** | Execute **Section 16** verbatim and capture zero-resource audit proof for Redmine task `CLEANUP #656438`. | 

## Table of Contents

### Layer A — Rebuild From Zero (Strict Dependency Order)

 1. [Overview, System Architecture, Conventions & Secrets Inventory](#section-1-overview-system-architecture-conventions--secrets-inventory)

 2. [Repository & Workstation Setup (`D1-01`)](#section-2-repository--workstation-setup-d1-01-verified)

 3. [DEV VM Foundation via Vagrant (`D1-05` / `D2-02`)](#section-3-dev-vm-foundation-via-vagrant-d1-05--d2-02-verified)

 4. [Container Images (`D2-01`)](#section-4-container-images-d2-01-verified--verify-with-teammate)

 5. [DEV Kubernetes & MySQL Persistence (`D2-02` / `D2-03`)](#section-5-dev-kubernetes--mysql-persistence-d2-02--d2-03-verified)

 6. [Jenkins Automation as Code (`D2-04`)](#section-6-jenkins-automation-as-code-d2-04-verify-with-teammate)

 7. [CI/CD Pipeline, Trivy Gate & DEV Auto-Deploy (`D3-01` / `D3-02` / `D3-05`)](#section-7-cicd-pipeline-trivy-gate--dev-auto-deploy-d3-01--d3-02--d3-05-verified--verify-with-teammate)

 8. [AWS PROD Platform via Terraform (`D3-03` / `D3-04` / `D3-05`)](#section-8-aws-prod-platform-via-terraform-d3-03--d3-04--d3-05-verified)

 9. [PROD K3s Bootstrap & Application Manifests (`D3-04` / `D4-01`)](#section-9-prod-k3s-bootstrap--application-manifests-d3-04--d4-01-verified)

10. [Immutable Release Promotion to PROD (`D4-02` / `DR-3`)](#section-10-immutable-release-promotion-to-prod-d4-02--dr-3-verified--verify-with-teammate)

11. [Observability, Alerting & CloudWatch (`D4-03` / `D4-04` / `D5-01` / `DR-4`)](#section-11-observability-alerting--cloudwatch-d4-03--d4-04--d5-01--dr-4-verified--verify-with-teammate)

12. [Off-Instance MySQL Backup & Restore (`D5-03` / `DR-5`)](#section-12-off-instance-mysql-backup--restore-d5-03--dr-5-target--deferred)

### Layer B — Day-2 Operations & SRE Playbooks

13. [Start, Stop & Weekend Cost Control (USD 10.00 Budget Cap)](#section-13-start-stop--weekend-cost-control-usd-1000-budget-cap-verified)

14. [Standard Operating Procedures (SOPs 1–4)](#section-14-standard-operating-procedures-sops-14)

15. [Incident Triage Playbook (All 6 Handbook PRR Categories + Secret Leak)](#section-15-incident-triage-playbook-all-6-handbook-prr-categories--secret-leak)

16. [Post-PRR AWS Teardown & Clean-Up (`CLEANUP #656438`)](#section-16-post-prr-aws-teardown--clean-up-cleanup-656438)

### Appendices

* [Appendix A: Common Troubleshooting & AWS Guardrail Cheat Sheet](#appendix-a-common-troubleshooting--aws-guardrail-cheat-sheet)

* [Appendix B: Reconciled Assumptions, Deviations & Resolved Conflicts](#appendix-b-reconciled-assumptions-deviations--resolved-conflicts)

* [Appendix C: Decision Record Index (`DR-1`–`DR-5`) & Deliverables Artifact Map](#appendix-c-decision-record-index-dr-1dr-5--deliverables-artifact-map)

* [Appendix D: Non-Author Cross-Test Sign-Off Log & V2.1 Teammate Verification Tracker](#appendix-d-non-author-cross-test-sign-off-log--v21-teammate-verification-tracker)

# LAYER A — REBUILD FROM ZERO

## Section 1: Overview, System Architecture, Conventions & Secrets Inventory

### 1.1 Business Context & Security Boundary `[VERIFIED]`

Nexora Distribution Ltd. supplies over 400 retail partners across Dhaka and Chattogram. **OpsFlow v1.0** is a three-tier order and inventory management platform (React + Vite frontend, Node.js/Express REST API, MySQL 8.4 database) that deducts stock transactionally at order placement.

* **Immutable Application Code Rule:** Application source files (`backend/src/`, `frontend/src/`) are handed over code-complete and **must never be modified** during delivery or operations.

* **No Built-In Authentication:** OpsFlow v1.0 has no user login screen. Anyone reaching HTTP port 80 can view and mutate inventory/orders. Security is therefore enforced strictly at the **infrastructure, network, and Kubernetes boundary layers**:

  * **Approved-Source-Only Ingress:** AWS Security Group `nexora-rigel-prod-sg` restricts `80/TCP` and `22/TCP` exclusively to approved `/32` office/workstation CIDRs (`0.0.0.0/0` is prohibited).

  * **Zero Public Admin/Data Ports:** MySQL (`3306`), Kubernetes API (`6443`), application `/metrics`, Jenkins (`8080`), Prometheus (`9090`), and Grafana (`3000`) are **never** exposed to the public internet.

  * **Non-Root Containers & Least-Privilege Identity:** Both application containers run under non-zero UIDs; EC2 pulls from ECR and writes to CloudWatch exclusively via an IAM Instance Profile (`nexora-rigel-ec2`) bounded by the academy permissions boundary—zero static AWS keys on the instance.

### 1.2 End-to-End Platform Topology `[VERIFIED]`

```
====================================================================================================
 WORKSTATION (Approved Office IP: <APPROVED_CIDR>)
 +------------------------------------------------------------------------------------------------+
 |  Browser (UI / Grafana / Jenkins)  |  CLI (Git, Vagrant, Terraform >=1.10, AWS CLI, OpenSSH)   |
 +------------------------------------------------------------------------------------------------+
         | HTTP :80 (DEV)                   | HTTP :80 (PROD)                | SSH :22 (Approved /32)
         v                                  |                                v
=============================================   ====================================================
 DEV VM: opsflow-dev-server (192.168.56.56)      AWS ACCOUNT · REGION: us-east-2 (Ohio)
 VirtualBox · Ubuntu 24.04 · 3 vCPU · 8 GiB      VPC: nexora-rigel-prod-vpc (10.64.0.0/16)
 +-----------------------------------------+     Public Subnet: 10.64.1.0/24 (us-east-2a)
 | [Jenkins :8080 - Internal Only]         |     SG: nexora-rigel-prod-sg (80/22 -> /32 ONLY)
 |  Polls GitHub -> Test -> Build -> Trivy |     +------------------------------------------------+
 |  -> Auto-Deploy DEV -> Push ECR         |     | EC2: t3a.medium (2 vCPU / 4 GiB, standard)     |
 |  -> Tag v1.0.x + Manual Gate -> PROD    |====>| EIP: nexora-rigel-prod-eip (<PROD_IP>)         |
 +-----------------------------------------+     | EBS: 30 GiB gp3 encrypted (delete_on_term=true)|
 | [DEV K3s Cluster: ns/opsflow-dev]       |     | IAM Role: nexora-rigel-ec2 (ECR Pull + CW Logs)|
 |  Traefik (:80) -> frontend (:8080)      |     |                                                |
 |  -> /api -> backend (:3000)             |     | [PROD K3s Cluster: ns/opsflow-prod]            |
 |  -> mysql-0 (:3306 ClusterIP + PVC)     |     |  Traefik (:80)                                 |
 |  ns/monitoring: kube-state-metrics      |     |   -> svc/opsflow-frontend (2+ replicas, :8080) |
 +-----------------------------------------+     |   -> /api -> svc/opsflow-backend (2+ rep,:3000)|
 | [Monitoring Stack - Docker Compose]     |     |   -> svc/opsflow-mysql (ClusterIP :3306)       |
 |  Prometheus v3.13.5 + Grafana 13.3.2    |     |      -> StatefulSet opsflow-mysql-0 (1Gi EBS)  |
 |  Scrapes DEV:  127.0.0.1:19101 / 19102  |     |  ns/monitoring: kube-state-metrics             |
 |  Scrapes PROD: 127.0.0.1:19201 / 19202  |<====|  (Exposed ONLY via loopback + SSH Tunnel)      |
 +-----------------------------------------+     +------------------------------------------------+
                      |                                       |              |             |
                      v (Push Scanned Digest)                 v (Pull)       v (Logs/EC2)  v (Backups)
                +--------------------------------+    +--------------+  +------------+  +-------------+
                | Amazon ECR (Immutable Tags)    |<---| EC2 IAM Role |  | CloudWatch |  | Amazon S3   |
                | opsflow-rigel-frontend         |    +--------------+  | Logs 1-3d  |  | - tfstate   |
                | opsflow-rigel-backend          |                      | AutoRecov  |  | - backups   |
                +--------------------------------+                      +------------+  +-------------+

```

### 1.3 Annotated Repository Layout (Developer Walkthrough Map) `[VERIFIED]`

```
nexora-opsflow-rigel/
├── backend/                     # Nexora Node.js/Express REST API (DO NOT edit src/)
│   ├── Dockerfile               # Multi-stage non-root linux/amd64 backend image (port 3000)
│   └── .dockerignore            # Excludes .env, node_modules, tests, git metadata
├── frontend/                    # Nexora React + Vite UI (DO NOT edit src/)
│   ├── Dockerfile               # Multi-stage build -> non-root Nginx (port 8080, /api proxy)
│   └── .dockerignore
├── scripts/
│   └── Vagrantfile              # Automated Ubuntu 24.04 DEV VM (K3s + Docker + Jenkins)
├── k8s/                         # Native Kustomize manifests (NO Helm / NO Argo CD)
│   ├── base/                    # Shared Deployment, StatefulSet, Service, ConfigMap, Ingress
│   ├── overlays/
│   │   ├── dev/                 # DEV namespace, 1-replica sizing, local-path PVC, DEV config
│   │   └── prod/                # PROD namespace, >=2 replicas, RollingUpdate+preStop, ECR refs
│   └── monitoring/
│       └── kube-state-metrics.yaml
├── terraform/                   # AWS PROD Infrastructure as Code (us-east-2)
│   ├── versions.tf              # Terraform >=1.10, AWS provider pin, S3 native lockfile backend
│   ├── variables.tf             # Parameterized inputs (CIDR, owner, SSH pubkey, instance type)
│   ├── vpc.tf                   # VPC 10.64.0.0/16, public subnet 10.64.1.0/24 (us-east-2a), IGW
│   ├── security.tf              # nexora-rigel-prod-sg (/32 ingress only, VPC DNS egress)
│   ├── iam.tf                   # nexora-rigel-ec2 role + boundary + nexora-rigel-ci user
│   ├── ec2.tf                   # t3a.medium (standard credits, IMDSv2), 30GiB gp3, EIP, user_data
│   ├── ecr.tf                   # opsflow-rigel-{frontend,backend} + immutable tags + lifecycle
│   ├── scripts/k3s-bootstrap.sh # Zero-touch EC2 user_data K3s + ECR/CW bootstrap (LF endings)
│   └── .terraform.lock.hcl      # Committed provider lockfile (terraform.tfvars is GITIGNORED)
├── monitoring/                  # Docker Compose Prometheus v3.13.5 + Grafana 13.3.2 (as code)
│   ├── .env.example             # Safe credential template (copy to gitignored .env)
│   └── ...                      # Prometheus config, alert rules, Grafana provisioning (UTF-8 no BOM)
├── Jenkinsfile                  # Declarative CI/CD: Test -> Build -> Trivy -> DEV -> ECR -> PROD
└── docs/                        # Mandatory Handbook Deliverables (Diagrams, WBS, DR-1..5, Runbook, Cost, Release)

```

### 1.4 Naming, Labeling & Governance Standards `[VERIFIED]`

| Scope | Convention / Standard | Team Rigel (T04) Value | 
| ----- | ----- | ----- | 
| **AWS Region & AZ** | Team-assigned single region & explicit AZ | `us-east-2` (Ohio) · `us-east-2a` | 
| **AWS VPC / Subnet** | Team-assigned CIDR block (single VPC only) | VPC `10.64.0.0/16` · Public Subnet `10.64.1.0/24` | 
| **AWS Resource Names** | `nexora-<team>-prod-<resource>` | `nexora-rigel-prod-vpc`, `-sg`, `-ec2`, `-eip`, etc. | 
| **ECR Repositories** | `opsflow-<team>-<component>` | `opsflow-rigel-frontend`, `opsflow-rigel-backend` | 
| **IAM Identities** | `nexora-<team>-<purpose>` + Boundary + `TeamName` | Role: `nexora-rigel-ec2` · CI User: `nexora-rigel-ci` · `TeamName=rigel` | 
| **CloudWatch Logs & Alarms** | `/nexora/<team>/<source>` · `nexora-<team>-<purpose>` | `/nexora/rigel/<source>` (1–3d retention) · `nexora-rigel-ec2-recover` | 
| **S3 Buckets** | `nexora-<team>-<purpose>-<suffix>` | State: `nexora-rigel-tfstate-<suffix>` · Backups: `nexora-rigel-prod-backups` | 
| **Mandatory AWS `default_tags`** | Applied via Terraform provider block | `Team="t04-rigel"`, `Project="nexora-opsflow"`, `Environment="prod"`, `Owner="<engineer>"`, `ManagedBy="terraform"` | 
| **Kubernetes Namespaces & Labels** | `opsflow-dev` · `opsflow-prod` | `app: opsflow`, `team: rigel`, `env: dev|prod`, `component: frontend|backend|mysql` | 
| **Monitoring Labels & Dashboard** | Prometheus relabeling + Grafana title | `team="rigel"`, `env="dev"|"prod"` · `"Nexora OpsFlow – Team Rigel"` | 
| **Git Branches & Commits** | Leaf Redmine Task ID (numeric, never `D5-04`) | Branch: `feature|fix|hotfix/RM-<id>-<name>` · Commit: `refs #<id> <summary>` | 
| **PR Merge Policy** | Non-author teammate review required | **Merge Commit or Rebase ONLY — NEVER Squash** (preserves commit authorship) | 
| **Redmine Time & Evidence** | Logged daily on leaf Tasks only | Never log time on parent Stories or Epics; link PR URL & terminal proof | 

### 1.5 Runtime Parameterization & Shell Bootstrap `[VERIFIED]`

Export these session variables on your workstation before running commands in **Layer A** or **Layer B** so zero environment-specific identifiers are hardcoded:

```
# Run on your workstation shell (Git Bash / WSL / Linux / macOS)
export AWS_PROFILE="nexora"
export AWS_REGION="us-east-2"
export AWS_ACCOUNT_ID="$(aws sts get-caller-identity --profile "$AWS_PROFILE" --query Account --output text)"
export DEV_VM_IP="192.168.56.56"
export APPROVED_CIDR="$(curl -s https://checkip.amazonaws.com)/32"
export SSH_KEY_PATH="$HOME/.ssh/nexora-rigel-prod"
export BACKUP_BUCKET="nexora-rigel-prod-backups"

# Populate after Terraform apply (Section 8)
export PROD_IP="$(terraform -chdir=terraform output -raw prod_public_ip 2>/dev/null || echo '<PROD_IP>')"
export PROD_INSTANCE_ID="$(terraform -chdir=terraform output -raw prod_instance_id 2>/dev/null || echo '<PROD_INSTANCE_ID>')"

```

### 1.6 Secrets & Credentials Inventory (Names & Storage Only — Never Values) `[VERIFIED]`

| Secret / Credential | Scope | Storage Location | Provisioning / Rotation Rule | 
| ----- | ----- | ----- | ----- | 
| `opsflow-db-secret` (DEV) | `opsflow-dev` | DEV K3s Secret (out-of-band) | `kubectl create secret generic` CLI (`MYSQL_USER=opsflow_dev`); never committed | 
| `opsflow-db-secret` (PROD) | `opsflow-prod` | PROD K3s Secret (out-of-band) | Generated fresh on PROD (`openssl rand -base64 24`, `MYSQL_USER=opsflow_prod_app`); zero overlap with DEV | 
| Personal IAM Access Key (`nexora`) | Workstation CLI / Terraform | `~/.aws/credentials` (`0600`) | Created under personal IAM user (max 2 keys); MFA enabled; deleted at teardown | 
| Personal EC2 SSH Keypair | Workstation -> PROD EC2 | `~/.ssh/nexora-rigel-prod` (`0600`) | Each engineer generates own ED25519 key; only `.pub` appended to EC2 `authorized_keys` | 
| Jenkins GitHub Read-Only PAT `[VERIFY WITH TEAMMATE]` | DEV Jenkins | Jenkins Credential Store | Read-only repo token for SCM polling; masked in console logs | 
| Jenkins Scoped AWS ECR Key (`nexora-rigel-ci`) `[VERIFY WITH TEAMMATE]` | DEV Jenkins | Jenkins Credential Store | Dedicated Terraform-created CI user scoped strictly to `opsflow-rigel-*` ECR push | 
| Jenkins PROD Deploy Credential `[VERIFY WITH TEAMMATE]` | DEV Jenkins -> PROD | Jenkins Credential Store | Scoped SSH/kubeconfig credential used only after manual approval gate | 
| Monitoring `.env` (`GF_SECURITY_ADMIN_*`) | DEV VM Grafana | `~/repo/monitoring/.env` (gitignored) | Copied from `monitoring/.env.example` with strong local admin password | 
| Kubeconfigs (`~/.kube/config`) | DEV VM / PROD EC2 | Local home directory (`0600`, gitignored) | Copied from `/etc/rancher/k3s/k3s.yaml`; never committed or copied onto external servers | 

### 1.7 Workstation Prerequisites & Preflight Check `[VERIFIED]`

Required tools on Windows 10/11 (PowerShell 5.1/7+ / Git Bash) or Linux/macOS (recommended host: 16 GB RAM):

* **Git**, **OpenSSH Client**, **curl**, **VirtualBox**, **Vagrant**, **AWS CLI v2**, **Terraform >= 1.10**.

```
# Workstation preflight verification
for tool in git ssh curl VBoxManage vagrant aws terraform; do
  printf "%-12s -> " "$tool"
  command -v "$tool" >/dev/null && "$tool" --version 2>&1 | head -n 1 || echo "MISSING"
done
aws sts get-caller-identity --profile nexora
aws configure get region --profile nexora

```

* **Pass Criteria:** All 7 tools resolve; Terraform is `>= 1.10.x`; `aws sts get-caller-identity` returns your personal BJIT IAM user ARN; region prints `us-east-2`.

## Section 2: Repository & Workstation Setup (`D1-01`) `[VERIFIED]`

* **Purpose:** Clone the private Team Rigel repository (imported—never forked—so it remains private), verify `.gitignore` blocks all sensitive state/secret artifacts, and generate a personal ED25519 SSH keypair.

* **Prerequisites:** Accepted collaborator invite to `9mAhmad/nexora-opsflow-rigel`; workstation preflight passed (Section 1.7).

* **Estimated Time:** 5 minutes.

### Procedure

```
# 1. Clone private team repository
git clone https://github.com/9mAhmad/nexora-opsflow-rigel.git
cd nexora-opsflow-rigel

# 2. Verify remotes (origin = private team repo; optional read-only upstream = Nexora base)
git remote -v

# 3. Verify hardened .gitignore blocks state files, secrets, keys, and archives
grep -E "tfstate|tfvars|\.env|kubeconfig|\.pem|\.tar" .gitignore

# 4. Generate personal ED25519 SSH key for PROD EC2 (NEVER share private key with teammates)
mkdir -p ~/.ssh && chmod 700 ~/.ssh
ssh-keygen -t ed25519 -f ~/.ssh/nexora-rigel-prod -C "nexora-rigel-prod-$(whoami)"
chmod 600 ~/.ssh/nexora-rigel-prod

# 5. Print public key ONLY (for Terraform tfvars or teammate authorized_keys)
cat ~/.ssh/nexora-rigel-prod.pub

```

### Verification Gate

* `git status` reports a clean working tree on `main`.

* `.gitignore` explicitly lists `*.tfstate*`, `*.tfvars`, `.terraform/`, `.env`, `*.pem`, kubeconfigs, and `*.tar`.

* Personal SSH private key has `0600` permissions and resides strictly outside the repository directory.

* **Traceability:** Story `#656359` (`D1-01`), Tasks `#656360`, `#656361`.

## Section 3: DEV VM Foundation via Vagrant (`D1-05` / `D2-02`) `[VERIFIED]`

* **Purpose:** Provision a completely automated, reproducible local Ubuntu 24.04 DEV VM (`opsflow-dev-server`, `192.168.56.56`) running single-node K3s (`v1.37.2+k3s1`), Docker Engine, and Jenkins with zero manual steps.

* **Prerequisites:** VirtualBox and Vagrant installed; no conflicting VirtualBox VM named `OpsFlow-DEV-server` running; host firewall allows VirtualBox Host-Only Adapter (`192.168.56.0/24`).

* **Sizing Justification (`DR-1`):** Provisioned with **3 vCPU / 8192 MiB RAM** (`bento/ubuntu-24.04`) instead of 4 vCPU to prevent CPU starvation on quad-core laptops while still comfortably hosting K3s, Jenkins, Prometheus, and Grafana.

  * *Measured DEV Baseline (2026-11-24 08:43 UTC):* K3s node used `51m` CPU (1%), `1951Mi` RAM (24%), leaving `5766 MiB` (72.6%) host RAM free.

* **Estimated Time:** 8–12 minutes (cold image download + K3s/Docker/Jenkins provisioning).

### Procedure

```
# 1. Validate and rebuild DEV VM cleanly from repository Vagrantfile
cd scripts
vagrant validate
vagrant destroy -f && vagrant up

# 2. Configure non-root kubectl access (resolves K3s default 0600 root-only kubeconfig)
vagrant ssh -c '
  mkdir -p ~/.kube
  sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
  sudo chown "$(id -u):$(id -g)" ~/.kube/config
  chmod 600 ~/.kube/config
  grep -q "KUBECONFIG=" ~/.bashrc || echo "export KUBECONFIG=\"\$HOME/.kube/config\"" >> ~/.bashrc
  export KUBECONFIG="$HOME/.kube/config"

  sudo systemctl is-active k3s
  kubectl get nodes -o wide
  kubectl get pods,svc -n kube-system
  kubectl get storageclass
  kubectl top nodes
'

```

### Verification Gate

* `vagrant validate` exits `0`.

* `systemctl is-active k3s` prints `active`.

* `opsflow-dev-server` reports `Ready` on `INTERNAL-IP 192.168.56.56` (`v1.37.2+k3s1`, `containerd://2.3.7-k3s1`).

* `kube-system` pods (`coredns`, `traefik`, `local-path-provisioner`, `metrics-server`) are `1/1 Running`.

* `local-path` StorageClass is marked `(default)`.

* From host workstation: `ping -c 3 192.168.56.56` (or `ping -n 3 192.168.56.56` on Windows) returns 0% packet loss.

* **Traceability:** Story `#656371` (`D1-05`), Tasks `#656372`, `#656373`, `docs/DR-1_Rigel.md`.

## Section 4: Container Images (`D2-01`) `[VERIFIED]` `[VERIFY WITH TEAMMATE]`

* **Purpose:** Validate automated backend unit tests and build minimal, non-root, multi-stage `linux/amd64` container images for OpsFlow backend and frontend without altering application source code.

* **Prerequisites:** DEV VM running with Docker Engine active (Section 3); repository available inside VM (`~/nexora-opsflow-rigel` or `/vagrant`).

* **Architecture Contract (`[VERIFY WITH TEAMMATE]` exact Dockerfile base/UID lines with MA/TS):**

  * **Backend (`backend/Dockerfile`):** Multi-stage Node.js (`node:24-alpine` / minimal runtime), non-root UID, port `3000`, exposes `/health/live`, `/health/ready`, `/api/version`, `/api/products`, `/api/orders`, and `/metrics`.

  * **Frontend (`frontend/Dockerfile`):** Multi-stage React/Vite static build served via non-root Nginx on port `8080`, reverse-proxying `/api` internally to `http://opsflow-backend:3000`.

* **Estimated Time:** 5 minutes.

### Procedure (Inside `opsflow-dev-server`)

```
cd ~/nexora-opsflow-rigel

# 1. Confirm zero application source code modifications
git diff --stat backend/src frontend/src

# 2. Run automated backend unit tests prior to container build
(cd backend && npm ci --no-audit --no-fund && npm test)

# 3. Build deterministic linux/amd64 images (matches AWS t3a.medium x86_64 architecture)
docker build --platform linux/amd64 -t opsflow-rigel-backend:dev ./backend
docker build --platform linux/amd64 -t opsflow-rigel-frontend:dev ./frontend

# 4. Verify minimal image sizes and non-root execution
docker images | grep opsflow-rigel
docker run --rm --entrypoint id opsflow-rigel-backend:dev
docker run --rm --entrypoint id opsflow-rigel-frontend:dev

# 5. Import local DEV images into K3s containerd (K3s does NOT share Docker's image daemon)
docker save opsflow-rigel-backend:dev opsflow-rigel-frontend:dev | sudo k3s ctr images import -
sudo k3s crictl images | grep opsflow-rigel

```

### Verification Gate

* `git diff --stat backend/src frontend/src` is completely empty.

* `npm test` exits `0` with all unit tests passing.

* `id` inside both images prints a non-zero UID (`uid != 0`).

* Both `opsflow-rigel-backend:dev` and `opsflow-rigel-frontend:dev` appear in `sudo k3s crictl images`.

* **Gotcha:** Skipping Step 5 (`k3s ctr images import`) will cause `ImagePullBackOff` in DEV K3s when deploying local `:dev` tags before ECR is active.

* **Traceability:** Story `#656376` (`D2-01`), Tasks `#656377`, `#656378`.

## Section 5: DEV Kubernetes & MySQL Persistence (`D2-02` / `D2-03`) `[VERIFIED]`

* **Purpose:** Deploy all three OpsFlow tiers into `opsflow-dev` using native Kustomize (zero Helm per Handbook Sec. 3.8), bootstrap out-of-band DEV database secrets, and prove transactional data persistence across MySQL pod deletion.

* **Prerequisites:** DEV K3s Ready (Section 3); `:dev` images imported into K3s containerd (Section 4).

* **Estimated Time:** 5 minutes.

### Procedure (Inside `opsflow-dev-server`)

```
export KUBECONFIG="$HOME/.kube/config"
cd ~/nexora-opsflow-rigel

# 1. Create opsflow-dev namespace and out-of-band DEV database secret
# CRITICAL: MYSQL_USER must NEVER be 'root' (MySQL 8.4 entrypoint aborts initialization if MYSQL_USER=root)
kubectl apply -f k8s/overlays/dev/namespace.yaml

DEV_DB_PASS="$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9@#%_+' | head -c 18)"
DEV_ROOT_PASS="$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9@#%_+' | head -c 18)"

kubectl create secret generic opsflow-db-secret -n opsflow-dev \
  --from-literal=MYSQL_DATABASE=opsflow \
  --from-literal=MYSQL_USER=opsflow_dev \
  --from-literal=MYSQL_PASSWORD="${DEV_DB_PASS}" \
  --from-literal=MYSQL_ROOT_PASSWORD="${DEV_ROOT_PASS}" \
  --dry-run=client -o yaml | kubectl apply -f -

unset DEV_DB_PASS DEV_ROOT_PASS

# 2. Apply DEV Kustomize overlay (MySQL StatefulSet + PVC + Init SQL + Backend + Frontend + Ingress)
kubectl apply -k k8s/overlays/dev --dry-run=server
kubectl apply -k k8s/overlays/dev

# 3. Wait for all three tiers to pass readiness probes
kubectl rollout status statefulset/opsflow-mysql -n opsflow-dev --timeout=240s
kubectl rollout status deployment/opsflow-backend -n opsflow-dev --timeout=120s
kubectl rollout status deployment/opsflow-frontend -n opsflow-dev --timeout=120s

# 4. Inspect namespace labels, workloads, PVC, and internal-only MySQL service
kubectl get ns opsflow-dev --show-labels
kubectl get all,pvc,ingress,secret -n opsflow-dev -o wide

```

### Persistence & Non-Root Verification Test (`D2-03.2`)

```
# 1. Place a test order in the host browser at http://192.168.56.56/ (or via POST /api/orders)
# 2. Capture order count BEFORE deleting MySQL pod
kubectl exec -n opsflow-dev opsflow-mysql-0 -- sh -c \
  'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" -D"$MYSQL_DATABASE" -e "SELECT COUNT(*) AS orders_before FROM orders;"'

# 3. Force-delete MySQL pod and wait for StatefulSet recovery
kubectl delete pod opsflow-mysql-0 -n opsflow-dev
kubectl rollout status statefulset/opsflow-mysql -n opsflow-dev --timeout=180s

# 4. Verify order count AFTER restart matches BEFORE
kubectl exec -n opsflow-dev opsflow-mysql-0 -- sh -c \
  'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" -D"$MYSQL_DATABASE" -e "SELECT COUNT(*) AS orders_after FROM orders;"'

# 5. Confirm runtime non-root execution and live API health
kubectl exec -n opsflow-dev deploy/opsflow-backend -- id
kubectl exec -n opsflow-dev deploy/opsflow-frontend -- id
curl -sf http://127.0.0.1/health/live && echo ""
curl -sf http://127.0.0.1/health/ready && echo ""
curl -sf http://127.0.0.1/api/version && echo ""

```

### Verification Gate

* `opsflow-dev` carries labels `app=opsflow,env=dev,team=rigel`.

* `secret/opsflow-db-secret` shows `4` data keys (if missing, pods stall in `CreateContainerConfigError`).

* `svc/opsflow-mysql` is type `ClusterIP` on `3306/TCP` (never NodePort/LoadBalancer).

* PVC is `Bound` on `local-path` and `orders_after == orders_before`.

* Host browser loads OpsFlow UI cleanly at `http://192.168.56.56/` (HTTP `200`).

* **Traceability:** Stories `#656379` (`D2-02`) & `#656382` (`D2-03`), Tasks `#656380`, `#656381`, `#656383`, `#656384`.

## Section 6: Jenkins Automation as Code (`D2-04`) `[VERIFY WITH TEAMMATE]`

* **Purpose:** Operate Jenkins internally on the DEV VM (`192.168.56.56:8080` — never publicly exposed) with the full CI/CD CLI toolchain and scoped credentials stored exclusively in the Jenkins Credential Store.

* **Prerequisites:** DEV VM provisioned (Section 3); `jenkins` OS user added to `docker` group and configured with read-only access to the DEV kubeconfig (`~/.kube/config`).

* **Estimated Time:** 5 minutes (verification) / 15 minutes (fresh credential re-entry).

### Procedure (Inside `opsflow-dev-server`)

```
# 1. Verify Jenkins service health and HTTP availability
sudo systemctl is-active jenkins
curl -s -o /dev/null -w "Jenkins HTTP Status: %{http_code}\n" http://127.0.0.1:8080/login

# 2. Verify all 7 required pipeline binaries exist in PATH
for bin in java docker kubectl trivy aws node npm; do
  printf "%-10s -> " "$bin"
  command -v "$bin" || echo "MISSING"
done

# 3. Verify jenkins user permissions for Docker and DEV K3s
sudo -u jenkins docker ps >/dev/null && echo "Jenkins Docker OK" || echo "FIX: usermod -aG docker jenkins"
sudo -u jenkins kubectl get ns opsflow-dev >/dev/null && echo "Jenkins kubectl OK" || echo "FIX: Jenkins kubeconfig access"

# ONLY during fresh bootstrap (interactive terminal ONLY — NEVER log or paste into Redmine/Teams):
# sudo cat /var/lib/jenkins/secrets/initialAdminPassword

```

### Required Plugins & Scoped Credentials (`[VERIFY WITH TEAMMATE]` — Confirm exact IDs with Mahin)

* **Plugins:** `workflow-aggregator` (Declarative Pipeline), `git`, `credentials-binding`, `timestamper`.

* **Jenkins Credential Store Entries (Names/Scopes Only — Zero Secrets):**

  1. **GitHub Read-Only PAT** (`<VERIFY_GITHUB_CRED_ID>`): Used by Pipeline-from-SCM job polling `main` and `v1.0.*` tags (since Jenkins is private and cannot receive public GitHub webhooks).

  2. **Scoped AWS ECR Push Credentials** (`<VERIFY_AWS_ECR_CRED_ID>`): Bound to Terraform-created CI user `nexora-rigel-ci` (scoped strictly to `opsflow-rigel-frontend` & `opsflow-rigel-backend`; never an engineer's personal key).

  3. **PROD Promotion SSH/Kubeconfig Credential** (`<VERIFY_PROD_DEPLOY_CRED_ID>`): Used exclusively after manual approval on `v1.0.x` tags.

### Verification Gate

* `jenkins` is `active`; HTTP login endpoint returns `200`; all 7 CLI binaries resolve.

* Jenkins job at `http://192.168.56.56:8080` points to `9mAhmad/nexora-opsflow-rigel` (`Jenkinsfile`) using SCM polling (no public tunnel/webhook).

* **Traceability:** Story `#656385` (`D2-04`), Tasks `#656386`, `#656387`.

## Section 7: CI/CD Pipeline, Trivy Gate & DEV Auto-Deploy (`D3-01` / `D3-02` / `D3-05`) `[VERIFIED]` `[VERIFY WITH TEAMMATE]`

* **Purpose:** Enforce automated testing, deterministic 7-character Git SHA image versioning, Trivy vulnerability scanning (`DR-2`), DEV auto-deployment with automated smoke tests, and ECR publication of validated images (**Build Once, Promote Everywhere**).

* **Prerequisites:** Jenkins configured (Section 6); ECR repositories provisioned via Terraform (Section 8); `opsflow-db-secret` exists in `opsflow-dev` (Section 5).

* **Estimated Time:** 4–6 minutes per pipeline execution.

### Declarative Pipeline Flow (`Jenkinsfile` at repo root — `[VERIFY WITH TEAMMATE]` exact stage names with Mahin)

```
[1. Checkout SCM] -> [2. Backend Unit Tests] -> [3. Build linux/amd64 Images]
        |                                                     |
        v                                                     v
[GIT_SHORT_SHA]                               [4. Trivy Security Gate (DR-2)]
                                               (Sequential scans -> archive .json/.txt)
                                                              | (Pass only)
                                                              v
                                              [5. DEV Auto-Deploy & Smoke Verify]
                                               (k3s import -> apply -> rollout -> curl)
                                                              | (Pass only)
                                                              v
                                              [6. Push Validated Images to AWS ECR]
                                               (Records immutable @sha256:... digests)

```

1. **Checkout SCM:** Captures 7-char `GIT_SHORT_SHA=$(git rev-parse --short=7 HEAD)`.

2. **Backend Unit Tests:** Executes `npm ci && npm test` inside `backend/`.

3. **Build Images (`linux/amd64`):** Builds `opsflow-rigel-backend:${GIT_SHORT_SHA}` and `opsflow-rigel-frontend:${GIT_SHORT_SHA}` once.

4. **Trivy Security Gate (`DR-2`):** Scans backend and frontend images **sequentially** (prevents Trivy BoltDB lock contention); archives `.json` and `.txt` scan artifacts in `post { always {} }`; aborts the pipeline immediately if unaccepted `HIGH`/`CRITICAL` CVEs violate `docs/DR-2-image-versioning-trivy.md` and `docs/trivy-triage.md`.

5. **DEV Auto-Deploy & Smoke Verification:** Imports the exact `${GIT_SHORT_SHA}` images into DEV K3s containerd, updates `opsflow-dev`, waits for `kubectl rollout status`, and validates `/health/live`, `/health/ready`, `/api/version`, and `/api/products`. Any failure halts the pipeline prior to ECR push.

6. **Push to Amazon ECR:** Pushes the validated `${GIT_SHORT_SHA}` images to `<AWS_ACCOUNT_ID>.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-{backend,frontend}` and records the immutable `@sha256:...` digests.

### Manual Verification Commands (Trivy Gate & ECR Digests)

```
# 1. Local Trivy validation matching DR-2 gate (run sequentially)
trivy image --severity HIGH,CRITICAL --exit-code 1 opsflow-rigel-backend:dev
trivy image --severity HIGH,CRITICAL --exit-code 1 opsflow-rigel-frontend:dev

# 2. Verify latest pushed images & immutable digests in Amazon ECR
aws ecr describe-images \
  --profile "$AWS_PROFILE" \
  --region "$AWS_REGION" \
  --repository-name opsflow-rigel-backend \
  --query 'sort_by(imageDetails,&imagePushedAt)[-5:].{Tags:imageTags,Digest:imageDigest,Pushed:imagePushedAt}' \
  --output table

aws ecr describe-images \
  --profile "$AWS_PROFILE" \
  --region "$AWS_REGION" \
  --repository-name opsflow-rigel-frontend \
  --query 'sort_by(imageDetails,&imagePushedAt)[-5:].{Tags:imageTags,Digest:imageDigest,Pushed:imagePushedAt}' \
  --output table

```

### Verification Gate

* Merge to `main` automatically triggers Jenkins via SCM polling and completes all 6 stages green with archived Trivy `.json`/`.txt` reports.

* Deliberate Failure Proof (`D3-02.2`): A controlled test failure or policy-tripping CVE halts execution **before** DEV deployment while still archiving the Trivy report.

* Console log contains **zero** leaked tokens, keys, or passwords.

* **Traceability:** Stories `#656390` (`D3-01`), `#656393` (`D3-02`), `#656402` (`D3-05`); `docs/DR-2-image-versioning-trivy.md`, `docs/trivy-triage.md`.

## Section 8: AWS PROD Platform via Terraform (`D3-03` / `D3-04` / `D3-05`) `[VERIFIED]`

* **Purpose:** Provision 100% of the AWS PROD infrastructure in `us-east-2` purely via Terraform with shared S3 remote state locking, strict `/32` security group isolation, least-privilege IAM with mandatory permissions boundary, right-sized compute, and ECR lifecycle retention—staying comfortably inside the **USD 10.00** budget.

* **Prerequisites:** Personal AWS CLI profile `nexora` verified (Section 1.7); Terraform `>= 1.10`; personal ED25519 `.pub` key ready (Section 2); shared S3 remote state bucket `<TFSTATE_BUCKET>` bootstrapped in `us-east-2` with versioning & encryption enabled.

* **Coordination Rule (AWS Guidelines Sec. 6.3):** Only **one engineer applies Terraform at a time**. Announce in Microsoft Teams before running `terraform apply`.

* **Estimated Time:** 5 minutes (`terraform apply` + 2–3 minutes EC2 `user_data` bootstrap).

### Shared Remote State Bootstrap (One-Time Only If Rebuilding Into a Clean Account)

Team Rigel uses Terraform 1.10+ native S3 state locking (`use_lockfile = true` in `terraform/versions.tf`; DynamoDB is blocked by account guardrails). If bootstrapping a brand-new state bucket:

```
export TFSTATE_BUCKET="nexora-rigel-tfstate-<4-digit-suffix>"
aws s3api create-bucket --profile "$AWS_PROFILE" --bucket "$TFSTATE_BUCKET" --region "$AWS_REGION" \
  --create-bucket-configuration LocationConstraint="$AWS_REGION"
aws s3api put-bucket-versioning --profile "$AWS_PROFILE" --bucket "$TFSTATE_BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --profile "$AWS_PROFILE" --bucket "$TFSTATE_BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --profile "$AWS_PROFILE" --bucket "$TFSTATE_BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --profile "$AWS_PROFILE" --bucket "$TFSTATE_BUCKET" \
  --tagging 'TagSet=[{Key=Team,Value=t04-rigel},{Key=Project,Value=nexora-opsflow},{Key=Environment,Value=prod},{Key=Owner,Value=rigel},{Key=ManagedBy,Value=terraform}]'

```

### Local `terraform/terraform.tfvars` (Gitignored — NEVER Commit)

Create `terraform/terraform.tfvars` locally on your workstation:

```
owner                 = "<YOUR_NAME>"
approved_source_cidrs = ["<APPROVED_CIDR>"]
ssh_public_key        = "<PASTE_CONTENTS_OF_~/.ssh/nexora-rigel-prod.pub>"

```

### Procedure

```
export AWS_PROFILE="nexora"
cd terraform

# 1. Initialize remote S3 backend with native lockfile and validate syntax
terraform init
terraform fmt -check -recursive
terraform validate

# 2. Generate and inspect execution plan
# CHECKLIST before apply:
#   [ ] Single VPC only (10.64.0.0/16) — zero duplicate VPCs
#   [ ] Zero 0.0.0.0/0 ingress rules on any port
#   [ ] Instance t3a.medium with cpu_credits = "standard" and IMDSv2 required
#   [ ] Root EBS 30 GiB gp3 encrypted with delete_on_termination = true
#   [ ] All IAM roles/users carry permissions_boundary + TeamName = "rigel"
terraform plan -out=tfplan

# 3. Coordinate in Teams, then apply
terraform apply tfplan
rm -f tfplan

# 4. Capture outputs safely into shell variables
terraform output
export PROD_IP="$(terraform output -raw prod_public_ip)"
export PROD_INSTANCE_ID="$(terraform output -raw prod_instance_id)"

```

### Provisioned Infrastructure Specification (`terraform/`)

| File | Provisioned Resources & Guardrails | 
| ----- | ----- | 
| **`vpc.tf`** | VPC `nexora-rigel-prod-vpc` (`10.64.0.0/16`), single public subnet `10.64.1.0/24` in `us-east-2a`, Internet Gateway, public route table. Zero NAT/ELB/VPN. | 
| **`security.tf`** | `nexora-rigel-prod-sg`: Ingress on `80/TCP` & `22/TCP` strictly from `var.approved_source_cidrs` (`/32` only). Explicit VPC DNS egress (`53/TCP+UDP` to `10.64.0.2/32`) + `80/443` outbound. **Zero** ingress rules for `3306`, `6443`, `9090`, or `3000`. | 
| **`iam.tf`** | EC2 role/profile `nexora-rigel-ec2` (ECR pull + CloudWatch Logs write) & CI user `nexora-rigel-ci` (scoped ECR push). Both attach `arn:aws:iam::<AWS_ACCOUNT_ID>:policy/BJIT-ACADEMY-YSD6-DEVOPS-CLOUD-TEAM-BOUNDARY` and tag `TeamName="rigel"`. | 
| **`ec2.tf`** | `t3a.medium` (2 vCPU / 4 GiB, `cpu_credits="standard"`, IMDSv2 `http_tokens="required"`), Ubuntu 24.04.5 LTS, 30 GiB encrypted `gp3` root EBS (`delete_on_termination=true`), Elastic IP `nexora-rigel-prod-eip`, `user_data` using `replace(file("scripts/k3s-bootstrap.sh"), "\r\n", "\n")` to prevent Windows CRLF failures. | 
| **`ecr.tf`** | `opsflow-rigel-frontend` & `opsflow-rigel-backend` with `MUTABLE=false` (immutable tags), `scan_on_push=true`, and lifecycle policy (expire untagged after 1 day; retain last 10 images). | 

### Verification Gate

```
# Confirm zero 0.0.0.0/0 ingress rules on PROD security group
aws ec2 describe-security-groups --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --filters "Name=group-name,Values=nexora-rigel-prod-sg" \
  --query 'SecurityGroups[0].IpPermissions[].{FromPort:FromPort,ToPort:ToPort,CIDRs:IpRanges[].CidrIp}' \
  --output table

# Confirm required Team tag is present on EC2 instance
aws ec2 describe-instances --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --instance-ids "$PROD_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{State:State.Name,Type:InstanceType,EIP:PublicIpAddress,Tags:Tags}'

```

* `Apply complete!` succeeds; zero `0.0.0.0/0` ingress rules; daily spend logged in `docs/cost-record.md` (\~USD 1.10/day running, projected USD 5.50–6.60 across the week).

* **Traceability:** Stories `#656396` (`D3-03`), `#656399` (`D3-04`), `#656402` (`D3-05`), `docs/cost-record.md`.

## Section 9: PROD K3s Bootstrap & Application Manifests (`D3-04` / `D4-01`) `[VERIFIED]`

* **Purpose:** Verify zero-touch K3s bootstrap & reboot auto-recovery on PROD EC2, create distinct out-of-band PROD database credentials (never copied from DEV), apply `k8s/overlays/prod` (`>=2` stateless replicas + EBS-backed MySQL 8.4), and prove persistence and network isolation.

* **Prerequisites:** Section 8 Terraform apply complete; wait **2–3 minutes** for `user_data` (`terraform/scripts/k3s-bootstrap.sh`) to complete.

* **Estimated Time:** 8 minutes.

### Procedure (SSH into PROD EC2)

```
# Connect from approved workstation
ssh -i "$SSH_KEY_PATH" ubuntu@"$PROD_IP"

```

Once inside PROD EC2:

```
# 1. Verify zero-touch K3s bootstrap & auto-start on boot (D3-04)
sudo tail -n 20 /var/log/opsflow-bootstrap.log
sudo systemctl is-enabled k3s
sudo systemctl is-active k3s
sudo kubectl get nodes -o wide
sudo kubectl get pods -n kube-system

# 2. Configure rootless kubectl for ubuntu session (NEVER commit kubeconfig)
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown "$(id -u):$(id -g)" ~/.kube/config
chmod 600 ~/.kube/config
export KUBECONFIG="$HOME/.kube/config"

# 3. Ensure repo manifests are present at ~/nexora-opsflow-rigel (or pull latest freeze/release ref)
# 4. Create opsflow-prod namespace & distinct PROD Secret out-of-band (ZERO overlap with DEV)
kubectl apply -f ~/nexora-opsflow-rigel/k8s/overlays/prod/namespace.yaml

PROD_DB_PASS="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9@#%_+' | head -c 24)"
PROD_ROOT_PASS="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9@#%_+' | head -c 24)"

kubectl create secret generic opsflow-db-secret -n opsflow-prod \
  --from-literal=MYSQL_DATABASE=opsflow \
  --from-literal=MYSQL_USER=opsflow_prod_app \
  --from-literal=MYSQL_PASSWORD="${PROD_DB_PASS}" \
  --from-literal=MYSQL_ROOT_PASSWORD="${PROD_ROOT_PASS}" \
  --dry-run=client -o yaml | kubectl apply -f -

unset PROD_DB_PASS PROD_ROOT_PASS

# 5. Validate and apply PROD Kustomize overlay
kubectl apply -k ~/nexora-opsflow-rigel/k8s/overlays/prod --dry-run=server
kubectl apply -k ~/nexora-opsflow-rigel/k8s/overlays/prod

kubectl rollout status statefulset/opsflow-mysql -n opsflow-prod --timeout=300s
kubectl rollout status deployment/opsflow-backend -n opsflow-prod --timeout=120s
kubectl rollout status deployment/opsflow-frontend -n opsflow-prod --timeout=120s

```

### Granting Teammate SSH Access Without Sharing Private Keys

```
# Append teammate's personal .pub key ONLY (never share private keys)
echo '<TEAMMATE_SSH_ED25519_PUB_KEY>' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys

```

### Verification Gate (Workload Health, Persistence & Network Isolation)

```
# Inside PROD EC2: confirm 2/2 stateless replicas, 1/1 MySQL, Bound EBS PVC, ClusterIP 3306
kubectl get ns opsflow-prod --show-labels
kubectl get all,pvc,ingress -n opsflow-prod -o wide

# Confirm IMDSv2 IAM Role ECR access (no ~/.aws/credentials on instance)
ls -la ~/.aws 2>&1 || true

```

From your approved workstation (External Exposure Audit):

```
# Port 80 UI & API must succeed from approved IP
curl -sfI "http://${PROD_IP}/" | head -n 1
curl -sf "http://${PROD_IP}/api/version" && echo ""

# Blocked / internal-only endpoints MUST fail or return 404/403/timeout
curl -s --max-time 3 "http://${PROD_IP}/metrics" -o /dev/null -w "/metrics HTTP: %{http_code}\n"
for port in 3306 6443 9090 3000; do
  nc -zv -w 3 "$PROD_IP" "$port" 2>&1 | sed "s/^/Port ${port}: /"
done

```

* **Pass Criteria:** `opsflow-frontend` `2/2`, `opsflow-backend` `2/2`, `opsflow-mysql-0` `1/1`; PVC `mysql-data-opsflow-mysql-0` `Bound` (`1Gi` RWO on encrypted `gp3` EBS); `svc/opsflow-mysql` is `ClusterIP 3306/TCP`; port `80` returns `200`, while `3306`, `6443`, `9090`, `3000`, and `/metrics` are unreachable/blocked.

* **Traceability:** Story `#656399` (`D3-04`) & Story `#656406` (`D4-01`), Tasks `#656400`, `#656401`, `#656407`, `#656408`.

## Section 10: Immutable Release Promotion to PROD (`D4-02` / `DR-3`) `[VERIFIED]` `[VERIFY WITH TEAMMATE]`

* **Purpose:** Promote the exact same DEV-validated container image digest (`@sha256:...` — **never rebuilt**) to PROD using annotated semantic release tags (`v1.0.x`), gated by a manual approval step in Jenkins and a peer-reviewed Redmine `DEPLOY:` ticket.

* **Prerequisites:** Clean merge to `main` passing DEV CI/CD & Trivy gate (Section 7); PROD cluster & secrets ready (Section 9); Redmine `DEPLOY:` ticket created (including version, image digests, tickets included, rollback plan, and teammate reviewer).

* **Estimated Time:** 3–5 minutes.

### Procedure

```
# 1. On Workstation: Tag the exact verified commit on main and push the annotated release tag
git checkout main && git pull --ff-only origin main
git tag -a v1.0.3 -m "Release OpsFlow v1.0.3 — zero-downtime RollingUpdate & preStop drain"
git push origin v1.0.3

# 2. In Jenkins UI (http://192.168.56.56:8080):
#    - Wait for SCM poll to detect tag v1.0.3 (e.g., Jenkins Build #85)
#    - Review DEV test, Trivy scan, and ECR digest summary
#    - Click "Proceed" on the manual PROD Promotion Approval Gate

# 3. On PROD EC2: Verify live running immutable digests and /api/version response
kubectl get deploy opsflow-backend opsflow-frontend -n opsflow-prod \
  -o jsonpath='{range .items[*]}{.metadata.name}: {.spec.template.spec.containers[0].image}{"\n"}{end}'

curl -sf http://127.0.0.1/api/version && echo ""

```

### Verification Gate (DEV-to-PROD Digest Parity Audit)

```
# Compare PROD running pod imageID digests against Amazon ECR digests
kubectl get pods -n opsflow-prod \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.containerStatuses[0].imageID}{"\n"}{end}'

aws ecr describe-images --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --repository-name opsflow-rigel-backend --image-ids imageTag=v1.0.3 \
  --query 'imageDetails[0].imageDigest' --output text

```

* **Pass Criteria:**

  * Both PROD deployments run immutable ECR digests (`<AWS_ACCOUNT_ID>.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-{backend,frontend}:v1.0.3@sha256:...`) matching the exact DEV-validated digests in ECR.

  * `/api/version` returns `{"service":"opsflow-api","version":"1.0.3","environment":"PROD"}`.

  * Redmine `DEPLOY:` ticket is updated with digest proof and resolved after verification.

* **Traceability:** Story `D4-02`, PR `#38` (commit `b4fb241`), Jenkins Build `#85`, `docs/dr-3-release-promotion.md` (`[VERIFY WITH TEAMMATE]` exact DR-3 filename/credential details with Mahin).

## Section 11: Observability, Alerting & CloudWatch (`D4-03` / `D4-04` / `D5-01` / `DR-4`) `[VERIFIED]` `[VERIFY WITH TEAMMATE]`

* **Purpose:** Run Prometheus (`v3.13.5`) and Grafana (`13.3.2`) as code **outside PROD** (on DEV VM `192.168.56.56`), securely scrape DEV and PROD application + Kubernetes metrics without exposing public metrics ports, prove availability alerting fires and resolves, and verify AWS CloudWatch EC2 metrics, application logs, and automatic recovery alarm.

* **Prerequisites:** DEV VM running Docker Compose; PROD EC2 reachable via SSH (`22/TCP` from approved IP); `monitoring/` and `k8s/monitoring/kube-state-metrics.yaml` present in repo.

* **Critical Formatting Gotcha:** Ensure all Grafana JSON/YAML provisioning files are saved as **UTF-8 without BOM**—a UTF-8 BOM (`\ufeff`) causes Grafana provisioning to silently reject dashboards on startup.

* **Estimated Time:** 10 minutes.

### Procedure A — Prometheus, Grafana & Secure SSH Tunnel (Inside `opsflow-dev-server`)

```
cd ~/repo/monitoring   # (or ~/nexora-opsflow-rigel/monitoring)

# 1. Create gitignored .env with strong Grafana admin password (NEVER commit .env)
cp -n .env.example .env
# Edit .env: set GF_SECURITY_ADMIN_USER=rigel_admin and a strong GF_SECURITY_ADMIN_PASSWORD

# 2. Deploy kube-state-metrics on DEV K3s (and ensure deployed on PROD K3s in ns/monitoring)
sudo kubectl apply -f ~/repo/k8s/monitoring/kube-state-metrics.yaml
sudo kubectl -n monitoring rollout status deploy/kube-state-metrics --timeout=120s

# 3. Start DEV loopback-only scrape forwards (19101=DEV backend /metrics, 19102=DEV kube-state-metrics)
nohup sudo kubectl port-forward --address 127.0.0.1 -n opsflow-dev svc/opsflow-backend 19101:3000 >/tmp/pf-dev-app.log 2>&1 &
nohup sudo kubectl port-forward --address 127.0.0.1 -n monitoring svc/kube-state-metrics 19102:8080 >/tmp/pf-dev-ksm.log 2>&1 &

# 4. Start PROD loopback-only scrape forwards over an encrypted SSH tunnel (DR-4)
#    On PROD EC2, loopback port-forwards expose opsflow-backend:3000 -> 127.0.0.1:19201
#    and kube-state-metrics:8080 -> 127.0.0.1:19202; SSH forwards them securely to DEV VM loopback.
chmod 600 ~/.ssh/nexora-rigel-prod
# If using the repo helper script:
# chmod +x ./start-prod-tunnel.sh && ./start-prod-tunnel.sh "$PROD_IP"
# Or via direct autossh / ssh tunnel:
ssh -fN -i ~/.ssh/nexora-rigel-prod \
  -o ServerAliveInterval=30 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes \
  -L 127.0.0.1:19201:127.0.0.1:19201 \
  -L 127.0.0.1:19202:127.0.0.1:19202 \
  ubuntu@"$PROD_IP"

# 5. Launch Prometheus & Grafana stack as code
docker compose up -d
docker compose ps

```

### Procedure B — Verify Metrics, Dashboard & Availability Alert Drill (`D4-04` / `D5-01`)

```
# 1. Verify all 4 scrape targets are UP in Prometheus (DEV app, DEV ksm, PROD app, PROD ksm)
curl -sf http://127.0.0.1:9090/api/v1/targets | grep -E '"job"|"health"|"env"|"team"'

# 2. Verify required team="rigel" and env labels are attached
curl -sf 'http://127.0.0.1:9090/api/v1/query?query=up{team="rigel"}'

# 3. Verify Grafana API health & provisioned dashboard ("Nexora OpsFlow – Team Rigel")
curl -sf http://127.0.0.1:3000/api/health && echo ""

```

**Controlled Availability Alert Verification (Run on DEV to avoid PROD outage):**

1. Scale DEV backend down: `kubectl scale deploy/opsflow-backend -n opsflow-dev --replicas=0`

2. Watch Prometheus/Grafana Alerting transition: `Normal` -> `Pending` -> **`Firing`** (record timestamp).

3. Restore DEV backend: `kubectl scale deploy/opsflow-backend -n opsflow-dev --replicas=1`

4. Watch alert transition back to **`Resolved`** / `Normal` (record recovery timestamp).

### Procedure C — AWS CloudWatch Metrics, Logs & Auto-Recovery Alarm (`[VERIFY WITH TEAMMATE]` Exact Names with Mahin)

```
# 1. Verify CloudWatch Log Group exists with short retention (1-3 days per AWS Guidelines Sec. 8.1)
aws logs describe-log-groups --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --log-group-name-prefix "/nexora/rigel/" \
  --query 'logGroups[].{Name:logGroupName,RetentionDays:retentionInDays,StoredBytes:storedBytes}' \
  --output table

# 2. Verify recent application log events are arriving (no static keys — shipped via EC2 IAM role)
aws logs describe-log-streams --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --log-group-name "/nexora/rigel/<VERIFY_LOG_SOURCE>" \
  --order-by LastEventTime --descending --max-items 3

# 3. Verify EC2 Automatic Recovery Alarm & any additional team alarms
aws cloudwatch describe-alarms --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --alarm-name-prefix "nexora-rigel-" \
  --query 'MetricAlarms[].{Name:AlarmName,Metric:MetricName,State:StateValue,Actions:AlarmActions}' \
  --output table

```

### Verification Gate

* Prometheus targets page (`http://192.168.56.56:9090/targets`) shows DEV and PROD targets `UP` with labels `team="rigel"` and `env="dev"|"prod"`.

* Grafana (`http://192.168.56.56:3000`) renders **"Nexora OpsFlow – Team Rigel"** comparing DEV vs. PROD live metrics.

* Availability alert fired and resolved with timestamps captured.

* CloudWatch shows EC2 basic metrics (no paid Container Insights), log group `/nexora/rigel/<source>` with 1–3 day retention, and EC2 auto-recovery alarm (`nexora-rigel-ec2-recover`) in `OK` state.

* **Traceability:** Stories `D4-03`, `D4-04`, `D5-01`, `docs/DR-4*`.

## Section 12: Off-Instance MySQL Backup & Restore (`D5-03` / `DR-5`) `[TARGET / DEFERRED]`

> **HONEST FREEZE STATUS DISCLOSURE:** This procedure is fully designed to meet Handbook Sec. 3.6 & 10.2 (`DR-5`), but live execution of off-instance S3 backup/restore (`D5-03`) remained **open/deferred** at the Friday 16:30 `v1.0-prr` freeze. Execute post-PRR or if explicitly requested during review.

* **Purpose:** Produce consistent, compressed logical backups of `opsflow-prod` MySQL 8.4, store them off-instance in a private encrypted Amazon S3 bucket (`nexora-rigel-prod-backups`), and verify full data recovery after simulated data loss/corruption.

* **Prerequisites:** Private S3 bucket `nexora-rigel-prod-backups` provisioned via Terraform (with SSE-S3 encryption, Public Access Block, and 7–14 day lifecycle expiry); `nexora-rigel-ec2` IAM role policy permits `s3:PutObject`, `s3:GetObject`, `s3:ListBucket` strictly on `arn:aws:s3:::nexora-rigel-prod-backups*`.

* **Target RPO / RTO:** Scheduled every 6 hours (or nightly via K8s `CronJob` / systemd timer) -> Target RPO `<= 6h` (on-demand backup before releases = `0` data loss); Target Restore RTO `<= 5 minutes`.

### Procedure A — Consistent On-Demand Off-Instance Backup (Inside PROD EC2)

```
export KUBECONFIG="$HOME/.kube/config"
BACKUP_TS="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_FILE="/tmp/opsflow-prod-${BACKUP_TS}.sql.gz"
BACKUP_BUCKET="nexora-rigel-prod-backups"

# 1. Take a transactionally consistent logical dump without locking InnoDB reads/writes
kubectl exec -n opsflow-prod opsflow-mysql-0 -- sh -c \
  'MYSQL_PWD="$MYSQL_PASSWORD" mysqldump \
    --single-transaction --quick --routines --triggers --set-gtid-purged=OFF \
    -u"$MYSQL_USER" "$MYSQL_DATABASE"' | gzip -9 > "$BACKUP_FILE"

# 2. Verify non-empty archive and generate SHA-256 checksum
ls -lh "$BACKUP_FILE"
gzip -t "$BACKUP_FILE" && echo "Gzip integrity OK"
sha256sum "$BACKUP_FILE" > "${BACKUP_FILE}.sha256"

# 3. Upload off-instance to private S3 bucket via EC2 IAM role (zero static keys)
aws s3 cp "$BACKUP_FILE" "s3://${BACKUP_BUCKET}/mysql/opsflow-prod-${BACKUP_TS}.sql.gz" --sse AES256
aws s3 cp "${BACKUP_FILE}.sha256" "s3://${BACKUP_BUCKET}/mysql/opsflow-prod-${BACKUP_TS}.sql.gz.sha256" --sse AES256

# 4. Clean local temporary dump immediately
shred -u "$BACKUP_FILE" "${BACKUP_FILE}.sha256" 2>/dev/null || rm -f "$BACKUP_FILE" "${BACKUP_FILE}.sha256"

# 5. Confirm artifact exists in S3
aws s3 ls "s3://${BACKUP_BUCKET}/mysql/"

```

### Procedure B — Verified Restore From Off-Instance S3 Backup (Inside PROD EC2)

```
export KUBECONFIG="$HOME/.kube/config"
BACKUP_BUCKET="nexora-rigel-prod-backups"
RESTORE_KEY="<e.g., mysql/opsflow-prod-20261127T120000Z.sql.gz>"
LOCAL_RESTORE="/tmp/restore.sql.gz"

# 1. Scale backend down briefly to prevent concurrent transactional writes during restore
kubectl scale deploy/opsflow-backend -n opsflow-prod --replicas=0
kubectl wait --for=delete pod -l app=opsflow,component=backend -n opsflow-prod --timeout=60s

# 2. Download backup + checksum from S3 and verify integrity
aws s3 cp "s3://${BACKUP_BUCKET}/${RESTORE_KEY}" "$LOCAL_RESTORE"
aws s3 cp "s3://${BACKUP_BUCKET}/${RESTORE_KEY}.sha256" "${LOCAL_RESTORE}.sha256"
gzip -t "$LOCAL_RESTORE"

# 3. Restore SQL dump into opsflow-mysql-0
gunzip -c "$LOCAL_RESTORE" | kubectl exec -i -n opsflow-prod opsflow-mysql-0 -- sh -c \
  'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" "$MYSQL_DATABASE"'

# 4. Remove temporary restore file and bring backend back to 2 replicas
rm -f "$LOCAL_RESTORE" "${LOCAL_RESTORE}.sha256"
kubectl scale deploy/opsflow-backend -n opsflow-prod --replicas=2
kubectl rollout status deploy/opsflow-backend -n opsflow-prod --timeout=120s

# 5. Verify restored business records (products, stock levels, orders)
kubectl exec -n opsflow-prod opsflow-mysql-0 -- sh -c \
  'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" -D"$MYSQL_DATABASE" \
   -e "SELECT COUNT(*) AS products FROM products; SELECT COUNT(*) AS orders FROM orders;"'
curl -sf http://127.0.0.1/health/ready && echo ""

```

### Verification Gate

* S3 object exists with `AES256` server-side encryption and passes `gzip -t` + SHA-256 check.

* Post-restore `products` and `orders` row counts and stock deductions match the pre-incident baseline; `/health/ready` returns HTTP `200`.

* **Traceability:** Story `D5-03`, `docs/DR-5*` (`[TARGET / DEFERRED]`).

# LAYER B — DAY-2 OPERATIONS & SRE PLAYBOOKS

## Section 13: Start, Stop & Weekend Cost Control (USD 10.00 Budget Cap) `[VERIFIED]`

### 13.1 Daily Cost Reference & Budget Forecast (AWS `us-east-2`)

| AWS Resource | Specification | Running Cost / Day | Stopped Cost / Day | 
| ----- | ----- | ----- | ----- | 
| **EC2 Compute** | `t3a.medium` (`standard` CPU credits, USD 0.0376/hr) | \~USD 0.90 | USD 0.00 | 
| **EBS Root Storage** | `30 GiB gp3` encrypted (USD 0.08/GB-mo) | \~USD 0.08 | \~USD 0.08 | 
| **Elastic IPv4** | `nexora-rigel-prod-eip` (USD 0.005/hr) | \~USD 0.12 | \~USD 0.12 | 
| **ECR / S3 / CloudWatch** | Lifecycle-capped images, 1–3d logs, alarms | <USD 0.02 | <USD 0.02 | 
| **Daily Total** | **Single-Node PROD Platform** | **\~USD 1.12 / day** | **\~USD 0.22 / day** | 

* **Weekend Savings:** Stopping EC2 from **Friday 17:30** to **Monday 07:30** (\~62 hours) saves **\~USD 2.33**, keeping total engagement spend around **USD 5.50–6.60** (well below the **USD 10.00** cap).

* **Important:** Stopping EC2 preserves the EBS root volume, MySQL PVC data, and Elastic IP (`<PROD_IP>`), so **zero** Terraform or IP reconfiguration is needed on Monday morning.

### 13.2 Safe Stop Procedure (Friday 17:30 Post-Freeze or Overnight)

```
# 1. Confirm PROD is healthy and clean before stopping (NO code/config changes after freeze)
curl -sf "http://${PROD_IP}/api/version" && echo ""

# 2. Stop PROD SSH monitoring tunnel on DEV VM (prevents noisy reconnect logs)
vagrant ssh -c 'pkill -f "ssh.*19201" || true'

# 3. Gracefully stop PROD EC2 instance via AWS CLI (NEVER terminate!)
aws ec2 stop-instances --profile "$AWS_PROFILE" --region "$AWS_REGION" --instance-ids "$PROD_INSTANCE_ID"
aws ec2 wait instance-stopped --profile "$AWS_PROFILE" --region "$AWS_REGION" --instance-ids "$PROD_INSTANCE_ID"

# 4. Verify instance state is 'stopped'
aws ec2 describe-instances --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --instance-ids "$PROD_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{ID:InstanceId,State:State.Name,EIP:PublicIpAddress}' --output table

# 5. Log stop timestamp and spend estimate in docs/cost-record.md (before freeze) or team notes

```

### 13.3 Cold Start & Pre-PRR Verification Procedure (Monday 07:30)

```
# 1. Start PROD EC2 from the exact frozen state (NO code, manifest, or Terraform edits)
aws ec2 start-instances --profile "$AWS_PROFILE" --region "$AWS_REGION" --instance-ids "$PROD_INSTANCE_ID"
aws ec2 wait instance-status-ok --profile "$AWS_PROFILE" --region "$AWS_REGION" --instance-ids "$PROD_INSTANCE_ID"

# 2. Wait 60–90 seconds for K3s and all OpsFlow pods to self-recover automatically
# 3. Verify zero-touch recovery over SSH
ssh -i "$SSH_KEY_PATH" ubuntu@"$PROD_IP" '
  sudo systemctl is-active k3s
  sudo kubectl get nodes
  sudo kubectl get pods,pvc -n opsflow-prod
  curl -sf http://127.0.0.1/health/ready && echo ""
  curl -sf http://127.0.0.1/api/version && echo ""
'

# 4. Re-establish DEV VM -> PROD SSH monitoring tunnel (Section 11, Step 4)
#    and confirm all 4 Prometheus targets return UP in http://192.168.56.56:9090/targets

```

### 13.4 Handling a Changed Office Public IP (`approved_source_cidrs`)

* **Before Release Freeze:** Run `curl -s https://checkip.amazonaws.com`, update `approved_source_cidrs` in local `terraform/terraform.tfvars`, run `terraform plan && terraform apply`, and log the IP update in `docs/assumptions-log.md`.

* **After Release Freeze:** Do **not** alter Terraform code without explicit Engineering Lead direction (Handbook Sec. 11.3).

## Section 14: Standard Operating Procedures (SOPs 1–4)

### SOP-1: Zero-Downtime Rolling Release (`v1.0.x`) `[VERIFIED]`

* **When to Use:** Promoting a DEV-verified commit to PROD without interrupting active retail orders.

* **How It Works:** `k8s/overlays/prod` configures `RollingUpdate` (`maxUnavailable: 0`, `maxSurge: 1`) plus a `preStop` lifecycle drain hook on stateless pods (`>=2` replicas).

* **Steps:**

  1. Start a continuous availability probe from your workstation:

     ```
     # Logs HTTP status every 0.5s during rollout — target: 0 failed requests
     while true; do
       printf "%s -> HTTP %s\n" "$(date +%H:%M:%S)" "$(curl -s -o /dev/null -w '%{http_code}' http://${PROD_IP}/api/products)"
       sleep 0.5
     done
     
     ```

  2. Push annotated tag `v1.0.x` and approve the Jenkins manual gate (**Section 10**).

  3. Watch `kubectl rollout status deploy/opsflow-backend -n opsflow-prod` and `deploy/opsflow-frontend -n opsflow-prod`.

  4. Stop the probe (`Ctrl+C`) and confirm `0` non-`200` responses plus updated `/api/version`.

### SOP-2: Rapid Production Rollback `[VERIFIED]`

* **When to Use:** Post-release smoke tests fail, error rates spike in Grafana, or a defective image reaches PROD.

* **Target RTO:** `< 60 seconds`.

* **Steps (Inside PROD EC2):**

  ```
  export KUBECONFIG="$HOME/.kube/config"
  
  # 1. Inspect rollout history to identify last known-good revision
  kubectl rollout history deploy/opsflow-backend -n opsflow-prod
  kubectl rollout history deploy/opsflow-frontend -n opsflow-prod
  
  # 2. Execute immediate rollback to previous ReplicaSet (or specify --to-revision=<N>)
  kubectl rollout undo deploy/opsflow-backend -n opsflow-prod
  kubectl rollout undo deploy/opsflow-frontend -n opsflow-prod
  
  # 3. Wait for rollback completion and verify version + readiness
  kubectl rollout status deploy/opsflow-backend -n opsflow-prod --timeout=120s
  kubectl rollout status deploy/opsflow-frontend -n opsflow-prod --timeout=120s
  curl -sf http://127.0.0.1/health/ready && echo ""
  curl -sf http://127.0.0.1/api/version && echo ""
  
  # 4. Record rollback start/end timestamps, restored digest, and root cause in Redmine
  
  ```

### SOP-3: Horizontal Scaling Out & In `[VERIFIED]`

* **When to Use:** Handling seasonal peak order volume (e.g., Nexora 1 December peak) or verifying stateless scalability during PRR.

* **Steps (Inside PROD EC2):**

  ```
  export KUBECONFIG="$HOME/.kube/config"
  
  # 1. Check baseline node & pod resource headroom before scaling
  kubectl top nodes
  kubectl top pods -n opsflow-prod
  
  # 2. Scale stateless tiers out (e.g., 2 -> 3 replicas)
  kubectl scale deploy/opsflow-backend deploy/opsflow-frontend -n opsflow-prod --replicas=3
  kubectl rollout status deploy/opsflow-backend -n opsflow-prod --timeout=120s
  kubectl rollout status deploy/opsflow-frontend -n opsflow-prod --timeout=120s
  kubectl get pods -n opsflow-prod -o wide
  kubectl top pods -n opsflow-prod
  
  # 3. Scale back in to normal PROD baseline (2 replicas)
  kubectl scale deploy/opsflow-backend deploy/opsflow-frontend -n opsflow-prod --replicas=2
  kubectl rollout status deploy/opsflow-backend -n opsflow-prod --timeout=120s
  
  ```

* **Guardrail:** Never scale `opsflow-mysql` beyond `1` replica (single RWO EBS volume).

### SOP-4: Resilience & Recovery Validation Drills (`D5-02` / `D5-04.1`)

| Drill | Scope & Trigger | Verification Criteria | Freeze Status | 
| ----- | ----- | ----- | ----- | 
| **Drill 1: Pod Self-Healing** | `kubectl delete pod <backend-pod> -n opsflow-prod` while continuous `curl` loop runs | Remaining replica serves HTTP `200` with zero dropped orders; replacement pod becomes `1/1 Ready` via probes. | **`[VERIFIED]`** | 
| **Drill 2: Database Outage Recovery** | `kubectl delete pod opsflow-mysql-0 -n opsflow-prod` | `/health/ready` temporarily returns `503`, then automatically returns `200` once `opsflow-mysql-0` re-mounts EBS PVC; all prior orders persist intact. | **`[VERIFIED]`** | 
| **Drill 3: EC2 Reboot Auto-Recovery** | `aws ec2 reboot-instances --instance-ids "$PROD_INSTANCE_ID"` | Zero manual SSH commands; `k3s` auto-starts, all pods return `Running`, `/api/version` returns `v1.0.3`, and MySQL data survives. | **`[VERIFIED]`** | 
| **Drill 4: Timed Rebuild From Zero** | `terraform destroy` -> `terraform apply` -> K3s bootstrap -> secrets -> Kustomize -> S3 restore | Recreates entire PROD platform cleanly from Git + S3 backup within measured RTO. | **`[TARGET / DEFERRED]`** | 

## Section 15: Incident Triage Playbook (All 6 Handbook PRR Categories + Secret Leak)

### Universal First-60-Seconds Triage Sequence

Whenever an alert fires or OpsFlow is unreachable (DEV or PROD), run these four diagnostic commands **before** changing anything:

```
NS="opsflow-dev"   # Switch to opsflow-prod when triaging PROD
kubectl get pods,svc,ingress,pvc,endpoints -n "$NS" -o wide
kubectl get events -n "$NS" --sort-by='.lastTimestamp' | tail -n 20
kubectl describe pod -n "$NS" <FAILING_POD_NAME>
kubectl logs -n "$NS" <FAILING_POD_NAME> --previous --tail=50 2>/dev/null || kubectl logs -n "$NS" <FAILING_POD_NAME> --tail=50

```

### Incident Category 1: Crash-Looping Pod (`CrashLoopBackOff` / `OOMKilled`)

* **Typical Symptom:** Pod `RESTARTS` counter climbs continuously; `STATUS` alternates `Error` -> `CrashLoopBackOff`; Grafana restart panel spikes.

* **Triage Signatures:**

  * `kubectl describe pod` -> `Last State: Terminated` -> check `Reason: OOMKilled` (exit code `137`) vs `Error` (exit code `1`).

  * `kubectl logs <pod> --previous` -> uncaught exception, invalid env var, bad startup command, or port bind error.

* **Remediation:**

  * If `OOMKilled` (Exit `137`): Inspect `kubectl top pod`; raise `resources.limits.memory` in the Kustomize overlay and re-apply.

  * If app crash due to bad release/config: Roll back immediately (`kubectl rollout undo deploy/<name> -n "$NS"`).

  * If container command/args corrupted in manifest: Restore via `kubectl apply -k k8s/overlays/<dev|prod>`.

* **Verification:** Pod stays `1/1 Running` for `>= 2 minutes` with zero additional restarts; `/health/live` & `/health/ready` return `200`.

### Incident Category 2: Wrong or Missing Secret or Configuration

* **Typical Symptom:** Pods stuck in `CreateContainerConfigError` or backend crashes/fails readiness with `Access denied for user` / `ER_ACCESS_DENIED_ERROR` / `Unknown database`.

* **Triage Signatures:**

  * `kubectl get secret opsflow-db-secret -n "$NS"` returns `NotFound` or wrong key count (must be `4`: `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`, `MYSQL_ROOT_PASSWORD`).

  * `kubectl describe pod` Events show `Error: secret "opsflow-db-secret" not found` or `configmap "..." not found`.

  * Backend logs show MySQL auth rejection or wrong `DB_HOST` / `DB_PORT` in ConfigMap.

* **Remediation:**

  1. Re-create missing `opsflow-db-secret` out-of-band (Section 5 for DEV, Section 9 for PROD — **never** `MYSQL_USER=root`).

  2. If ConfigMap was altered, re-apply canonical Kustomize overlay (`kubectl apply -k k8s/overlays/<dev|prod>`).

  3. Restart backend so it reloads updated Secret/ConfigMap values: `kubectl rollout restart deploy/opsflow-backend -n "$NS"`.

* **Verification:** `opsflow-db-secret` has 4 keys; `opsflow-backend` reaches `1/1` (DEV) or `2/2` (PROD); `/health/ready` returns `200`.

### Incident Category 3: Database Unavailable

* **Typical Symptom:** Frontend loads shell, but `/api/products` and `/api/orders` return HTTP `500`/`503`; backend `/health/ready` fails (`0/1 Ready`); Prometheus availability alert fires.

* **Triage Signatures:**

  * `kubectl get pods,pvc -n "$NS"` -> `opsflow-mysql-0` is `Pending`, `CrashLoopBackOff`, `0/1`, or scaled to `0`.

  * `kubectl get endpoints opsflow-mysql -n "$NS"` returns `<none>`.

  * `kubectl logs opsflow-mysql-0 -n "$NS"` shows InnoDB error, disk full (`df -h`), or invalid root/user initialization.

* **Remediation:**

  1. If scaled to `0`: `kubectl scale statefulset/opsflow-mysql -n "$NS" --replicas=1`.

  2. If PVC is stuck `Pending`: Inspect `kubectl describe pvc -n "$NS"` and check `local-path-provisioner` in `kube-system` + node disk space (`df -h`).

  3. If MySQL hung or corrupted: Restart pod (`kubectl delete pod opsflow-mysql-0 -n "$NS"`); if data corruption persists, restore from off-instance backup (Section 12).

* **Verification:** `opsflow-mysql-0` is `1/1 Running`, `endpoints/opsflow-mysql` shows pod IP `:3306`, backend `/health/ready` recovers automatically to `200` (no backend restart needed).

### Incident Category 4: Failed Rollout or Bad Image Tag (`ImagePullBackOff` / `ErrImagePull`)

* **Typical Symptom:** New pods stay in `ImagePullBackOff` / `ErrImagePull`; old pods keep serving (if `maxUnavailable: 0`) or deployment stalls.

* **Triage Signatures:**

  * `kubectl describe pod` shows `Failed to pull image "...": manifest unknown` (bad tag/typo) or `401 Unauthorized` (ECR token/IAM role issue).

  * On **DEV K3s**: Local Docker image was built in Docker daemon but not imported into K3s `containerd` (`sudo k3s crictl images`).

* **Remediation:**

  * **Immediate Rollback (PROD/DEV):** `kubectl rollout undo deploy/<name> -n "$NS"`.

  * **DEV Local Tag Fix:** `docker save <exact-image:tag> | sudo k3s ctr images import -` and verify with `sudo k3s crictl images`.

  * **PROD ECR Pull Fix:** Confirm EC2 instance profile `nexora-rigel-ec2` is attached (`aws ec2 describe-instances`), verify K3s ECR credential refresher/registry config, and verify the exact tag exists in ECR (`aws ecr describe-images`).

* **Verification:** `kubectl rollout status` succeeds; `kubectl get pods -n "$NS"` shows zero `ImagePullBackOff` pods.

### Incident Category 5: Probe Misconfiguration

* **Typical Symptom:** Healthy application logs show normal startup (`Listening on 3000`), yet Kubernetes repeatedly kills the container (liveness failure -> `RESTARTS` climbing) or pod stays `0/1 Running` and receives no traffic (readiness failure).

* **Triage Signatures:**

  * `kubectl describe pod` Events show `Liveness probe failed: HTTP probe failed with statuscode: 404` (wrong path) or `connection refused` (wrong port or `initialDelaySeconds` too short).

  * Verify canonical OpsFlow probe contract:

    * **Backend:** Liveness `GET /health/live` on port `3000`; Readiness `GET /health/ready` on port `3000`.

    * **Frontend:** Liveness & Readiness `GET /` on port `8080`.

    * **MySQL:** `mysqladmin ping` on port `3306` with adequate `initialDelaySeconds` (`>= 15–30s` for cold start).

* **Remediation:** Diff live deployment (`kubectl get deploy <name> -n "$NS" -o yaml`) against canonical Git manifest (`k8s/base/` & `k8s/overlays/`), then restore via `kubectl apply -k k8s/overlays/<dev|prod>`.

* **Verification:** Pod reaches `1/1 Ready` (`2/2` on PROD), `RESTARTS` stops incrementing, and `kubectl get endpoints` lists all pod IPs.

### Incident Category 6: Service or Port Mismatch

* **Typical Symptom:** All pods are `1/1 Running` and healthy via `kubectl exec ... curl localhost:<port>`, yet browser or Ingress returns `502 Bad Gateway`, `503 Service Unavailable`, `404`, or connection timeout.

* **Triage Signatures:**

  * `kubectl get endpoints -n "$NS"` shows `<none>` -> **Service `selector` labels do not match Pod template labels** (`app`, `component`).

  * `kubectl describe svc -n "$NS"` -> `TargetPort` does not match container listening port (Frontend must target `8080`, Backend `3000`, MySQL `3306`).

  * `kubectl describe ingress -n "$NS"` -> backend service name/port mismatch, or Traefik down in `kube-system`.

  * On **PROD external access**: `nexora-rigel-prod-sg` missing current workstation `/32` CIDR (Section 13.4).

* **Remediation:** Re-apply canonical Services/Ingress via `kubectl apply -k k8s/overlays/<dev|prod>`, verify `endpoints` populate immediately, and re-test via `curl -sf http://127.0.0.1/` inside the node before testing externally.

* **Verification:** `endpoints` match running pod IPs and ports; `http://192.168.56.56/` (DEV) or `http://<PROD_IP>/` (PROD) returns HTTP `200` and loads products from MySQL.

### Incident Category 7: Suspected Credential Leak or Exposed Port (AWS Guidelines Sec. 9.2)

If any AWS key, password, token, or `0.0.0.0/0` admin rule is ever accidentally committed or exposed:

1. **Revoke & Rotate Immediately:** Deactivate and delete the compromised AWS access key (IAM Console or Terraform for `nexora-rigel-ci`), rotate DB/Grafana secrets, or remove the open SG rule immediately.

2. **Notify Engineering Lead Immediately:** Report openly in the team Microsoft Teams channel (rapid reporting is standard security hygiene).

3. **Purge & Remember Git History:** Removing a secret in a new commit does **not** make an old key safe—**rotation** is what neutralizes exposure.

4. **Log Redmine Incident Ticket:** Create an `Urgent` **Incident** ticket documenting detection time, impact, timeline, rotation fix, root cause, and preventative follow-up (never pasting the leaked secret value).

## Section 16: Post-PRR AWS Teardown & Clean-Up (`CLEANUP #656438`)

> **HARD DEADLINE (AWS Guidelines Sec. 11.2):** Complete all steps below **after Monday's PRR** and **before Tuesday, 1 December 2026 at 12:00**. Any resources remaining after 12:00 are forcibly deleted by the Engineering Lead and penalized against the team.

### Step-by-Step Dependency-Ordered Clean-Up

```
export AWS_PROFILE="nexora"
export AWS_REGION="us-east-2"

# 1. Archive any final logs/backups you need for team records locally (outside Git)
# aws s3 sync s3://nexora-rigel-prod-backups ./local-backup-archive/

# 2. Stop local monitoring SSH tunnel on DEV VM
vagrant ssh -c 'pkill -f "ssh.*19201" || true'

# 3. Empty ECR repositories if force_delete is not enabled, then destroy all Terraform-managed PROD resources
cd terraform
terraform destroy
# PASTE THE "Destroy complete! Resources: X destroyed." SUMMARY INTO REDMINE CLEANUP #656438

# 4. Verify & remove any remaining CloudWatch Log Groups, Alarms, or SNS topics prefixed with rigel
aws logs describe-log-groups --profile "$AWS_PROFILE" --region "$AWS_REGION" --log-group-name-prefix "/nexora/rigel/"
aws cloudwatch describe-alarms --profile "$AWS_PROFILE" --region "$AWS_REGION" --alarm-name-prefix "nexora-rigel-"
aws sns list-topics --profile "$AWS_PROFILE" --region "$AWS_REGION" | grep -i rigel || echo "No rigel SNS topics"

# 5. Check for orphan Elastic IPs, EBS volumes, or EBS snapshots tagged t04-rigel
aws ec2 describe-addresses --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --filters "Name=tag:Team,Values=t04-rigel" --query 'Addresses[].AllocationId'
aws ec2 describe-volumes --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --filters "Name=tag:Team,Values=t04-rigel" --query 'Volumes[].VolumeId'
aws ec2 describe-snapshots --profile "$AWS_PROFILE" --region "$AWS_REGION" --owner-ids self \
  --filters "Name=tag:Team,Values=t04-rigel" --query 'Snapshots[].SnapshotId'

# 6. Empty and delete S3 backup bucket (if created) and Terraform state bucket LAST
#    (Requires removing all object versions & delete markers on versioned buckets)
for BUCKET in "nexora-rigel-prod-backups" "<TFSTATE_BUCKET>"; do
  if aws s3api head-bucket --profile "$AWS_PROFILE" --bucket "$BUCKET" 2>/dev/null; then
    aws s3 rm "s3://${BUCKET}" --recursive --profile "$AWS_PROFILE"
    # Delete all versioned objects and delete markers before deleting bucket
    aws s3api list-object-versions --profile "$AWS_PROFILE" --bucket "$BUCKET" \
      --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' --output json > /tmp/versions.json
    aws s3api list-object-versions --profile "$AWS_PROFILE" --bucket "$BUCKET" \
      --query '{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}' --output json > /tmp/markers.json
    # Remove non-null lists via aws s3api delete-objects, then:
    aws s3api delete-bucket --profile "$AWS_PROFILE" --bucket "$BUCKET" --region "$AWS_REGION"
  fi
done

# 7. Confirm CI user (nexora-rigel-ci) & EC2 role (nexora-rigel-ec2) are deleted
aws iam list-users --profile "$AWS_PROFILE" --query 'Users[?starts_with(UserName,`nexora-rigel`)].UserName'
aws iam list-roles --profile "$AWS_PROFILE" --query 'Roles[?starts_with(RoleName,`nexora-rigel`)].RoleName'

# 8. Final Resource Groups & Tagging API zero-resource audit (MUST return empty [])
aws resourcegroupstaggingapi get-resources --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --tag-filters Key=Team,Values=t04-rigel \
  --query 'ResourceTagMappingList[].ResourceARN' --output table

```

### Final Engineer & Governance Sign-Off Checklist

* \[ \] **All three engineers (MA, SA, TS)** delete their own personal IAM Access Keys in AWS IAM Console (Security Credentials) and purge `~/.aws/credentials`.

* \[ \] AWS Console -> **Resource Groups & Tag Editor** -> Region `us-east-2` -> Tag `Team = t04-rigel` returns **0 resources** (capture screenshot).

* \[ \] Final engagement spend recorded in `docs/cost-record.md` (final row confirming USD 0.00 ongoing spend).

* \[ \] Redmine task **`CLEANUP: AWS resources destroyed` (`#656438`)** resolved with `terraform destroy` output, zero-resource audit proof, and final spend before **Tue 1 Dec 12:00**.

# APPENDICES

## Appendix A: Common Troubleshooting & AWS Guardrail Cheat Sheet

### A.1 Platform & Toolchain Gotchas (Team Rigel Field-Tested)

| Symptom / Error | Root Cause | Proven Fix | 
| ----- | ----- | ----- | 
| `kubectl: permission denied` on `/etc/rancher/k3s/k3s.yaml` | K3s installs kubeconfig as `0600 root:root`. | Copy to `~/.kube/config`, `chown "$(id -u):$(id -g)"`, `chmod 600`, export `KUBECONFIG`. | 
| `CreateContainerConfigError` on DEV/PROD deploy | `opsflow-db-secret` intentionally excluded from Git and not yet created in namespace. | Create `opsflow-db-secret` out-of-band via `kubectl create secret generic ... --dry-run=client -o yaml | kubectl apply -f -`. | 
| MySQL pod exits immediately during init | `MYSQL_USER` was set to `root` in `opsflow-db-secret`. | Use a non-root app user (`opsflow_dev` in DEV; `opsflow_prod_app` in PROD). | 
| `ImagePullBackOff` in DEV K3s after `docker build` | K3s uses `containerd`, not Docker's daemon image store. | Import built image: `docker save <img> | sudo k3s ctr images import -` and verify via `sudo k3s crictl images`. | 
| Trivy BoltDB lock error in Jenkins | Running backend and frontend Trivy scans concurrently locks `~/.cache/trivy`. | Run backend and frontend Trivy scans **sequentially** in `Jenkinsfile`. | 
| EC2 `user_data` K3s bootstrap fails silently | Windows CRLF (`\r\n`) line endings in `k3s-bootstrap.sh`. | Strip CR in Terraform: `replace(file("scripts/k3s-bootstrap.sh"), "\r\n", "\n")` and inspect `/var/log/opsflow-bootstrap.log`. | 
| Grafana starts but dashboard is missing | UTF-8 BOM (`\ufeff`) saved by Windows editors breaks JSON/YAML provisioning silently. | Re-save all files under `monitoring/` as **UTF-8 (no BOM)** with LF line endings and restart Grafana container. | 
| SSH tunnel dies silently; PROD targets go `DOWN` | Idle NAT timeout or EC2 stopped/restarted. | Re-run SSH tunnel with `-o ServerAliveInterval=30 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes`. | 

### A.2 AWS Account Guardrail "Access Denied" Matrix (AWS Guidelines Sec. 10.2)

| AWS Error / Symptom | Guardrail Hit | Fix | 
| ----- | ----- | ----- | 
| Everything denied; resources "disappear" | Wrong region configured/selected | Switch CLI profile and Console to **`us-east-2`** (Ohio). | 
| `ec2:RunInstances` explicit deny | Instance family/size outside `t3/t3a/t4g` `micro–large` or EBS `> 50 GiB` | Keep `t3a.medium` and `<= 50 GiB gp3` (we use `30 GiB`). | 
| Create denied on EKS, RDS, NAT, ELB, DynamoDB | Blocked service (AWS Guidelines Sec. 4.2) | Stay within single-node EC2 K3s + S3 lockfile (`use_lockfile = true`). | 
| `iam:CreateRole` / `iam:CreateUser` denied | Missing `nexora-rigel-` prefix, missing permissions boundary, or missing `TeamName=rigel` tag | Attach `BJIT-ACADEMY-YSD6-DEVOPS-CLOUD-TEAM-BOUNDARY`, prefix `nexora-rigel-`, and tag `TeamName="rigel"`. | 
| ECR / S3 / CloudWatch / Alarm denied | Resource name violates team prefix | Use `opsflow-rigel-*` (ECR), `nexora-rigel-*` (S3/Alarms/SNS), `/nexora/rigel/*` (Logs). | 
| Modify/delete denied on resource | Missing or mismatched `Team=t04-rigel` tag (or another team's resource) | Verify `default_tags` sets `Team = "t04-rigel"`; never touch other teams' resources. | 
| EC2 cannot pull from ECR | Missing `nexora-rigel-ec2` instance profile or ECR repo policy mismatch | Verify `iam_instance_profile` in `terraform/ec2.tf` and ECR repo names. | 

## Appendix B: Reconciled Assumptions, Deviations & Resolved Conflicts

| Topic | Handbook Default / Baseline | Team Rigel As-Built Decision & Rationale | 
| ----- | ----- | ----- | 
| **DEV VM CPU Sizing** | Handbook Sec. 3.2 recommends `4 vCPU / 8 GB RAM`. | Provisioned **3 vCPU / 8192 MiB RAM** (`DR-1`) to avoid starving quad-core developer laptops. Measured idle+cluster load is only `51m` CPU (1%) and `1951Mi` RAM (24%), leaving `72.6%` free RAM. | 
| **Kubernetes Manifest Tooling** | Helm, Argo CD, and service meshes are excluded (Handbook Sec. 3.8). | Adopted **native Kustomize** (`k8s/base` + `k8s/overlays/{dev,prod}`) for clean, zero-duplication environment parity. | 
| **Terraform State Locking** | DynamoDB is blocked by AWS account guardrails (AWS Guidelines Sec. 4.2 & 6.1). | Adopted **Terraform >= 1.10 native S3 lockfile** (`use_lockfile = true`) in encrypted, versioned S3 bucket `<TFSTATE_BUCKET>`. | 
| **PROD Monitoring Connectivity** | Prometheus/Grafana must run outside PROD without exposing public metrics or K8s API ports. | Deployed Docker Compose Prometheus + Grafana on DEV VM scraping PROD `opsflow-backend:3000` and `kube-state-metrics:8080` strictly over an **encrypted SSH loopback tunnel** (`127.0.0.1:19201/19202`, `DR-4`). | 
| **PROD Instance Sizing** | `t3/t3a/t4g` `medium` (4 GiB) recommended minimum. | Selected **`t3a.medium`** (`linux/amd64`, `cpu_credits = "standard"`, 30 GiB encrypted `gp3`) to match DEV `amd64` container builds at USD 0.0376/hr (\~USD 1.12/day total). | 
| **Freeze-Time Deferred Scope** | Day 5 includes off-instance backup/restore (`D5-03`) and timed rebuild (`D5-04.1` Drill 4). | Honestly recorded as **`[TARGET / DEFERRED]`** at Friday 16:30 `v1.0-prr` freeze; procedures are documented completely in Section 12 & SOP-4 without falsifying execution evidence. | 

## Appendix C: Decision Record Index (`DR-1`–`DR-5`) & Deliverables Artifact Map

### C.1 Mandatory Decision Records

| ID | Decision Topic | Team Rigel Choice | Repo Path | 
| ----- | ----- | ----- | ----- | 
| **`DR-1`** | Kubernetes distribution & sizing (DEV & PROD) | Single-node **K3s** on both DEV (`3 vCPU / 8 GiB`) and PROD (`t3a.medium`, `2 vCPU / 4 GiB`, `standard` credits) | `docs/DR-1_Rigel.md` | 
| **`DR-2`** | Image versioning & Trivy severity gate | 7-char Git SHA (`${GIT_SHORT_SHA}`) + `v1.0.x` promotion tags; sequential Trivy scan failing on unaccepted `HIGH`/`CRITICAL` | `docs/DR-2-image-versioning-trivy.md` | 
| **`DR-3`** | Secure Jenkins-to-PROD release promotion | Annotated `v1.0.x` tag -> Jenkins manual approval gate -> immutable ECR `@sha256` digest promotion (no rebuild) | `docs/dr-3-release-promotion.md` `[VERIFY WITH TEAMMATE]` | 
| **`DR-4`** | Monitoring placement & secure PROD scraping | Prometheus v3.13.5 + Grafana 13.3.2 on DEV VM (outside PROD); encrypted SSH loopback tunnel to PROD (`19201`/`19202`) | `docs/DR-4*` `[VERIFY WITH TEAMMATE]` | 
| **`DR-5`** | Off-instance backup method, schedule & storage | `mysqldump --single-transaction` + `gzip` + SHA-256 -> private SSE-S3 bucket `nexora-rigel-prod-backups` | `docs/DR-5*` `[TARGET / DEFERRED]` | 

### C.2 Handbook Final Deliverables Traceability (Sec. 11.1)

| \# | Deliverable | Repository / Platform Location | 
| ----- | ----- | ----- | 
| 1 | Architecture Diagrams (v1 Design & v2 As-Built + HA Future State) | `docs/architecture-v1.*`, `docs/architecture-v2.*` | 
| 2–3 | Work Breakdown Structure & Redmine Plan | `docs/WBS.md` & Team Rigel Redmine Project | 
| 4 | Decision Log (`DR-1` to `DR-5`) | `docs/` (see Table C.1 above) | 
| 5 | Platform Code (Dockerfiles, Vagrantfile, Kustomize, Jenkinsfile, Terraform, Monitoring) | Repo root (`backend/`, `frontend/`, `scripts/`, `k8s/`, `terraform/`, `monitoring/`, `Jenkinsfile`) | 
| 6–8 | DEV Environment, PROD on AWS, End-to-End CI/CD Pipeline | DEV VM `192.168.56.56`, AWS `us-east-2`, Jenkins Build `#85` (`v1.0.3`) | 
| 9 | Grafana Dashboard & Availability Alert | `monitoring/` -> `"Nexora OpsFlow – Team Rigel"` | 
| 10–15 | Trivy Triage, Backup/Rollback Records, Runbook, Cost Record, Hardening Roadmap | `docs/trivy-triage.md`, `docs/runbook.md`, `docs/cost-record.md`, `docs/hardening-roadmap.md` | 
| 16 | Release Declaration & Freeze Tag | `docs/RELEASE.md`, Git tag `v1.0-prr`, Redmine `DEPLOY:` ticket | 

## Appendix D: Non-Author Cross-Test Sign-Off Log & V2.1 Teammate Verification Tracker

### D.1 Non-Author Runbook Cross-Test Log (Handbook Sec. 4.2 & 10.4)

| Procedure Tested | Author | Non-Author Tester | Date (UTC) | Result | Evidence / Notes | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| Layer A: DEV Rebuild (`vagrant up` + K3s + Kustomize) | SA / TS | `<MA / SA / TS>` | `2026-11-__` | `PASS / PENDING` | Confirm clean rebuild + persistence | 
| Layer B: SOP-1 / SOP-2 (Release & Rollback) | MA | `<SA / TS>` | `2026-11-__` | `PASS / PENDING` | Confirm `<60s` rollback & digest parity | 
| Layer B: Sec. 13 (EC2 Stop / Cold Start + Tunnel) | TS / SA | `<MA / SA / TS>` | `2026-11-__` | `PASS / PENDING` | Confirm zero-touch K3s + Grafana UP | 
| Layer B: Sec. 15 (PRR 6-Category Triage Dry-Run) | SA | All 3 Engineers | `2026-11-__` | `PASS / PENDING` | Walkthrough on Teams before Mon PRR | 

### 