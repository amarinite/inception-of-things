#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

BOX_NAME="debian-trixie.box"
BOX_SRC="$HOME/repo/vagrant_box/$BOX_NAME"
BOX_DEST="$HOME/$BOX_NAME"

VFILE_SRC="$HOME/repo/p1/Vagrantfile"
P1_DIR="$HOME/p1"
VFILE_DEST="$P1_DIR/Vagrantfile"

if [[ ! -e "$VFILE_SRC" ]]; then
    fail "Vagrantfile" "Vagrantfile not present at $VFILE_SRC"
elif [[ -r "$VFILE_SRC" ]]; then
    ok "Vagrantfile usable"
else
    fail "Vagrantfile" "no permission: change permissions from the session outside the VM"
fi

if [[ ! -e "$BOX_SRC" ]]; then
    fail "Vagrant Box" "Vagrant Box not present at $BOX_SRC"
elif [[ -r "$BOX_SRC" ]]; then
    ok "Vagrant Box usable"
else
    fail "Vagrant Box" "no permission: change permissions from the session outside the VM"
fi

if [[ ! -d "$P1_DIR" ]]; then
    echo "Creating P1 dir in home..."
    mkdir -p "$P1_DIR"
    ok "P1 dir created"
fi
if [[ ! -e "$VFILE_DEST" ]]; then
echo "Copying Vagrantfile and K3s playbook to P1 dir..."
cp "$VFILE_SRC" "$VFILE_DEST"
mkdir -p "$P1_DIR/scripts"
cp "$HOME/repo/p1/scripts/k3s.yml" "$P1_DIR/scripts/k3s.yml"
ok "Vagrantfile and playbook copied"
fi

if [[ ! -e "$BOX_DEST" ]]; then
    echo "Copying Vagrant Box to home dir. Should take under 30s..."
    cp "$BOX_SRC" "$BOX_DEST"
    ok "Vagrant Box copied"
fi

mkdir -p "$HOME/.vagrant-state/p1"
cd "$P1_DIR"

echo "Initiating Vagrant..."
VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p1" vagrant up --provision
ok "Machines ready: check using vagrant status"
