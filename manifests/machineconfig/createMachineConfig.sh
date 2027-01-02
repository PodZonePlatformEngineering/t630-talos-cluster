#!/usr/bin/env bash
#
# createMachineConfig.sh: make the Talos machine configuration for papegaai.
#
# This script only makes files. It does not change the cluster.
# At the end, it shows the commands to apply the configuration and to
# bootstrap the cluster.
#
# Refer to Specification.md sections 4.1 to 4.4, and docs/KubernetesProvisioning.md.
#
# Prerequisites: talosctl, helm, curl, envsubst (brew install gettext), age, sops
#
# Usage: ./createMachineConfig.sh
#   Run it from any directory. Output goes to the script directory.
#
#   If generated/age.agekey does not exist, the script makes a new SOPS age key
#   and encrypts the cloudflared credentials again. Then it needs the tunnel
#   credentials JSON, from the secrets store or from ~/.cloudflared/:
#     secretctl run -k CLOUDFLARED_CREDENTIALS -- ./createMachineConfig.sh

set -o errexit
set -o nounset
set -o pipefail

# Generated files can contain secrets. Only the owner can read them.
umask 077

# --- Settings ----------------------------------------------------------------

CLUSTER_NAME=papegaai
CONTROL_PLANE_IP=192.168.0.138
WORKER_IPS=(192.168.0.139 192.168.0.100)
INSTALL_DISK=/dev/sda

# Talos version: the same as the local talosctl client.
TALOS_VERSION=$(talosctl version --client --short | awk '/^Talos/ {print $2}')

# Remote access through the Cloudflare Tunnel (docs/Cloudflare.md).
K8S_API_HOSTNAME=k8s-papegaai.obzerva.co.uk
TALOS_API_HOSTNAME=talos-papegaai.obzerva.co.uk

# Pinned versions of the inline manifests.
CILIUM_VERSION=1.20.6
GATEWAY_API_VERSION=v1.6.3           # experimental channel
CERT_APPROVER_VERSION=v0.12.1        # kubelet-serving-cert-approver
METRICS_SERVER_VERSION=v0.9.2
PIRAEUS_OPERATOR_VERSION=v2.12.1
FLUX_OPERATOR_VERSION=v0.66.0

# Flux auto-bootstrap: the Git repository that Flux applies (Specification.md section 4.4).
FLUX_SYNC_URL=https://github.com/PodZonePlatformEngineering/t630-talos-cluster
FLUX_SYNC_REF=refs/heads/main
FLUX_SYNC_PATH=clusters/staging

# Cloudflare Tunnel: the cluster secrets to encrypt again if the age key is new.
TUNNEL_ID=a59daf96-a1c8-4b7e-8904-23b08b019b4f
TUNNEL_CREDENTIALS_SECRET=infrastructure/controllers/cloudflared/credentials.sops.yaml

# --- Paths -------------------------------------------------------------------

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OUT_DIR="${SCRIPT_DIR}/generated"      # git ignores this directory
EXAMPLE_FILE="${SCRIPT_DIR}/../cilium.example.yaml"
REPO_ROOT=$(cd "${SCRIPT_DIR}/../.." && pwd)
AGE_KEY_FILE="${OUT_DIR}/age.agekey"  # SOPS age private key. Never commit it.
cd "${SCRIPT_DIR}"
mkdir -p "${OUT_DIR}"

