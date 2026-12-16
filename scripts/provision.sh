#!/usr/bin/env bash
# run the Ansible playbook inside the outer VM

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

vm_running || die "VM is not running (run: make up)"

step "Provisioning the VM (Ansible)"
ssh "${SSH_OPTS[@]}" "$VM_USER@127.0.0.1" '
  cloud-init status --wait >/dev/null
  cd /mnt/repo/ansible && ansible-playbook playbook.yml'
ok "VM provisioned"
