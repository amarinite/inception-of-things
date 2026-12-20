#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

VFILE_SRC="$HOME/repo/p2/Vagrantfile"
export VAGRANT_DOTFILE_PATH="$HOME/.vagrant-state/p2"

if [[ ! -e "$VFILE_SRC" ]]; then
    fail "Vagrantfile" "Vagrantfile not present at $VFILE_SRC"
elif [[ -r "$VFILE_SRC" ]]; then
    ok "Vagrantfile usable"
else
    fail "Vagrantfile" "no permission: change permissions from the session outside the VM"
fi

echo "Initiating Vagrant..."
if vagrant up; then
    ok "Machine ready: entering the VM..."
else
    fail "Vagrant up" "couldn't setup the machine"
fi

ok "Try the following commands once inside the VM:
  - Wait for the apps to be Running:  watch -n 1 kubectl get pods
  - Subject commands:
      -> kubectl get nodes -o wide
      -> kubectl get all
  - To test Ingress (from your HOST terminal, not inside the VM):
      -> curl -H \"Host: app1.com\" http://192.168.56.110
      -> curl -H \"Host: app2.com\" http://192.168.56.110
      -> curl http://192.168.56.110
  - To see how kubernetes creates another pod o a downed app de the following:
      -> In a diferent terminal run: watch -n 1 kubectl get pods
      -> In this one run: kubectl destroy pod <pod-name>
  - To exit press Ctrl + D"

if ! vagrant ssh "${USER}S" -- -t "exec bash"; then
    fail "Vagrant ssh" "Couldn't enter the VM or session exited with an error"
fi



