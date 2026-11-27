# DR-4: Observability & Monitoring Architecture (Team Rigel — T04)

- **Status:** Final (Day 4 — `2026-11-26`)
- **Ticket Reference:** Story `#656416` (`D4-04`), Tasks `#656417` & `#656418`
- **Owner / Team:** Team Rigel (Mahin Ahmad Mahfuz, Md. Sabbir Ahmed, Talha Hossain Sifat)

## 1. Context
OpsFlow v1.0 runs across two Kubernetes (K3s) environments: local DEV (`opsflow-dev` on `192.168.56.56`) and AWS PROD (`opsflow-prod` on `18.119.218.191`). Team Rigel requires a Monitoring-as-Code observability stack that tracks both application and Kubernetes workload health across DEV and PROD, survives a PROD outage, adheres to zero-Helm / zero-paid-tool rules, stays within the `$10.00` AWS budget, and never exposes metrics publicly.

## 2. Decision
Team Rigel deployed **Prometheus (`v3.13.5`)** with rule-based alerting and **Grafana (`13.3.2`)** via **Docker Compose** (`monitoring/docker-compose.yml`) on the **local DEV VM (`opsflow-dev-server`, `192.168.56.56`) outside PROD**, paired with **plain Kubernetes YAML manifests** for `kube-state-metrics` (`k8s/base/kube-state-metrics.yaml`) in both clusters.

| Component | Tool & Version | Hosting Location | Provisioning Method |
|---|---|---|---|
| Metrics & Alerting | `prom/prometheus:v3.13.5` | DEV VM (`192.168.56.56:9090`) | `monitoring/prometheus/prometheus.yml` + `alerts.yml` |
| Visualization | `grafana/grafana:13.3.2` | DEV VM (`192.168.56.56:3000`) | File-based provisioning (`monitoring/grafana/provisioning/`) |
| K8s Workload Metrics | `kube-state-metrics` | `monitoring` namespace (DEV & PROD) | Plain YAML (`k8s/base/kube-state-metrics.yaml`) |
| App Metrics | `opsflow-backend` (`/metrics`) | `opsflow-dev` & `opsflow-prod` | Native `/metrics` endpoint via ClusterIP |

## 3. Labeling Strategy
Every scrape target applies mandatory identifying labels so DEV and PROD time series are cleanly separated and filterable in PromQL and Grafana:
- `team="rigel"` — applied globally and on all targets
- `env="dev"` | `env="prod"` | `env="monitoring"` — distinguishes environment
- `tier="app"` | `tier="k8s"` | `tier="platform"` — distinguishes layer

## 4. Security Model (Zero Public Metrics Exposure)
- **No public Ingress routes:** Neither Traefik Ingress (`DEV` or `PROD`) routes `/metrics`.
- **ClusterIP-only services:** Both `opsflow-backend` (`:3000`) and `kube-state-metrics` (`:8080`) remain cluster-internal `ClusterIP` Services.
- **Loopback-only forwarding & encrypted SSH tunnel:** DEV targets bind strictly to `127.0.0.1:19101` and `127.0.0.1:19102`; PROD targets bind strictly to `127.0.0.1:19201` and `127.0.0.1:19202` over an encrypted SSH tunnel through the SG-restricted SSH port on `18.119.218.191`.
- **Secret hygiene:** Grafana admin credentials live exclusively in a git-ignored `.env` file on the monitoring host (`monitoring/.env.example` is committed with placeholders only).

## 5. Consequences & Trade-Offs
- **Pros:** Monitoring stays online if PROD EC2 fails (enabling `OpsFlowTargetDown` alerts during Day 5 outage drills); `$0.00` additional AWS spend; zero PROD RAM overhead on `t3a.medium`; full reproducibility via `docker compose up -d`.
- **Trade-Offs:** Scraping PROD depends on the SSH tunnel from the DEV VM remaining active. For a long-term enterprise production system (captured in Day 5 Hardening Roadmap), this would evolve into a dedicated private monitoring host or VPC peering/VPN scrape path.
- **Image Transition Note:** PROD was initially verified while running temporary `:dev` images pending ECR promotion (`D4-02`); because Prometheus scrapes the internal Service endpoints rather than container image tags, zero monitoring configuration changes are needed once ECR `v1.0.0` rolls out.
