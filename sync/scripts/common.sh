#!/bin/bash
set -euxo pipefail

CONTROL_PLANE_ENDPOINT="192.168.100.5"
log() { echo -e "\n>>> $*\n"; }

# --- Disable swap (kubeadm preflight requirement) ---
log "Disabling swap"
sudo swapoff -a
sudo sed -i '/swap/d' /etc/fstab

# --- Kernel modules + sysctl for pod networking ---
log "Loading kernel modules"
sudo modprobe overlay
sudo modprobe br_netfilter

log "Configuring sysctl"
sudo cp /vagrant/configs/k8s.conf /etc/sysctl.d/
sudo sysctl --system

# --- Install docker ---
log "Installing docker and configuring containerd"
sudo tar -xzf /vagrant/sources/docker-29.6.1.tgz
sudo mv docker/* /usr/local/bin/
sudo cp /vagrant/services/{docker.service,containerd.service,docker.socket} /etc/systemd/system/
sudo systemctl daemon-reload

sudo groupadd docker
sudo usermod -aG docker $USER

sudo systemctl enable --now containerd.service docker.socket docker.service

# --- Configure containerd ---
log "Configuring containerd"
sudo mkdir -p /etc/containerd
sudo mv /vagrant/configs/config.toml /etc/containerd/config.toml
sudo systemctl restart containerd

# --- Install CNI plugins ---
log "Installing CNI plugins"
sudo mkdir -p "/opt/cni/bin"
sudo tar -xzf /vagrant/sources/cni-plugins-linux-amd64-v1.3.0.tgz -C /opt/cni/bin/

# --- Config crictl to communicate with cri-dockerd ---
log "Installing cri-tools"
sudo tar -xzf /vagrant/sources/crictl-v1.31.0-linux-amd64.tar.gz -C /usr/local/bin/

sudo cp /vagrant/configs/crictl.yaml /etc/

# --- Install kubeadm, kubelet, kubectl ---
log "Installing kubeadm, kubelet, kubectl"
sudo cp /vagrant/sources/{kubeadm,kubelet} /usr/local/bin/ 
sudo cp /vagrant/services/kubelet.service /etc/systemd/system/

sudo mkdir -p /etc/systemd/system/kubelet.service.d 
sudo cp /vagrant/services/10-kubeadm.conf /etc/systemd/system/kubelet.service.d/10-kubeadm.conf

sudo systemctl daemon-reload
sudo systemctl enable --now kubelet

# --- Loading local k8s images ---
log "Importing k8s images"
gzip -d /vagrant/configs/k8s-images.tar.gz
sudo ctr -n k8s.io images import /vagrant/configs/k8s-images.tar

mkdir -p /etc/kubernetes/
sudo tee /etc/kubernetes/resolv.conf <<EOF
nameserver ${CONTROL_PLANE_ENDPOINT}
nameserver 8.8.8.8
EOF

log "Setup complete."

