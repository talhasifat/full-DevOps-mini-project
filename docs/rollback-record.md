# Rollback Drill Record — Team Rigel (T04)

- **Ticket:** Task `#656427` (`D5-02.2` — Execute bad release rollback drill & write `docs/rollback-record.md`)
- **Parent Hierarchy:** Epic `#656420` (Day 5 Reliability, Resilience & Release Freeze) → Story `#656424` (`D5-02` Rolling update, scaling & rollback)
- **Date Executed:** `2026-11-27` (UTC)
- **Target Cluster & Namespace:** PROD K3s (`opsflow-prod-server`, `18.119.218.191`, namespace `opsflow-prod`)
- **Lead Engineer:** Md. Sabbir Ahmed (`SA`)
- **Team Participants:** Md. Sabbir Ahmed (`SA`), Talha Hossain Sifat (`TS`), Mahin Ahmad Mahfuz (`MA`)

---

## 1. Last Known Good Baseline (`v1.0.3`)

Prior to injecting the deliberate failure, `opsflow-prod` was running the `v1.0.3` release promoted via Jenkins Build `#85` (PR `#38`, commit `b4fb241`) with explicit zero-downtime `RollingUpdate` guards (`maxUnavailable: 0`, `maxSurge: 1`, `terminationGracePeriodSeconds: 30`, `preStop: sleep 5`):

- **Backend Image (Known Good):**
  `072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-backend:v1.0.3@sha256:b46f1c5a4bfe688df811352ff17cfd8182a30dd32008f9c52d5fcd9dfcd2ed06`
- **Frontend Image (Known Good):**
  `072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-frontend:v1.0.3@sha256:97ff36923686d5b4faf7663ffc69ba93e24c05e8b05cbfe4ed9e1499aeeaa65b`
- **Healthy Workload State:** `2/2` `opsflow-backend` (`opsflow-backend-7989fdddb-88jmw`, `opsflow-backend-7989fdddb-d75df`), `2/2` `opsflow-frontend` (`opsflow-frontend-6b4c8c97ff-7g4wm`, `opsflow-frontend-6b4c8c97ff-t582k`), and `1/1` `opsflow-mysql-0` (`24h` uptime, `0` restarts, EBS-backed PVC untouched).

---

## 2. Primary Bad Release Drill (`opsflow-backend` in `opsflow-prod`)

### 2.1 Measured Timings Summary

| Metric | Value | Notes |
|---|---|---|
| **Fault Injected (`T_BAD_START`)** | `2026-11-27T12:10:27Z` | Set `deployment/opsflow-backend` image to `:bad-v9.9.9` (Revision `14`) |
| **Failure Detected (`T_DETECTED`)** | `2026-11-27T12:10:53Z` | `kubectl rollout status --timeout=25s` failed; surge pod in `ImagePullBackOff` |
| **Time to Detect (`TTD`)** | **`26s`** | First `ImagePullBackOff` event fired within `2s`; automated rollout check timed out at `26s` |
| **Rollback Initiated (`T_ROLLBACK_START`)** | `2026-11-27T12:13:20Z` | Executed `kubectl rollout undo deployment/opsflow-backend -n opsflow-prod` |
| **Rollback Completed (`T_ROLLBACK_DONE`)** | `2026-11-27T12:13:20Z` | `deployment "opsflow-backend" successfully rolled out` (Revision `15`) |
| **Time to Recover (`TTR`)** | **`< 1s` (`0s` delta)** | Both `v1.0.3` backend pods remained `1/1 Running` throughout (`maxUnavailable: 0`) |
| **Total Drill Window** | `173s` (`2m 53s`) | `12:10:27Z` → `12:13:20Z` |
| **User Request Impact (Continuous Poll)** | **`0` failed requests** | `SUMMARY: total=384 failed=0` across `/api/version`, `/health/ready`, and `/` (`1,152/1,152` HTTP `200`) |

### 2.2 Failure Injection & Detection Evidence

