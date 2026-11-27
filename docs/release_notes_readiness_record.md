# OpsFlow v1.0 Release Notes & Readiness Record (`v1.0-prr`)

- **Team:** Team Rigel (T04) — Mahin Ahmad Mahfuz, Md. Sabbir Ahmed, Talha Hossain Sifat
- **Release Tag:** `v1.0-prr` (Production Release Candidate `v1.0.3` deployed to PROD)
- **Date & Release Freeze Window:** Friday, 27 November 2026 (`16:30` Release Freeze)
- **Target Environments:**
  - **DEV:** Local Vagrant/VirtualBox Ubuntu 24.04 VM (`192.168.56.56`), single-node K3s (`v1.37.2+k3s1`), namespace `opsflow-dev`
  - **PROD:** AWS EC2 `t3a.medium` (`18.119.218.191`, `us-east-2`), single-node K3s (`v1.37.2+k3s1`), `30 GiB` encrypted `gp3` EBS, namespace `opsflow-prod`
- **Ticket Reference:** Story `#656431` (`D5-04`), Task `#656436` (`D5-04.5`)

---

## 1. Release Summary & Delivered Capabilities

OpsFlow has been provisioned, containerized, secured, and deployed across DEV and PROD using Infrastructure-as-Code (Terraform + Vagrant), CI/CD automation (Jenkins + ECR + Trivy), and external observability (Prometheus + Alerting + Grafana):

1. **Infrastructure & Platform Provisioning (Epics 1 & 3):**
   - Reproducible local DEV VM (`Vagrantfile` + automated provisioning) and AWS PROD VPC, public subnet, security groups, least-privilege IAM instance profile, `t3a.medium` EC2 instance, `30 GiB` `gp3` EBS volume, and Elastic IP provisioned via Terraform (`#656397`, `#656398`, `#656400`).
   - Verified zero-touch K3s auto-recovery on PROD EC2 reboot (`#656401`).
2. **Containerization, CI/CD & Image Supply Chain (Epics 2 & 3):**
   - Multi-stage, non-root `linux/amd64` images for `opsflow-frontend` and `opsflow-backend` (`#656377`, `#656378`).
   - Jenkins pipeline with short commit-SHA tagging, Trivy vulnerability scanning gate with archived reports (`DR-2` & `docs/trivy-triage.md`), automated DEV deployment/smoke tests, and ECR image promotion (`#656391`, `#656392`, `#656394`, `#656403`, `#656404`).
3. **Production Deployment, Observability & Zero-Downtime Scaling (Epics 4 & 5):**
   - PROD `opsflow-prod` namespace deployed with distinct PROD Secrets, EBS-backed MySQL 8.4 (`opsflow-mysql-0`), and `>=2` stateless replicas (`#656406`, `#656407`).
   - External Prometheus (`v3.13.5`), alerting rules, and Grafana (`13.3.2`) deployed on the DEV host scraping both DEV and PROD targets via loopback/SSH tunnels with zero public `/metrics` exposure (`#656417`, `#656418`, `DR-4`).
   - **Release `v1.0.3` & Zero-Downtime Verification (`D5-02.1`, PR `#38` / Jenkins Build `#85`):**
     - Promoted `v1.0.3` immutable ECR digests to PROD with explicit `RollingUpdate` (`maxUnavailable: 0`, `maxSurge: 1`), `terminationGracePeriodSeconds: 30`, and `preStop` drain hook (`sleep 5`).
     - Verified `51/51` (`0` failed) HTTP `200` responses during the 30-second rolling update window and `117/117` (`0` failed) HTTP `200` responses across live scale-out (`2 -> 4` replicas, `9` Ready pods) and scale-in (`4 -> 2` replicas, `5` Ready pods).

### Deployed PROD Image Digests (`v1.0.3`)

| Component    | ECR Repository & Tag                                                         | Immutable Digest                                                          |
| :----------- | :--------------------------------------------------------------------------- | :------------------------------------------------------------------------ |
| **Backend**  | `072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-backend:v1.0.3`  | `sha256:b46f1c5a4bfe688df811352ff17cfd8182a30dd32008f9c52d5fcd9dfcd2ed06` |
| **Frontend** | `072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-frontend:v1.0.3` | `sha256:97ff36923686d5b4faf7663ffc69ba93e24c05e8b05cbfe4ed9e1499aeeaa65b` |

---

## 2. Known Issues & Architectural Limitations

The following architectural trade-offs and operational limitations remain in the current `v1.0-prr` single-node deployment and are tracked for post-v1.0 hardening:

1. **Unverified Off-Instance MySQL Backup & Restore (`D5-03` Incomplete):**
   - Automated off-instance MySQL backup scheduling (`#656429`) and a controlled end-to-end database restore verification (`#656430`) have not yet been executed or evidenced. Currently, database durability relies solely on the single-instance EBS persistent volume.
