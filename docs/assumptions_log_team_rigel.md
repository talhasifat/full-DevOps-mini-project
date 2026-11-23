# Assumptions & Open Points Log — Nexora OpsFlow v1.0 Go-Live

| Field | Value |
| :--- | :--- |
| **Client** | Nexora Distribution Ltd. |
| **Product** | OpsFlow v1.0 (React + Vite, Node.js/Express REST API, MySQL 8.4) |
| **Team** | **T04 — Rigel** (Mahin Ahmad `30249`, Md. Sabbir Ahmed `30253`, Talha Hossain Sifat `30260`) |
| **Repository** | `nexora-opsflow-rigel` (Private GitHub Repository) |
| **Redmine Traceability** | Story `D1-02 Understand the engagement` / Task `D1-02.2` |
| **Document Owner** | Talha Hossain Sifat (TS) — Reviewed & Agreed by All Engineers |
| **Created** | 2026-11-23 |
| **Last Updated** | 2026-11-23 (v1.0 — Day 1 Baseline) |

---

## 1. Purpose & Governance Rules

Per **Project Handbook Sections 2.2 & 4.8** and **Redmine Usage Guide Section 4.4**, the Engineering Lead does not clarify requirements or answer design questions during the engagement. Whenever a requirement is not explicitly specified, Team Rigel makes a reasoned engineering decision, records our interpretation here, and moves forward.

* **Assumptions Log vs. Decision Records (`DR-1` to `DR-5`):**
  * Major architectural choices mandated by Section 3.7 (Kubernetes distribution, Trivy gate, PROD access, monitoring connectivity, backup strategy) are documented in full in their dedicated Decision Records (`docs/dr-1..5-*.md`).
  * This Assumptions Log captures **baseline engagement assumptions**, **working interpretations of unspecified requirements**, **early design assumptions made on Day 1** (prior to Tuesday 14:00 AWS guidelines), and **open items** to be validated during Days 2–5.
* **Living Document:** Every time an assumption is confirmed, adjusted (e.g., after receiving the *AWS Usage Guidelines*), or superseded by a Decision Record, Team Rigel updates its status here with the date and reason—never leaving decisions solely in Microsoft Teams chat.

---

## 2. Baseline Engagement Assumptions (Project Handbook Section 1.8)

The following baseline assumptions are established by the engagement brief and govern Team Rigel's delivery plan:

| ID | Baseline Assumption (Handbook Sec. 1.8) | Operational Impact on Team Rigel |
| :--- | :--- | :--- |
| **BASE-01** | Nexora's approved OpsFlow v1.0 release is code-complete, tested, and handed over to the team. | Application source code is **never modified**. Team Rigel adds delivery, containerisation, IaC, CI/CD, and operational files only. |
| **BASE-02** | Each team has a workstation able to run the DEV VM (16 GB RAM recommended). | DEV VM (Ubuntu + single-node K3s + Jenkins) runs locally via Vagrant; monitoring stack runs in DEV VM or alongside on the host. |
| **BASE-03** | AWS access, approved source ranges, and AWS Usage Guidelines are issued on Tue 24 Nov at 14:00; Redmine access and team CIDR/tags are issued on Mon 23 Nov briefing. | Architecture v1 uses placeholders for AWS-side parameters issued Tuesday; Terraform provisioning begins after reviewing the guidelines on Tue/Wed. |
| **BASE-04** | Each team builds and runs its own monitoring platform (Prometheus, Grafana, alerting). | Monitoring stack is deployed as code **outside PROD** so visibility and alerting continue working even during a PROD outage. |
| **BASE-05** | Only synthetic sample data is used throughout the engagement. | No real customer or PII data is stored; synthetic products/orders are used for persistence, backup, restore, and resilience testing. |
| **BASE-06** | Reliable internet access is available for base images, OS/runtime packages, GitHub, and AWS APIs. | Multi-stage Docker builds, Trivy vulnerability DB updates, and Terraform providers pull upstream artifacts during build/provision runs. |

---

## 3. Team Rigel Engineering Interpretations & Assumptions Register

> **Status Key:** `Active` = Currently guiding design/build | `Pending Verification` = Awaiting Tue 14:00 AWS Guidelines or hands-on test | `Superseded by DR` = Formalized in a mandatory Decision Record | `Confirmed` = Validated against live system.

### 3.1 Planning, Git & Redmine Governance

