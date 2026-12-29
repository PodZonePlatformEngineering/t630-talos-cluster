# Plan

## Current

### WP-02 Complete the Cloudflare Tunnel with SOPS

- Correct `.sops.yaml`: remove the stray `yaml` line, and add the recipient from `age.public`.
- Create a locally managed tunnel with `cloudflared tunnel create`. Create the DNS records with `cloudflared tunnel route dns`.
- Add a ConfigMap with the tunnel routes (Specification.md section 6.3), with a catch-all `http_status:404` rule.
- Replace the token Secret with a tunnel credentials Secret. Encrypt it with SOPS. Delete the unencrypted `infrastructure/configs/cloudeflared-tunnel-token.yaml`.
- Change the cloudflared Deployment to use the ConfigMap and the credentials Secret.
- Add SOPS decryption (`sops-age`) to the Flux Kustomizations that apply encrypted files.
- Move cloudflared to its own namespace. Pin the image version.
- Make sure that the Secret and ConfigMap exist before the Deployment starts.
- Add `papegaai.obzerva.co.uk` to the podinfo HTTPRoute in `apps/staging`.
- Add a Cloudflare Access policy for `k8s.papegaai.obzerva.co.uk` and `talos.papegaai.obzerva.co.uk`.
- Complete docs/Secrets.md. Add docs/Cloudflare.md.
- Reference: Instructions.md issues I2, I5, I6, I7.

### WP-07 Add certificate SANs for remote API access

- Add `k8s.papegaai.obzerva.co.uk` to `cluster.apiServer.certSANs`, and `talos.papegaai.obzerva.co.uk` to `machine.certSANs`, for the next cluster build.
- Add the remote access procedure to README.md.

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