# Inline manifests, in the sequence that Talos applies them.
# The Gateway API CRDs must exist before Cilium starts.
# Format: name|file|download URL (empty URL: the script makes the file)
MANIFESTS=(
  "gateway-api|gateway-api.yaml|https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/experimental-install.yaml"
  "cilium|cilium.yaml|"
  "kubelet-serving-cert-approver|kubelet-serving-cert-approver.yaml|https://raw.githubusercontent.com/alex1989hu/kubelet-serving-cert-approver/${CERT_APPROVER_VERSION}/deploy/standalone-install.yaml"
  "metrics-server|metrics-server.yaml|https://github.com/kubernetes-sigs/metrics-server/releases/download/${METRICS_SERVER_VERSION}/components.yaml"
  "piraeus-operator|piraeus-operator.yaml|https://github.com/piraeusdatastore/piraeus-operator/releases/download/${PIRAEUS_OPERATOR_VERSION}/manifest.yaml"
  "flux-operator|flux-operator.yaml|https://github.com/controlplaneio-fluxcd/flux-operator/releases/download/${FLUX_OPERATOR_VERSION}/install.yaml"
  "flux-operator-resourceset|flux-operator-resourceset.yaml|"
  "flux-instance|flux-instance.yaml|"
  "sops-age|sops-age.yaml|"
)

step() { printf '\n==> %s\n' "$*"; }

for tool in talosctl helm curl envsubst age-keygen sops; do
  command -v "${tool}" > /dev/null || { echo "ERROR - ${tool} is not installed" >&2; exit 1; }
done

# --- 1. Image Factory schematic ID -------------------------------------------

step "1. Get the Image Factory schematic ID (schematic.yaml)"
SCHEMATIC_ID=$(curl -fsS -X POST --data-binary @schematic.yaml https://factory.talos.dev/schematics \
  | sed -n 's/.*"id":"\([0-9a-f]*\)".*/\1/p')
[[ -n "${SCHEMATIC_ID}" ]] || { echo "ERROR - no schematic ID from the Image Factory" >&2; exit 1; }
echo "Schematic ID: ${SCHEMATIC_ID}"
echo "Installer:    factory.talos.dev/metal-installer/${SCHEMATIC_ID}:${TALOS_VERSION}"
echo "Boot ISO:     https://factory.talos.dev/image/${SCHEMATIC_ID}/${TALOS_VERSION}/metal-amd64.iso"

# --- 2. Download the manifests (only if the file does not exist) -------------

step "2. Download the inline manifests"
for entry in "${MANIFESTS[@]}"; do
  IFS='|' read -r name file url <<< "${entry}"
  [[ -z "${url}" ]] && continue
  if [[ -s "${OUT_DIR}/${file}" ]]; then
    echo "${file}: exists, not downloaded again"
  else
    echo "${file}: download ${url}"
    curl -fsSL -o "${OUT_DIR}/${file}" "${url}"
  fi
done

# --- 3. Cilium manifest --------------------------------------------------------

step "3. Make cilium.yaml (Cilium ${CILIUM_VERSION}, cilium-values.yaml)"
if [[ -s "${OUT_DIR}/cilium.yaml" ]]; then
  echo "cilium.yaml: exists, not made again (delete it to make it again)"
else
  helm template cilium cilium \
    --repo https://helm.cilium.io \
    --version "${CILIUM_VERSION}" \
    --namespace kube-system \
    --values cilium-values.yaml > "${OUT_DIR}/cilium.yaml"
  echo "cilium.yaml: made"
fi

# cilium.yaml contains Secrets (cilium-ca, hubble certificates).
# Make a copy without the Secret data, for training (manifests/cilium.example.yaml).
awk '
  /^---/ { in_secret = 0; in_data = 0 }
  /^kind: Secret$/ { in_secret = 1 }
  in_secret && /^(data|stringData):/ { in_data = 1; print; next }
  in_secret && in_data && /^  [^ ]/ { sub(/:.*/, ": <removed>"); print; next }
  in_data && /^[^ ]/ { in_data = 0 }
  { print }
' "${OUT_DIR}/cilium.yaml" > "${EXAMPLE_FILE}"
echo "cilium.example.yaml: made (Secret data removed)"

# --- 4. SOPS age key ---------------------------------------------------------------

step "4. SOPS age key"
if [[ -s "${AGE_KEY_FILE}" ]]; then
  echo "age.agekey: exists, used again (the encrypted cluster secrets stay valid)"
