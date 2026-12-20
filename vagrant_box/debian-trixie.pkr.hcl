
// Install Packer plugins frm hashi repo.
// qemu for virtualization
// vagrant to create the .box file for vagrantfile. 

packer {
	required_plugins {
		qemu = {
			version = ">= 1.1.0"
			source  = "github.com/hashicorp/qemu"
		}
		vagrant = {
			version = "~> 1"
			source = "github.com/hashicorp/vagrant"
		}
	}
}


// Define virtualization params
// Which iso ad f its safe
// VM requirements
// Vagrant credentials for first boot

source "qemu" "trixie_minimal" {
	boot_wait = "2s"

	iso_url			= "https://cloud.debian.org/images/cloud/trixie/20250806-2196/debian-13-genericcloud-amd64-20250806-2196.qcow2"
	iso_checksum	= "file:https://cloud.debian.org/images/cloud/trixie/20250806-2196/SHA512SUMS"
	disk_image		= true

	memory		= 2048
	cpus		= 2
	format		= "qcow2"
	accelerator	= "kvm"

	cd_files	= ["${path.root}/http/meta-data", "${path.root}/http/user-data"]
	cd_label	= "cidata"

	# http_directory   = "${path.root}/http"
	ssh_username		= "vagrant"
	ssh_password		= "vagrant"
	shutdown_command	= "sudo shutdown -P now"
	headless			= true
}


// VM construction
// Post constructon cleaning script using bash

build {
	name = "debian-trixie-p1"
	sources = ["source.qemu.trixie_minimal"]

	provisioner "shell" {
		inline = [
			"sudo cloud-init status --wait || true",
			"sudo sed -i 's/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen && sudo locale-gen",
			"sudo mkdir -p /etc/network/interfaces.d /etc/systemd/network",
			"sudo bash -c 'echo \"source /etc/network/interfaces.d/*\" > /etc/network/interfaces'",
			"sudo bash -c 'cat <<EOF > /etc/systemd/network/99-vagrant-dhcp.network\n[Match]\nName=ens5 enp1s0 ens3 eth0\n\n[Network]\nDHCP=yes\n\n[DHCPv4]\nClientIdentifier=mac\nEOF'",
			"sudo apt-get clean",
			"sudo rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*",
			"sudo cloud-init clean",
			"sudo truncate -s 0 /etc/machine-id",
			"sudo rm -f /var/lib/dbus/machine-id",
			"sudo fstrim -av || true",
			"sync"
		]
	}
// Formatting the VM as .box for future use.
	post-processors {
		post-processor "vagrant" {
			output				= "debian-trixie.box"
			compression_level	= 0
		}
	}
}

// Per crear la box necesitarem:

// packer init debian-trixie.pkr.hcl

// |-> inicialitza els pugins definits abans

// packer build debian-trixie.pkr.hcl

// |-> per construir la caixa

# make p1
# move p1 de shared a la vm
# 