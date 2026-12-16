#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

if [[ ! -e "Vagrantfile" ]]; then
    fail "Vagrantfile" "Vagrantfile not present"
elif [[ -r "Vagrantfile" ]]; then
    ok "Vagrantfile usable"
else
    fail "Vagrantfile" "no permission: change permissions from the session outside the VM"
fi

BOX_PATH="$HOME/repo/vagrant_box/debian-trixie.box"

if [[ ! -e "$BOX_PATH" ]]; then
    fail "Vagrant Box" "Vagrant Box not present"
elif [[ -r "$BOX_PATH" ]]; then
    ok "Vagrant Box usable"
else
    fail "Vagrant Box" "no permission: change permissions from the session outside the VM"
fi

echo "Creating P1 dir..."
mkdir "$HOME/p1"
ok "P1 dir created"

echo "Copying Vagrantfile to P1 dir..." 
cp Vagrantfile "$HOME/p1"
ok "Vagrantfile copied"

echo "Copying Vagrant Box to root dir. Should take under 30s..."
cp $BOX_PATH "$HOME/"
ok "Vagrant Box copied"

echo "Initiating Vagrant..."
VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p1" vagrant up
ok "Machines ready: check using vagrant status"