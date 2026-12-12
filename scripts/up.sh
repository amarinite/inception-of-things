#!/usr/bin/env bash
# boot an already initialised VM

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ -f "$DISK" && -f "$SEED_ISO" ]] || die "No VM yet (run: make init)"

if vm_running; then
  ok "VM already running (pid $(cat "$PIDFILE"))"
else
  step "Starting the VM"
  mkdir -p "$RUN_DIR"
  rm -f "$QMP_SOCK"

  "$QEMU" \
    -name "$VM_NAME" \
    -machine q35,accel=kvm \
    -cpu host \
    -smp "$VM_CPUS" \
    -m "$VM_RAM_MB" \
    -drive file="$DISK",if=virtio,format=qcow2 \
    -drive file="$SEED_ISO",format=raw,media=cdrom,readonly=on \
    -virtfs local,path="$ROOT",mount_tag=repo,security_model=none,readonly=on \
    -netdev user,id=net0,hostfwd=tcp:127.0.0.1:"$SSH_PORT"-:22 \
    -device virtio-net-pci,netdev=net0 \
    -device virtio-rng-pci \
    -display none \
    -serial file:"$SERIAL_LOG" \
    -qmp unix:"$QMP_SOCK",server=on,wait=off \
    -pidfile "$PIDFILE" \
    -daemonize

  ok "VM started (pid $(cat "$PIDFILE")), SSH forwarded to 127.0.0.1:$SSH_PORT"
fi

step "Waiting for SSH on port $SSH_PORT (first boot takes a minute)"
for _ in $(seq 1 60); do
  ssh "${SSH_OPTS[@]}" -o BatchMode=yes "$VM_USER@127.0.0.1" true 2>/dev/null && break
  vm_running || die "The VM stopped while booting. See $SERIAL_LOG"
  sleep 5
done
ssh "${SSH_OPTS[@]}" -o BatchMode=yes "$VM_USER@127.0.0.1" true 2>/dev/null \
  || die "SSH didn't answer after 5 minutes. See $SERIAL_LOG"
ok "SSH is up"

ssh "${SSH_OPTS[@]}" "$VM_USER@127.0.0.1" '
  cloud-init status --wait >/dev/null
  cd /mnt/repo/ansible && ansible-playbook playbook.yml'