#!/usr/bin/env bash
# Verify Part 1: both machines up, right hostnames and IPs, K3s running, both nodes Ready

set -uo pipefail

source "$HOME/repo/scripts/lib.sh"

SERVER="${USER}S"
WORKER="${USER}SW"
SERVER_IP="${SERVER_IP:-192.168.56.110}"
WORKER_IP="${WORKER_IP:-192.168.56.111}"

export VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p1"
cd "$HOME/p1" 2>/dev/null || die "No ~/p1 dir (run: make up_p1)"

on() { vagrant ssh "$1" -c "$2" 2>/dev/null; }

check_machine() {
    local name="$1" ip="$2" service="$3" state

    section "$name"

    state=$(vagrant status "$name" --machine-readable 2>/dev/null | awk -F',' '$3 == "state" {print $4}')
    if [[ "$state" != "running" ]]; then
        fail "running" "state is '${state:-unknown}' (run: make up_p1)"
        return
    fi
    ok "running"

    [[ "$(on "$name" hostname | tr -d '\r')" == "$name" ]] \
        && ok "hostname $name" || fail "hostname" "expected $name"

    local addrs
    addrs=$(on "$name" "ip -c=never -br a")
    grep -qw "$ip/24" <<< "$addrs" \
        && ok "IP $ip" || fail "IP $ip" "not on any interface"

    [[ "$(on "$name" "systemctl is-active $service" | tr -d '\r')" == "active" ]] \
        && ok "$service active" || fail "$service" "not active (check: sudo journalctl -u $service)"
}

check_machine "$SERVER" "$SERVER_IP" k3s
check_machine "$WORKER" "$WORKER_IP" k3s-agent

section "Cluster"
NODES=$(on "$SERVER" "kubectl get nodes -o wide --no-headers" | tr -d '\r')

check_node() {
    local name ip line
    name=$(echo "$1" | tr '[:upper:]' '[:lower:]')
    ip="$2"
    line=$(echo "$NODES" | awk -v n="$name" '$1 == n')
    if [[ -z "$line" ]]; then
        fail "node $name" "not in the cluster"
    elif [[ "$(echo "$line" | awk '{print $2}')" != "Ready" ]]; then
        fail "node $name" "not Ready"
    elif [[ "$(echo "$line" | awk '{print $6}')" != "$ip" ]]; then
        fail "node $name" "INTERNAL-IP is not $ip"
    else
        ok "node $name Ready on $ip"
    fi
}

check_node "$SERVER" "$SERVER_IP"
check_node "$WORKER" "$WORKER_IP"

echo
if (( FAILED == 0 )); then
    printf '%sPart 1 OK.%s\n' "$GREEN" "$RESET"
else
    printf '%s%d check(s) failed.%s\n' "$RED" "$FAILED" "$RESET"
    exit 1
fi