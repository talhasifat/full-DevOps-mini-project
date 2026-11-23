# DR-1: Kubernetes Distribution Selection for DEV and PROD

| Field | Value |
| :--- | :--- |
| **Decision ID** | `DR-1` |
| **Status** | **Draft** *(Day 1 — to be updated with DEV measurements on Day 2 and finalized with PROD measurements on Day 3)* |
| **Date** | 2026-11-23 |
| **Team** | Team Rigel (T04) — Mahin Ahmad (MA), Md. Sabbir Ahmed (SA), Talha Hossain Sifat (TS) |
| **Related Redmine Story** | `D1-04 Architecture design & DR-1` (Task `D1-04.2`) |

---

## 1. Context

Nexora Distribution Ltd. requires **OpsFlow v1.0** (React + Vite frontend, Node.js/Express backend, MySQL 8.4 database) to run on a **single-node Kubernetes cluster** in two isolated environments:

1. **DEV Environment:** A single Ubuntu VM managed by Vagrant on a team workstation (`4 vCPU`, `8+ GB RAM`), co-hosting the Kubernetes cluster, Jenkins CI/CD, and potentially the team's Prometheus/Grafana monitoring stack.
2. **PROD Environment:** A single right-sized AWS EC2 instance provisioned via Terraform within a strict **USD 10.00 total engagement budget** (managed Kubernetes such as Amazon EKS is prohibited).

Key operational requirements influencing the Kubernetes distribution choice:
* **Automated, reproducible installation** (`vagrant destroy && vagrant up` in DEV; Terraform `user_data`/provisioning in PROD).
* **Low CPU and memory footprint** to leave headroom for OpsFlow workloads ($\ge 2$ frontend and backend replicas in PROD + MySQL 8.4) and stay within budget-friendly EC2 instance sizing.
* **Unattended reboot recovery** in PROD (cluster and all workloads must automatically return to `Ready` after an EC2 reboot with zero manual steps).
* **Persistent storage support** for MySQL 8.4 (`PersistentVolumeClaim`) in both DEV and PROD (EBS-backed on AWS).
* **Environment parity** so manifests, probes, labels, and networking behave consistently between DEV and PROD.

---

## 2. Options Considered

Per Handbook Sections 3.2 and 3.3, three approved single-node Kubernetes distributions were evaluated: **K3s**, **Kind**, and **Minikube**.

| Evaluation Criterion | Option A: **K3s** (Lightweight CNCF K8s) | Option B: **Kind** (Kubernetes in Docker) | Option C: **Minikube** (Local K8s Tool) |
| :--- | :--- | :--- | :--- |
| **Architecture & Runtime** | Single lightweight binary (~70 MB) with embedded `containerd` and SQLite datastore; runs natively as a Linux `systemd` service. | Runs Kubernetes nodes as Docker containers (`Docker-in-Docker`); requires Docker Engine running underneath. | Developer-oriented local cluster using Docker, KVM, or VirtualBox driver inside the host/VM. |
| **Idle Resource Footprint (Typical)** | **Lowest** (~400–600 MB RAM, minimal CPU). Leaves maximum headroom on small EC2 instances and DEV VM. | **Moderate** (~700 MB–1.1 GB RAM including Docker daemon + control-plane container overhead). | **Highest** (~1.5–2.2 GB RAM + extra VM/container driver overhead). |
| **Automated Provisioning** | Single idempotent install script (`curl -sfL https://get.k3s.io \| sh -`) with deterministic flags; ideal for Vagrant & Terraform `user_data`. | Straightforward CLI (`kind create cluster`), but requires pre-installing Docker, configuring port mappings, and handling container networking. | Requires installing driver + Minikube binary; startup is slower and designed for interactive local dev sessions. |
| **Unattended Reboot Recovery (PROD)** | **Native (`systemd`)** — `k3s.service` automatically restarts on VM/EC2 reboot and reconciles all pods without custom scripts. | **Weak for PROD** — Not built for production reboots; Docker container IP changes or stale state can break cluster recovery after EC2 reboot. | **Weak for PROD** — Stopped clusters do not natively self-start on reboot without custom wrapper scripts; not recommended for server hosting. |
| **Storage / PVC Support** | Ships with **`local-path-provisioner`** enabled by default (`StorageClass: local-path`), immediately backing MySQL PVCs on the host/EBS volume. | Includes `standard` hostpath provisioner, but data lifecycle is coupled to Docker container mounts and extra bind-mount config is needed. | Includes default hostpath provisioner, though persistence across restarts depends heavily on driver configuration. |
| **Networking & Exposure Control** | Built-in ServiceLB / Traefik (or easily disabled to use clean NodePort/NGINX); straightforward Security Group mapping on EC2. | Requires explicit `extraPortMappings` defined upfront at cluster creation time; changing exposed ports requires recreating the cluster. | Primarily relies on `minikube tunnel` or port-forwarding, which is awkward for headless server deployments on AWS EC2. |
| **Suitability for DEV & PROD Parity** | **High** — Production-grade CNCF distribution usable identically in both DEV VM and AWS EC2 PROD. | **Low for PROD** — Excellent for CI/local testing, not intended for AWS production workloads. | **Low for PROD** — Local developer workstation tool, unsuitable for production EC2 hosting. |

---

## 3. Decision

Team Rigel selects **K3s** as the single-node Kubernetes distribution for **both DEV (Ubuntu Vagrant VM) and PROD (AWS EC2)**.

