#!/usr/bin/env bash
set -euo pipefail

source "$HOME/repo/scripts/lib.sh"

CLUSTER="iot"
APP="iot-p3"
CONFS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../confs" && pwd)"
ARGOCD_VERSION="${ARGOCD_VERSION:-stable}"
ARGOCD_MANIFEST="https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

for tool in docker k3d kubectl curl base64; do
    have "$tool" || die "$tool is not installed (run make provision on the campus PC)"
done
docker info >/dev/null 2>&1 || die "Docker isn't usable: log out and back in so the docker group applies"

step "Cluster '$CLUSTER' (port 8888 → app)"
if k3d cluster list "$CLUSTER" >/dev/null 2>&1; then
    ok "Cluster already exists"
else
    k3d cluster create "$CLUSTER" -p "8888:8888@loadbalancer" --wait
        #--k3s-arg "--disable=metrics-server@server:0" \    
    ok "Cluster created"
fi
kubectl config use-context "k3d-$CLUSTER" >/dev/null

step "Namespaces argocd and dev"
kubectl apply -f "$CONFS/namespaces.yml" >/dev/null
ok "Namespaces ready"

step "Argo CD ($ARGOCD_VERSION), takes a few minutes the first time"
kubectl apply -n argocd --server-side --force-conflicts -f "$ARGOCD_MANIFEST" >/dev/null
kubectl scale -n argocd deployment argocd-dex-server argocd-notifications-controller --replicas=0 >/dev/null
kubectl wait -n argocd --for=condition=available deployment --all --timeout=600s >/dev/null
kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=600s >/dev/null
ok "Argo CD running"

step "Application $APP (watches the GitHub repo, deploys to dev)"
kubectl apply -f "$CONFS/application.yml" >/dev/null
status=""
for _ in $(seq 1 60); do
    status=$(kubectl get application "$APP" -n argocd \
        -o jsonpath='{.status.sync.status} {.status.health.status}' 2>/dev/null || true)
    [[ "$status" == "Synced Healthy" ]] && break
    sleep 5
done
[[ "$status" == "Synced Healthy" ]] || die "App not Synced/Healthy after 5 min (status: ${status:-none})"
ok "Synced and Healthy"

step "Testing the app on localhost:8888"
response=""
for _ in $(seq 1 30); do
    response=$(curl -s --max-time 2 http://localhost:8888/ || true)
    [[ -n "$response" ]] && break
    sleep 2
done
[[ -n "$response" ]] || die "No answer on localhost:8888"
ok "localhost:8888 → $response"

password=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
echo
echo "Argo CD UI: make ui_p3, then open https://localhost:8080"
echo "  user:     admin"
echo "  password: $password"
