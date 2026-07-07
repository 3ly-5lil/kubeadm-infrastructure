#!/usr/bin/env bash

set -euox pipefail

# Control-plane endpoint (IP or DNS name) for the cluster.
# If not set, kubeadm will use the node's IP.
# This is only relevant for HA clusters with multiple control-plane nodes.

# The load balancer that will be used to access the Kubernetes API server fot HA.
CONTROL_PLANE_ENDPOINT="192.168.100.10"

log() { echo -e "\n>>> $*\n"; }

# bash ./common.sh
# ---------------------------------------------------------------------------
# Pull control-plane images
# ---------------------------------------------------------------------------
# log "Pre-pulling control-plane images"
# sudo kubeadm config images pull

log "Importing local control-plane images"
gzip -d /local_share/k8s-images.tar.gz
sudo ctr -n k8s.io images import /local_share/k8s-images.tar

# ---------------------------------------------------------------------------
# kubeadm init
# ---------------------------------------------------------------------------
log "Running kubeadm init"

mkdir -p /etc/kubernetes/
sudo tee /etc/kubernetes/resolv.conf << EOF
nameserver ${CONTROL_PLANE_ENDPOINT}
nameserver 8.8.8.8
EOF

sudo kubeadm init \
  --config=/local_share/kubeadm-config.yaml \
  --v=10 \
  | sudo tee ./kubeadm-init.log

  # --pod-network-cidr="172.16.0.0/16" \
  # --image-repository registry.k8s.io \
  # --control-plane-endpoint="${CONTROL_PLANE_ENDPOINT}" \
  # --apiserver-advertise-address="${CONTROL_PLANE_ENDPOINT}" \

# ---------------------------------------------------------------------------
# kubectl access for the current user
# ---------------------------------------------------------------------------
log "Configuring kubectl access"

mkdir -p "$HOME/.kube"
sudo cp -i /etc/kubernetes/admin.conf "$HOME/.kube/config"
sudo chown "$(id -u)":"$(id -g)" "$HOME/.kube/config"

# ---------------------------------------------------------------------------
# Install Calico CNI, patched to match 172.16.0.0/16
# ---------------------------------------------------------------------------

# Verify the substitution actually landed before applying

kubectl create -f /local_share/calico.yaml

# ---------------------------------------------------------------------------
# Get nodes Ready
# ---------------------------------------------------------------------------
kubectl get nodes
kubectl get pods -A

# ---------------------------------------------------------------------------
# Remove control-plane taint (single-node only — allows workload scheduling)
# ---------------------------------------------------------------------------
# log "Removing control-plane taint (single-node setup)"

# kubectl taint nodes --all node-role.kubernetes.io/control-plane- || true

log "Done. Control-plane node setup complete."
echo "Join token / certificate-key for adding nodes: see ./kubeadm-init.log"
tail -n 20 ./kubeadm-init.log