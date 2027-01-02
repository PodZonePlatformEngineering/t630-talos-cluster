# Specification

> Approved 2026-12-29 (change process 2026-12-29 13:00).
>
> Approved 2027-01-02 (change process 2027-01-02 11:27).
>
> Approved 2027-01-02 (change process 2027-01-02 13:36).

## 1. Scope

- This repository defines the papegaai Kubernetes cluster.
- The cluster runs Talos Linux on three HP t630 thin clients.
- Flux manages the cluster state from this repository (GitOps).
- The repository is public on purpose. It is training and documentation material. Each change must keep the documentation correct.
- The cluster is rebuilt from the start many times. It does not hold a sensitive workload.
- The workload (podinfo) is an example only.

## 2. Hardware

| Item | Value |
|------|-------|
| Device | HP t630 thin client |
| SoC | AMD GX-420GI (4 cores, amd64) |
| NIC | Realtek RTL8111/8168 Gigabit |
| Memory | 24 GB RAM (8 GB + 16 GB) per node |
| Disks | 120 GB + 240 GB per node |
| Install disk | `/dev/sda` on all nodes |

## 3. Nodes and network

| Hostname | Role | IP address |
|----------|------|------------|
| ergaster | Control plane | 192.168.0.138 |
| denisova | Worker | 192.168.0.139 |
| rudolfensis | Worker | 192.168.0.100 |

- The Kubernetes API endpoint is `https://192.168.0.138:6443`.
- The control plane has one node. The cluster is not highly available.
- CNI: Cilium (section 4.2), since the rebuild on 2027-01-02. The first build used Flannel (the Talos default).
- Talos v1.15.0, Kubernetes v1.38.0.

## 4. Talos Linux