| ID | Area | Open Point / Unspecified Detail | Team Rigel Interpretation & Chosen Approach | Impact / Risk if Wrong | Status & Review Date |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ASM-01** | **GitHub Branch Protection** | Private repositories on free personal GitHub accounts cannot technically enforce branch protection rules (Handbook Sec. 4.4). | Enforced strictly via **team discipline**: zero direct pushes to `main`, short-lived branches (`feature\|fix\|hotfix/RM-<ticket>-<name>`), mandatory peer PR review before merge, and **merge commit or rebase only (never squash)** so individual authorship remains auditable. | Rewritten history or unreviewed pushes lose delivery-discipline marks. Mitigated by end-of-day PR cross-review walkthroughs. | `Active` (Daily) |
| **ASM-02** | **Redmine Granularity & Capacity** | Handbook provides 22 work items (`D1-01`–`D5-04`); Redmine Guide requires Tasks of half a day or less (`~7h/day` capacity per engineer). | Decomposed all 22 Stories into **50 Delivery Tasks** (max `3.0h` each) plus `3 Deployment Requests` and `1 Post-Review Clean-up Task` (`docs/WBS.md`). Daily planned load stays at `5.5h–7.0h` per engineer, with all spent time logged daily strictly on `Task`/`Bug`/`Incident` tickets (never Epics/Stories). | Overloading any engineer risks missed 17:00 cut-offs. Mitigated by parallel streams & rotation from Day 3. | `Confirmed` (2026-11-23) |
| **ASM-03** | **Git-to-Redmine Linking** | Redmine cannot directly connect to Team Rigel's private GitHub repository (Redmine Guide Sec. 4.3). | All branches, commit messages (`refs #<id>`), and PR titles (`RM-<id>`) use the **numeric Redmine ticket ID** (not `D1-04`), and PR/commit URLs are pasted directly into each Redmine ticket's Evidence section before resolving. | Broken traceability between plan, Git, and Redmine. Audited daily before 17:00 cut-off. | `Active` (Daily) |

### 3.2 DEV Environment, Containerisation & Kubernetes

| ID | Area | Open Point / Unspecified Detail | Team Rigel Interpretation & Chosen Approach | Impact / Risk if Wrong | Status & Review Date |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ASM-04** | **DEV VM Sizing & Provisioning** | Handbook recommends 4 vCPU and 8 GB RAM (or more if monitoring shares the VM) and allows Shell scripts or Ansible for Vagrant provisioning (Sec. 3.2). | Provision Ubuntu 22.04 LTS via `Vagrantfile` with **4 vCPU and 8–10 GB RAM** (sized to comfortably run K3s + Jenkins, and expandable if Prometheus/Grafana run inside the VM). Use idempotent automated provisioning scripts so `vagrant destroy -f && vagrant up` rebuilds DEV with zero manual steps. Exact chosen sizing will be verified during `D1-05`. | Insufficient RAM causes OOMKills during Docker builds or Trivy scans. Adjust VM memory allocation if host pressure appears on Day 2. | `Pending Verification` (Day 1–2) |
| **ASM-05** | **Kubernetes Distribution (DEV & PROD)** | Choice between K3s, Kind, and Minikube is left to the team (Sec. 3.2, 3.3, 3.7). | Selected **single-node K3s** for both DEV and PROD due to low memory footprint (critical for budget-constrained EC2), native `local-path` PVC support, built-in containerd runtime, and automatic `systemd` restart on EC2 reboot. Formal comparison and measured metrics tracked in `docs/dr-1-k8s-distribution.md`. | Higher-overhead distros (Kind/Minikube) risk memory exhaustion on small EC2 instances or fail reboot recovery. | `Active` (Finalized in `DR-1`, Day 3) |
| **ASM-06** | **Frontend Static Serving & API Routing** | Handbook Sec. 3.1 leaves how React + Vite static assets are served and how they reach the Node.js API as a team design decision. | Build React + Vite in a multi-stage Dockerfile and serve static assets via **non-root Nginx** listening on an unprivileged port (e.g., `8080`), configured to reverse-proxy `/api` requests to the cluster-internal Backend `ClusterIP` Service. This keeps the Backend private inside Kubernetes, avoids CORS/IP hardcoding, and works identically in DEV and PROD. | Misaligned API path prefix breaks frontend-to-backend calls. Exact routes/ports verified against OpsFlow repo `README` in `D1-02.1`. | `Pending Verification` (Day 2) |
| **ASM-07** | **CPU Architecture Parity** | Container images must match the PROD EC2 CPU architecture (Sec. 3.8). | All Dockerfiles and Jenkins build commands explicitly target **`linux/amd64`** to match x86_64 AWS EC2 instances (using `docker buildx` if any engineer tests locally on ARM/Apple Silicon). | Architecture mismatch (`exec format error`) breaks PROD pods on Day 4. Verified on Day 2 & Day 3. | `Active` (Day 2–3) |
| **ASM-08** | **MySQL Initialisation & Environment Isolation** | MySQL 8.4 requires schema initialisation before first use and must never be shared between DEV and PROD (Sec. 3.1, 3.3). | Deploy MySQL 8.4 as a `StatefulSet` with a `ClusterIP` Service (`3306` never exposed externally) and automated schema initialization via Kubernetes `ConfigMap` mounted to `/docker-entrypoint-initdb.d/` (verified against OpsFlow repo SQL scripts). DEV (`opsflow-dev`) and PROD (`opsflow-prod`) use completely separate Kubernetes Secrets and PVCs. | Schema init script errors prevent backend startup; sharing credentials violates security baseline. Tested via persistence test in `D2-03` & `D4-01`. | `Pending Verification` (Day 2) |

