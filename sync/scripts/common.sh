#!/bin/bash
set -euxo pipefail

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
cat <<-EOF | sudo tee /etc/sysctl.d/k8s.conf
	net.bridge.bridge-nf-call-iptables = 1
	net.ipv4.ip_forward = 1
	net.bridge.bridge-nf-call-ip6tables = 1
EOF

sudo sysctl --system

# --- Install docker ---
log "Installing docker and configuring containerd"
sudo cp /local_share/sources/docker/* /usr/local/bin/
sudo cp /local_share/systemd/{docker.service,containerd.service,docker.socket} /etc/systemd/system/
sudo systemctl daemon-reload

sudo groupadd docker
sudo usermod -aG docker $USER

sudo systemctl enable --now containerd.service docker.socket docker.service

# --- Configure containerd ---
log "Configuring containerd"
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml

# Enable systemd cgroup driver
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl restart containerd

# --- Install CNI plugins ---
log "Installing CNI plugins"
sudo mkdir -p "/opt/cni/bin"
sudo cp /local_share/sources/cni-plugins/* /opt/cni/bin/

# --- Config crictl to communicate with cri-dockerd ---
log "Installing cri-tools"
sudo cp /local_share/sources/cri-tools/* /usr/local/bin/

cat <<EOF | sudo tee /etc/crictl.yaml
runtime-endpoint: unix:///run/containerd/containerd.sock
image-endpoint: unix:///run/containerd/containerd.sock
timeout: 10
EOF

# --- Install kubeadm, kubelet, kubectl ---
log "Installing kubeadm, kubelet, kubectl"
sudo cp /local_share/sources/{kubeadm,kubelet} /usr/local/bin/ 
sudo cp /local_share/systemd/kubelet.service /etc/systemd/system/

sudo mkdir -p /etc/systemd/system/kubelet.service.d 
sudo cp /local_share/systemd/10-kubeadm.conf /etc/systemd/system/kubelet.service.d/10-kubeadm.conf

sudo systemctl daemon-reload
sudo systemctl enable --now kubelet

sudo install -o root -g root -m 0755 /local_share/sources/kubectl /usr/local/bin/kubectl

log "Setup complete."