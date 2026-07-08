#!/bin/bash
set -euxo pipefail

# --- Install docker ---
sudo tar -xzf /vagrant/sources/docker-29.6.1.tgz
sudo mv docker/* /usr/local/bin/
sudo cp /vagrant/services/{docker.service,containerd.service,docker.socket} /etc/systemd/system/
sudo systemctl daemon-reload

sudo groupadd docker
sudo usermod -aG docker $USER

sudo systemctl enable --now containerd.service docker.socket docker.service

# --- Loading nginx image ---
gzip -dc /vagrant/lb/nginx-stable.tar.gz | docker load

# --- Running the container ---

sudo docker run -d \
  --name k8s-lb \
  --restart unless-stopped \
  --network host \
  -v /vagrant/lb/k8s-lb.conf:/etc/nginx/nginx.conf:ro \
  nginx:stable

# --- Done ---