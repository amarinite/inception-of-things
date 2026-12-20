#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

VFILE_SRC="$HOME/repo/p1/Vagrantfile"

if [[ ! -e "$VFILE_SRC" ]]; then
    fail "Vagrantfile" "Vagrantfile not present at $VFILE_SRC"
elif [[ -r "$VFILE_SRC" ]]; then
    ok "Vagrantfile usable"
else
    fail "Vagrantfile" "no permission: change permissions from the session outside the VM"
fi

echo "Initiating Vagrant..."
VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p1" vagrant up
ok "Machines ready: check using vagrant status"
