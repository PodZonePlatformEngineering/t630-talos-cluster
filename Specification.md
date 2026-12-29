# Specification

> Approved 2026-12-29 (change process 2026-12-29 13:00).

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
- CNI, current build: Flannel (the Talos default). The current build uses default settings where possible.
- CNI, next build: Cilium. The Cilium design is not specified yet. [See work package WP-08]

## 4. Talos Linux

- Make the boot image with the Talos Image Factory (<https://factory.talos.dev/>).
- The image must include these Siderolabs system extensions:
  - `amd-ucode`
  - `realtek-firmware`
- Client tool: `talosctl` 1.14.8.
- Cluster name: `papegaai`.
- Generate the machine configuration with `talosctl gen config`.
- The files in `manifests/` (`controlplane.yaml`, `worker.yaml`, `talosconfig`) are examples only. They are copies of the working files with the private keys and tokens removed.
- Before you commit a new copy of a machine configuration file, remove all private keys, tokens and encryption secrets.
- Keep the working machine configuration files outside the repository.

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
- Authentication: Secret `flux-system` in `flux-system`, basic-auth, username `git`, password is a fine-grained GitHub PAT.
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
| Envoy Gateway | envoy-gateway-system | OCI `docker.io/envoyproxy/gateway-helm` | `>= 1.8.0-rc.0` |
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
- The Kubernetes API and Talos API certificates must accept the names that clients use. Add them to `cluster.apiServer.certSANs` and `machine.certSANs` in the machine configuration.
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
