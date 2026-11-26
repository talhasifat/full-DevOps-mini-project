#!/usr/bin/env bash
set -euxo pipefail

exec > >(tee -a /var/log/opsflow-bootstrap.log) 2>&1
export DEBIAN_FRONTEND=noninteractive

echo "=== [$(date -u '+%Y-%m-%d %H:%M:%S UTC')] Starting OpsFlow PROD K3s bootstrap ==="

hostnamectl set-hostname opsflow-prod-server

apt-get update -y
apt-get install -y --no-install-recommends \
  ca-certificates \
  curl \
  gnupg \
  jq \
  unzip

# Install single-node K3s (systemd service enabled by default for reboot auto-recovery)
curl -sfL https://get.k3s.io | \
  INSTALL_K3S_EXEC="server --node-name=opsflow-prod-server --write-kubeconfig-mode=600" \
  sh -

systemctl enable k3s
systemctl is-active k3s

# Wait until K3s node reports Ready
for i in $(seq 1 30); do
  if /usr/local/bin/k3s kubectl get nodes 2>/dev/null | grep -q " Ready "; then
    break
  fi
  sleep 5
done

/usr/local/bin/k3s kubectl get nodes -o wide
echo "=== [$(date -u '+%Y-%m-%d %H:%M:%S UTC')] OpsFlow PROD K3s bootstrap complete ==="