### Rationale
1. **Production Resilience & Automatic Reboot Recovery:** K3s runs natively under Linux `systemd`, directly satisfying the Day 3 and Day 5 requirement that the PROD cluster and OpsFlow workloads recover automatically after an EC2 instance reboot with zero manual intervention.
2. **Resource & Cost Efficiency:** K3s has the smallest memory and CPU footprint of the three options, allowing us to run $\ge 2$ frontend and backend replicas plus MySQL 8.4 on a budget-compliant EC2 instance (keeping total AWS spend within the USD 10 guardrail) while also sharing the DEV VM comfortably with Jenkins and monitoring.
3. **Zero-Friction Persistence:** K3s includes `local-path-provisioner` out of the box, which maps MySQL `PersistentVolumeClaim`s directly onto the DEV VM disk and onto the attached AWS EBS volume in PROD without third-party CSI driver complexity.
4. **DEV/PROD Parity:** Running the exact same Kubernetes distribution and `containerd` runtime in both environments minimizes configuration drift and simplifies troubleshooting during the Production Readiness Review.

---

## 4. Consequences & Mitigations

### Positive Consequences
* Fast, unattended bootstrap in both Vagrant provisioning (`D1-05`) and Terraform EC2 bootstrap (`D3-04`).
* Consistent `kubectl` operations, StorageClass (`local-path`), and manifest behavior across `opsflow-dev` and `opsflow-prod`.
* Lower baseline RAM/CPU overhead leaves more room for OpsFlow workloads and avoids OOM kills on right-sized EC2 instances.

### Trade-offs & Mitigations
* **`containerd` Instead of Docker Daemon:** K3s uses `containerd` directly.
  * *Mitigation:* On DEV, Jenkins builds images (using Docker/BuildKit) and loads or pushes them to registry/containerd; on PROD, K3s pulls images directly from Amazon ECR using the EC2 IAM role (configured via kubelet ECR credential provider or automated token refresh — never static AWS keys).
* **Default K3s Add-ons (Traefik / ServiceLB):** Default K3s enables Traefik on ports 80/443 and writes kubeconfig to `/etc/rancher/k3s/k3s.yaml` with `127.0.0.1`.
  * *Mitigation:* Document exact install flags in Vagrant/Terraform provisioning, restrict port 6443 strictly via AWS Security Groups (Section 5.3) and secure access documented in `DR-3`, and lock down kubeconfig permissions (`chmod 600`, never committed to Git).
* **Single-Node SQLite Datastore (Not HA):** Single-node K3s is a single point of failure.
  * *Mitigation:* Accepted within the USD 10 single-node constraint; mitigated with EBS persistence, CloudWatch EC2 auto-recovery, and off-instance MySQL backups (`DR-5`), with a multi-AZ HA target architecture costed in `docs/hardening-roadmap.md` on Day 5.

---

## 5. Measured Resource Use & Verification Evidence

> **Status Note:** This section will be populated with Team Rigel's actual measured metrics as DEV (Day 2) and PROD (Day 3) come online. No values are fabricated prior to measurement.

### 5.1 DEV Environment Measurements *(Target Update: Day 2 — Tue 24 Nov)*

| Measurement | Idle Cluster (Pre-OpsFlow) | Running OpsFlow (All 3 Tiers) | Command / Source |
| :--- | :--- | :--- | :--- |
| **VM Allocation** | `TBD (Planned: 4 vCPU, 8–10 GB RAM)` | `TBD` | `Vagrantfile`, `nproc`, `free -h` |
| **K3s Version** | `TBD` | `TBD` | `k3s --version` |
| **Node CPU Usage** | `TBD` | `TBD` | `kubectl top node` |
| **Node Memory Usage** | `TBD` | `TBD` | `kubectl top node` / `free -h` |
| **OpsFlow Namespace Pods (CPU / Mem)** | N/A | `TBD` | `kubectl top pods -n opsflow-dev` |
| **Clean Rebuild Time (`vagrant up`)** | `TBD` | N/A | Timed during `D1-05.2` |

### 5.2 PROD Environment Measurements *(Target Finalization: Day 3 — Wed 25 Nov)*

| Measurement | Idle Cluster (Pre-OpsFlow) | Running OpsFlow (`>=2` Replicas + MySQL) | Command / Source |
| :--- | :--- | :--- | :--- |
| **EC2 Instance Type & EBS Size** | `TBD (per AWS Usage Guidelines)` | `TBD` | Terraform config / AWS CLI |
| **K3s Version** | `TBD` | `TBD` | `k3s --version` |
| **Node CPU Usage** | `TBD` | `TBD` | `kubectl top node` / CloudWatch |
| **Node Memory Usage** | `TBD` | `TBD` | `kubectl top node` / `free -h` |
| **Reboot Recovery Time (Ready)** | `TBD` | `TBD` | Timed EC2 reboot test (`D3-04.2`) |

---

## 6. Revision History

| Version | Date | Author(s) | Change Summary |
| :--- | :--- | :--- | :--- |
| `0.1 (Draft)` | 2026-11-23 | Mahin Ahmad (MA), reviewed by SA & TS | Initial comparison of K3s, Kind, and Minikube; selected K3s for DEV and PROD. |
| `0.2` | *Planned: 2026-11-24* | Team Rigel | Add DEV VM measured resource usage (`D2-02.2`). |
| `1.0 (Final)` | *Planned: 2026-11-25* | Team Rigel | Add PROD EC2 measured resource usage and reboot recovery evidence (`D3-04.2`). |