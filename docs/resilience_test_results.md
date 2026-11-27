# OpsFlow PROD Resilience Test Results (`D5-04.1`)

* **Team:** Team Rigel (T04) — Executed by Md. Sabbir Ahmed
* **Redmine Reference:** Story `#656431` (`D5-04`), Task `#656432` (`D5-04.1`)
* **Date (UTC):** `2026-11-27` (`12:58Z` – `13:13Z`)
* **Target Environment:** PROD AWS EC2 `t3a.medium` (`opsflow-prod-server`, Elastic IP `18.119.218.191`, Private IP `10.14.1.97`, `us-east-2a`), K3s `v1.37.2+k3s1` on Ubuntu `24.04.5 LTS`, namespace `opsflow-prod`
* **Deployed Baseline:** Release `v1.0.3` (`2` backend replicas, `2` frontend replicas, `1` MySQL 8.4 StatefulSet pod on `1Gi` `local-path` PVC `mysql-data-opsflow-mysql-0`)

---

## 1. Executive Summary — Measured RTO & RPO

| Drill # | Failure Scenario | Start (UTC) | Recovered (UTC) | Measured RTO | Measured RPO | Manual Steps | Result |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Drill 1** | Stateless pod kill (`opsflow-backend-7989fdddb-88jmw`) | `13:13:06Z` | `13:13:19Z` | **13s** (pod self-heal) / **0s** (service availability via 2nd replica) | **0** (stateless) | None | **PASS** |
| **Drill 2** | MySQL pod restart (`opsflow-mysql-0`) | `13:03:38Z` | `13:04:00Z` | **22s** (until `/health/ready` HTTP `200`) | **0** (`10` orders, `12` products intact) | None | **PASS** |
| **Drill 3** | PROD EC2 full OS reboot (`sudo reboot`) | `13:05:40Z` | `13:08:15Z` | **155s** (`2m 35s` until external `/health/ready` HTTP `200`) | **0** (EBS volume & PVC intact) | None | **PASS** |
| **Drill 4** | Timed full rebuild (Terraform + runbook + backup restore) | — | — | *Deferred (Open)* | *Deferred (Open)* | N/A | **DEFERRED** *(blocked by open `D5-03` off-instance backup)* |

---

## 2. Pre-Flight Baseline (`2026-11-27T12:58:58Z`)

Before injecting faults, all 5 PROD pods were verified `1/1 Running` and the MySQL PVC was confirmed `Bound`:

```text
=== PRE-FLIGHT: 2026-11-27T12:58:58Z ===
NAME                  STATUS   ROLES           AGE   VERSION        INTERNAL-IP   OS-IMAGE             CONTAINER-RUNTIME
opsflow-prod-server   Ready    control-plane   33h   v1.37.2+k3s1   10.14.1.97    Ubuntu 24.04.5 LTS   containerd://2.3.7-k3s1

NAME                                    READY   STATUS    RESTARTS   AGE    IP           NODE
pod/opsflow-backend-7989fdddb-88jmw     1/1     Running   0          174m   10.42.0.56   opsflow-prod-server
pod/opsflow-backend-7989fdddb-d75df     1/1     Running   0          174m   10.42.0.59   opsflow-prod-server
pod/opsflow-frontend-6b4c8c97ff-7g4wm   1/1     Running   0          174m   10.42.0.58   opsflow-prod-server
pod/opsflow-frontend-6b4c8c97ff-t582k   1/1     Running   0          174m   10.42.0.57   opsflow-prod-server
pod/opsflow-mysql-0                     1/1     Running   0          25h    10.42.0.33   opsflow-prod-server

persistentvolumeclaim/mysql-data-opsflow-mysql-0   Bound   pvc-e5f7282b-5d68-4098-9fa1-47a7e0db9d63   1Gi   RWO   local-path
```

---

## 3. Drill 1 — Backend Pod Kill (Self-Healing Recovery)