### 3.3 CI/CD Pipeline & Security

| ID | Area | Open Point / Unspecified Detail | Team Rigel Interpretation & Chosen Approach | Impact / Risk if Wrong | Status & Review Date |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ASM-09** | **Pipeline Triggering Without Public Webhooks** | Jenkins runs privately in the DEV VM, so GitHub webhooks cannot reach it; how `main` builds and `v1.0.x` tag promotions trigger is a team design decision (Sec. 3.4). | Configure Jenkins to trigger `main` branch pipelines via **SCM polling** (using a read-only GitHub PAT/Deploy Key in Jenkins Credentials). For PROD releases, trigger via Git tag discovery (`v1.0.x`) or a parameterized promotion stage targeting a validated Git tag/commit SHA, gated by a mandatory **Jenkins manual `input` approval step**. | Polling interval too slow delays testing; exposing Jenkins publicly violates security rules. Tuned in `D2-04` and `D4-02`. | `Active` (Day 2 & Day 4) |
| **ASM-10** | **Build Once, Promote Everywhere (Digest Pinning)** | The exact image validated in DEV must be promoted to PROD by tag and digest without rebuilding (Sec. 3.4). | On merge to `main`, Jenkins builds each image **once** tagged with `<short-sha>`, runs Trivy scan (`DR-2`), deploys & smoke-tests in DEV, and pushes the validated image to Amazon ECR (`opsflow-rigel-frontend`, `opsflow-rigel-backend`). On `v1.0.x` promotion, Jenkins re-tags the existing ECR manifest without rebuilding and deploys to PROD pinned by immutable **`@sha256:<digest>`**. | Rebuilding on PROD promotion violates core principle and fails PRR digest verification. | `Active` (Day 3–4) |
| **ASM-11** | **Secure Jenkins-to-PROD Access (Pre-DR-3)** | Kubernetes API (`6443`) must never be open to the public internet (Sec. 5.3). | Jenkins will reach PROD K3s using an ephemeral **SSH tunnel** (port-forwarding `6443` via key stored in Jenkins Credential Store) or approved-source-range-restricted access per Tuesday's guidelines. Kubeconfig and SSH key reside strictly in Jenkins Credentials—never in Git or logs. Final design recorded in `docs/dr-3-prod-access.md`. | Open `6443` to `0.0.0.0/0` is a critical security failure. Validated in `D3-03` and `DR-3`. | `Pending Verification` (Finalized in `DR-3`, Day 4) |

### 3.4 AWS Infrastructure, Cost Guardrails, Observability & Backups

