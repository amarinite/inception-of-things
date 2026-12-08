#!/usr/bin/env bash
# connect using the forwarded port

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

vm_running || die "VM is not running (run: make up)"

exec ssh "${SSH_OPTS[@]}" "$VM_USER@127.0.0.1"