else
  # A new key makes the encrypted files in Git unusable. Thus, get the
  # cluster secrets before the script makes the key.
  TUNNEL_CREDENTIALS_FILE="${HOME}/.cloudflared/${TUNNEL_ID}.json"
  if [[ -n "${CLOUDFLARED_CREDENTIALS:-}" ]]; then
    TUNNEL_CREDENTIALS="${CLOUDFLARED_CREDENTIALS}"
    echo "Tunnel credentials: from CLOUDFLARED_CREDENTIALS"
  elif [[ -s "${TUNNEL_CREDENTIALS_FILE}" ]]; then
    TUNNEL_CREDENTIALS=$(cat "${TUNNEL_CREDENTIALS_FILE}")
    echo "Tunnel credentials: from ${TUNNEL_CREDENTIALS_FILE}"
  else
    echo "ERROR - age.agekey does not exist, and the tunnel credentials are not available." >&2
    echo "        A new age key needs them to encrypt ${TUNNEL_CREDENTIALS_SECRET} again." >&2
    echo "        Run: secretctl run -k CLOUDFLARED_CREDENTIALS -- $0" >&2
    echo "        Or copy the current key to ${AGE_KEY_FILE}." >&2
    exit 1
  fi
  [[ "${TUNNEL_CREDENTIALS}" == *"\"TunnelID\""* ]] \
    || { echo "ERROR - the tunnel credentials are not valid tunnel credentials JSON" >&2; exit 1; }

  (umask 077; age-keygen -o "${AGE_KEY_FILE}" 2> /dev/null)
  AGE_PUBLIC_KEY=$(age-keygen -y "${AGE_KEY_FILE}")
  echo "age.agekey: made. Keep a backup with secrets.yaml. Do not commit it."

  # Commit these two files: they contain only the public key.
  printf 'Public key: %s\n' "${AGE_PUBLIC_KEY}" > "${REPO_ROOT}/age.public"
  printf 'creation_rules:\n  - path_regex: .*\\.sops\\.yaml$\n    encrypted_regex: ^(data|stringData)$\n    age: %s\n' \
    "${AGE_PUBLIC_KEY}" > "${REPO_ROOT}/.sops.yaml"
  echo "age.public, .sops.yaml: updated. Commit them."

  # Encrypt the cloudflared credentials again with the new key.
  (
    cd "${REPO_ROOT}"
    umask 077
    plain=$(mktemp)
    trap 'rm -f "${plain}"' EXIT
    printf 'apiVersion: v1\nkind: Secret\nmetadata:\n  name: cloudflared-credentials\n  namespace: cloudflared\ntype: Opaque\nstringData:\n  credentials.json: %s\n' \
      "'${TUNNEL_CREDENTIALS}'" > "${plain}"
    sops --encrypt --filename-override "${TUNNEL_CREDENTIALS_SECRET}" "${plain}" > "${TUNNEL_CREDENTIALS_SECRET}"
  )
  echo "${TUNNEL_CREDENTIALS_SECRET}: encrypted again. Commit it."
fi

# --- 5. Flux auto-bootstrap manifests --------------------------------------------------

step "5. Make the Flux auto-bootstrap manifests"

# Secret sops-age: Flux decrypts the SOPS-encrypted files with this key.
(
  umask 077
  cat > "${OUT_DIR}/sops-age.yaml" <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: sops-age
  namespace: flux-system
type: Opaque
data:
  age.agekey: $(base64 < "${AGE_KEY_FILE}" | tr -d '\n')
EOF
)
echo "sops-age.yaml: made (contains the age private key)"

# FluxInstance: the Flux distribution and the Git repository to apply.
cat > "${OUT_DIR}/flux-instance.yaml" <<EOF
apiVersion: fluxcd.controlplane.io/v1
kind: FluxInstance
metadata:
  name: flux
  namespace: flux-system
