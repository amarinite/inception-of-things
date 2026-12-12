#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$PWD/p1/vagrant_box"
PACKER_DIR="$BASE_DIR/packer_tmp"

mkdir -p "$PACKER_DIR" && cd "$PACKER_DIR"
curl -fsSL https://releases.hashicorp.com/packer/1.11.2/packer_1.11.2_linux_amd64.zip -o packer.zip
unzip packer.zip && rm packer.zip
cd ..

"$PACKER_DIR/packer" init debian-trixie.pkr.hcl
"$PACKER_DIR/packer" build debian-trixie.pkr.hcl

rm -rf "$PACKER_DIR"