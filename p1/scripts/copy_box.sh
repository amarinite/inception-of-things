#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

BOX_NAME="debian-trixie.box"
BOX_SRC="$HOME/repo/vagrant_box/$BOX_NAME"
BOX_DEST="$HOME/$BOX_NAME"

if [[ ! -e "$BOX_SRC" ]]; then
    fail "Vagrant Box" "Vagrant Box not present at $BOX_SRC"
elif [[ -r "$BOX_SRC" ]]; then
    ok "Vagrant Box usable"
else
    fail "Vagrant Box" "no permission: change permissions from the session outside the VM"
fi

if [[ ! -e "$BOX_DEST" ]]; then
    echo "Copying Vagrant Box to home dir. Should take under 30s..."
    cp "$BOX_SRC" "$BOX_DEST"
    ok "Vagrant Box copied"
fi