#!/usr/bin/env bash

set -euox pipefail

# Control-plane endpoint (IP or DNS name) for the cluster.
# If not set, kubeadm will use the node's IP.
# This is only relevant for HA clusters with multiple control-plane nodes.

# The load balancer that will be used to access the Kubernetes API server fot HA.
CONTROL_PLANE_ENDPOINT="192.168.100.5"

log() { echo -e "\n>>> $*\n"; }

# ---------------------------------------------------------------------------
# kubeadm init
# ---------------------------------------------------------------------------
log "Running kubeadm init"

sudo kubeadm init \
  --config=/vagrant/configs/kubeadm-config.yaml \
  --upload-certs \
  --v=10 \
  | sudo tee ./kubeadm-init.log

# ---------------------------------------------------------------------------
# Install Calico CNI, patched to match 172.16.0.0/16
# ---------------------------------------------------------------------------

# Verify the substitution actually landed before applying

kubectl create -f /vagrant/configs/calico.yaml

# ---------------------------------------------------------------------------
# Install and configure kubectl access for the vagrant user
# ---------------------------------------------------------------------------
log "Configuring kubectl access"
sudo install -o root -g root -m 0755 /vagrant/sources/kubectl /usr/local/bin/kubectl

# mkdir ".kube"
# sudo cp -i /etc/kubernetes/admin.conf ".kube/config"
# sudo chown "$(id -u)":"$(id -g)" ".kube/config"

mkdir -p /home/vagrant/.kube
cp /etc/kubernetes/admin.conf /home/vagrant/.kube/config
chown -R vagrant:vagrant /home/vagrant/.kube
# ---------------------------------------------------------------------------
# Get nodes Ready
# ---------------------------------------------------------------------------

sudo install -o root -g root -m 0755 /vagrant/sources/kubectl /usr/local/bin/kubectl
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