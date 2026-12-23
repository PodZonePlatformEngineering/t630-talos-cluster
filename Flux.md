# GitOps

## Flux Operator

 - Pre-requisite: Install fluxctl: `brew install fluxcd/tap/flux`
 - Install Flux Operator into cluster (uses kubeconfig)
 - Add a flux instance (e.g. flux-instance.yaml):

```yaml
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
```

- Apply to the cluster: `flux operator install -f flux-instance.yaml`

```log
◎ Downloading artifacts...
✔ Download completed in 3s
◎ Installing Flux Operator in flux-system namespace...
✔ CustomResourceDefinition/fluxinstances.fluxcd.controlplane.io created
✔ CustomResourceDefinition/fluxreports.fluxcd.controlplane.io created
✔ CustomResourceDefinition/resourcesetinputproviders.fluxcd.controlplane.io created
✔ CustomResourceDefinition/resourcesets.fluxcd.controlplane.io created
✔ Namespace/flux-system created
✔ ClusterRole/flux-operator-edit created
✔ ClusterRole/flux-operator-view created
✔ ClusterRole/flux-web-admin created
✔ ClusterRole/flux-web-user created
✔ ClusterRoleBinding/flux-operator-cluster-admin created
✔ ServiceAccount/flux-system/flux-operator created
✔ Service/flux-system/flux-operator created
✔ Deployment/flux-system/flux-operator created
◎ Waiting for Flux Operator to be ready...
✔ Flux Operator has been installed successfully
◎ Installing the Flux instance...
✔ FluxInstance/flux-system/flux created
◎ Waiting for Flux instance to be ready...
✔ Flux has been installed successfully
◎ Configuring automatic updates...
✔ ResourceSet/flux-system/flux-operator created
◎ Waiting for auto-update to be ready...
✔ Flux Operator version: v0.65.0
✔ Flux Distribution version: v2.10.2
✔ Installation completed in 1m45s
```

## Sync to a Git repo

- Git repo URL: <https://github.com/PodZonePlatformEngineering/t630-talos-cluster>
- GITHUB_TOKEN: Fine-Grained Personal Access Token (PAT) with Contents (Read and write), Administration (Read-only), and Metadata (Read-only)
- Create and export GITHUB_TOKEN: `export GITHUB_TOKEN=github_pat_...`
- Create FluxInstance definition (e.g. papegaai.yaml), specifying Git repo, and a path in the repo for the cluster:

```yaml
apiVersion: fluxcd.controlplane.io/v1
kind: FluxInstance
metadata:
  name: flux
  namespace: flux-system
spec:
  sync:
    kind: GitRepository
    url: "https://github.com/PodZonePlatformEngineering/t630-talos-cluster"
    ref: "refs/heads/main"
    path: "clusters/papegaai"
    pullSecret: "flux-system"
```

```bash
echo $GITHUB_TOKEN | flux operator create secret basic-auth flux-system   --namespace=flux-system   --username=git   --password-stdin
✔ Secret flux-system/flux-system applied succefuly
```

- Set up port forwarding to view console: `kubectl -n flux-system port-forward svc/flux-operator 9080:9080`
- Add kustomizations: `git clone https://github.com/fluxcd/flux2-kustomize-helm-example.git`
- 

