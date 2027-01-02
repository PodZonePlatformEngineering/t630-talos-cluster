# Plan

## Current

## Backlog

### WP-01 Keep example machine configuration free of secrets

- Add a `.gitignore` entry for working Talos files (`*.agekey`, `kubeconfig`, working machine configuration).
- Add a README to `manifests/` that says the files are examples with the secrets removed.

### WP-11 Flux manages Cilium with a HelmRelease

- Add a Cilium HelmRelease with the same values as `cilium.yaml`.
- Decide what happens to the Cilium inline manifest after Flux takes over.

### WP-14 Storage with Piraeus and LINSTOR

- Future section on storage. Uses DRBD and piraeus-operator from WP-08.

### WP-15 Extend and maintain docs/KubernetesProvisioning.md

- Extend docs/KubernetesProvisioning.md: distributions, desktop development (Docker, KIND), Talos, and the three provisioning walk-throughs (manual, scripted, Cluster API).
- Update it with each change to the provisioning process.

## Complete

### WP-17 Test remote API access through the tunnel (2027-01-02)

- Test `cloudflared access tcp` for `k8s-papegaai.obzerva.co.uk` and `talos-papegaai.obzerva.co.uk`. The Access login (one-time PIN) needs the user.
- Add the remote access procedure to README.md (from WP-07).
- Result: the user tested `cloudflared access tcp` with the Access login. `kubectl` and `talosctl` work through the tunnel. Added the procedure to README.md.

### WP-12 North-south entry points with Cilium LB IPAM (2027-01-02, PR #7)

Added `infrastructure/configs/cilium-lb.yaml` and `cilium-gateway.yaml`. Changed `gateway.yaml` (Envoy Gateway VIP) and `apps/staging/podinfo-values.yaml` (Ingress and two HTTPRoute parents).


- Add the IP pool `192.168.0.200-209` and three L2 announcement policies to `infrastructure/configs/`.
- Assign the VIPs: Cilium Ingress `.200`, Cilium Gateway `.201`, Envoy Gateway `.202` (Specification.md section 4.3).
- Add a Cilium GatewayClass and Gateway, and an Ingress example for podinfo.
- Add HTTPRoutes so that podinfo is available through all three entry points.
- Depends on WP-08 and the cluster rebuild.
- Verified after merge: the three Services have `.200` (Cilium Ingress), `.201` (Cilium Gateway) and `.202` (Envoy Gateway). podinfo answers through all three VIPs and through the tunnel. The HTTPRoute is accepted by both Gateways. Envoy Gateway copies the `Gateway.spec.infrastructure` labels and annotations to its Service.

### WP-10 Refactor docs/Manifests.md (2027-01-02)

- Describe the inline manifests that `createMachineConfig.sh` adds: source, pinned version and purpose.
- Remove the cluster09 web server material. Correct the table (the `helm template` command must not be in a table cell).
- Rewrite in STE.

### WP-09 Refactor docs/Talos.md (2027-01-02)

- Align docs/Talos.md with papegaai (bare metal HP t630, talosctl 1.14.8, Flux Operator).
- Comment out the hypervisor (Proxmox, QEMU), CAPI, proxy and VIP material. Keep it for later iterations.
- Rewrite in STE.

### WP-13 Rebuild papegaai with Cilium (2027-01-02)

- Rebuild the cluster with the WP-08 machine configuration. Install Flux (docs/Flux.md).
- Test: nodes Ready, Cilium status, Hubble, metrics-server (`kubectl top nodes`), kubelet certificates approved, Flux Ready, tunnel connected, the three VIPs.
- Test remote API access with `cloudflared access tcp` (from WP-07).

Result:

- Upgraded all nodes to Talos v1.15.0 (amd-ucode, realtek-firmware, drbd), reset them, applied the new configuration and bootstrapped. Kubernetes v1.38.0.
- Talos accepted the 1.91 MB control plane configuration (R1). Talos applied the FluxInstance after its CRD (R6).
- Cilium 1.20.6 OK, kube-proxy replacement, no Flannel, no kube-proxy. Hubble OK. `kubectl top nodes` works. 6 kubelet CSRs approved.
- Flux bootstrapped itself. All 5 Kustomizations Ready at the first reconciliation (SOPS decryption OK).
- cloudflared 2/2 Running. `https://papegaai.obzerva.co.uk/` returns podinfo. API hostnames redirect to Cloudflare Access.
- API certificates contain `k8s-papegaai.obzerva.co.uk` and `talos-papegaai.obzerva.co.uk`.

