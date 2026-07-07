# Vagrantfile
IMAGE_NAME = "generic/ubuntu2204"

NODES = {
  "lb" => {role: "LoadBalancer-NGINX", ip: "192.168.100.1", files: ["./sync/nginx.conf", "sync/nginx-1.30.3.tar.gz"]},
  "master-1" => {role: "master-init", ip: "192.168.100.10"},
  "master-2" => {role: "master",      ip: "192.168.100.11"},
  "master-3" => {role: "master",      ip: "192.168.100.12"},
  "worker-1" => {role: "worker",      ip: "192.168.100.20"},
  "worker-2" => {role: "worker",      ip: "192.168.100.21"},
}

Vagrant.configure("2") do |config|
  config.ssh.keep_alive = true

  NODES.each do |name, opts|
    config.vm.define name do |node|
      node.vm.box = IMAGE_NAME
      node.vm.hostname = name
      node.vm.network "private_network", ip: opts[:ip]

      config.vm.synced_folder "./sync", "/local_share", type: "rsync"

      node.vm.provider "libvirt" do |libvirt|
        libvirt.driver = "qemu"
        libvirt.cpus = 4
        libvirt.memory = 4096  
        libvirt.disk_bus = "virtio"
        libvirt.disk_driver :cache => "writeback"
      end

      node.vm.provision "shell", inline: "bash /local_share/scripts/common.sh"

      if opts[:role] == "master-init"
        node.vm.provision "shell", inline: "bash /local_share/scripts/master_init.sh"
      end
    end
  end
end 