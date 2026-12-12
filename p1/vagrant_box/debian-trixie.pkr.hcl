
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

	iso_url			= "https://cloud.debian.org/images/cloud/trixie/daily/latest/debian-13-genericcloud-amd64-daily.qcow2"
	iso_checksum	= "file:https://cloud.debian.org/images/cloud/trixie/daily/latest/SHA512SUMS"
	disk_image		= true

	memory		= 1024
	cpus		= 2
	format		= "qcow2"
	accelerator	= "kvm"

	cd_files	= ["${path.root}/http/meta-data", "${path.root}/http/user-data"]
	cd_label	= "cidata"

	http_directory   = "${path.root}/http"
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
			"sudo apt-get clean",
			"sudo rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*",
			"sudo cloud-init clean",
			"sudo fstrim -av || true",
			"sync"
		]
	}
// Formatting the VM as .box for future use.
	post-processors {
		post-processor "vagrant" {
			output				= "debian-trixie.box"
			compression_level	= 1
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