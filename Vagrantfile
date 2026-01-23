Vagrant.configure("2") do |config|
    # Use an official Ubuntu 22.04 LTS box from Vagrant Cloud
    config.vm.box = "ubuntu/jammy64"

    config.ssh.insert_key = false
    
    base_ip = "192.168.56."
    machines = {
        "app"           => {ip: base_ip + "121", memory: 2048, cpus: 2},
        "web1"          => {ip: base_ip + "122", memory: 1024, cpus: 1},
        "web2"          => {ip: base_ip + "123", memory: 1024, cpus: 1},
        "loadbalancer"  => {ip: base_ip + "124", memory: 1024, cpus: 1},
        "ci"            => {ip: base_ip + "125", memory: 2048, cpus: 1},
        "monitoring"    => {ip: base_ip + "126", memory: 8192, cpus: 4},
    }

    machines.each do |name, cfg|
        config.vm.define name do |vm|
            vm.vm.hostname = name
            vm.vm.network "private_network", ip: cfg[:ip]
            vm.vm.provider "virtualbox" do |vb|
                vb.memory = cfg[:memory]
                vb.cpus = cfg[:cpus]
            end

            # Disable synced folders
            vm.vm.synced_folder ".", "/vagrant", disabled: true

            # forward ports
            if name == "loadbalancer"
                vm.vm.network "forwarded_port", guest: 80, host: 8080
            end
            if name == "ci"
                vm.vm.network "forwarded_port", guest: 8080, host: 8081
            end
            if name == "monitoring"
                vm.vm.network "forwarded_port", guest: 9090, host: 9090 # Prometheus
                vm.vm.network "forwarded_port", guest: 3000, host: 3000 # Grafana
                vm.vm.network "forwarded_port", guest: 5601, host: 5601 # Kibana
                vm.vm.network "forwarded_port", guest: 9200, host: 9200 # Elasticsearch
                vm.vm.network "forwarded_port", guest: 9093, host: 9093 # Alertmanager
            end
        end
    end
end