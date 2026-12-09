
// Install Packer plugins frm hashi repo.
// qemu for virtualization
// vagrant to create the .box file for vagrantfile. 

packer {
	required_plugins {
		qemu = {
			version = "1.1.8"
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
	iso_url			= "https://cloud.debian.org/images/cloud/trixie/20250806-2196/debian-13-genericcloud-arm64-20250806-2196.qcow2"
	iso_checksum	= "sha512:46b316ae3c0272ad2bea82b19cdc567bb7904abc1cbec3102c8528c234845b21c11a5361e9e10b129001cca25e03148fa571709f47a0a7d10e28d5b7fc70de2f"
	disk_image		= true

	memory		= 512
	cpus		= 1
	format		= "qcow2"
	accelerator	= "kvm"

	http_directory		= "http"
	ssh_username		= "vagrant"
	ssh_assword			= "vagrant"
	shutdown_command	= "sudo shutdown -P now"
	headless			= true
}


// VM construction
// Post constructon cleaning script using bash

build {
	name = "debian-trixie-p1"
	sources = ["source.quemu.trixie_minimal"]

	provisioner = "shell" {
		inline = [
			"sudo apt-get clean",
			"sudo apt-get autoremove -y",
			"sudo rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*",
			"sudo cloud-init clean",
			"sudo dd if=/dev/zero of=/EMPTY bs=1M || true",
			"sudo rm -f /EMPTY",
			"sync"
		]
	}
}


// Formatting the VM as .box for future use.

post-processor "vagrant" {
	output				= "debian-trixie-p1.box"
	compression_level	= 9
}


// Per crear la box necesitarem:

// packer init debian-trixie.pkr.hcl

// |-> inicialitza els pugins definits abans

// packer build debian-trixie.pkr.hcl

// |-> per construir la caixa

# make p1
# move p1 de shared a la vm
# 