* **Objective:** Delete a live `opsflow-backend` pod and measure Kubernetes self-healing recovery time while the second replica maintains service availability.
* **Target Pod Deleted:** `opsflow-backend-7989fdddb-88jmw` (`-l component=backend`)
* **Timestamps:**
  * `T1_KILL`: `2026-11-27T13:13:06Z`
  * `T1_READY`: `2026-11-27T13:13:19Z`
  * **Measured Pod Recovery Time (`RTO`):** **`13 seconds`**
* **Observation:**
  * Kubernetes immediately scheduled replacement pod `opsflow-backend-7989fdddb-82bdb`, which reached `1/1 Running` (Ready) within `13s` (`0` restarts).
  * Throughout termination and recreation, the second backend replica (`opsflow-backend-7989fdddb-d75df`) stayed `1/1 Running` (`1 of 2 updated replicas are available`), preserving service continuity.
  * *Polling Note:* Because Drill 1 was re-executed after the Drill 3 EC2 reboot (which cleared `/tmp`), the temporary `/tmp/resilience-poll.sh` script was not present during this pass (`Exit 127`). Zero-downtime HTTP `200` polling across pod replacement on this exact `v1.0.3` deployment was independently verified in `D5-02.1` (`51/51` and `117/117` HTTP `200`) and `D5-02.2` (`1,152/1,152` HTTP `200`).

```text
=== DRILL 1: POD KILL (opsflow-backend-7989fdddb-88jmw) ===
T1_KILL=2026-11-27T13:13:06Z
pod "opsflow-backend-7989fdddb-88jmw" deleted from opsflow-prod namespace
Waiting for deployment "opsflow-backend" rollout to finish: 1 of 2 updated replicas are available...
deployment "opsflow-backend" successfully rolled out
pod/opsflow-backend-7989fdddb-82bdb condition met
pod/opsflow-backend-7989fdddb-d75df condition met
T1_READY=2026-11-27T13:13:19Z
DRILL1_POD_RECOVERY_SECONDS=13

NAME                                READY   STATUS    RESTARTS        AGE     IP           NODE
opsflow-backend-7989fdddb-82bdb     1/1     Running   0               12s     10.42.0.81   opsflow-prod-server
opsflow-backend-7989fdddb-d75df     1/1     Running   1 (7m31s ago)   3h8m    10.42.0.77   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-7g4wm   1/1     Running   1 (5m42s ago)   3h8m    10.42.0.78   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-t582k   1/1     Running   1 (5m42s ago)   3h9m    10.42.0.80   opsflow-prod-server
opsflow-mysql-0                     1/1     Running   1 (5m42s ago)   9m36s   10.42.0.76   opsflow-prod-server
```

---

## 4. Drill 2 — MySQL Pod Restart & Data Persistence (`RTO` / `RPO`)

* **Objective:** Force-delete `opsflow-mysql-0`, measure end-to-end recovery until the StatefulSet is Ready and backend `/health/ready` returns HTTP `200`, and verify zero data loss (`RPO = 0`).
* **Timestamps:**
  * `T2_DB_KILL`: `2026-11-27T13:03:38Z`
  * `T2_DB_READY`: `2026-11-27T13:04:00Z`
  * **Measured Database RTO:** **`22 seconds`**
  * **Measured Database RPO:** **`0`** (exact row count parity before and after restart)
* **Data Persistence Verification:**
  * **Before Restart:** `orders = 10`, `products = 12`
  * **After Restart:** `orders = 10`, `products = 12`
  * PVC `mysql-data-opsflow-mysql-0` remained `Bound` to the exact same PersistentVolume (`pvc-e5f7282b-5d68-4098-9fa1-47a7e0db9d63`).

```text
=== DRILL 2: MYSQL RESTART ===
--- BEFORE DB RESTART ---
order_count: 10
product_count: 12

T2_DB_KILL=2026-11-27T13:03:38Z
pod "opsflow-mysql-0" deleted from opsflow-prod namespace
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
T2_DB_READY=2026-11-27T13:04:00Z
DRILL2_DB_RTO_SECONDS=22

--- AFTER DB RESTART ---
pod/opsflow-mysql-0                                1/1     Running   0          17s
persistentvolumeclaim/mysql-data-opsflow-mysql-0   Bound   pvc-e5f7282b-5d68-4098-9fa1-47a7e0db9d63   1Gi   RWO   local-path
order_count: 10
product_count: 12
```

