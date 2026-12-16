
Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-24.04"
  config.vm.hostname = "ubuntu-server"

  # Disque principal de 50 Go
  config.vm.disk :disk, size: "50GB", primary: true

  config.vm.provider "vmware_desktop" do |vmware|
    vmware.vmx["memsize"] = "6144"
    vmware.vmx["numvcpus"] = "2"
    vmware.linked_clone = false
  end
end
