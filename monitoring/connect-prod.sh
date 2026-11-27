#!/usr/bin/env bash
set -euo pipefail

# Connects the DEV monitoring VM to PROD EC2 (18.119.218.191) over an encrypted
# loopback-only path so Prometheus can scrape 127.0.0.1:19201 and 127.0.0.1:19202.
#
# Supports two authentication methods (checked in order):
#   1. PROD kubeconfig at ~/.kube/prod-config (or $PROD_KUBECONFIG)
#   2. PROD EC2 SSH key at ~/.ssh/nexora-rigel-prod (or $PROD_SSH_KEY)
#
# Pass --force to recreate already-healthy forwards.

FORCE="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROD_HOST="${PROD_HOST:-18.119.218.191}"
PROD_SSH_USER="${PROD_SSH_USER:-ubuntu}"
PROD_SSH_KEY="${PROD_SSH_KEY:-$HOME/.ssh/nexora-rigel-prod}"
PROD_KUBECONFIG="${PROD_KUBECONFIG:-$HOME/.kube/prod-config}"
KSM_MANIFEST="${REPO_ROOT}/k8s/base/kube-state-metrics.yaml"
SSH_CTL_PATH="/tmp/ssh-prod-ctrl-%r@%h:%p"

if [[ "$FORCE" != "--force" ]] && curl -sf http://127.0.0.1:19201/metrics >/dev/null 2>&1 && curl -sf http://127.0.0.1:19202/metrics >/dev/null 2>&1; then
  echo "PROD scrape forwards (127.0.0.1:19201 and 127.0.0.1:19202) are already UP and healthy."
  echo "(Run with --force to restart them.)"
  exit 0
fi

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
  exit 1
fi

sleep 2
echo "=== Verifying PROD scrape ports on 127.0.0.1 ==="
curl -sf http://127.0.0.1:19201/metrics >/dev/null && echo "127.0.0.1:19201 (PROD backend /metrics) -> OK"
curl -sf http://127.0.0.1:19202/metrics >/dev/null && echo "127.0.0.1:19202 (PROD kube-state-metrics) -> OK"
