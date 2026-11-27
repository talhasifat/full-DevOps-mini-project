#!/usr/bin/env bash
set -euo pipefail

# Sets up every loopback scrape target Prometheus needs on the DEV monitoring VM:
#
#   DEV  (local k3s on this VM)
#     127.0.0.1:19101  opsflow-backend /metrics      (opsflow-app-dev)
#     127.0.0.1:19102  kube-state-metrics /metrics   (k8s-workloads-dev)
#
#   PROD (EC2 18.119.218.191, encrypted loopback-only path)
#     127.0.0.1:19201  opsflow-backend /metrics      (opsflow-app-prod)
#     127.0.0.1:19202  kube-state-metrics /metrics   (k8s-workloads-prod)
#
# DEV uses (checked in order):
#   1. DEV kubeconfig at ~/.kube/config (or $DEV_KUBECONFIG)
#   2. local k3s: `sudo k3s kubectl`
#
# PROD supports two authentication methods (checked in order):
#   1. PROD kubeconfig at ~/.kube/prod-config (or $PROD_KUBECONFIG)
#   2. PROD EC2 SSH key at ~/.ssh/nexora-rigel-prod (or $PROD_SSH_KEY)
#
# Each environment is checked and (re)started independently, so a DEV problem
# never blocks PROD and vice versa. Pass --force to recreate healthy forwards.

FORCE="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
KSM_MANIFEST="${REPO_ROOT}/k8s/base/kube-state-metrics.yaml"

# --- DEV settings -----------------------------------------------------------
DEV_KUBECONFIG="${DEV_KUBECONFIG:-$HOME/.kube/config}"
DEV_NAMESPACE="${DEV_NAMESPACE:-opsflow-dev}"

# --- PROD settings ----------------------------------------------------------
PROD_HOST="${PROD_HOST:-18.119.218.191}"
PROD_SSH_USER="${PROD_SSH_USER:-ubuntu}"
PROD_SSH_KEY="${PROD_SSH_KEY:-$HOME/.ssh/nexora-rigel-prod}"
PROD_KUBECONFIG="${PROD_KUBECONFIG:-$HOME/.kube/prod-config}"
SSH_CTL_PATH="/tmp/ssh-prod-ctrl-%r@%h:%p"

port_ok() { curl -sf "http://127.0.0.1:$1/metrics" >/dev/null 2>&1; }

###############################################################################
# DEV (local cluster)
###############################################################################

# Runs kubectl against the local DEV cluster: kubeconfig if present, else k3s.
dev_kubectl() {
  if [[ -f "$DEV_KUBECONFIG" ]]; then
    kubectl --kubeconfig "$DEV_KUBECONFIG" "$@"
  else
    sudo k3s kubectl "$@"
  fi
}

ensure_kube_state_metrics_dev() {
  if ! dev_kubectl -n monitoring get deploy kube-state-metrics >/dev/null 2>&1; then
    echo "Deploying kube-state-metrics to DEV cluster..."
    dev_kubectl apply -f "$KSM_MANIFEST"
  fi
  dev_kubectl -n monitoring rollout status deploy/kube-state-metrics --timeout=120s
}

start_port_forwards_dev() {
  pkill -f "port-forward.*19101:3000" 2>/dev/null || true
  pkill -f "port-forward.*19102:8080" 2>/dev/null || true

  if [[ -f "$DEV_KUBECONFIG" ]]; then
    nohup kubectl --kubeconfig "$DEV_KUBECONFIG" -n "$DEV_NAMESPACE" port-forward svc/opsflow-backend 19101:3000 --address=127.0.0.1 >/tmp/pf-dev-app.log 2>&1 &
    nohup kubectl --kubeconfig "$DEV_KUBECONFIG" -n monitoring port-forward svc/kube-state-metrics 19102:8080 --address=127.0.0.1 >/tmp/pf-dev-ksm.log 2>&1 &
  else
    nohup sudo k3s kubectl -n "$DEV_NAMESPACE" port-forward svc/opsflow-backend 19101:3000 --address=127.0.0.1 >/tmp/pf-dev-app.log 2>&1 &
    nohup sudo k3s kubectl -n monitoring port-forward svc/kube-state-metrics 19102:8080 --address=127.0.0.1 >/tmp/pf-dev-ksm.log 2>&1 &
  fi
}

setup_dev() {
  if [[ "$FORCE" != "--force" ]] && port_ok 19101 && port_ok 19102; then
    echo "DEV scrape forwards (127.0.0.1:19101 and 127.0.0.1:19102) are already UP and healthy."
    return 0
  fi

  if [[ -f "$DEV_KUBECONFIG" ]]; then
    echo "Using DEV kubeconfig: $DEV_KUBECONFIG"
  else
    echo "Using local k3s for DEV (no kubeconfig at $DEV_KUBECONFIG)"
  fi
  ensure_kube_state_metrics_dev
  start_port_forwards_dev

  sleep 2
  echo "=== Verifying DEV scrape ports on 127.0.0.1 ==="
  local rc=0
  if port_ok 19101; then echo "127.0.0.1:19101 (DEV backend /metrics) -> OK"; else echo "127.0.0.1:19101 (DEV backend /metrics) -> FAILED (see /tmp/pf-dev-app.log)"; rc=1; fi
  if port_ok 19102; then echo "127.0.0.1:19102 (DEV kube-state-metrics) -> OK"; else echo "127.0.0.1:19102 (DEV kube-state-metrics) -> FAILED (see /tmp/pf-dev-ksm.log)"; rc=1; fi
  return "$rc"
}

###############################################################################
# PROD (remote cluster)
###############################################################################