```text
=== STEP 2: BAD RELEASE INJECTION ===
T_BAD_START=2026-11-27T12:10:27Z
deployment.apps/opsflow-backend image updated
deployment.apps/opsflow-backend annotated
Waiting for deployment "opsflow-backend" rollout to finish: 1 out of 2 new replicas have been updated...
error: timed out waiting for the condition
T_DETECTED=2026-11-27T12:10:53Z
TTD_SECONDS=26

NAME                                READY   STATUS             RESTARTS   AGE    IP           NODE
opsflow-backend-67d5597f6d-v5pn4    0/1     ImagePullBackOff   0          26s    10.42.0.64   opsflow-prod-server
opsflow-backend-7989fdddb-88jmw     1/1     Running            0          126m   10.42.0.56   opsflow-prod-server
opsflow-backend-7989fdddb-d75df     1/1     Running            0          126m   10.42.0.59   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-7g4wm   1/1     Running            0          126m   10.42.0.58   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-t582k   1/1     Running            0          126m   10.42.0.57   opsflow-prod-server
opsflow-mysql-0                     1/1     Running            0          24h    10.42.0.33   opsflow-prod-server
```

**Kubernetes Failure Events Observed:**
```text
26s  Normal   Scheduled          pod/opsflow-backend-67d5597f6d-v5pn4    Successfully assigned opsflow-prod/opsflow-backend-67d5597f6d-v5pn4 to opsflow-prod-server
26s  Normal   ScalingReplicaSet  deployment/opsflow-backend              Scaled up replica set opsflow-backend-67d5597f6d from 0 to 1
24s  Normal   BackOff            pod/opsflow-backend-67d5597f6d-v5pn4    Back-off pulling image "072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-backend:bad-v9.9.9"
24s  Warning  Failed             pod/opsflow-backend-67d5597f6d-v5pn4    Error: ImagePullBackOff
11s  Warning  Failed             pod/opsflow-backend-67d5597f6d-v5pn4    Failed to pull image ".../opsflow-rigel-backend:bad-v9.9.9": rpc error: code = NotFound ... not found
11s  Warning  Failed             pod/opsflow-backend-67d5597f6d-v5pn4    Error: ErrImagePull
```

### 2.3 Rollback Execution, Rollout History & Post-Rollback Verification

```text
=== STEP 3: ROLLBACK TO LAST KNOWN GOOD (v1.0.3) ===
T_ROLLBACK_START=2026-11-27T12:13:20Z
deployment.apps/opsflow-backend rolled back
deployment "opsflow-backend" successfully rolled out
T_ROLLBACK_DONE=2026-11-27T12:13:20Z
TTR_SECONDS=0

--- Post-Rollback Verification ---
Restored backend image: 072262450408.dkr.ecr.us-east-2.amazonaws.com/opsflow-rigel-backend:v1.0.3@sha256:b46f1c5a4bfe688df811352ff17cfd8182a30dd32008f9c52d5fcd9dfcd2ed06

deployment.apps/opsflow-backend
REVISION  CHANGE-CAUSE
3         <none>
4         <none>
5         <none>
8         <none>
9         <none>
10        <none>
11        <none>
12        <none>
14        RM-656427 deliberate bad release (:bad-v9.9.9)
15        <none>

NAME                                READY   STATUS    RESTARTS   AGE    IP           NODE
opsflow-backend-7989fdddb-88jmw     1/1     Running   0          129m   10.42.0.56   opsflow-prod-server
opsflow-backend-7989fdddb-d75df     1/1     Running   0          128m   10.42.0.59   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-7g4wm   1/1     Running   0          129m   10.42.0.58   opsflow-prod-server
opsflow-frontend-6b4c8c97ff-t582k   1/1     Running   0          129m   10.42.0.57   opsflow-prod-server
opsflow-mysql-0                     1/1     Running   0          24h    10.42.0.33   opsflow-prod-server

/api/version -> HTTP 200
/health/ready -> HTTP 200
/ -> HTTP 200

--- Continuous Poll Summary ---
SUMMARY: total=384 failed=0
```