spec:
  distribution:
    version: "2.x"
    registry: "ghcr.io/fluxcd"
    artifact: "oci://ghcr.io/controlplaneio-fluxcd/flux-operator-manifests"
  components:
    - source-controller
    - source-watcher
    - kustomize-controller
    - helm-controller
    - notification-controller
  cluster:
    type: kubernetes
    size: medium
    multitenant: false
    networkPolicy: true
    domain: "cluster.local"
  sync:
    kind: GitRepository
    url: "${FLUX_SYNC_URL}"
    ref: "${FLUX_SYNC_REF}"
    path: "${FLUX_SYNC_PATH}"
EOF
echo "flux-instance.yaml: made (${FLUX_SYNC_URL}, ${FLUX_SYNC_REF}, ${FLUX_SYNC_PATH})"

# ResourceSet flux-operator: updates the Flux Operator automatically.
# This is the same ResourceSet that 'flux operator install' makes.
cat > "${OUT_DIR}/flux-operator-resourceset.yaml" <<'EOF'
apiVersion: fluxcd.controlplane.io/v1
kind: ResourceSet
metadata:
  name: flux-operator
  namespace: flux-system
  labels:
    app.kubernetes.io/name: flux-operator
    app.kubernetes.io/instance: flux-operator
  annotations:
    fluxcd.controlplane.io/reconcileTimeout: "5m"
spec:
  wait: true
  inputs:
    - url: oci://ghcr.io/controlplaneio-fluxcd/flux-operator-manifests
      interval: "1h"
  resources:
    - apiVersion: source.toolkit.fluxcd.io/v1
      kind: OCIRepository
      metadata:
        name: << inputs.provider.name >>
        namespace: << inputs.provider.namespace >>
      spec:
        interval: << inputs.interval | quote >>
        url: << inputs.url | quote >>
        ref:
          tag: latest
    - apiVersion: kustomize.toolkit.fluxcd.io/v1
      kind: Kustomization
      metadata:
        name: << inputs.provider.name >>
        namespace: << inputs.provider.namespace >>
      spec:
        interval: 24h
        retryInterval: 5m
        timeout: 5m
        wait: true
        prune: true
        force: true
        deletionPolicy: Orphan
        serviceAccountName: << inputs.provider.name >>
        sourceRef:
          kind: OCIRepository
          name: << inputs.provider.name >>
        path: ./flux-operator
        commonMetadata:
          labels:
            app.kubernetes.io/name: flux-operator
            app.kubernetes.io/instance: flux-operator
        patches:
          - patch: |-
              - op: replace
                path: "/spec/selector/matchLabels"
                value:
                  app.kubernetes.io/name: flux-operator
                  app.kubernetes.io/instance: flux-operator
              - op: replace
                path: "/spec/template/metadata/labels"
                value:
                  app.kubernetes.io/name: flux-operator
                  app.kubernetes.io/instance: flux-operator
              - op: add
                path: "/spec/template/spec/containers/0/env/-"
                value:
                  name: REPORTING_INTERVAL
                  value: "30s"
            target:
              kind: Deployment
EOF
echo "flux-operator-resourceset.yaml: made"

# --- 6. Control plane patch with inline manifests ------------------------------

step "6. Make the control plane patch with the inline manifests"
export CLUSTER_NAME CONTROL_PLANE_IP INSTALL_DISK TALOS_VERSION SCHEMATIC_ID K8S_API_HOSTNAME TALOS_API_HOSTNAME
# Replace only these variables. Other "$" text (for example "$patch") stays.
ENVSUBST_VARS='${CLUSTER_NAME} ${CONTROL_PLANE_IP} ${INSTALL_DISK} ${TALOS_VERSION} ${SCHEMATIC_ID} ${K8S_API_HOSTNAME} ${TALOS_API_HOSTNAME}'
envsubst "${ENVSUBST_VARS}" < controlplane-patch.template > "${OUT_DIR}/controlplane-patch.yaml"
for entry in "${MANIFESTS[@]}"; do
  IFS='|' read -r name file url <<< "${entry}"
  {
    echo "---"
    echo "apiVersion: v1alpha1"
    echo "kind: KubeInlineManifestConfig"
    echo "name: ${name}"
    echo "manifest: |-"
    # Indent each line by 4 spaces. Remove trailing white space.
    sed -e 's/[[:space:]]*$//' -e 's/^./    &/' "${OUT_DIR}/${file}"
  } >> "${OUT_DIR}/controlplane-patch.yaml"
  printf '%-34s %8s bytes\n' "${file}" "$(wc -c < "${OUT_DIR}/${file}" | tr -d ' ')"