ensure_kube_state_metrics_via_kubeconfig() {
  local kc="$1"
  if ! kubectl --kubeconfig "$kc" -n monitoring get deploy kube-state-metrics >/dev/null 2>&1; then
    echo "Deploying kube-state-metrics to PROD cluster..."
    kubectl --kubeconfig "$kc" apply -f "$KSM_MANIFEST"
  fi
  kubectl --kubeconfig "$kc" -n monitoring rollout status deploy/kube-state-metrics --timeout=120s
}

start_port_forwards_via_kubeconfig() {
  local kc="$1"
  pkill -f "port-forward.*19201:3000" 2>/dev/null || true
  pkill -f "port-forward.*19202:8080" 2>/dev/null || true

  nohup kubectl --kubeconfig "$kc" -n opsflow-prod port-forward svc/opsflow-backend 19201:3000 --address=127.0.0.1 >/tmp/pf-prod-app.log 2>&1 &
  nohup kubectl --kubeconfig "$kc" -n monitoring port-forward svc/kube-state-metrics 19202:8080 --address=127.0.0.1 >/tmp/pf-prod-ksm.log 2>&1 &
}

start_tunnel_via_ssh() {
  local key="$1"
  chmod 600 "$key"

  local ssh_opts=(
    -i "$key"
    -o StrictHostKeyChecking=accept-new
    -o ControlMaster=auto
    -o "ControlPath=${SSH_CTL_PATH}"
    -o ControlPersist=5m
    -o ServerAliveInterval=30
    -o ServerAliveCountMax=3
  )

  echo "Ensuring kube-state-metrics & loopback port-forwards are running on PROD (${PROD_HOST})..."
  scp "${ssh_opts[@]}" "$KSM_MANIFEST" "${PROD_SSH_USER}@${PROD_HOST}:/tmp/kube-state-metrics.yaml" >/dev/null

  ssh "${ssh_opts[@]}" "${PROD_SSH_USER}@${PROD_HOST}" bash -s <<'REMOTE'
set -euo pipefail
if ! sudo k3s kubectl -n monitoring get deploy kube-state-metrics >/dev/null 2>&1; then
  sudo k3s kubectl apply -f /tmp/kube-state-metrics.yaml
fi
sudo k3s kubectl -n monitoring rollout status deploy/kube-state-metrics --timeout=120s
if ! curl -sf http://127.0.0.1:19201/metrics >/dev/null 2>&1; then
  sudo pkill -f "port-forward.*19201:3000" 2>/dev/null || true
  nohup sudo k3s kubectl -n opsflow-prod port-forward svc/opsflow-backend 19201:3000 --address=127.0.0.1 >/tmp/pf-prod-app.log 2>&1 &
fi
if ! curl -sf http://127.0.0.1:19202/metrics >/dev/null 2>&1; then
  sudo pkill -f "port-forward.*19202:8080" 2>/dev/null || true
  nohup sudo k3s kubectl -n monitoring port-forward svc/kube-state-metrics 19202:8080 --address=127.0.0.1 >/tmp/pf-prod-ksm.log 2>&1 &
fi
sleep 2
REMOTE

  pkill -f "ssh.*19201:127.0.0.1:19201.*${PROD_HOST}" 2>/dev/null || true
  ssh "${ssh_opts[@]}" -o ExitOnForwardFailure=yes -N -f \
    -L 127.0.0.1:19201:127.0.0.1:19201 \
    -L 127.0.0.1:19202:127.0.0.1:19202 \
    "${PROD_SSH_USER}@${PROD_HOST}"
}

setup_prod() {
  if [[ "$FORCE" != "--force" ]] && port_ok 19201 && port_ok 19202; then
    echo "PROD scrape forwards (127.0.0.1:19201 and 127.0.0.1:19202) are already UP and healthy."
    return 0
  fi

  if [[ -f "$PROD_KUBECONFIG" ]]; then
    echo "Using PROD kubeconfig: $PROD_KUBECONFIG"
    ensure_kube_state_metrics_via_kubeconfig "$PROD_KUBECONFIG"
    start_port_forwards_via_kubeconfig "$PROD_KUBECONFIG"
  elif [[ -f "$PROD_SSH_KEY" ]]; then
    echo "Using PROD SSH key: $PROD_SSH_KEY"
    start_tunnel_via_ssh "$PROD_SSH_KEY"
  else
    echo "ERROR: Neither PROD kubeconfig ($PROD_KUBECONFIG) nor PROD SSH key ($PROD_SSH_KEY) was found."
    echo "Place one of them on this VM (chmod 600) and re-run: bash $0"
    return 1
  fi

  sleep 2
  echo "=== Verifying PROD scrape ports on 127.0.0.1 ==="
  local rc=0
  if port_ok 19201; then echo "127.0.0.1:19201 (PROD backend /metrics) -> OK"; else echo "127.0.0.1:19201 (PROD backend /metrics) -> FAILED (see /tmp/pf-prod-app.log)"; rc=1; fi
  if port_ok 19202; then echo "127.0.0.1:19202 (PROD kube-state-metrics) -> OK"; else echo "127.0.0.1:19202 (PROD kube-state-metrics) -> FAILED (see /tmp/pf-prod-ksm.log)"; rc=1; fi
  return "$rc"
}

###############################################################################
# Main: run both environments independently, report overall status
###############################################################################

overall=0

echo "##### DEV #####"
setup_dev || { echo "DEV setup had errors."; overall=1; }

echo
echo "##### PROD #####"
setup_prod || { echo "PROD setup had errors."; overall=1; }

exit "$overall"
