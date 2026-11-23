# Work Breakdown Structure (WBS) — Nexora OpsFlow v1.0 Go-Live

| Field | Value |
| ----- | ----- |
| **Client** | Nexora Distribution Ltd. (Consumer Goods Distribution — Dhaka & Chattogram) |
| **Product** | OpsFlow v1.0 (React + Vite, Node.js/Express REST API, MySQL 8.4) |
| **Team** | **T04 — Rigel** |
| **Repository** | `nexora-opsflow-rigel` (Private GitHub repo; imported, not forked) |
| **Redmine Space** | `T04 Rigel - Nexora OpsFlow` (under `YSD_B6_DevOps_Sep2026`) |
| **Delivery Window** | Monday 23 November 2026 – Friday 27 November 2026 (Release Freeze: Fri 16:30) |
| **Production Readiness Review** | Monday 30 November 2026 |
| **AWS Clean-up Cut-off** | Tuesday 1 December 2026, 12:00 |
| **AWS Budget Guardrail** | USD 10.00 total (no free tier or credits assumed) |
| **Document Status** | Baseline v1.0 — Due Monday 23 November 2026, 15:00 |

## 1. Team Roster & Naming Conventions

### 1.1 Team Rigel Roster

| Initials | Full Name | Trainee ID | Role |
| ----- | ----- | ----- | ----- |
| **MA** | Mahin Ahmad | `30249` | DevOps & Cloud Engineer (Shared Ownership) |
| **SA** | Md. Sabbir Ahmed | `30253` | DevOps & Cloud Engineer (Shared Ownership) |
| **TS** | Talha Hossain Sifat | `30260` | DevOps & Cloud Engineer (Shared Ownership) |

### 1.2 Team Rigel Naming Standards (Appendix A Compliance)

| Artifact | Convention for Team Rigel |
| ----- | ----- |
| **GitHub Repository** | `nexora-opsflow-rigel` |
| **Git Branches** | `feature/RM-<ticket-id>-<short-name>`, `fix/RM-<ticket-id>-<short-name>`, `hotfix/RM-<ticket-id>-<short-name>` |
| **Commit Messages** | `refs #<ticket-id> <summary>` *(always use the Redmine numeric ticket ID, never the WBS ID)* |
| **Pull Request Title** | `RM-<ticket-id> <title>` *(merge commit or rebase only; **never squash**)* |
| **Release & Freeze Tags** | `v1.0.0`, `v1.0.1`, ... ; Release Freeze tag: `v1.0-prr` |
| **ECR Repositories** | `opsflow-rigel-frontend`, `opsflow-rigel-backend` |
| **Image Tags** | Short commit SHA (e.g., `3f9c2ab`) + release tag on promotion (`v1.0.0`) |
| **Kubernetes Namespaces** | `opsflow-dev`, `opsflow-prod` |
| **Kubernetes & Monitoring Labels** | `app=<component>`, `team=rigel`, `env=dev|prod` |
| **AWS Resource Names** | `nexora-rigel-prod-<resource>` (e.g., `nexora-rigel-prod-vpc`) |
| **Grafana Dashboard** | `Nexora OpsFlow Team Rigel` |

## 2. Redmine Ticket Tree & Tracking Rules

This WBS maps **1-to-1** to Redmine in the `T04 Rigel - Nexora OpsFlow` project space:

```text
Epic (1 per delivery day — Target Version: D1..D5)
 └── Story (1 per Handbook work item D1-01..D5-04 — Both teammates added as Watchers)
      └── Task (Actionable work package <= 3.0h — Single Owner, Estimate, Dates, Time Logged)
```

### Mandatory Redmine Governance Rules

1. **Trackers Used:** `Epic`, `Story`, `Task`, `Bug`, `Incident`, `Deployment Request`, `Dependency`, `Review Action Point`.
2. **Allowed Statuses Only:** `New` → `In Progress` → `Feedback` *(blocked > 30 mins triggers team swarm)* → `Resolved` *(owner adds proof/links)* → `Closed` *(Engineering Lead only)*. Use `Rejected` with a note if dropped; **never delete a ticket**.
3. **Time Logging:** Log spent time **daily** on `Task`, `Bug`, and `Incident` tickets only — **never on Epics or Stories** (Redmine rolls up hours automatically).
4. **Watchers:** Add the other two teammates as **Watchers** on every `Story`.
5. **Story Description Format:** Every Story in Redmine must include the **Goal**, **Acceptance Criteria**, and **Evidence** fields defined in Section 3 below.
6. **Zero Secrets Policy:** Never place passwords, AWS keys, tokens, kubeconfigs, or Team Access Sheet values in Git, Redmine, Teams chat, or AI tools.
7. **Target Versions:** `D1 Mon 23 Nov`, `D2 Tue 24 Nov`, `D3 Wed 25 Nov`, `D4 Thu 26 Nov`, `D5 Fri 27 Nov`.

## 3. Detailed Work Breakdown Structure (Epics, Stories & Tasks)

### EPIC 1: `Day 1 Mobilise, Plan & Design`

* **Tracker:** `Epic` | **Target Version:** `D1 Mon 23 Nov` | **Cut-offs:** Staged — Repo `11:00`, WBS/Plan `15:00`, Remaining `17:00`
* **Key Outcome:** Engagement understood by all engineers; private repo and Redmine plan active; architecture v1 and DR-1 draft committed; DEV VM rebuilds from code with a Ready single-node Kubernetes cluster.

#### Story `D1-01 Repository & access`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D1 Mon 23 Nov` (Due 11:00)
* **Goal:** Establish Team Rigel's private GitHub repository and Redmine workspace with proper access controls, hygiene, and upstream tracking.
* **Acceptance Criteria:**
  * [ ] Private repository `nexora-opsflow-rigel` created via GitHub Import/mirror push (not forked).
  * [ ] Client repository configured as `upstream` remote (never pushed to).
  * [ ] All three engineers and Engineering Lead added and accepted as collaborators by 11:00.
  * [ ] `.gitignore` excludes Terraform state, `.env` files, kubeconfigs, and keys; `docs/` directory initialized.
  * [ ] Redmine Wiki start page, Knowledge Sharing page, and Day 1 Stand-up entry created.