2. **Unverified Failure Drills & Formal RTO/RPO Measurements (`D5-04.1` Incomplete):**
   - Formal timed resilience drills (pod-kill, DB-restart, EC2-reboot, and full timed rebuild under `D5-04.1` / `#656432`) have not been completed to establish measured Recovery Time Objective (RTO) and Recovery Point Objective (RPO) baselines for v1.0.
3. **SSH-Tunneled PROD Metrics Collection:**
   - External Prometheus on the DEV VM scrapes PROD targets (`127.0.0.1:19201`, `127.0.0.1:19202`) via an SSH tunnel to `18.119.218.191`. If the DEV VM or SSH tunnel disconnects, PROD metric scraping pauses until the tunnel is re-established.
4. **HTTP-Only Ingress Endpoint:**
   - PROD traffic is currently served over HTTP via Traefik on the EC2 Elastic IP without managed TLS/HTTPS certificates (planned for custom domain + ACM/ALB or cert-manager in the Production Hardening Roadmap).

---

## 3. Open Items & Incomplete Day 5 Backlog (As of `16:30` Freeze)

In accordance with release transparency guidelines, the following Day 5 Redmine stories and tasks remain **incomplete (`New`)** at the `16:30` release freeze and are formally logged as open items:

| Redmine ID          | WBS Code  | Work Item Title                                                                  | Assigned Owner      | Status at Freeze | Open Action / Blocker                                                                                                |
| :------------------ | :-------- | :------------------------------------------------------------------------------- | :------------------ | :--------------- | :------------------------------------------------------------------------------------------------------------------- |
| **Story `#656428`** | `D5-03`   | MySQL backup & restore                                                           | Mahin Ahmad Mahfuz  | `New` (Open)     | Parent story blocked by `#656429` and `#656430`.                                                                     |
| **Task `#656429`**  | `D5-03.1` | Automate off-instance MySQL backup & author `DR-5`                               | Mahin Ahmad Mahfuz  | `New` (Open)     | Automated `mysqldump` off-instance export (e.g., to S3) and `docs/dr-5-backup-restore.md` not yet committed.         |
| **Task `#656430`**  | `D5-03.2` | Execute controlled restore test, verify records & write backup-restore record    | Md. Sabbir Ahmed    | `New` (Open)     | Controlled restore drill and verification log pending completion of `#656429`.                                       |
| **Story `#656431`** | `D5-04`   | Resilience tests, documentation & freeze                                         | Mahin Ahmad Mahfuz  | `New` (Open)     | Parent story partially complete (`docs/RELEASE.md` submitted); remaining sub-tasks listed below.                     |
| **Task `#656432`**  | `D5-04.1` | Run pod-kill, DB-restart, EC2-reboot & timed rebuild drills (RTO/RPO)            | Talha Hossain Sifat | `New` (Open)     | Timed failure injection drills and RTO/RPO measurement table not yet executed.                                       |
| **Task `#656433`**  | `D5-04.2` | Complete & peer-test Runbook + Production Hardening Roadmap (HA cost)            | Md. Sabbir Ahmed    | `New` (Open)     | Operational Runbook peer-test and Multi-AZ HA cost roadmap document pending.                                         |
| **Task `#656434`**  | `D5-04.3` | Finalize Architecture Diagram v2 (as-built + future HA) & decision log           | Mahin Ahmad Mahfuz  | `New` (Open)     | As-built + future HA `architecture-v2` diagram and consolidated decision log index pending.                          |
| **Task `#656435`**  | `D5-04.4` | Author individual reflections (`MA`, `SA`, `TS`) & complete Redmine ticket audit | Talha Hossain Sifat | `New` (Open)     | Individual engineering reflections and final Redmine audit pending.                                                  |
| **Task `#656436`**  | `D5-04.5` | Submit `docs/RELEASE.md`, tag `v1.0-prr` & confirm release freeze (`16:30`)      | Mahin Ahmad Mahfuz  | `In Progress`    | `docs/RELEASE.md` authored; requires PR merge (no squash), annotated Git tag `v1.0-prr`, and Redmine freeze note.    |
| **Task `#656438`**  | `CLEANUP` | AWS resources destroyed                                                          | Talha Hossain Sifat | `New` (Open)     | Scheduled post-review/demo teardown (`terraform destroy` + AWS console/CLI verification of zero billable resources). |

---

## 4. Release Freeze & Cleanup Governance

- **Release Freeze (`16:30`):** No further application or infrastructure feature changes are permitted on `main` or PROD after `16:30` except documentation/audit closeout PRs approved via teammate review (merged without squashing).
- **AWS Cleanup Gate (`#656438`):** All AWS resources (`EC2`, `EBS`, `Elastic IP`, `VPC/NAT/IGW`, `ECR` repositories, `CloudWatch` log groups, and `S3` state bucket if applicable per instructor sign-off) remain tracked under Task `#656438` for verified destruction after final evaluation so spend stays well within the `$10.00` team budget.
