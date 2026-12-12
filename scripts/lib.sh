# settings and helpers shared by every script

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$ROOT/config.env"
LOCKFILE="$ROOT/image.lock"

VM_NAME="inception-of-things"
VM_USER="$(whoami)"
SSH_PUBKEY="$HOME/.ssh/id_ed25519.pub"
DATA_DIR="$HOME/goinfre/inception-of-things"
RUN_DIR=""
VM_CPUS=2
VM_RAM_MB=4096
VM_DISK_GB=60
SSH_PORT=2222

if [[ -f "$CONFIG" ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG"
fi

SSH_PUBKEY="${SSH_PUBKEY/#\~/$HOME}"
DATA_DIR="${DATA_DIR/#\~/$HOME}"
RUN_DIR="${RUN_DIR/#\~/$HOME}"

IMAGES_DIR="$DATA_DIR/images"
VM_DIR="$DATA_DIR/vm"
DISK="$VM_DIR/disk.qcow2"
SEED_DIR="$VM_DIR/seed"
SEED_ISO="$VM_DIR/seed.iso"
RUN_DIR="${RUN_DIR:-$VM_DIR/run}"
PIDFILE="$RUN_DIR/$VM_NAME.pid"
QEMU="qemu-system-x86_64"

QMP_SOCK="$RUN_DIR/$VM_NAME.qmp"
SERIAL_LOG="$RUN_DIR/console.log"

# Shared by ssh.sh and down.sh
SSH_OPTS=(
  -p "$SSH_PORT"
  -i "${SSH_PUBKEY%.pub}"
  -o IdentitiesOnly=yes
  -o UserKnownHostsFile="$VM_DIR/known_hosts"
  -o StrictHostKeyChecking=accept-new
  -o ConnectTimeout=5
  -o LogLevel=ERROR
)

# True if QEMU process is alive
vm_running() {
  [[ -f "$PIDFILE" ]] || return 1
  local pid; pid="$(cat "$PIDFILE" 2>/dev/null)"
  [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null && grep -q qemu "/proc/$pid/comm" 2>/dev/null
}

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
step()    { printf '%s→%s %s\n' "$GREEN" "$RESET" "$1"; }
die()     { printf '%s✘ %s%s\n' "$RED" "$1" "$RESET" >&2; exit 1; }
have()    { command -v "$1" >/dev/null 2>&1; }