---

## 5. Drill 3 — PROD EC2 Full Reboot Auto-Recovery (`RTO` / `RPO`)

* **Objective:** Reboot the PROD EC2 host (`18.119.218.191`) from an external workstation and time full zero-touch recovery until external `GET http://18.119.218.191/health/ready` returns `HTTP 200`.
* **Timestamps:**
  * Pre-reboot `who -b`: `system boot 2026-11-26 05:59`
  * `T3_REBOOT_START`: `2026-11-27T13:05:40Z`
  * Post-reboot `who -b`: `system boot 2026-11-27 13:07`
  * `T3_REBOOT_READY`: `2026-11-27T13:08:15Z`
  * **Measured Full Node/App RTO:** **`155 seconds` (`2m 35s`)**
  * **Measured RPO:** **`0`** (all EBS data and K3s state preserved)
* **External Polling Progression (from Windows Workstation):**
  * `13:06:15Z` – `13:08:04Z`: `HTTP 000` (OS rebooting, K3s starting)
  * `13:08:08Z` – `13:08:11Z`: `HTTP 503` (Traefik up; backend waiting for MySQL readiness)
  * `13:08:15Z`: **`HTTP 200`** (full stack recovered automatically)
* **Post-Reboot Cluster Check:** `systemctl is-active k3s` returned `active`, `opsflow-prod-server` returned `Ready`, and all 5 pods in `opsflow-prod` returned `1/1 Running` with zero manual intervention.

```text
=== DRILL 3: PROD EC2 REBOOT ===
T3_REBOOT_START=2026-11-27T13:05:40Z
Pre-reboot:  system boot  2026-11-26 05:59
...
19:08:04 (+06) /health/ready -> HTTP 000
19:08:08 (+06) /health/ready -> HTTP 503
19:08:11 (+06) /health/ready -> HTTP 503
19:08:15 (+06) /health/ready -> HTTP 200
T3_REBOOT_READY=2026-11-27T13:08:15Z
DRILL3_EC2_REBOOT_RTO_SECONDS=155

Post-reboot: system boot  2026-11-27 13:07
k3s service: active
NAME                  STATUS   ROLES           AGE   VERSION
opsflow-prod-server   Ready    control-plane   33h   v1.37.2+k3s1
NAME                                READY   STATUS    RESTARTS        AGE
opsflow-backend-7989fdddb-88jmw     1/1     Running   1 (2m39s ago)   3h4m
opsflow-backend-7989fdddb-d75df     1/1     Running   1 (2m39s ago)   3h4m
opsflow-frontend-6b4c8c97ff-7g4wm   1/1     Running   1 (50s ago)     3h4m
opsflow-frontend-6b4c8c97ff-t582k   1/1     Running   1 (50s ago)     3h4m
opsflow-mysql-0                     1/1     Running   1 (50s ago)     4m44s
```

---

## 6. Drill 4 — Timed Rebuild via Terraform + Runbook + Backup Restore (Deferred)

* **Status:** **Deferred (Not Executed)**
* **Reason:** A destructive Terraform rebuild (`terraform apply -replace="aws_instance.prod"` or `terraform destroy && terraform apply`) destroys the PROD root EBS volume and in-cluster MySQL PVC. Because off-instance MySQL backup automation (`D5-03.1` / `#656429`) and controlled restore verification (`D5-03.2` / `#656430`) remain open at release freeze, Drill 4 was intentionally deferred to avoid irreversible loss of the live PROD database.
* **Follow-Up Action:** Execute Drill 4 once `D5-03.1` and `D5-03.2` deliver a verified off-instance `.sql.gz` backup, and append the measured full-rebuild RTO and backup-interval RPO to this document.