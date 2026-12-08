#!/usr/bin/env bash
# delete the VM (disk, seed, logs), keeping the downloaded base image
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [[ ! -d "$VM_DIR" ]] && ! vm_running; then
  ok "No VM to delete"
  exit 0
fi

warn "reset" "everything inside the VM will be lost"
read -rp "Delete $VM_DIR? [y/N] " answer || answer=""
[[ "$answer" == [yY] ]] || die "Aborted, nothing deleted"

# no clean shutdown needed: the disk is thrown away
if vm_running; then
  pid="$(cat "$PIDFILE")"
  step "Stopping the VM"
  kill "$pid"
  for _ in {1..10}; do
    vm_running || break
    sleep 1
  done
  if vm_running; then die "VM (pid $pid) did not stop, nothing deleted"; fi
fi

rm -f "$PIDFILE" "$QMP_SOCK" "$SERIAL_LOG"
rm -rf "$VM_DIR"
ok "VM deleted (run: make init)"