| ID | Area | Open Point / Unspecified Detail | Team Rigel Interpretation & Chosen Approach | Impact / Risk if Wrong | Status & Review Date |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ASM-12** | **Unauthenticated OpsFlow Exposure Control** | OpsFlow v1.0 has **no built-in user authentication**, and app code cannot be modified (Sec. 1.2, 5.1). | Network-layer access control in AWS Security Group (`nexora-rigel-prod-sg`) serves as the sole access boundary: OpsFlow HTTP entry (`80`/NodePort) is restricted exclusively to **`<APPROVED_SOURCE_RANGES>`** from the Team Access Sheet. All non-essential inbound ports are closed by default. | Leaving HTTP open to `0.0.0.0/0` exposes Nexora's order/stock data publicly and violates Sec. 5.3. | `Active` (Verified Day 3 & Day 4) |
| **ASM-13** | **Terraform State & AWS Cost Containment** | AWS Usage Guidelines are not issued until Tue 24 Nov 14:00; total budget is strictly **USD 10.00** (no free tier/credits assumed). | Keep Terraform state **local** (strictly ignored in `.gitignore`, backed up safely outside Git among teammates) to avoid extra infrastructure overhead unless guidelines dictate otherwise. Use a single right-sized EC2 instance + `gp3` EBS volume (no NAT GW, no ALB, no EKS, no RDS). Track spend daily in `docs/aws-cost-record.md` and stop EC2 during idle overnight/weekend hours per `docs/runbook.md`. | Exceeding USD 10 affects delivery-discipline score and risks AWS access suspension. | `Pending Verification` (Tue 24 Nov 14:00) |
| **ASM-14** | **Monitoring Platform Placement & PROD Scraping (Pre-DR-4)** | Prometheus & Grafana must run outside PROD (DEV VM or workstation) and scrape DEV & PROD without public metrics endpoints (Sec. 3.5, 5.3). | Deploy Prometheus, Grafana, and alerting as code (Docker Compose / IaC) on the host workstation or DEV VM outside PROD. Scrape PROD metrics securely via SSH tunnel or approved-range-restricted Security Group rule, labelling all series with `team="rigel"` and `env="dev"\|"prod"`. Finalized in `docs/dr-4-monitoring-connectivity.md`. | Hosting monitoring inside PROD creates a blind spot when PROD fails. | `Pending Verification` (Finalized in `DR-4`, Day 4) |
| **ASM-15** | **CloudWatch Scope & Short Log Retention** | Handbook requires EC2 CPU/status-check metrics, one application log source with "short retention", and an EC2 auto-recovery alarm—with no Container Insights (Sec. 3.5, 9.2). | Interpret "short retention" as **7 days** (or 3–7 days per AWS Usage Guidelines) on a single CloudWatch Log Group shipping OpsFlow backend logs (verifying MySQL connection messages appear). Configure CloudWatch `StatusCheckFailed_System` alarm with automatic EC2 recovery action via Terraform. | Long retention or Container Insights inflates CloudWatch charges against the USD 10 cap. | `Pending Verification` (Day 4) |
| **ASM-16** | **Off-Instance MySQL Backup Storage (Pre-DR-5)** | Backups must be kept **off the PROD EC2 instance** so data survives instance loss (Sec. 3.6, 10.2). | Plan for automated scheduled `mysqldump` backups pushed to a private, non-public **Amazon S3 bucket** (`nexora-rigel-prod-backups`) authenticated solely via the EC2 IAM Role (zero static keys). If Tuesday's *AWS Usage Guidelines* restrict S3 creation, fall back to automated encrypted transfer to a secondary off-node target. Finalized in `docs/dr-5-backup-strategy.md`. | Storing backups only on the EC2/EBS volume fails data resilience if the instance or volume is lost. | `Pending Verification` (Tue 14:00 & `DR-5`, Day 5) |

---

## 4. Open Points Pending External Inputs (Action Checklist)

These placeholders appear in **Architecture Diagram v1 (`docs/architecture-v1.drawio`)** and early planning documents and must be resolved as soon as the corresponding inputs are reviewed:

| Open Point | Expected Input / Source | Target Resolution | Responsible |
| :--- | :--- | :--- | :--- |
| **OP-01: OpsFlow ports, health paths, `/metrics` path, env vars & DB init SQL** | Client OpsFlow v1.0 repository `README` & codebase inspection (`D1-02.1`) | Mon 23 Nov, 13:00 | SA |
| **OP-02: Team Rigel VPC & Subnet CIDRs + Mandatory Tag Keys/Values** | Team Access Sheet (issued Mon 23 Nov briefing) | Mon 23 Nov, 17:00 (before committing final `architecture-v1` export) | SA / MA |
| **OP-03: Permitted EC2 instance type, EBS cap, AWS region & S3 policy** | *AWS Usage Guidelines* (issued Tue 24 Nov, 14:00) | Tue 24 Nov, 17:00 (`D2-04.3`) | SA / TS |
| **OP-04: Approved source IP/CIDR ranges for PROD Security Group** | Team Access Sheet update (issued Tue 24 Nov, 14:00) | Tue 24 Nov, 17:00 (`D2-04.3`) | MA / TS |
| **OP-05: Acceptable Trivy CVE severity threshold** | Team review of baseline container scan output (`D3-01`) | Wed 25 Nov, 17:00 (`DR-2`) | TS / SA |

---

## 5. Revision History

| Version | Date | Author | Summary of Changes |
| :--- | :--- | :--- | :--- |
| **v1.0** | 2026-11-23 | Talha Hossain Sifat (TS) | Initial Day 1 baseline capturing Handbook Sec. 1.8 assumptions, Team Rigel engineering interpretations (`ASM-01`–`ASM-16`), and open points pending OpsFlow README inspection and Tuesday 14:00 AWS Usage Guidelines. |