* **Evidence:** Repository URL, collaborator list screenshot/output, `.gitignore` PR link, Redmine Wiki links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D1-01.1` | `D1-01.1 Import OpsFlow repo, configure upstream, collaborators, .gitignore & docs/` | MA | 1.0 | 2026-11-23 | 2026-11-23 (11:00) | High | — |
| `D1-01.2` | `D1-01.2 Initialize Redmine Wiki start page, Knowledge Sharing log & Day 1 stand-up` | SA | 1.0 | 2026-11-23 | 2026-11-23 (11:00) | High | — |

#### Story `D1-02 Understand the engagement`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D1 Mon 23 Nov` (Due 15:00)
* **Goal:** Build shared team understanding of OpsFlow v1.0, project constraints, and assessment criteria, and document all team interpretations in the assumptions log.
* **Acceptance Criteria:**
  * [ ] Handbook, Redmine Guide, and OpsFlow README divided across all 3 engineers and walked through on a team call.
  * [ ] Backend automated tests executed locally and passing output captured.
  * [ ] `docs/assumptions-log.md` committed via reviewed PR capturing open points and chosen interpretations.
  * [ ] Every engineer can explain the client, product, 5-day roadmap, and assessment criteria.
* **Evidence:** Local backend test output, PR link to `docs/assumptions-log.md`, Knowledge Sharing wiki entry.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D1-02.1` | `D1-02.1 Study Handbook & OpsFlow repo README; execute local backend tests` | SA | 1.5 | 2026-11-23 | 2026-11-23 (13:00) | High | Blocked by `D1-01.1` |
| `D1-02.2` | `D1-02.2 Run team knowledge walkthrough & author docs/assumptions-log.md` | TS | 1.5 | 2026-11-23 | 2026-11-23 (15:00) | High | Blocked by `D1-02.1` |

#### Story `D1-03 WBS & Redmine plan`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D1 Mon 23 Nov` (Due 15:00)
* **Goal:** Decompose the entire five-day engagement into a balanced WBS in Git and a 1-to-1 Redmine delivery plan with dependencies.
* **Acceptance Criteria:**
  * [ ] `docs/WBS.md` committed to `main` via reviewed PR by 15:00.
  * [ ] All 5 Epics, 22 Stories, and 50 Delivery Tasks exist in Redmine under `T04 Rigel - Nexora OpsFlow` with Target Versions.
  * [ ] Every Task has a single owner, estimate ($\le 3.0\text{h}$), start/due dates, and balanced daily capacity ($\le 7.0\text{h}$/engineer/day).
  * [ ] Both teammates added as Watchers on every Story; `precedes`/`blocks` dependencies visible on Gantt chart.
* **Evidence:** PR link to `docs/WBS.md`, Redmine Issues/Gantt view links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D1-03.1` | `D1-03.1 Finalize & commit docs/WBS.md with ownership and rotation plan` | TS | 1.5 | 2026-11-23 | 2026-11-23 (14:30) | High | Blocked by `D1-01.1` |
| `D1-03.2` | `D1-03.2 Populate Redmine Epics, Stories, Tasks, watchers & Gantt links` | MA | 1.5 | 2026-11-23 | 2026-11-23 (15:00) | High | Blocked by `D1-03.1` |

#### Story `D1-04 Architecture design & DR-1`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D1 Mon 23 Nov` (Due 17:00)
* **Goal:** Design the target DEV and PROD platform architecture and select the Kubernetes distribution with documented trade-offs.
* **Acceptance Criteria:**
  * [ ] Architecture diagram v1 (source file + PNG/PDF export) committed in `docs/architecture-v1.*`.
  * [ ] Diagram shows workstation, DEV VM, AWS VPC/subnet, CIDR/SGs, request/data flow, CI/CD flow, identity/secrets, monitoring paths, and backup locations.
  * [ ] `docs/dr-1-k8s-distribution.md` (draft) compares at least two distributions (K3s, Kind, Minikube) and documents Team Rigel's selection and rationale.
* **Evidence:** PR links to `docs/architecture-v1.*` and `docs/dr-1-k8s-distribution.md`.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D1-04.1` | `D1-04.1 Design DEV & PROD architecture and export docs/architecture-v1` | SA | 2.5 | 2026-11-23 | 2026-11-23 (17:00) | High | Blocked by `D1-02.1` |
| `D1-04.2` | `D1-04.2 Evaluate K8s distributions (K3s/Kind/Minikube) & draft docs/dr-1` | MA | 1.5 | 2026-11-23 | 2026-11-23 (17:00) | High | Blocked by `D1-02.1` |

#### Story `D1-05 DEV VM foundation`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D1 Mon 23 Nov` (Due 17:00)
* **Goal:** Automate provisioning of the Ubuntu DEV VM with a working single-node Kubernetes cluster reproducible from code.
* **Acceptance Criteria:**
  * [ ] `Vagrantfile` and automated provisioning code (Shell or Ansible) committed to `main` via reviewed PR; VM sizing documented.
  * [ ] `vagrant destroy -f && vagrant up` rebuilds the DEV VM and single-node K8s cluster with zero manual steps.
  * [ ] `kubectl get nodes` reports `Ready` and the host machine can reach the VM.
  * [ ] Day 1 walkthrough completed and all Day 1 PRs cross-reviewed and merged.
* **Evidence:** Terminal output of `vagrant destroy && vagrant up`, `kubectl get nodes`, host reachability check, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D1-05.1` | `D1-05.1 Author Vagrantfile & automated provisioning for Ubuntu VM + K8s` | TS | 2.5 | 2026-11-23 | 2026-11-23 (16:30) | High | Blocked by `D1-04.2` |
| `D1-05.2` | `D1-05.2 Verify clean vagrant rebuild, kubectl Ready status & host connectivity` | MA | 1.5 | 2026-11-23 | 2026-11-23 (17:00) | High | Blocked by `D1-05.1` |
| `D1-05.3` | `D1-05.3 Conduct Day 1 PR cross-reviews, team walkthrough & cut-off check` | SA | 1.0 | 2026-11-23 | 2026-11-23 (17:00) | Normal | Blocked by `D1-04.1`, `D1-05.2` |

### EPIC 2: `Day 2 Containers, DEV Kubernetes & Jenkins`

* **Tracker:** `Epic` | **Target Version:** `D2 Tue 24 Nov` | **Cut-off:** `17:00` *(AWS Access & Guidelines issued at 14:00)*
* **Key Outcome:** OpsFlow v1.0 runs all three tiers in DEV Kubernetes with persistent MySQL data; Jenkins runs in DEV VM and builds/tests both images automatically on merge to `main`.

#### Story `D2-01 Frontend & backend containerisation`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D2 Tue 24 Nov`
* **Goal:** Package OpsFlow frontend and backend into minimal, secure, non-root, versioned container images without modifying application code.
* **Acceptance Criteria:**
  * [ ] Minimal base images, multi-stage layering, `.dockerignore`, and non-root execution configured for both containers.
  * [ ] No secrets or `.env` credentials baked into either image.
  * [ ] Both images build cleanly for `linux/amd64` (matching PROD architecture) and run locally.
