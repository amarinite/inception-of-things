#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# SSH connection checker
SSH_BASE=(
  -p "$SSH_PORT"
  -i "${SSH_PUBKEY%.pub}"
  -o UserKnownHostsFile="$VM_DIR/known_hosts"
  -o StrictHostKeyChecking=accept-new
  -o LogLevel=ERROR
  -o ConnectTimeout=2
)

step "Waiting for SSH connection in port $SSH_PORT... (ssh key passw may be required)"
for i in $(seq 1 30); do
  if ssh "${SSH_BASE[@]}" "$VM_USER@127.0.0.1" "true" 2>/dev/null; then
    ok "Port $SSH_PORT available"
    break
  fi
  [[ "$i" -eq 30 ]] && die "Timeout: SSH not available"
  sleep 2
done

step "Waiting for cloud-init and ensuring rsync is installed..."
ssh "${SSH_BASE[@]}" "$VM_USER@127.0.0.1" '
  if command -v cloud-init >/dev/null 2>&1; then
    sudo cloud-init status --wait >/dev/null 2>&1 || true
  fi
  if ! command -v rsync >/dev/null 2>&1; then
    sudo apt-get update -qq && sudo apt-get install -y -qq rsync
  fi
'
ok "Cloud-init and rsync wworking"

FILES=(
    "$ROOT/p1"
    # "$ROOT/p2"
    # "$ROOT/p3"
)

if vm_running; then
    step "Copying files to he VM..."
    rsync -az -delete --ignore-existing --info=progress2 \
        -e "ssh -p $SSH_PORT -i ${SSH_PUBKEY%.pub} -o UserKnownHostsFile=$VM_DIR/known_hosts -o StrictHostKeyChecking=accept-new -o LogLevel=ERROR" \
        "${FILES[@]}" "$VM_USER@127.0.0.1:~/"
    ok "Files copied"
else 
    die "VM not running"
fi