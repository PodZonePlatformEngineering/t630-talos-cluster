# Plan

## Current

### WP-07 Add certificate SANs for remote API access

- Add `k8s-papegaai.obzerva.co.uk` to `cluster.apiServer.certSANs`, and `talos-papegaai.obzerva.co.uk` to `machine.certSANs`, for the next cluster build.
- Add the remote access procedure to README.md.
- Test remote API access with `cloudflared access tcp` (moved from WP-02).

## Backlog

### WP-01 Keep example machine configuration free of secrets

- Add a `.gitignore` entry for working Talos files (`*.agekey`, `kubeconfig`, working machine configuration).
- Add a README to `manifests/` that says the files are examples with the secrets removed.

### WP-08 Cilium CNI for the next cluster build

- Specify the Cilium design: kube-proxy replacement, Gateway API support, Hubble observability, NetworkPolicy.
- Change the Talos machine configuration: CNI `none`, and disable kube-proxy if Cilium replaces it.
- Decide how to install Cilium: Talos inline manifest or Helm before Flux.
- Update docs/Networking.md.

## Complete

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
