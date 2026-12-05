#!/usr/bin/env bash
# verify this computer can run the outer VM
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$ROOT/config.env"
 
# Defaults (config.env can override any of these)
VM_NAME="inception-of-things"
SSH_PUBKEY="$HOME/.ssh/id_ed25519.pub"
DATA_DIR="$HOME/sgoinfre/inception-of-things" 

BASE_SSH_PORT=2222
MIN_FREE_GB=20

if [[ -f "$CONFIG" ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG"
fi

SSH_PUBKEY="${SSH_PUBKEY/#\~/$HOME}"   # allow "~/..." in config.env
SSH_PORT=$(( BASE_SSH_PORT))
PIDFILE="$DATA_DIR/$VM_NAME.pid"     # up.sh starts QEMU with -pidfile pointing here
 
QEMU="qemu-system-x86_64"

# ---------------------------------------------------------------------------
# Output helpers
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then GREEN=$'\e[32m'; RED=$'\e[31m'; YELLOW=$'\e[33m'; RESET=$'\e[0m'
else                GREEN="";        RED="";        YELLOW="";        RESET=""; fi
 
FAILED=0
ok()      { printf '%s✔%s %s\n' "$GREEN" "$RESET" "$1"; }
fail()    { printf '%s✘%s %-30s → %s\n' "$RED" "$RESET" "$1" "$2"; FAILED=$((FAILED + 1)); }
warn()    { printf '%s!%s %-30s → %s\n' "$YELLOW" "$RESET" "$1" "$2"; }
section() { printf '\n== %s ==\n' "$1"; }
have()    { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------------------
# Required tools
# ---------------------------------------------------------------------------
section "Tools"
 
# "command|what to do if it's missing"
TOOLS=(
  "$QEMU|need to have qemu-system-x86"
  "qemu-img|need to have package qemu-img"
  "curl|need to have package curl"
  "sha256sum|need to have package coreutils"
  "ssh|need to have package openssh-client"
  "ansible-playbook|pipx install --include-deps ansible"
)

for entry in "${TOOLS[@]}"; do
  cmd="${entry%%|*}"
  fix="${entry#*|}"
  if have "$cmd"; then ok "$cmd"; else fail "$cmd" "$fix"; fi
done

# Either of these can build the cloud-init ISO
if have cloud-localds; then
  ok "cloud-localds"
elif have xorriso; then
  ok "xorriso (for the cloud-init ISO)"
else
  fail "cloud-localds / xorriso" "ask an admin for package cloud-image-utils or xorriso"
fi

# ---------------------------------------------------------------------------
# QEMU features we rely on
# ---------------------------------------------------------------------------
section "QEMU"
 
if have "$QEMU"; then
  qemu_version="$("$QEMU" --version 2>/dev/null | head -n1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1)"
  ok "$QEMU ${qemu_version:-(version unknown)}"
 
  if "$QEMU" -netdev help 2>/dev/null | grep -qw user; then
    ok "user-mode networking (needed for port forwards)"
  else
    fail "user-mode networking" "this QEMU was built without it"
  fi
 
  if "$QEMU" -accel help 2>/dev/null | grep -qw kvm; then
    ok "KVM accelerator available in QEMU"
  else
    fail "KVM accelerator" "this QEMU has no KVM support"
  fi
else
  warn "QEMU features" "skipped: $QEMU is missing (see Tools)"
fi

# ---------------------------------------------------------------------------
# Virtualization on the host
# ---------------------------------------------------------------------------
section "Virtualization"
 
if [[ ! -e /dev/kvm ]]; then
  fail "/dev/kvm" "missing: KVM is not enabled on this host (ask an admin)"
elif [[ -r /dev/kvm && -w /dev/kvm ]]; then
  ok "/dev/kvm usable"
else
  fail "/dev/kvm" "no permission: ask an admin to add you to group 'kvm', then log out and in"
fi
 
nested=""
for mod in kvm_intel kvm_amd; do
  f="/sys/module/$mod/parameters/nested"
  [[ -r "$f" ]] && nested="$(cat "$f")"
done
case "$nested" in
  Y|y|1) ok "nested virtualization enabled" ;;
  "")    fail "nested virtualization" "KVM module not loaded, can't tell (ask an admin)" ;;
  *)     fail "nested virtualization" "disabled: ask an admin to enable 'nested' for kvm_intel/kvm_amd" ;;
esac

# ---------------------------------------------------------------------------
# Personal setup
# ---------------------------------------------------------------------------
section "Your setup"
 
if [[ -f "$CONFIG" ]]; then
  ok "config.env"
else
  fail "config.env" "run: cp config.example.env config.env (then edit it)"
fi
 
if [[ -f "$SSH_PUBKEY" ]]; then
  ok "SSH key $SSH_PUBKEY"
else
  fail "SSH key $SSH_PUBKEY" "create one: ssh-keygen -t ed25519 (or fix SSH_PUBKEY in config.env)"
fi
 
# Is our VM already running?
vm_running=false
if [[ -f "$PIDFILE" ]]; then
  pid="$(cat "$PIDFILE" 2>/dev/null)"
  if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null && grep -q qemu "/proc/$pid/comm" 2>/dev/null; then
    vm_running=true
  fi
fi
 
# Is our SSH port free? (It's fine if our own VM is the one using it)
if $vm_running; then
  ok "port $SSH_PORT (in use by your running VM)"
elif timeout 1 bash -c "echo > /dev/tcp/127.0.0.1/$SSH_PORT" 2>/dev/null; then
  fail "port $SSH_PORT" "already taken"
else
  ok "port $SSH_PORT free"
fi

# ---------------------------------------------------------------------------
# Verdict
# ---------------------------------------------------------------------------
echo
if (( FAILED == 0 )); then
  printf '%sAll checks passed.%s\n' "$GREEN" "$RESET"
  exit 0
else
  printf '%s%d check(s) failed.%s Fix the items above and run make check again.\n' "$RED" "$FAILED" "$RESET"
  exit 1
fi