done

# --- 7. Common patch -------------------------------------------------------------

step "7. Make the common patch (all nodes)"
envsubst "${ENVSUBST_VARS}" < talos-patch.template > "${OUT_DIR}/talos-patch.yaml"
echo "talos-patch.yaml: made"

# --- 8. Cluster secrets (only if secrets.yaml does not exist) --------------------

step "8. Cluster secrets"
if [[ -s secrets.yaml ]]; then
  echo "secrets.yaml: exists, used again (the cluster secrets stay the same)"
else
  talosctl gen secrets --output-file secrets.yaml
  echo "secrets.yaml: made. Keep a backup. Do not commit it."
fi

# --- 9. Machine configuration ----------------------------------------------------

step "9. Make controlplane.yaml, worker.yaml and talosconfig (Talos ${TALOS_VERSION})"
talosctl gen config "${CLUSTER_NAME}" "https://${CONTROL_PLANE_IP}:6443" \
  --with-secrets secrets.yaml \
  --install-disk "${INSTALL_DISK}" \
  --install-image "factory.talos.dev/metal-installer/${SCHEMATIC_ID}:${TALOS_VERSION}" \
  --talos-version "${TALOS_VERSION}" \
  --config-patch "@${OUT_DIR}/talos-patch.yaml" \
  --config-patch-control-plane "@${OUT_DIR}/controlplane-patch.yaml" \
  --output-types controlplane,worker,talosconfig \
  --output . \
  --force
talosctl --talosconfig=./talosconfig config endpoint "${CONTROL_PLANE_IP}"
talosctl --talosconfig=./talosconfig config node "${CONTROL_PLANE_IP}"
printf 'controlplane.yaml: %s bytes\n' "$(wc -c < controlplane.yaml | tr -d ' ')"

# --- 10. Validate -------------------------------------------------------------------

step "10. Validate the machine configuration"
talosctl validate --mode metal --config controlplane.yaml
talosctl validate --mode metal --config worker.yaml

# --- 11. Next steps -------------------------------------------------------------------

step "11. Next steps"
cat <<EOF
Files are in ${SCRIPT_DIR}. Do not commit them.

1. Boot each node from the Talos ISO:
     https://factory.talos.dev/image/${SCHEMATIC_ID}/${TALOS_VERSION}/metal-amd64.iso

2. Apply the configuration:
     talosctl apply-config --insecure --nodes ${CONTROL_PLANE_IP} --file controlplane.yaml
EOF
for ip in "${WORKER_IPS[@]}"; do
  echo "     talosctl apply-config --insecure --nodes ${ip} --file worker.yaml"
done
cat <<EOF

3. Bootstrap the cluster (one time only):
     talosctl --talosconfig=./talosconfig bootstrap

4. Get the kubeconfig:
     talosctl --talosconfig=./talosconfig kubeconfig ./kubeconfig
     export KUBECONFIG=\$PWD/kubeconfig

5. Do a health check. Talos applies Cilium, Flux and the other inline manifests:
     talosctl --talosconfig=./talosconfig health
     kubectl get nodes
     kubectl -n kube-system exec ds/cilium -- cilium-dbg status

6. Flux bootstraps itself from ${FLUX_SYNC_URL} (${FLUX_SYNC_PATH}). Monitor it:
     kubectl -n flux-system get fluxinstance flux
     flux get kustomizations

Keep a backup of secrets.yaml and generated/age.agekey.
EOF