* **Evidence:** `docker images` size output, `id`/`whoami` non-root proof inside running containers, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D2-01.1` | `D2-01.1 Build minimal non-root backend Dockerfile & .dockerignore` | MA | 2.5 | 2026-11-24 | 2026-11-24 | High | Preceded by `D1-02.1` |
| `D2-01.2` | `D2-01.2 Build minimal non-root frontend Dockerfile (static assets + API proxy)` | SA | 2.5 | 2026-11-24 | 2026-11-24 | High | Preceded by `D1-02.1` |

#### Story `D2-02 Kubernetes deployment in DEV`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D2 Tue 24 Nov`
* **Goal:** Deploy OpsFlow frontend and backend workloads into the `opsflow-dev` namespace with probes, resource bounds, and host browser access.
* **Acceptance Criteria:**
  * [ ] Manifests define `opsflow-dev` namespace, Deployments, Services, ConfigMaps, Secrets (runtime only), liveness/readiness probes, and CPU/memory requests & limits.
  * [ ] Standard labels (`app`, `team=rigel`, `env=dev`) applied to all resources.
  * [ ] All pods reach `Ready` state and OpsFlow UI is reachable from the host machine browser.
  * [ ] `docs/dr-1-k8s-distribution.md` updated with measured DEV cluster resource consumption.
* **Evidence:** `kubectl get all -n opsflow-dev`, `kubectl top` / resource metrics output, host browser screenshot with timestamp, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D2-02.1` | `D2-02.1 Author DEV K8s manifests (namespace, Deployments, Services, probes, limits)` | SA | 2.5 | 2026-11-24 | 2026-11-24 | High | Blocked by `D2-01.1`, `D2-01.2` |
| `D2-02.2` | `D2-02.2 Deploy workloads to DEV K8s, verify host access & log DR-1 resource metrics` | MA | 2.0 | 2026-11-24 | 2026-11-24 | High | Blocked by `D2-02.1`, `D1-05.2` |

#### Story `D2-03 MySQL integration & persistence`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D2 Tue 24 Nov`
* **Goal:** Run MySQL 8.4 in `opsflow-dev` with persistent storage and schema initialisation so order data survives pod restarts.
* **Acceptance Criteria:**
  * [ ] MySQL 8.4 runs cluster-internally only (port 3306 never exposed externally) with a PVC and Kubernetes Secret credentials.
  * [ ] Database schema initializes automatically before first use and backend connects cleanly.
  * [ ] An order created through the OpsFlow UI remains intact after deleting and recreating the MySQL pod.
* **Evidence:** Before-and-after UI/DB query evidence of MySQL pod deletion & recreation, `kubectl get pvc -n opsflow-dev`, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D2-03.1` | `D2-03.1 Configure MySQL 8.4 StatefulSet/PVC, K8s Secret & DB init in opsflow-dev` | TS | 2.5 | 2026-11-24 | 2026-11-24 | High | Blocked by `D1-05.2` |
| `D2-03.2` | `D2-03.2 Verify backend-to-MySQL integration & run UI order persistence test` | TS | 1.5 | 2026-11-24 | 2026-11-24 | High | Blocked by `D2-03.1`, `D2-02.2` |

#### Story `D2-04 Jenkins & first pipeline`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D2 Tue 24 Nov`
* **Goal:** Provision Jenkins in the DEV VM as code and deliver the initial `Jenkinsfile` that automatically tests and builds both images on merges to `main`.
* **Acceptance Criteria:**
  * [ ] Jenkins installed as code in the DEV VM (integrated into Vagrant provisioning) and NOT exposed to the internet.
  * [ ] Read-only GitHub deploy key/token stored in Jenkins credential store; zero secrets in repo, `Jenkinsfile`, or console logs.
  * [ ] Merge to `main` triggers Jenkins (via polling), runs backend automated tests, and builds both container images.
  * [ ] AWS Usage Guidelines (issued 14:00) reviewed by the team ahead of Day 3 IaC work.
* **Evidence:** First green Jenkins run URL/console output, credential names list (no values), PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D2-04.1` | `D2-04.1 Install Jenkins as code in DEV VM & configure read-only GitHub credential` | MA | 2.5 | 2026-11-24 | 2026-11-24 | High | Blocked by `D1-05.2` |
| `D2-04.2` | `D2-04.2 Author Jenkinsfile (Checkout, Test, Build on main polling) & verify run` | TS | 2.5 | 2026-11-24 | 2026-11-24 | High | Blocked by `D2-04.1`, `D2-01.1`, `D2-01.2` |
| `D2-04.3` | `D2-04.3 Review AWS Usage Guidelines (14:00), Day 2 PR cross-reviews & walkthrough` | SA | 1.5 | 2026-11-24 | 2026-11-24 | Normal | Blocked by `D2-03.2`, `D2-04.2` |

### EPIC 3: `Day 3 Secure Pipeline & AWS Platform`

* **Tracker:** `Epic` | **Target Version:** `D3 Wed 25 Nov` | **Cut-off:** `17:00`
* **Execution Mode:** Two parallel streams (**Stream A:** Secure DEV CI/CD `D3-01`–`D3-02`; **Stream B:** AWS IaC, PROD K8s & ECR `D3-03`–`D3-05`) with rotated ownership.
* **Key Outcome:** Every merge to `main` is tested, built once, Trivy-scanned, deployed to DEV, and verified automatically; reproducible PROD AWS platform and ECR repositories exist via Terraform.

#### Story `D3-01 Image versioning & Trivy gate`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D3 Wed 25 Nov`
* **Goal:** Enforce commit-traceable image versioning and automated Trivy vulnerability scanning with a documented severity gate.
* **Acceptance Criteria:**
  * [ ] Images tagged with short commit SHA (and built once) for full traceability.
  * [ ] Trivy scans both frontend and backend images in Jenkins, enforces the severity gate in `docs/dr-2-image-versioning-trivy.md`, and archives reports.
  * [ ] `docs/trivy-triage.md` (v1) created documenting findings and remediation/acceptance decisions.
  * [ ] At least one deliberately failed pipeline run demonstrates the gate stopping deployment.
