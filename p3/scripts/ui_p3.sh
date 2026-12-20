#!/usr/bin/env bash
# Expose the Argo CD UI on localhost:8080 inside the outer VM (Ctrl+C to stop)
set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

PORT="${ARGOCD_UI_PORT:-8080}"

kubectl get svc argocd-server -n argocd >/dev/null 2>&1 || die "Argo CD isn't installed (run: make up_p3)"

step "Argo CD UI on https://localhost:$PORT (Ctrl+C to stop)"
echo "To open it from the campus PC browser, run this on the PC in another terminal:"
echo "  ssh -N -L $PORT:localhost:$PORT -L 8888:localhost:8888 -p 2222 \\"
echo "    -o UserKnownHostsFile=\$HOME/goinfre/inception-of-things/vm/known_hosts $USER@127.0.0.1"
echo
kubectl port-forward -n argocd svc/argocd-server "$PORT:443"
