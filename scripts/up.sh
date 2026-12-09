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
