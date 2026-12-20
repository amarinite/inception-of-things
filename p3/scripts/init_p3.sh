# create the cluster with the port mapping "8888:8888@loadbalancer"
# create the namespaces (argocd and dev)
# install Argo CD and wait for it to be ready (pinned version?)
# apply confs/application.yaml
# print the Argo CD admin password
# test with curl localhost:8888

#!/usr/bin/env bash
# init_p3.sh — create the k3d cluster, install Argo CD, and let Argo CD deploy
# the playground app from GitHub into "dev". Safe to run again: each step skips
# or repeats harmlessly what is already done.
#
# Run it inside the outer VM:  ~/repo/p3/scripts/init_p3.sh

set -euo pipefail

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
P3_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFS="$P3_DIR/confs"

CLUSTER_NAME="iot"
APP_NAME="iot-p3"            # must match metadata.name in confs/application.yml
APP_PORT=8888                    # outer VM port -> the app's LoadBalancer Service
ARGOCD_VERSION="v3.5.6"          # pinned: everyone installs the same Argo CD
ARGOCD_MANIFEST="https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

# ---------------------------------------------------------------------------
# Output helpers
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then GREEN=$'\e[32m'; RED=$'\e[31m'; RESET=$'\e[0m'; else GREEN=""; RED=""; RESET=""; fi
step() { printf '%s→%s %s\n' "$GREEN" "$RESET" "$1"; }
ok()   { printf '%s✔%s %s\n' "$GREEN" "$RESET" "$1"; }
die()  { printf '%s✘ %s%s\n' "$RED" "$1" "$RESET" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 0. Tools (installed by the outer VM's Ansible playbook)
# ---------------------------------------------------------------------------
for cmd in docker k3d kubectl curl; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed (run make provision on your computer)"
done
docker info >/dev/null 2>&1 \
  || die "Docker isn't usable by $(id -un). If provisioning just added you to the docker group, log out and back in."

[[ -f "$CONFS/namespaces.yml" ]]   || die "Missing $CONFS/namespaces.yml"
[[ -f "$CONFS/application.yml" ]] || die "Missing $CONFS/application.yml"

# ---------------------------------------------------------------------------
# 1. Cluster
# ---------------------------------------------------------------------------
if k3d cluster get "$CLUSTER_NAME" >/dev/null 2>&1; then
  step "Cluster $CLUSTER_NAME exists, making sure it's running"
  k3d cluster start "$CLUSTER_NAME" >/dev/null
  k3d kubeconfig merge "$CLUSTER_NAME" --kubeconfig-switch-context >/dev/null
else
  step "Creating cluster $CLUSTER_NAME (port $APP_PORT mapped to the cluster)"
  k3d cluster create "$CLUSTER_NAME" -p "${APP_PORT}:${APP_PORT}@loadbalancer" --wait
fi
kubectl wait --for=condition=Ready nodes --all --timeout=120s >/dev/null
ok "Cluster ready (kubectl context: $(kubectl config current-context))"

# ---------------------------------------------------------------------------
# 2. Namespaces: argocd and dev
# ---------------------------------------------------------------------------
kubectl apply -f "$CONFS/namespaces.yml" >/dev/null
ok "Namespaces: $(kubectl get ns argocd dev -o jsonpath='{.items[*].metadata.name}')"

# ---------------------------------------------------------------------------
# 3. Argo CD
# ---------------------------------------------------------------------------
step "Installing Argo CD $ARGOCD_VERSION (first time: a few minutes while images download)"
# --server-side: some Argo CD resource definitions are too big for a normal apply
kubectl apply -n argocd --server-side --force-conflicts -f "$ARGOCD_MANIFEST" >/dev/null

kubectl wait -n argocd --for=condition=Available deployment --all --timeout=600s >/dev/null
kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=600s >/dev/null
ok "Argo CD running"

# ---------------------------------------------------------------------------
# 4. The Application: Argo CD deploys the app from GitHub into dev
# ---------------------------------------------------------------------------
kubectl apply -f "$CONFS/application.yml" >/dev/null
step "Waiting for Argo CD to sync $APP_NAME from GitHub"

synced=false
for _ in $(seq 1 60); do                                   # up to 5 minutes
  sync="$(kubectl get application "$APP_NAME" -n argocd -o jsonpath='{.status.sync.status}' 2>/dev/null || true)"
  health="$(kubectl get application "$APP_NAME" -n argocd -o jsonpath='{.status.health.status}' 2>/dev/null || true)"
  if [[ "$sync" == "Synced" && "$health" == "Healthy" ]]; then
    synced=true
    break
  fi
  sleep 5
done
$synced || die "$APP_NAME is ${sync:-unknown}/${health:-unknown} after 5 minutes. See: kubectl describe application $APP_NAME -n argocd"
ok "$APP_NAME is Synced and Healthy"

# ---------------------------------------------------------------------------
# 5. Check the app answers, and print how to use everything
# ---------------------------------------------------------------------------
answer=""
for _ in $(seq 1 12); do                                   # the Service can take a moment
  answer="$(curl -s --max-time 2 "localhost:$APP_PORT" || true)"
  [[ -n "$answer" ]] && break
  sleep 5
done
[[ -n "$answer" ]] || die "No answer on localhost:$APP_PORT. See: kubectl get pods,svc -n dev"
ok "localhost:$APP_PORT answers: $answer"

password="$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
cat <<INFO

Argo CD   user: admin   password: $password
          in this VM:      kubectl port-forward svc/argocd-server -n argocd 8443:443
          on your computer: ssh tunnel -L 8443:localhost:8443, then https://localhost:8443
App       curl localhost:$APP_PORT
Status    kubectl get application $APP_NAME -n argocd
          kubectl get pods -n dev
INFO
