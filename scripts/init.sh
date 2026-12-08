#!/usr/bin/env bash
# download+verify → overlay disk → cloud-init seed

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

source "$LOCKFILE"

mkdir -p "$IMAGES_DIR"
BASE_IMAGE="$IMAGES_DIR/$IMAGE_NAME"

if [[ -f "$BASE_IMAGE" ]]; then
  ok "Base image $IMAGE_NAME (already downloaded)"
else
  curl -fL --retry 3 -C - -o "$BASE_IMAGE.part" "$IMAGE_URL"
  if echo "$IMAGE_SHA512  $BASE_IMAGE.part" | sha512sum --check --status; then
    mv "$BASE_IMAGE.part" "$BASE_IMAGE"; chmod 444 "$BASE_IMAGE"
  else
    rm -f "$BASE_IMAGE.part"; die "Checksum mismatch …"
  fi
fi

mkdir -p "$VM_DIR"

if [[ -f "$DISK" ]]; then
  ok "Disk $DISK (already exists)"
else
  qemu-img create -q -f qcow2 -F qcow2 -b "$BASE_IMAGE" "$DISK" "${VM_DISK_GB}G"
  ok "Disk created (up to ${VM_DISK_GB} GB, based on $IMAGE_NAME)"
fi

if [[ -f "$SEED_ISO" ]]; then
  ok "cloud-init seed (already built)"
else
  step "Building cloud-init seed"
  mkdir -p "$SEED_DIR"

  export VM_NAME VM_USER
  export SSH_KEY="$(cat "$SSH_PUBKEY")"

  for f in user-data meta-data; do
    envsubst '${VM_NAME} ${VM_USER} ${SSH_KEY}' \
      < "$ROOT/cloud-init/$f" > "$SEED_DIR/$f"
  done

  xorriso -as mkisofs -quiet -output "$SEED_ISO" -volid cidata -joliet -rock \
      "$SEED_DIR/user-data" "$SEED_DIR/meta-data"
  
  ok "cloud-init seed built"
fi