* **Evidence:** Archived Trivy reports, `docs/dr-2-image-versioning-trivy.md`, `docs/trivy-triage.md`, failed Jenkins run link, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D3-01.1` | `D3-01.1 Add commit-SHA image tagging, Trivy scan stage & report archiving to Jenkinsfile` | SA | 2.5 | 2026-11-25 | 2026-11-25 | High | Blocked by `D2-04.2` |
| `D3-01.2` | `D3-01.2 Author docs/dr-2-image-versioning-trivy.md, docs/trivy-triage.md v1 & test gate failure` | TS | 2.0 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-01.1` |

#### Story `D3-02 Automated DEV deployment & verification`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D3 Wed 25 Nov`
* **Goal:** Automate deployment of the exact scanned image to DEV Kubernetes with automated rollout, health, and functional smoke checks.
* **Acceptance Criteria:**
  * [ ] Merge to `main` deploys the exact built image (by tag/digest) to `opsflow-dev` with zero manual steps.
  * [ ] Pipeline verifies `kubectl rollout status`, pod readiness, backend health endpoints, and a functional smoke test.
  * [ ] Any failed check fails the pipeline stage immediately.
* **Evidence:** Green end-to-end DEV pipeline run link + console verification logs, deliberate red run link, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D3-02.1` | `D3-02.1 Implement automated DEV deploy, rollout/readiness & smoke test stage in Jenkinsfile` | MA | 3.0 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-01.1`, `D2-02.2` |
| `D3-02.2` | `D3-02.2 Validate green & red E2E DEV pipeline runs and record evidence` | SA | 1.5 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-02.1` |

#### Story `D3-03 Terraform: network, security & IAM`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D3 Wed 25 Nov`
* **Goal:** Provision Nexora's AWS VPC networking, least-privilege Security Groups, and EC2 IAM role entirely through Terraform within the AWS Usage Guidelines.
* **Acceptance Criteria:**
  * [ ] Terraform code uses variables, outputs, `nexora-rigel-prod-*` naming, mandatory tags, and safe non-committed state handling.
  * [ ] VPC (Team Rigel CIDR), public subnet, IGW, and route table provisioned via Terraform.
  * [ ] Security Groups strictly enforce Section 5.3: HTTP/SSH/K8s API/monitoring restricted to approved source ranges only; MySQL (3306) cluster-internal only; everything else closed.
  * [ ] Least-privilege IAM role and instance profile attached to EC2 (zero static AWS keys on the instance).
* **Evidence:** `terraform plan` and `terraform apply` outputs, AWS Security Group rules & resource tags output, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D3-03.1` | `D3-03.1 Author Terraform base (vars, tags, outputs) & VPC/subnet/IGW/routes` | TS | 2.5 | 2026-11-25 | 2026-11-25 | High | Blocked by `D2-04.3`, `D1-04.1` |
| `D3-03.2` | `D3-03.2 Define Section 5.3 Security Groups & least-privilege EC2 IAM role in Terraform` | MA | 2.0 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-03.1` |

#### Story `D3-04 EC2 & Kubernetes on PROD`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D3 Wed 25 Nov`
* **Goal:** Provision the right-sized PROD EC2 instance and EBS volume via Terraform with an automatically recovering single-node Kubernetes cluster.
* **Acceptance Criteria:**
  * [ ] EC2 instance and EBS volume follow the AWS Usage Guidelines and USD 10 budget guardrail.
  * [ ] Single-node Kubernetes (no EKS) installed automatically on boot without manual steps.
  * [ ] Instance reboot test confirms Kubernetes cluster returns to `Ready` automatically with zero manual intervention.
  * [ ] `docs/dr-1-k8s-distribution.md` finalized with DEV+PROD data and `docs/aws-cost-record.md` started with Day 3 spend.
* **Evidence:** Terraform apply output, EC2 reboot test log + `kubectl get nodes`, PR links to final DR-1 and initial cost record.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D3-04.1` | `D3-04.1 Provision EC2 + EBS via Terraform with automated single-node K8s bootstrap` | SA | 2.5 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-03.2` |
| `D3-04.2` | `D3-04.2 Run PROD EC2 reboot test, finalize docs/dr-1 & start docs/aws-cost-record.md` | TS | 2.0 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-04.1` |

#### Story `D3-05 Amazon ECR integration`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D3 Wed 25 Nov`
* **Goal:** Provision Amazon ECR repositories via Terraform so Jenkins publishes scanned images and PROD pulls them securely via IAM role.
* **Acceptance Criteria:**
  * [ ] Terraform creates `opsflow-rigel-frontend` and `opsflow-rigel-backend` ECR repos with lifecycle policies to cap storage costs.
  * [ ] Jenkins pushes scanned images using scoped AWS pipeline credentials in the Jenkins credential store.
  * [ ] PROD Kubernetes cluster pulls images from ECR using the EC2 IAM role without static keys on the server.
