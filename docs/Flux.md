# GitOps with Flux

Flux keeps the cluster state the same as the manifests in this Git repository. This document shows how to install Flux with the Flux Operator, and how to connect Flux to the repository.

## Automatic bootstrap (next build)

In the next build, you do not install Flux by hand. `manifests/machineconfig/createMachineConfig.sh` adds the Flux Operator, the ResourceSet `flux-operator`, the FluxInstance and the Secret `sops-age` to the Talos inline manifests. When you bootstrap the cluster, Talos applies them. Then Flux applies the repository. Refer to [KubernetesProvisioning.md](KubernetesProvisioning.md).

- The FluxInstance has no `pullSecret`. The repository is public, so Flux can read it without a token.
- To change the repository, the branch or the path, change `FLUX_SYNC_URL`, `FLUX_SYNC_REF` and `FLUX_SYNC_PATH` in the script.

The sections below show the manual procedure, used in the current build.

## Install the Flux Operator

1. Install the flux CLI: `brew install fluxcd/tap/flux`
2. Make a FluxInstance file (for example, `flux-instance.yaml`). This repository has a copy in `manifests/flux-instance.yaml`:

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

3. Install the Flux Operator and the FluxInstance in the cluster. The command uses your kubeconfig:

   ```bash
   flux operator install -f flux-instance.yaml
   ```

Example output:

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

## Connect Flux to the Git repository

- Git repository: <https://github.com/PodZonePlatformEngineering/t630-talos-cluster>
- Flux needs a GitHub fine-grained Personal Access Token (PAT). Give the PAT these permissions:
  - Contents: read and write
  - Administration: read-only
  - Metadata: read-only

1. Export the PAT: `export GITHUB_TOKEN=github_pat_...`
2. Make a Secret for the PAT:

   ```bash
   echo $GITHUB_TOKEN | flux operator create secret basic-auth flux-system \
     --namespace=flux-system \
     --username=git \
     --password-stdin
   ```

   Example output:

   ```log
   ✔ Secret flux-system/flux-system applied successfully
   ```

3. Add a sync section to the FluxInstance `spec`. The sync section specifies the Git repository and the cluster path in the repository. `manifests/papegaai.yaml` shows the sync section:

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
       path: "clusters/staging"
       pullSecret: "flux-system"
   ```

4. Apply the change. You can edit the FluxInstance in the cluster: `kubectl -n flux-system edit fluxinstance flux`. Or you can add the sync section to `flux-instance.yaml` and apply the full file again.

## Repository structure

The repository structure comes from the Flux example <https://github.com/fluxcd/flux2-kustomize-helm-example>.

| Path | Purpose |
|------|---------|
| `clusters/staging/` | The Flux sync path for papegaai |
| `clusters/production/` | Example only. No cluster uses it. |
| `infrastructure/controllers/` | Controllers: cert-manager, Envoy Gateway, cloudflared |
| `infrastructure/controllers/cloudflared/` | Cloudflare Tunnel: routes, encrypted credentials, Deployment |
| `infrastructure/configs/` | Controller configuration: ClusterIssuer, Gateway |
| `apps/base/` | Application base manifests (podinfo) |
| `apps/staging/` | papegaai values for the applications |

Flux applies the manifests in this sequence:

1. `infra-controllers` applies `infrastructure/controllers/`.
2. `infra-configs` applies `infrastructure/configs/`, after `infra-controllers` is ready.
3. `apps` applies `apps/staging/`, after `infra-configs` is ready.

The cluster does not use `flux bootstrap`. Thus, the `clusters/*/` directories do not have `flux-system/` files.

## Flux console

1. Start port forwarding: `kubectl -n flux-system port-forward svc/flux-operator 9080:9080`
2. Open the **Flux console** at <http://localhost:9080/>.

## Test the example workload

1. Start port forwarding to the Envoy Gateway:

   ```bash
   kubectl -n envoy-gateway-system port-forward $(kubectl -n envoy-gateway-system get svc -l gateway.envoyproxy.io/owning-gateway-name=envoy -o name) 8080:80
   ```

2. Send a request with curl:

   ```bash
   $ curl -H "Host: podinfo.staging" http://localhost:8080
   {
     "hostname": "podinfo-f58b8f694-cr4r6",
     "node": "talos-7qx-p9o",
     "version": "7.1.0",
     "revision": "22cc9488154ed7ab702cb3977d833e484edc4f81",
     "color": "#1f4e8c",
     "logo": "/ui/cuddle_clap.gif",
     "message": "greetings from podinfo",
     "goos": "linux",
     "goarch": "amd64",
     "runtime": "go1.27.5",
     "num_goroutine": "16",
     "num_cpu": "4"
   }
   ```

## Flux diagnostics

- Use the **Flux console** (see above).
- You can also use the flux CLI. For example:

```bash
$ watch flux get helmreleases --all-namespaces

NAMESPACE           	NAME                	REVISION	SUSPENDED	READY	MESSAGE
cert-manager        	cert-manager        	1.19.1  	False    	True 	Helm install succeeded
envoy-gateway-system	envoy-gateway       	1.8.0   	False    	True 	Helm install succeeded
podinfo             	podinfo             	6.11.2  	False    	True 	Helm install succeeded
```
