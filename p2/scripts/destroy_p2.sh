#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

VM1="${USER}S"

export VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p2"

vm_exists() {
    local vm_name="$1"
    local state
    state=$(vagrant status "$vm_name" --machine-readable | awk -F',' '$3 == "state" {print $4}')
    [[ -n "$state" && "$state" != "not_created" ]]
}

if vm_exists "$VM1"; then
    vagrant destroy -f "$VM1"
    ok "$VM1 deleted"
fi