* **Evidence:** `aws ecr list-images` output, Jenkins ECR push log, PROD image pull proof, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D3-05.1` | `D3-05.1 Create Terraform ECR repos with lifecycle policies; wire Jenkins push & PROD IAM pull` | MA | 2.0 | 2026-11-25 | 2026-11-25 | High | Blocked by `D3-03.2`, `D3-02.1` |

### EPIC 4: `Day 4 PROD Release & Monitoring`

* **Tracker:** `Epic` | **Target Version:** `D4 Thu 26 Nov` | **Cut-off:** `17:00`
* **Execution Mode:** Parallel streams (**Stream A:** PROD K8s & Pipeline Promotion `D4-01`–`D4-02`; **Stream B:** CloudWatch & Prometheus/Grafana `D4-03`–`D4-04`) with rotated ownership.
* **Key Outcome:** Release `v1.0.0` runs live in PROD via the pipeline using the exact DEV-validated image digest; CloudWatch monitors EC2 and app logs; Team Rigel's Prometheus scrapes both DEV and PROD securely.

#### Story `D4-01 PROD application & MySQL`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D4 Thu 26 Nov`
* **Goal:** Prepare isolated PROD Kubernetes configuration, EBS-backed MySQL persistence, and multi-replica stateless workloads restricted to approved network ranges.
* **Acceptance Criteria:**
  * [ ] PROD manifests deploy into `opsflow-prod` with `team=rigel, env=prod` labels and PROD-specific ConfigMaps/Secrets (nothing copied from DEV).
  * [ ] Frontend and backend run with $\ge 2$ replicas each, liveness/readiness probes, and resource requests/limits.
  * [ ] MySQL 8.4 uses EBS-backed persistent storage and is never reachable outside the cluster; an order survives a MySQL pod restart.
  * [ ] OpsFlow HTTP entry point is reachable only from approved source ranges; `docs/aws-cost-record.md` updated for Day 4.
* **Evidence:** `kubectl get all,pvc -n opsflow-prod`, PROD persistence test before/after output, SG verification, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D4-01.1` | `D4-01.1 Author PROD K8s manifests (opsflow-prod, >=2 replicas, EBS MySQL, PROD secrets)` | TS | 2.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D3-04.1`, `D3-05.1` |
| `D4-01.2` | `D4-01.2 Verify PROD exposure rules, MySQL pod-restart persistence & Day 4 cost record` | SA | 1.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D4-02.3` |

#### Story `D4-02 Pipeline promotion to PROD`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D4 Thu 26 Nov`
* **Goal:** Promote the exact DEV-validated container images (`v1.0.0`) to PROD exclusively through the Jenkins pipeline with manual approval and automated verification.
* **Acceptance Criteria:**
  * [ ] `docs/dr-3-prod-access.md` documents how Jenkins securely reaches and deploys to PROD without exposing the K8s API publicly.
  * [ ] Release tag `v1.0.0` triggers promotion (using the exact image digest validated in DEV — never rebuilt) behind a manual Jenkins approval gate.
  * [ ] Automated PROD verification checks rollout, readiness, and health endpoints.
  * [ ] Deployment Request `DEPLOY: v1.0.0 to PROD` peer-reviewed and resolved with release record and DEV vs PROD digest comparison.
* **Evidence:** Jenkins `v1.0.0` promotion run link, DEV vs PROD image digest comparison output, `docs/dr-3-prod-access.md`, `DEPLOY: v1.0.0 to PROD` ticket.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D4-02.1` | `D4-02.1 Design secure Jenkins-to-PROD access (docs/dr-3) & store PROD creds in Jenkins` | MA | 2.0 | 2026-11-26 | 2026-11-26 | High | Blocked by `D3-04.1` |
| `D4-02.2` | `D4-02.2 Add v1.0.x tag promotion, manual approval, digest pin & PROD checks to Jenkinsfile` | SA | 2.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D4-02.1`, `D3-05.1`, `D4-01.1` |
| `D4-02.3` | `D4-02.3 Execute v1.0.0 release via pipeline, verify DEV/PROD digests & log release record` | TS | 1.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D4-02.2` |

#### Story `D4-03 CloudWatch metrics, logs & alarm`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D4 Thu 26 Nov`
* **Goal:** Configure Amazon CloudWatch to monitor PROD EC2 health, ingest one application log source with short retention, and automate EC2 recovery.
* **Acceptance Criteria:**
  * [ ] CloudWatch collects EC2 CPU and status-check metrics (no Container Insights).
  * [ ] One defined application log source ships to a CloudWatch Log Group with short retention (e.g., 7 days) showing database connection messages.
  * [ ] CloudWatch alarm with automatic EC2 recovery action (plus justified CPU/status alarm) provisioned via Terraform.
* **Evidence:** CloudWatch log extract showing DB connection messages, CloudWatch alarm configuration output/screenshot, Terraform PR link.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D4-03.1` | `D4-03.1 Configure CloudWatch app log shipping (short retention) & verify DB connection logs` | MA | 2.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D3-04.1` |
| `D4-03.2` | `D4-03.2 Provision CloudWatch EC2 CPU, status-check & auto-recovery alarms via Terraform` | TS | 2.0 | 2026-11-26 | 2026-11-26 | High | Blocked by `D3-04.1` |

#### Story `D4-04 Team monitoring platform`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D4 Thu 26 Nov`
* **Goal:** Deploy Team Rigel's Prometheus and Grafana platform as code outside PROD and scrape both DEV and PROD securely.
* **Acceptance Criteria:**
  * [ ] Prometheus and Grafana deployed as code outside PROD (in DEV VM or beside it on workstation), documented in `docs/dr-4-monitoring-connectivity.md`.
  * [ ] Monitoring endpoints are never exposed to the public internet (approved ranges / secure tunnel only).
  * [ ] Prometheus scrapes application metrics and K8s workload health (including pod restarts) from DEV and PROD, labelled `team="rigel"`, `env="dev"|"prod"`, with all targets `UP`.
  * [ ] `docs/runbook.md` started covering EC2 start/stop and release procedures.
* **Evidence:** Prometheus Targets page (all UP with labels), `docs/dr-4-monitoring-connectivity.md`, initial `docs/runbook.md` PR link.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D4-04.1` | `D4-04.1 Deploy Prometheus & Grafana as code outside PROD & author docs/dr-4` | SA | 2.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D1-05.2`, `D3-03.2` |
| `D4-04.2` | `D4-04.2 Configure secure DEV/PROD scrape targets (labelled), verify UP & start docs/runbook.md` | MA | 2.5 | 2026-11-26 | 2026-11-26 | High | Blocked by `D4-04.1`, `D4-01.1` |

### EPIC 5: `Day 5 Reliability, Resilience & Release Freeze`

* **Tracker:** `Epic` | **Target Version:** `D5 Fri 27 Nov` | **Cut-off:** **Release Freeze `16:30`**
* **Key Outcome:** Dashboards and availability alerts proven; zero-downtime release, scaling, rollback, and off-instance MySQL restore verified; RTO/RPO measured; all docs complete; release frozen as `v1.0-prr` by 16:30.