### WP-16 Flux auto-bootstrap from Talos inline manifests (2027-01-02, PR #5)

Done. Tested: normal run, new-key run with `CLOUDFLARED_CREDENTIALS`, and the error when the credentials are missing.


- Add the inline manifests `flux-operator`, `flux-operator-resourceset`, `flux-instance` and `sops-age` (Specification.md section 4.4).
- Add the script variables `FLUX_SYNC_URL`, `FLUX_SYNC_REF` and `FLUX_SYNC_PATH`.
- Make the age key in `generated/` if it does not exist. Update `age.public` and `.sops.yaml`. If the key is new, encrypt the cloudflared credentials again from `CLOUDFLARED_CREDENTIALS` or `~/.cloudflared/`. Stop with an error if they are not available.
- Put the tunnel credentials in the secrets store (`CLOUDFLARED_CREDENTIALS`).
- Update docs/Flux.md, docs/Secrets.md, docs/KubernetesProvisioning.md and README.md.
- Must be done before WP-13 (rebuild).

### WP-07 Add certificate SANs for remote API access (2027-01-02)

- Done in WP-08 and WP-13.

### WP-08 Talos machine configuration script with Cilium (2027-01-02, PR #4)

Done:

- Added `createMachineConfig.sh`, `schematic.yaml` and `cilium-values.yaml`. Deleted `createDefinitions.sh` and `createCluster.template`.
- Rewrote `talos-patch.template` and `controlplane-patch.template` for Talos 1.14 and later (one document for each component). Validated with Talos v1.14.8 and v1.15.0.
- The script makes five `KubeInlineManifestConfig` documents: Gateway API CRDs, Cilium, kubelet-serving-cert-approver, metrics-server, piraeus-operator.
- Updated `manifests/machineconfig/.gitignore`. Added a root `.gitignore` (`.DS_Store`).
- Added `manifests/cilium.example.yaml` (Secret data removed).
- Rewrote docs/Cilium.md. Extended docs/KubernetesProvisioning.md (WP-15). Updated docs/Networking.md and README.md.
- Tested: `talosctl validate --mode metal` passes for `controlplane.yaml` and `worker.yaml`. `controlplane.yaml` is 1.77 MB (1.40 MB is the Gateway API CRDs).
- Includes WP-07 (certificate SANs).

### WP-02 Complete the Cloudflare Tunnel with SOPS (2026-12-29)

- Corrected `.sops.yaml`.
- Created the locally managed tunnel `papegaai` and the DNS records for `papegaai`, `k8s-papegaai` and `talos-papegaai` in obzerva.co.uk.
- Added `infrastructure/controllers/cloudflared/`: Namespace, ConfigMap (routes), encrypted credentials Secret and Deployment (pinned image, non-root).
- Deleted the placeholder token Secret and the old `cloudflared.yaml`.
- Added SOPS decryption to `infra-controllers`.
- Added `papegaai.obzerva.co.uk` to the podinfo HTTPRoute.
- Completed docs/Secrets.md. Added docs/Cloudflare.md.
- Created the Cloudflare Access policy "papegaai API admins" and the Access applications for `k8s-papegaai.obzerva.co.uk` and `talos-papegaai.obzerva.co.uk`. Enabled the two TCP routes.

Verified after merge (PR #2):

- Flux decrypts the post-quantum age key. The first apply did not decrypt the Secret (see Instructions.md). A second reconciliation corrected it.
- The two cloudflared pods are Running, with four tunnel connections.
- `https://papegaai.obzerva.co.uk/` returns podinfo. The API hostnames redirect to Cloudflare Access.

- Reference: Instructions.md issues I2, I5, I6, I7.

### WP-03 Align the Flux sync path (2026-12-29)

- Changed `manifests/papegaai.yaml` and docs/Flux.md to `clusters/staging`.

### WP-04 Remove unused Flux bootstrap files (2026-12-29)

- Removed `clusters/staging/flux-system/` and `clusters/production/flux-system/`. The files were placeholders. The live `flux-system` Kustomization inventory did not include them.
- Kept `clusters/production` and `apps/production` as examples.

### WP-05 Rewrite documentation in Simplified Technical English (2026-12-29)

- Rewrote README.md, docs/Flux.md, docs/Networking.md and docs/Secrets.md.
- Completed docs/Networking.md section "Traffic from the Internet".
- Corrected all spelling errors (D6).

### WP-06 Correct the process documents (2026-12-29)

- Corrected AGENTS.md (D2 to D5) and the Working Instruction entry in Instructions.md (D1).
