# Vagrantfile
IMAGE_NAME = "generic/ubuntu2204"

NODES = {
  "lb" => {
    role: "loadbalancer", 
    ip: "192.168.100.5", 
  },
  "master-1" => {
    role: "master-init", 
    ip: "192.168.100.10",
  },
  "master-2" => {
    role: "master",
    ip: "192.168.100.11",
  },
  "master-3" => {
    role: "master",      
    ip: "192.168.100.12",
  },
  "worker-1" => {
    role: "worker",
    ip: "192.168.100.20",
  },
  "worker-2" => {
    role: "worker",
    ip: "192.168.100.21",
  }
}

Vagrant.configure("2") do |config|
  config.ssh.keep_alive = true

  NODES.each do |name, opts|
    config.vm.define name do |node|
      node.vm.box = IMAGE_NAME
      node.vm.hostname = name
      node.vm.network "private_network", ip: opts[:ip]

      node.vm.synced_folder "./sync/", "/vagrant/", type: "rsync"

      node.vm.provider "libvirt" do |libvirt|
        libvirt.driver = "qemu"
        if opts[:role].start_with?("LoadBalancer")
          libvirt.cpus = 1
          libvirt.memory = 2048
        else
          libvirt.cpus = 4
          libvirt.memory = 4096
        end
      end
      
      if opts[:role] == "loadbalancer"
        node.vm.provision "shell", path: "./sync/scripts/lb.sh", privileged: true
      else
        node.vm.provision "shell", path: "./sync/scripts/common.sh", privileged: true
      end

      if opts[:role] == "master-init"
        node.vm.provision "shell", path: "./sync/scripts/master_init.sh", privileged: true
      elsif opts[:role] == "master"
        node.vm.provision "shell", privileged: true, inline: <<-SHELL
        kubeadm join 192.168.100.5:6443 --apiserver-advertise-address="#{opts[:ip]}" --token r3qvie.c3pa3pqvaya40f07 \
          --discovery-token-ca-cert-hash sha256:b18738515ceefa1f4c3b0c915c2cb9a3b3077e36de3655a8e740903d6c0c8e85 \
          --control-plane --certificate-key 9607eaba19366e7d05c3633cc11051c7826ce687b7d6ddb1caa7234951f86965
        SHELL
      elsif opts[:role] == "worker"
        node.vm.provision "shell", privileged: true, inline: <<-SHELL
        kubeadm join 192.168.100.5:6443 --apiserver-advertise-address="#{opts[:ip]}" --token r3qvie.c3pa3pqvaya40f07 \
          --discovery-token-ca-cert-hash sha256:b18738515ceefa1f4c3b0c915c2cb9a3b3077e36de3655a8e740903d6c0c8e85
        SHELL
      end
    end
  end
end 