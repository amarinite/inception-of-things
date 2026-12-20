#!/usr/bin/env bash
# run k3d cluster delete <cluster> for resetting between runs
set -euo pipefail

CLUSTER="iot"

if k3d cluster list "$CLUSTER" >/dev/null 2>&1; then
  k3d cluster delete "$CLUSTER"
else
  echo "No cluster '$CLUSTER', nothing to delete"
fi