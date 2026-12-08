#!/usr/bin/env bash
# shut the VM down, keeping its disk
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

vm_running || { ok "VM is not running"; exit 0; }
pid="$(cat "$PIDFILE")"

step "Shutting down the VM"
ssh "${SSH_OPTS[@]}" -o ConnectTimeout=5 "$VM_USER@127.0.0.1" sudo poweroff ||
  warn "SSH shutdown" "no clean reply from the VM"

for _ in {1..60}; do
  vm_running || break
  sleep 1
done

if vm_running; then
  warn "VM did not stop" "forcing it off"
  kill "$pid"
fi
rm -f "$PIDFILE" "$QMP_SOCK"
ok "VM stopped (disk kept)"