---

## 3. Team Hands-On Rollback Practice Log (All 3 Engineers)

All three Team Rigel engineers independently executed the full bad-release → detection timeout → `kubectl rollout undo` → `kubectl rollout history` verification cycle against `opsflow-prod` (`18.119.218.191`), using `deployment/opsflow-frontend` (`frontend=opsflow-rigel-frontend:bad-practice`) without disrupting the two live `v1.0.3` replicas or `opsflow-mysql-0`:

| Engineer | Target Deployment & Namespace | Execution Timestamp (UTC) | Failing Surge Pod Observed | Rollout Revisions (Bad → Rolled Back) | Result |
|---|---|---|---|---|---|
| **Md. Sabbir Ahmed (`SA`)** | `opsflow-backend` & `opsflow-frontend` (`opsflow-prod`) | `2026-11-27T12:10:27Z` (backend)<br>`2026-11-27T12:19:00Z` (frontend) | `opsflow-backend-67d5597f6d-v5pn4`<br>`opsflow-frontend-7bccc9548c-hnbkg` | Backend: `14` → `15`<br>Frontend: `11` → `12` | Passed — verified `5/5` PROD pods `1/1 Running` and `0` failed poll requests |
| **Talha Hossain Sifat (`TS`)** | `opsflow-frontend` (`opsflow-prod`) | `2026-11-27T12:21:52Z` | `opsflow-frontend-7bccc9548c-bl9wp` (`10.42.0.67`, `ImagePullBackOff`) | Frontend: `15` → `16` | Passed — `15s` rollout timeout caught fault; `rollout undo` converged cleanly and terminated bad pod |
| **Mahin Ahmad Mahfuz (`MA`)** | `opsflow-frontend` (`opsflow-prod`) | `2026-11-27T12:24:04Z` | `opsflow-frontend-7bccc9548c-dggd4` (`10.42.0.68`, `ImagePullBackOff`) | Frontend: `17` → `18` | Passed — `15s` rollout timeout caught fault; `rollout undo` converged cleanly and terminated bad pod |

### Final Frontend Rollout History (Post All 3 Practice Runs)

```text
deployment.apps/opsflow-frontend
REVISION  CHANGE-CAUSE
4         <none>
5         <none>
6         <none>
7         <none>
8         <none>
9         <none>
17        <none>
18        <none>
```

---

## 4. Observations, Guardrails & Lessons Learned

1. **Zero-downtime protection held under bad releases:** Because `maxUnavailable: 0` and `maxSurge: 1` were enforced in `k8s/base/backend.yaml` and `k8s/base/frontend.yaml`, Kubernetes refused to terminate healthy `v1.0.3` replicas when the surge pod entered `ImagePullBackOff`. Live endpoints served `1,152/1,152` HTTP `200` responses (`failed=0`) throughout the drill, and `kubectl rollout undo` converged in `<1s`.
2. **Stateful isolation preserved:** `opsflow-mysql-0` remained `1/1 Running` (`24h` uptime, `0` restarts) with its `1Gi` EBS-backed PVC completely untouched across all four rollback cycles.
3. **Post-rollback GitOps / `kubectl apply` reconciliation note:** `kubectl rollout undo` emitted a standard warning that rolling back does not update the `kubectl.kubernetes.io/last-applied-configuration` annotation on manifests managed by `kubectl apply`. In real incident recovery, immediately follow an emergency `kubectl rollout undo` by reverting the bad commit/tag in Git and re-running the approved Jenkins release pipeline so declarative Git state and live cluster annotations stay aligned.
4. **Explicit change-cause annotations improve auditability:** Annotating deployments with `kubernetes.io/change-cause` (as done on backend Revision `14`) makes `kubectl rollout history` immediately readable during high-pressure incident response.