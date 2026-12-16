#!/usr/bin/env bash

set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

if [[ -e "$HOME/debian-trixie.box" ]]; then
    rm "$HOME/debian-trixie.box"
    ok "Vagrant Box in root deleted"
fi