#### Story `D5-01 Grafana dashboards & alert`

* **Owner:** MA | **Watchers:** SA, TS | **Priority:** High | **Target Version:** `D5 Fri 27 Nov` (Due 16:30)
* **Goal:** Deliver Team Rigel's unified DEV-vs-PROD Grafana dashboard and verify end-to-end availability alerting.
* **Acceptance Criteria:**
  * [ ] Dashboard `Nexora OpsFlow Team Rigel` compares DEV and PROD using live collected Prometheus metrics (saved as code/JSON in repo).
  * [ ] Availability alert fires when OpsFlow becomes unavailable and automatically resolves upon recovery, with recorded timestamps.
* **Evidence:** Grafana dashboard export & screenshots with live data, alert firing and resolved records with timestamps, PR links.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D5-01.1` | `D5-01.1 Build & export Grafana dashboard (Nexora OpsFlow Team Rigel) comparing DEV & PROD` | MA | 2.0 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D4-04.2` |
| `D5-01.2` | `D5-01.2 Configure availability alert rule, run outage/recovery drill & record timestamps` | TS | 1.5 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D5-01.1` |

#### Story `D5-02 Rolling update, scaling & rollback`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D5 Fri 27 Nov` (Due 16:30)
* **Goal:** Prove zero-downtime rolling updates, live horizontal scaling, and rapid rollback on PROD, ensuring every engineer gains hands-on operational practice.
* **Acceptance Criteria:**
  * [ ] Zero-downtime rolling update executed and verified without dropped requests.
  * [ ] Stateless frontend/backend scaled out and in live while observing resource metrics.
  * [ ] Deliberately bad release rolled back cleanly; timings and steps recorded in `docs/rollback-record.md`.
  * [ ] All 3 engineers complete hands-on rotation practice (pipeline run, deploy, rollback, restore) logged in Knowledge Sharing wiki.
* **Evidence:** `docs/rollback-record.md` with timings, scaling outputs, Deployment Request ticket, Knowledge Sharing wiki entry.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D5-02.1` | `D5-02.1 Run zero-downtime update, live scale out/in & bad-release rollback; write docs/rollback-record.md` | TS | 2.0 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D4-02.3` |
| `D5-02.2` | `D5-02.2 Lead team hands-on practice rotation (pipeline, deploy, rollback, restore) & update Wiki` | SA | 1.0 | 2026-11-27 | 2026-11-27 (16:30) | Normal | Blocked by `D5-02.1`, `D5-03.2` |

#### Story `D5-03 MySQL backup & restore`

* **Owner:** SA | **Watchers:** MA, TS | **Priority:** High | **Target Version:** `D5 Fri 27 Nov` (Due 16:30)
* **Goal:** Implement off-instance MySQL backups and prove full data recovery into a controlled target with a documented RPO.
* **Acceptance Criteria:**
  * [ ] `docs/dr-5-backup-strategy.md` defines backup method, schedule, retention, and off-instance storage location.
  * [ ] Backup executed and stored off the PROD EC2 instance.
  * [ ] Backup restored into a controlled target, order/product records verified, RPO stated, and evidence recorded in `docs/backup-restore-record.md`.