- Make the boot image with the Talos Image Factory (<https://factory.talos.dev/>).
- The image must include these Siderolabs system extensions:
  - `amd-ucode`
  - `realtek-firmware`
- Client tool: `talosctl`. The first build used 1.14.8. The scripted build uses the local `talosctl` version (now 1.15.0).
- Cluster name: `papegaai`.
- Generate the machine configuration with `talosctl gen config`.
- The files in `manifests/` (`controlplane.yaml`, `worker.yaml`, `talosconfig`) are examples only. They are copies of the working files with the private keys and tokens removed.
- Before you commit a new copy of a machine configuration file, remove all private keys, tokens and encryption secrets.
- Keep the working machine configuration files outside the repository.

### 4.1 Machine configuration generation

- The script `manifests/machineconfig/createMachineConfig.sh` makes the Talos machine configuration for the next build. It replaces `createDefinitions.sh` and `createCluster.template`.
- The script only makes files. At the end, it shows the commands to apply the configuration and to bootstrap the cluster.
- The script has one block of settings at the start:

| Setting | Value |
|---------|-------|
| Cluster name | `papegaai` |
| Control plane IP address | `192.168.0.138` |
| Worker IP addresses | `192.168.0.139`, `192.168.0.100` |
| Install disk | `/dev/sda` |
| Talos version | Same as the local `talosctl` (now `v1.15.0`) |
| Cilium version | Latest stable (now `1.20.6`) |
| Gateway API version | `v1.6.3`, experimental channel. Cilium 1.20.6 uses v1.6.3. Envoy Gateway uses the experimental channel. |
| kubelet-serving-cert-approver | `v0.12.1` |
| metrics-server | `v0.9.2` |
| piraeus-operator | `v2.12.1` |

- The script does these steps:
  1. Get the Image Factory schematic ID: send `schematic.yaml` to `https://factory.talos.dev/schematics`. The schematic has the extensions `siderolabs/amd-ucode`, `siderolabs/realtek-firmware` and `siderolabs/drbd`.
  2. Download these manifests into `manifests/machineconfig/generated/`, only if the file does not exist: kubelet-serving-cert-approver, metrics-server, piraeus-operator and the Gateway API CRDs.
  3. Make `cilium.yaml` with `helm template` (section 4.2).
  4. Make the control plane patch from `controlplane-patch.template`. The patch adds the five manifests as `cluster.inlineManifests`.
  5. Make the common patch from `talos-patch.template`.
  6. Make the cluster secrets with `talosctl gen secrets`, only if `secrets.yaml` does not exist. The secrets stay the same across rebuilds.
  7. Make `controlplane.yaml`, `worker.yaml` and `talosconfig` with `talosctl gen config --with-secrets secrets.yaml` and the patches.
  8. Validate the files with `talosctl validate --mode metal`.
  9. Show the commands to apply the configuration, bootstrap the cluster, get the kubeconfig and install Flux.
- The machine configuration has these settings:
  - Installer image `factory.talos.dev/metal-installer/<schematic-id>:<talos-version>`.
  - Kernel modules `drbd` (`usermode_helper=disabled`) and `drbd_transport_tcp`, for the future storage section.
  - kubelet serving certificate rotation (`serverTLSBootstrap: true`). kubelet-serving-cert-approver approves the certificates.
  - No Flannel and no kube-proxy. Cilium replaces them.
  - Kubernetes API certificate SANs: `k8s-papegaai.obzerva.co.uk`, `127.0.0.1` and `192.168.0.138`.
  - `machine.certSANs`: `talos-papegaai.obzerva.co.uk`, `127.0.0.1` and `192.168.0.138`.
- Git ignores all generated files: `secrets.yaml`, `controlplane.yaml`, `worker.yaml`, `talosconfig`, `kubeconfig` and the `generated/` directory (patches, downloaded and generated manifests).
- Talos 1.14 and later use one configuration document for each component. The patches use `KernelModuleConfig`, `KubeletConfig` (`serverTLSBootstrap: true`), `KubeAPIServerConfig` (`certExtraSANs`), `KubeProxyConfig` (`enabled: false`), a delete patch for `KubeFlannelCNIConfig`, and one `KubeInlineManifestConfig` for each inline manifest.
- `cilium.yaml` contains secrets (`cilium-ca`, `hubble-relay-client-certs`, `hubble-server-certs`). A sanitized copy, with the Secret data removed, is in `manifests/cilium.example.yaml` for training.

### 4.2 Cilium

- Talos installs Cilium at bootstrap from `cluster.inlineManifests`. A later work package moves Cilium management to a Flux HelmRelease (WP-11).
- Cilium version: latest stable (now `1.20.6`).
- Helm values come from docs/Cilium.md. These Talos values are necessary:
  - `ipam.mode=kubernetes`, `kubeProxyReplacement=true`
  - `k8sServiceHost=localhost`, `k8sServicePort=7445` (KubePrism)
  - `cgroup.autoMount.enabled=false`, `cgroup.hostRoot=/sys/fs/cgroup`
  - The reduced agent capabilities in docs/Cilium.md
- Enabled features: Hubble, Hubble Relay, Hubble UI, L7 proxy, L2 announcements, LB IPAM, Cilium Ingress controller (shared load balancer mode), Cilium Gateway API.
- The Gateway API CRDs are inline manifests. Thus, they exist before Cilium starts.

### 4.3 LoadBalancer IP addresses

- LB IPAM pool: `192.168.0.200` to `192.168.0.209`. The router DHCP pool is `192.168.0.100` to `192.168.0.199`.
- This cluster is for network training. Three north-south entry points are available. Each has its own VIP and its own L2 announcement policy:

| Entry point | Controller | VIP |
|-------------|------------|-----|
| Cilium Ingress (shared) | Cilium | `192.168.0.200` |
| Cilium Gateway | Cilium Gateway API | `192.168.0.201` |
| Envoy Gateway `envoy` | Envoy Gateway | `192.168.0.202` |
| Reserved | — | `192.168.0.203` to `192.168.0.209` |

- Flux applies the IP pool, the L2 announcement policies, the Cilium Gateway and the Ingress example (`infrastructure/configs/`).
- podinfo is available through all three entry points, for comparison.

### 4.4 Flux auto-bootstrap

- The next build installs Flux at bootstrap from the Talos inline manifests. You do not install Flux by hand.
- `createMachineConfig.sh` adds these inline manifests after the five manifests in section 4.1:

| Inline manifest | Source | Contains secrets |
|-----------------|--------|------------------|
| `flux-operator` | Flux Operator `install.yaml`, pinned (now `v0.66.0`), downloaded only if missing | No |
| `flux-operator-resourceset` | ResourceSet `flux-operator`: updates the Flux Operator automatically, as `flux operator install` does | No |
| `flux-instance` | `generated/flux-instance.yaml`, made each time from the script variables and the FluxInstance settings in section 5.1 | No |
| `sops-age` | Secret `sops-age` in `flux-system`, made from `generated/age.agekey` | Yes |

- All four files are in `generated/`. Git ignores `generated/`.
- Script variables: `FLUX_SYNC_URL` (default `https://github.com/PodZonePlatformEngineering/t630-talos-cluster`), `FLUX_SYNC_REF` (default `refs/heads/main`) and `FLUX_SYNC_PATH` (default `clusters/staging`).
- No GitHub Secret. The repository is public. The FluxInstance has no `pullSecret`.
- After bootstrap, Flux applies the repository. You do not need `kubectl` access to install workloads.

#### SOPS age key

- If `generated/age.agekey` does not exist, the script makes a new post-quantum key with `age-keygen` (file mode 600).
- The script writes the public key to `age.public` and to `.sops.yaml`. Commit these two files. Never commit `generated/age.agekey`.
- If the script makes a new key, it must encrypt the cluster secrets again with the new key. Now this is the cloudflared credentials Secret (`infrastructure/controllers/cloudflared/credentials.sops.yaml`).
  - The script reads the tunnel credentials JSON from the environment variable `CLOUDFLARED_CREDENTIALS`. Use `secretctl run` to set it from the secrets store.
  - If `CLOUDFLARED_CREDENTIALS` is not set, the script reads `~/.cloudflared/<tunnel-id>.json`.
  - If the credentials are not available, the script stops with an error. It does not make a machine configuration that cannot decrypt the cluster secrets.
- Keep a backup of `generated/age.agekey` with `secrets.yaml`.
- For the next build, `generated/age.agekey` is a copy of the current cluster key (from `/Users/martincolley/workspace/papegaai/age.agekey`). Thus, the script does not make a new key, and the committed encrypted files stay valid for the current cluster.

## 5. GitOps with Flux

### 5.1 Flux installation

- Install Flux with the Flux Operator (`flux operator install`).
- The FluxInstance is `flux` in namespace `flux-system`.
- Distribution: Flux `2.x` from `ghcr.io/fluxcd`.
- Components: source-controller, source-watcher, kustomize-controller, helm-controller, notification-controller.
- Cluster settings: size `medium`, `multitenant: false`, `networkPolicy: true`, domain `cluster.local`.
- The Flux Operator updates itself automatically (ResourceSet `flux-operator`).

### 5.2 Git synchronization

- Source: <https://github.com/PodZonePlatformEngineering/t630-talos-cluster>, branch `main`.
- Sync path: `clusters/staging`. The live FluxInstance was changed in the cluster to use this path. `manifests/papegaai.yaml` and docs/Flux.md must agree. [See work package WP-03]
- Authentication: current build: Secret `flux-system` in `flux-system`, basic-auth, username `git`, password is a fine-grained GitHub PAT. Next build: no pull Secret (public repository, section 4.4).
- The PAT has these permissions: Contents (read and write), Administration (read-only), Metadata (read-only).

### 5.3 Repository layout

| Path | Purpose |
|------|---------|
| `clusters/staging/` | Flux entry point for papegaai |
| `clusters/production/` | Example Flux entry point for a production cluster. Not applied to a cluster. |
| `infrastructure/controllers/` | Cluster controllers (Helm releases and deployments) |
| `infrastructure/configs/` | Configuration for the controllers (issuers, gateways, secrets) |
| `apps/base/` | Application base manifests |
| `apps/staging/` | Overlay for papegaai |
| `apps/production/` | Example production overlay. Not applied to a cluster. |
| `manifests/` | Bootstrap manifests that are applied by hand |
| `docs/` | Training documentation |
| `scripts/validate.sh` | Manifest validation with flux-schema |

- The `clusters/*/` directories do not contain `flux-system/` files. The Flux Operator installs Flux. The cluster does not use `flux bootstrap`.

### 5.4 Reconciliation order

1. `ArtifactGenerator` `flux-system` makes two artifacts from the Git source: `infrastructure` and `apps`.
2. Kustomization `infra-controllers` applies `./controllers`.
3. Kustomization `infra-configs` applies `./configs`. It depends on `infra-controllers`.
4. Kustomization `apps` applies `./staging`. It depends on `infra-configs`.

- All Kustomizations use `interval: 1h`, `retryInterval: 2m`, `timeout: 5m` and `prune: true`.
- `infra-controllers` decrypts SOPS-encrypted files with Secret `sops-age`.

## 6. Infrastructure components

| Component | Namespace | Source | Version |
|-----------|-----------|--------|---------|
| cert-manager | cert-manager | OCI `quay.io/jetstack/charts/cert-manager` | `1.x` |
| Envoy Gateway | envoy-gateway-system | OCI `docker.io/envoyproxy/gateway-helm` | `1.10.x` (stable patch releases only) |
| Cilium, Gateway API CRDs, kubelet-serving-cert-approver, metrics-server, piraeus-operator | various | Talos inline manifests (section 4.1) | Pinned |
| cloudflared | cloudflared | Image `cloudflare/cloudflared` | `2026.12.2` |

### 6.1 cert-manager

- CRDs are installed by the Helm chart.
- Gateway API support is on (`enableGatewayAPI: true`).
- ClusterIssuer `letsencrypt` uses ACME HTTP-01 through Gateway `envoy`.
- papegaai (staging) uses the Let's Encrypt staging server.

### 6.2 Envoy Gateway

- GatewayClass `envoy`.
- Gateway `envoy` in `envoy-gateway-system` has one HTTP listener on port 80. It accepts routes from all namespaces.
- There is no HTTPS listener in the cluster. Cloudflare terminates TLS at its edge (see 6.3).
- The Gateway and HTTPRoute send test traffic to podinfo.

### 6.3 Cloudflare Tunnel (in progress)

- The cloudflared Deployment connects the cluster to Cloudflare without inbound ports.
- Replicas: 2.
- The tunnel is locally managed. The routes (ingress rules) are in Git, in a ConfigMap. They are not set in the Cloudflare dashboard.
- Tunnel name: `papegaai`. Tunnel ID: `a59daf96-a1c8-4b7e-8904-23b08b019b4f`.
- The API hostnames have one subdomain level only. The Cloudflare Universal SSL certificate covers `*.obzerva.co.uk`, but not `*.papegaai.obzerva.co.uk`.
- The tunnel has these routes:

| Public hostname | Protocol | Cluster target | Purpose |
|-----------------|----------|----------------|---------|
| `papegaai.obzerva.co.uk` | HTTP | Envoy Gateway `envoy` Service, port 80 | Gateway HTTPRoute traffic (podinfo) |
| `k8s-papegaai.obzerva.co.uk` | TCP | `192.168.0.138:6443` | Remote access to the Kubernetes API |
| `talos-papegaai.obzerva.co.uk` | TCP | `192.168.0.138:50000` | Remote access to the Talos API |
| (all other) | — | `http_status:404` | Catch-all rule |

- Create the tunnel and its DNS records with the `cloudflared tunnel create` and `cloudflared tunnel route dns` commands.
- The tunnel credentials are in Secret `cloudflared-credentials` (`infrastructure/controllers/cloudflared/credentials.sops.yaml`). The Secret is encrypted with SOPS.
- The ConfigMap, the Secret and the Deployment are in the same Kustomization directory. Thus, Flux applies the Secret and the ConfigMap with the Deployment.
- Do not enable a TCP route before a Cloudflare Access policy protects its hostname.
- cloudflared reads the configuration from the ConfigMap and the credentials from the Secret.
- The liveness probe uses `/ready` on port 2000.
- The podinfo HTTPRoute must include the hostname `papegaai.obzerva.co.uk`.
- A Cloudflare Access policy must protect `k8s-papegaai.obzerva.co.uk` and `talos-papegaai.obzerva.co.uk`. Access applications: "papegaai Kubernetes API" and "papegaai Talos API". Policy: "papegaai API admins" (one email address, one-time PIN login, 24-hour session).
- Remote clients connect to the TCP routes with `cloudflared access tcp`. Then `kubectl` and `talosctl` use the local port.
- The Kubernetes API and Talos API certificates must accept the names that clients use. Add them to `KubeAPIServerConfig.certExtraSANs` and `machine.certSANs` in the machine configuration (section 4.1).
- The remote API routes work only while the cloudflared pods run. If the cluster is down, use the local network.

## 7. Secrets management

- Encrypt all secrets in Git with SOPS and age.
- `.sops.yaml` encrypts only the `data` and `stringData` fields.
- The age public recipient is in `age.public`.
- The age private key is in Secret `sops-age` in namespace `flux-system`. It must never be in Git.
- Flux Kustomizations that apply encrypted files must set `decryption.provider: sops` and `decryption.secretRef.name: sops-age`.

## 8. Applications

- podinfo is the example workload.
- Source: HelmRepository `https://stefanprodan.github.io/podinfo`.
- Namespace: `podinfo`.
- Redis is enabled.
- HTTPRoute hostnames on papegaai: `podinfo.staging` and `papegaai.obzerva.co.uk`, through Gateway `envoy`, section `http`.

## 9. Validation

- Run `scripts/validate.sh` before each push to `main`.
- It uses flux-schema with `.fluxschema.yml`. It skips `/sops` fields in Secrets.

## 10. Documentation

- Keep the Markdown documentation up to date. Extend it to give training material.
- Update the documents in docs/ and README.md with each change set, where applicable.
- Use Simplified Technical English in all documentation.