* **Evidence:** Off-instance backup listing, restore command & DB verification query output, `docs/dr-5-backup-strategy.md`, `docs/backup-restore-record.md`.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D5-03.1` | `D5-03.1 Implement off-instance MySQL backup & author docs/dr-5-backup-strategy.md` | SA | 1.5 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D4-01.2` |
| `D5-03.2` | `D5-03.2 Restore backup to controlled target, verify data integrity & write docs/backup-restore-record.md` | MA | 1.5 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D5-03.1` |

#### Story `D5-04 Resilience tests, documentation & freeze`

* **Owner:** TS | **Watchers:** MA, SA | **Priority:** High | **Target Version:** `D5 Fri 27 Nov` (Due 16:30)
* **Goal:** Measure real platform RTO/RPO through resilience and rebuild tests, finalize all operational documentation and individual reflections, and freeze release `v1.0-prr` by 16:30.
* **Acceptance Criteria:**
  * [ ] Pod-kill, database-restart, instance-reboot, and timed Terraform + backup rebuild tests executed and timed (measured RTO & RPO recorded).
  * [ ] `docs/hardening-roadmap.md` documents SPOFs, target HA architecture, and monthly AWS cost estimate from current pricing.
  * [ ] `docs/architecture-v2.*` matches the as-built platform and includes the future-state HA design.
  * [ ] `docs/runbook.md` completed and executed end-to-end by an engineer who did NOT author it; `docs/trivy-triage.md` and `docs/aws-cost-record.md` finalized.
  * [ ] All three one-page individual reflections (`docs/reflection-mahin.md`, `docs/reflection-sabbir.md`, `docs/reflection-talha.md`) committed.
  * [ ] All Redmine tickets accurate, time logged, all 5 stand-ups on Wiki, `docs/RELEASE.md` + `DEPLOY: v1.0-prr release declaration` confirmed by all 3 engineers, and tag `v1.0-prr` pushed by 16:30.
* **Evidence:** Resilience test log with RTO/RPO, links to all `docs/` files, tag `v1.0-prr` & commit ID, `DEPLOY: v1.0-prr release declaration` ticket.

| Task ID | Redmine Task Subject | Owner | Est (h) | Start | Due | Priority | Dependencies |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| `D5-04.1` | `D5-04.1 Run pod-kill, DB-restart, EC2-reboot & timed PROD rebuild tests; record RTO/RPO` | SA | 2.5 | 2026-11-27 | 2026-11-27 (14:00) | High | Blocked by `D4-03.2`, `D5-03.2` |
| `D5-04.2` | `D5-04.2 Author docs/hardening-roadmap.md (HA + AWS pricing) & export docs/architecture-v2` | TS | 2.0 | 2026-11-27 | 2026-11-27 (15:30) | High | Blocked by `D5-04.1` |
| `D5-04.3` | `D5-04.3 Finalize & cross-test docs/runbook.md (non-author); finalize Trivy triage & cost log` | MA | 2.0 | 2026-11-27 | 2026-11-27 (15:30) | High | Blocked by `D4-04.2`, `D5-03.2` |
| `D5-04.4` | `D5-04.4 Write docs/reflection-mahin.md & audit all Redmine tickets/time/evidence` | MA | 1.0 | 2026-11-27 | 2026-11-27 (16:15) | High | Blocked by `D5-04.3` |
| `D5-04.5` | `D5-04.5 Write docs/reflection-sabbir.md, submit docs/RELEASE.md, DEPLOY ticket & tag v1.0-prr` | SA | 1.5 | 2026-11-27 | 2026-11-27 (16:30) | High | Blocked by `D5-04.2`, `D5-04.4`, `D5-04.6` |
| `D5-04.6` | `D5-04.6 Write docs/reflection-talha.md & verify PRR Preparation Checklist (Sec 12.7)` | TS | 1.0 | 2026-11-27 | 2026-11-27 (16:15) | High | Blocked by `D5-04.2` |

## 4. Special Tickets, Review Day & Post-Review Clean-up

Per Section 5 and Section 7.2 of the Redmine Usage Guide, track these special tickets outside the standard `Epic -> Story -> Task` tree:

| Ticket Subject | Tracker | Owner | When Created / Due | Required Content |
| ----- | ----- | ----- | ----- | ----- |
| `DEPLOY: v1.0.0 to PROD` | `Deployment Request` | TS *(Reviewed by SA)* | Thu 26 Nov (before PROD deploy) | Version `v1.0.0`, image digests, tickets included, checks done, rollback plan, result. |
| `DEPLOY: v1.0.1 rolling update & rollback test` | `Deployment Request` | TS *(Reviewed by MA)* | Fri 27 Nov (Day 5 update/rollback) | Version, image digests, verification checks, rollback timings & outcome. |
| `DEPLOY: v1.0-prr release declaration` | `Deployment Request` | SA *(Confirmed by MA, SA, TS)* | Fri 27 Nov, **before 16:30** | Mirrors `docs/RELEASE.md` (tag `v1.0-prr`, commit ID, PROD/DEV status, digests, RTO/RPO, AWS spend, known issues). |
| `CLEANUP: AWS resources destroyed` | `Task` | MA *(Verified by SA & TS)* | Created after Mon 30 Nov PRR; **Due Tue 1 Dec, 12:00** | `terraform destroy` output + AWS console/CLI proof that zero billable resources remain; final cost logged (`1.0h`). |
| `BUG: <short summary>` | `Bug` | Discoverer / Fixer | Ad-hoc | Actual vs expected, steps to reproduce, env, fix & PR link. |
| `INC: <short summary>` | `Incident` | Responder *(Urgent)* | Ad-hoc (unplanned PROD outage or secret leak) | Detection, impact, timeline, fix, root cause, follow-up; notify Engineering Lead immediately. |
| `DEP: <external blocker>` | `Dependency` | Affected owner | Ad-hoc | External blocker details; linked as blocking affected Task. |

### Production Readiness Review (Monday 30 November — No Delivery Changes)

* **08:00–17:00:** 60-minute slot drawn by lot on Friday 16:30–17:30:
  * **Team Readiness Review (15 min):** All 3 engineers live-present Architecture v2, Git-to-PROD release evidence, DEV & PROD walkthrough, Grafana/Alert/CloudWatch, Cost + RTO/RPO + Clean-up plan.
  * **Individual Practical Task + Technical Review (15 min each for MA, SA, TS):** Live task (operate/investigate/recover/incident drill) + "Explain your commit", decision records, "2 a.m. question", cross-platform questions, and reflection.

## 5. Workload Balance, Rotation & Shared Ownership

### 5.1 Daily Planned Hours per Engineer (Capacity Cap: $\le 7.0\text{h}$/day)

| Delivery Day | MA (Mahin) | SA (Sabbir) | TS (Talha) | Team Total | Max Task Size |
| ----- | ----- | ----- | ----- | ----- | ----- |
| **Day 1 (Mon 23 Nov)** *(09:30 start after briefing)* | 5.5 h | 6.0 h | 5.5 h | **17.0 h** | 2.5 h |
| **Day 2 (Tue 24 Nov)** | 7.0 h | 6.5 h | 6.5 h | **20.0 h** | 2.5 h |
| **Day 3 (Wed 25 Nov)** *(Parallel Streams)* | 7.0 h | 6.5 h | 6.5 h | **20.0 h** | 3.0 h |
| **Day 4 (Thu 26 Nov)** *(Parallel Streams)* | 7.0 h | 6.5 h | 6.0 h | **19.5 h** | 2.5 h |
| **Day 5 (Fri 27 Nov)** *(16:30 Freeze)* | 6.5 h | 6.5 h | 6.5 h | **19.5 h** | 2.5 h |
| **Days 1–5 Subtotal (50 Tasks)** | **33.0 h** | **32.0 h** | **31.0 h** | **96.0 h** | **3.0 h** |
| **Post-Review Clean-up (Tue 1 Dec)** | 1.0 h | — | — | **1.0 h** | 1.0 h |
| **Story Ownership Count (22 Stories)** | **7** | **8** | **7** | **22** | — |

### 5.2 Cross-Domain Rotation Matrix

| Engineering Area | Mahin Ahmad (MA) | Md. Sabbir Ahmed (SA) | Talha Hossain Sifat (TS) |
| ----- | ----- | ----- | ----- |
| **Planning, Repo & Governance** | Repo setup, Redmine plan, Final audit | Wiki setup, Engagement study, Release freeze | Assumptions log, WBS, PRR readiness |
| **Vagrant, Containers & DEV K8s** | Backend Dockerfile, DEV deploy, VM test | Frontend Dockerfile, DEV K8s manifests | Vagrantfile + K8s provisioning, MySQL PVC |
| **CI/CD Jenkins & Security (Trivy)** | Jenkins install, DEV CD stage, DR-3 PROD creds | Trivy stage, E2E pipeline verify, PROD promotion | Initial Jenkinsfile, DR-2 & Trivy triage, v1.0.0 deploy |
| **AWS Terraform, EC2 & ECR** | SGs + IAM role, ECR Terraform & push/pull | EC2 + PROD K8s bootstrap, PROD security check | VPC/networking Terraform, PROD K8s manifests, Reboot test |
| **Observability & CloudWatch** | CloudWatch logs, Scrape targets, Grafana dashboard | Prometheus & Grafana IaC + DR-4 | CloudWatch alarms/recovery, Availability alert drill |
| **Resilience, Backup & Docs** | DR-1 draft, Backup restore, Runbook cross-test | Arch v1, Backup + DR-5, Resilience/rebuild RTO tests | Rollback & scaling, Arch v2, Hardening Roadmap |

### 5.3 Daily Stand-up Facilitator Rotation (Teams Recording + Redmine Wiki)

| Day | Date | Stand-up Facilitator (Records Teams Call & Updates Wiki Same Morning) |
| ----- | ----- | ----- |
| **Day 1** | Mon 23 Nov *(after briefing)* | Md. Sabbir Ahmed (SA) |
| **Day 2** | Tue 24 Nov *(08:00)* | Talha Hossain Sifat (TS) |
| **Day 3** | Wed 25 Nov *(08:00)* | Mahin Ahmad (MA) |
| **Day 4** | Thu 26 Nov *(08:00)* | Md. Sabbir Ahmed (SA) |
| **Day 5** | Fri 27 Nov *(08:00)* | Talha Hossain Sifat (TS) |

## 6. Critical Path & Redmine Gantt Dependencies

Configure these key `precedes` / `blocks` relationships in Redmine to verify schedule integrity on the Gantt chart:

1. **Repo & Planning Chain:** `D1-01.1` → `D1-02.1` → `D1-04.2` → `D1-05.1` → `D1-05.2`
2. **DEV Application Chain:** `D1-05.2` → (`D2-01.1`, `D2-01.2`, `D2-03.1`) → `D2-02.1` → `D2-02.2` → `D2-03.2`
3. **CI/CD Pipeline Chain:** `D1-05.2` → `D2-04.1` → `D2-04.2` → `D3-01.1` → `D3-02.1` → `D3-05.1` → `D4-02.2` → `D4-02.3`
4. **AWS PROD Platform Chain:** `D2-04.3` (AWS Guidelines 14:00 Tue) → `D3-03.1` → `D3-03.2` → `D3-04.1` → `D4-01.1` → `D4-02.3` → `D4-01.2`
5. **Observability Chain:** `D3-03.2` → `D4-04.1` → `D4-04.2` → `D5-01.1` → `D5-01.2`
6. **Resilience & Freeze Chain:** `D4-01.2` → `D5-03.1` → `D5-03.2` → `D5-04.1` → `D5-04.2` → `D5-04.5` (`v1.0-prr` by Fri 16:30)

## 7. Deliverables Traceability Matrix (Handbook Section 11.1)

| # | Handbook Deliverable | Location | Due | WBS Mapping |
| ----- | ----- | ----- | ----- | ----- |
| **1** | Architecture Diagram v1 (design) & v2 (as built + HA) | `docs/architecture-v1.*`, `docs/architecture-v2.*` | Mon, Fri | `D1-04.1`, `D5-04.2` |
| **2** | Work Breakdown Structure | `docs/WBS.md` | Mon 15:00 | `D1-03.1` |
| **3** | Redmine Delivery Plan (kept current) | Redmine (`T04 Rigel`) | Mon 15:00 / Daily | `D1-03.2`, Daily Routine |
| **4** | Decision Log (`DR-1` to `DR-5`) | `docs/dr-1..5-*.md` | Days 1–5 | `D1-04.2`, `D2-02.2`, `D3-01.2`, `D3-04.2`, `D4-02.1`, `D4-04.1`, `D5-03.1` |
| **5** | Infrastructure & Delivery Code | Repository (`main`) | Daily | `D1-05`, `D2-01`–`D2-04`, `D3-01`–`D3-05`, `D4-01`–`D4-04` |
| **6** | DEV Environment (3 tiers + persistence) | DEV VM (`opsflow-dev`) | Tue 17:00 | `D2-02`, `D2-03` |
| **7** | PROD Environment on AWS | AWS (`opsflow-prod`) | Thu 17:00 | `D3-03`, `D3-04`, `D4-01` |
| **8** | End-to-End Pipeline (Git to PROD) | Jenkins | Thu 17:00 | `D2-04`, `D3-01`, `D3-02`, `D4-02` |
| **9** | Grafana Dashboard & Availability Alert | Grafana + Repo | Fri 16:30 | `D5-01` |
| **10** | Trivy Triage Table | `docs/trivy-triage.md` | Wed, Fri | `D3-01.2`, `D5-04.3` |
| **11** | Backup & Restore Record | `docs/backup-restore-record.md` | Fri 16:30 | `D5-03.2` |
| **12** | Rollback Record | `docs/rollback-record.md` | Fri 16:30 | `D5-02.1` |
| **13** | Operations Runbook (cross-tested) | `docs/runbook.md` | Thu, Fri | `D4-04.2`, `D5-04.3` |
| **14** | AWS Cost Record | `docs/aws-cost-record.md` | Wed–Fri | `D3-04.2`, `D4-01.2`, `D5-04.3` |
| **15** | Production Hardening Roadmap (RTO/RPO + HA cost) | `docs/hardening-roadmap.md` | Fri 16:30 | `D5-04.1`, `D5-04.2` |
| **16** | Release Declaration & Tag `v1.0-prr` | `docs/RELEASE.md`, Redmine, Git | Fri 16:30 | `D5-04.5`, `DEPLOY: v1.0-prr` |
| **I-1** | Owned Tickets with Time, Evidence & Git Links | Redmine | Daily | All Tasks (MA, SA, TS) |
| **I-2** | Daily Stand-up Contribution (Recorded) | Teams + Redmine Wiki | Daily | `D1-01.2` + Sec 5.3 Rotation |
| **I-3** | Engineer Reflections (1 page each) | `docs/reflection-{mahin,sabbir,talha}.md` | Fri 16:30 | `D5-04.4`, `D5-04.5`, `D5-04.6` |
| **I-4** | Individual Practical Task & Technical Review | Live PRR | Mon 30 Nov | Sec 4 Review Plan |
| **Extra** | Assumptions Log & AWS Clean-up | `docs/assumptions-log.md`, Redmine | Mon 15:00 / Tue 1 Dec 12:00 | `D1-02.2`, `CLEANUP:` Task |