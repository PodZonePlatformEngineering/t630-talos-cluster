# Instructions.md

## Working Instruction Entries

### 2026-12-29 13:00

- Review the set of documentation {Instructions.md, Plan.md, Specification.md} and raise inconsistencies, questions or issues.
- Build out the Specification.md file, from the contents of current repo, and the documentation in docs/

## Change Process Entries

### 2026-12-29 13:00 — Iteration 1 [DRAFT]

Status: Superseded by the approval entry below.

#### Actions done

- Read AGENTS.md, Instructions.md, Plan.md, Specification.md, Complete.md, Cancelled.md, README.md, docs/ and all manifests.
- Wrote draft sections 1 to 9 in Specification.md. The approved baseline stays at the end of the file.
- Added draft work packages to Plan.md.

#### Issues (urgent first)

- **I1 (critical):** `manifests/controlplane.yaml`, `manifests/worker.yaml` and `manifests/talosconfig` are committed (commit 4cf6ab8) and pushed to a **public** GitHub repository. These files contain the Talos and Kubernetes CA private keys, the cluster tokens and the admin client certificate. Anyone can get admin access to the cluster if they can reach it. Removing the files from Git is not sufficient, because the history keeps them. The cluster secrets must be rotated (or the cluster rebuilt with new secrets), and the history must be cleaned. See work package WP-01.
- **I2 (high):** `infrastructure/configs/cloudeflared-tunnel-token.yaml` contains an **unencrypted** tunnel token. It is not committed yet. Do not commit it before it is encrypted with SOPS. Also:
  - The file is not listed in `infrastructure/configs/kustomization.yaml`.
  - The Flux Kustomization `infra-configs` has no `decryption` settings.
  - `infrastructure/controllers/kustomization.yaml` now includes `cloudflared.yaml`. The Deployment needs Secret `tunnel-token`, which does not exist in the cluster yet. If this change is pushed now, `infra-controllers` (with `wait: true`) will fail, and `infra-configs` and `apps` will be blocked.
  - The file name has a spelling error: `cloudeflared`.
- **I3 (high):** The sync path does not agree. `manifests/papegaai.yaml` and docs/Flux.md use `clusters/papegaai`. Specification.md uses `clusters/staging`. The directory `clusters/papegaai` does not exist. Which path does the live cluster use?
- **I4:** `clusters/production/` and `apps/production/` come from the Flux example. No production cluster is specified. Keep them as an example, or remove them?
- **I5:** `.sops.yaml` starts with a stray line `yaml` and has a placeholder recipient (`age1<your-public-recipient>`). The same error is in docs/Secrets.md.
- **I6:** cloudflared runs in namespace `default` with no tenant label. Other controllers have their own namespace.
- **I7:** cloudflared uses the image tag `latest`. This is not reproducible.
- **I8:** `clusters/*/flux-system/gotk-*.yaml` come from `flux bootstrap`. The cluster uses the Flux Operator, so these files are not used. Remove them?

#### Inconsistencies in the process documents

- **D1:** The working instruction names `Actions.md` and `Specifications.md`. These files do not exist. I think they mean AGENTS.md and Specification.md.
- **D2:** AGENTS.md names `Backlog.md`, but it also says that Plan.md contains the Backlog. Backlog.md does not exist.
- **D3:** AGENTS.md says Plan.md contains "Compete" entries, and also that Complete.md archives them. Plan.md has a section called "Compete" (spelling). Should completed entries stay in Plan.md, or move to Complete.md?
- **D4:** AGENTS.md "Manage these documents" does not include Complete.md or Instructions.md.
- **D5:** AGENTS.md does not say how to tag a draft, or how approval is given. This iteration uses `[DRAFT]` tags and waits for an explicit approval in a new Working Instruction entry.
- **D6:** Spelling errors: "Instuction", "aproval", "specifiation", "chenge", "paterns", "suh", "encrupted", "insallation", "declarativeliy".
- **D7:** Documentation is not in Simplified Technical English. docs/Networking.md has long sentences and an incomplete section ("Traffic from the Internet"). docs/Secrets.md is incomplete.

#### Questions

- **Q1:** Is the repository public on purpose? (Related to I1.)
- **Q2:** For I1: rebuild the cluster with new secrets, or rotate secrets on the live cluster?
- **Q3:** Which sync path is correct? (I3)
- **Q4:** Keep `clusters/production` and `apps/production`? (I4)
- **Q5:** What is the purpose of the Cloudflare tunnel? Which hostnames and services will it expose?
- **Q6:** Is the CNI the Talos default (Flannel), or is a change to Cilium planned? (docs/Networking.md discusses Cilium.)
- **Q7:** Is an HTTPS listener on the Gateway in scope?
- **Q8:** README.md uses `DENISOVER_IP` but the node name is `denisova`. Which is correct?

### 2026-12-29 — Iteration 2 [DRAFT]

Status: Superseded by the approval entry below.

#### Answers received

- Q1: The repository is public on purpose, for training and documentation.
- Q2: Files in `manifests/` are examples with secrets removed. The cluster is rebuilt many times and holds no sensitive workload.
- Q3: The sync path was changed in the cluster to `clusters/staging`.
- Q4: Keep `clusters/production` and `apps/production` as examples.
- Q5: The tunnel serves `papegaai.obzerva.co.uk` for Gateway HTTPRoute traffic, and gives remote access to the Kubernetes API and the Talos API.
- Q6: "The next cluster build will use Talos". See Q6a.
- Q7: The Gateway and HTTPRoute send test traffic to podinfo.
- Q8: `denisova` is correct. Correct all spelling errors.

#### Actions done

- **Correction to I1:** I examined the files in `manifests/` again, in the working tree and in commit 4cf6ab8. All private keys, tokens and secrets are empty. This includes the `talosconfig` client key. Only public certificates remain. I1 is now low severity (see WP-01).
- Corrected the spelling errors in D6, in AGENTS.md, Instructions.md, Specification.md, docs/ and README.md. Changed `DENISOVER_IP` to `DENISOVA_IP` in README.md. In docs/Flux.md, changed "fluxctl" to "the flux CLI".
- Updated the Specification.md draft: scope, example manifests, sync path, production examples, Gateway, and Cloudflare Tunnel routes.
- Updated Plan.md: added WP-07, changed WP-01, WP-03 and WP-04.

#### Open questions

- **Q6a:** Which CNI will the next cluster build use: the Talos default (Flannel) or Cilium?
- **Q9:** Which hostnames will the Kubernetes API and the Talos API use? The draft uses `k8s.papegaai.obzerva.co.uk` and `talos.papegaai.obzerva.co.uk`.
- **Q10:** Do you agree that a Cloudflare Access policy must protect the API hostnames? Without one, anyone on the Internet can reach the Kubernetes API and Talos API ports.
- **Q11:** Is the tunnel remotely managed (routes set in the Cloudflare dashboard, as the current token Deployment expects), or locally managed (routes in a ConfigMap in Git)? A ConfigMap in Git documents the routes for training.
- **I8:** Remove `clusters/*/flux-system/gotk-*.yaml`? Flux Operator does not use them.
- **D1 to D5:** Not answered yet. See iteration 1.

### 2026-12-29 — Iteration 3 [DRAFT]

Status: Superseded by the approval entry below.

#### Answers received

- Q6a: The current build uses Flannel (default settings where possible). The next build will use Cilium.
- Q9: The hostnames `k8s.papegaai.obzerva.co.uk` and `talos.papegaai.obzerva.co.uk` are approved.
- Q10: A Cloudflare Access policy must protect the API hostnames. Approved.
- Q11: The tunnel routes are locally managed.
- I8: Remove `clusters/*/flux-system/gotk-*.yaml`.
- D1: Actions.md was renamed to Plan.md. Correct the reference.
- D2: Backlog.md was renamed to Cancelled.md. Correct the reference.
- D3: Complete.md and Cancelled.md keep Plan.md small for future iterations.
- D4, D6, D7: Correct.
- D5: The `[DRAFT]` tags are approved.

#### Actions done

- D1: Changed the Working Instruction entry to name Plan.md and Specification.md.
- D2 to D5: Rewrote AGENTS.md in STE. Removed Backlog.md. Added Instructions.md and Complete.md to the managed documents. Added the archive rule and the `[DRAFT]` tag rule.
- D6, D7: Rewrote README.md, docs/Flux.md, docs/Networking.md and docs/Secrets.md in STE.
- I3: Changed the sync path to `clusters/staging` in `manifests/papegaai.yaml` and docs/Flux.md.
- I8: Removed `clusters/staging/flux-system/` and `clusters/production/flux-system/`. `kustomization.yaml` in each directory listed the `gotk-*.yaml` files, so it was also removed. The live `flux-system` Kustomization inventory did not include these files.
- Specification.md: Added the CNI decision, the locally managed tunnel, the catch-all route, the credentials Secret, and the Access policy. Removed the closed question tags.
- Plan.md: Updated WP-02 and WP-07. Added WP-08 (Cilium). Moved WP-03 to WP-06 to Complete.

#### Open items

- Approval of the Specification.md and Plan.md drafts.
- I2, I5, I6, I7 stay open in WP-02.

### 2026-12-29 — Approval

Status: Approved.

- The user approved the Specification.md and Plan.md drafts from iteration 3.
- Removed the `[DRAFT]` tags from Specification.md and Plan.md.
- In Specification.md, the old baseline section "papegaai cluster" is now part of sections 1, 3 and 5. The old baseline section "Documentation" is now section 10.
- The change process for the Working Instruction entry 2026-12-29 13:00 is closed.
- Next work: WP-02 and WP-07 in Plan.md (Current).

## Working Instruction Entries (continued)

### 2026-12-29 — Start WP-02

- Start work package WP-02 (Cloudflare Tunnel with SOPS).

## Change Process Entries (continued)

### 2026-12-29 — WP-02 progress

Status: In progress.

#### Decisions by the user

- Domain: `obzerva.co.uk`, as Specification.md says. (The cloudflared login `cert.pem` on the workstation is for `obsrva.co.uk`. It was not used.)
- API hostnames: changed to `k8s-papegaai.obzerva.co.uk` and `talos-papegaai.obzerva.co.uk`. Reason: Cloudflare Universal SSL does not cover `*.papegaai.obzerva.co.uk`. Specification.md section 6.3 and Plan.md WP-07 are updated.
- Access policy: use the stored Cloudflare API token. Allow only the user's account email address, with one-time PIN login.

#### Actions done

- Created the locally managed tunnel `papegaai` (ID `a59daf96-a1c8-4b7e-8904-23b08b019b4f`) with the Cloudflare API. The credentials file is in `~/.cloudflared/` on the workstation.
- Created proxied CNAME records for `papegaai`, `k8s-papegaai` and `talos-papegaai` in obzerva.co.uk.
- Added the cloudflared manifests, the encrypted credentials Secret, SOPS decryption and the podinfo hostname.
- Corrected `.sops.yaml` (I5). Moved cloudflared to its own namespace (I6). Pinned the image (I7). Deleted the placeholder token Secret (I2: the file contained a placeholder, not a real token).
- Tested SOPS with the post-quantum age key: encryption and decryption with the cluster key work.

#### Blocked

- Creating the Access policy failed with Cloudflare error 1010. The token also cannot read the Zero Trust organization. The API TCP routes stay disabled in the ConfigMap until Access protects the hostnames. Until then, these hostnames return 404.

#### Update: Access policy (2026-12-29)

- The user added a new Cloudflare API token with Access permissions (`CLOUDFLARE_TOKEN_202712`).
- Created the reusable Access policy "papegaai API admins" (allow the user's email address, 24-hour session).
- Created the self-hosted Access applications "papegaai Kubernetes API" and "papegaai Talos API". Both use the existing one-time PIN login.
- Tested: unauthenticated requests to both API hostnames get a redirect (302) to `podzone.cloudflareaccess.com`.
- Enabled the two TCP routes in the cloudflared ConfigMap.

#### Update: deployment result (2026-12-29)

Status: WP-02 complete.

- PR #2 merged. The first `infra-controllers` apply ran 0.3 seconds after `flux-system` added the `decryption` section. The controller used the old specification. Thus, Flux applied the Secret without decryption, and cloudflared stopped with "invalid JSON".
- A manual `flux reconcile kustomization infra-controllers` decrypted the Secret. This also confirms that Flux supports the post-quantum age key.
- Result: two cloudflared pods Running, four tunnel connections, `https://papegaai.obzerva.co.uk/` returns podinfo, the API hostnames redirect to Cloudflare Access.
- Added a caution about this race condition to docs/Cloudflare.md.
- Moved WP-02 to Complete in Plan.md. The remote API access test moved to WP-07.


### 2027-01-02 11:27

New context:

- Scripts previously used (external reference cluster09/ManagementCluster) for Talos machine config generation have been coppied to machineconfig and edited for use in the next iteration
- ManagementCluster scripts included proxmox terraform file generation, which has been cleaned out
- ManagementCluster scripts assumed local serving of Cilium.yaml
- docs/Cilium.md has been copied (external reference cluster09/docs) and edited for 

Requirement

- Clean up docs/Cilium.md to align with the papegaai project installation and documentation
- Refactor `createDefinitions.sh` and `createCluster.template` into `createMachineConfig.sh`, making any necessary changes to the files in machineconfig/
- `createMachineConfig.sh` should use generate the Cilium manifests in the local directory (using the config specified in Cilium.yaml as a starting point), and add them to `controlplane-patch.template` as inlineManifests. 
- Files generated in machineconfig/ with sensitive information should be git ignored 

## Change Process Entries: 2027-01-02 11:27

### 2027-01-02 — Iteration 1 [DRAFT]

Status: Superseded by the approval entry below.

#### Actions done

- Read docs/Cilium.md, docs/KubernetesProvisioning.md and all files in `manifests/machineconfig/`.
- Wrote draft Specification.md sections 4.1 (machine configuration generation) and 4.2 (Cilium).
- Wrote draft work package WP-08 in Plan.md. WP-08 includes WP-07. Removed the old backlog WP-08.
- Note: the files are in `manifests/machineconfig/`, not `machineconfig/`. The drafts use `manifests/machineconfig/`.

#### Issues in the copied files

- **M1:** `createDefinitions.sh` has cluster09 values: IP addresses in 192.168.4.0/24, a bastion (`freyr`, port 6449) and Talos `v1.11.2`. papegaai uses 192.168.0.0/24, Cloudflare Tunnel for remote access, and talosctl 1.14.8. The latest Talos release is v1.15.0.
- **M2:** `talos-patch.template` uses the Proxmox image (`nocloud-installer`) and disk `/dev/vda`. papegaai needs `metal-installer` with the `amd-ucode` and `realtek-firmware` schematic, and `/dev/sda`.
- **M3:** `talos-patch.template` loads the `drbd` kernel modules (for LINSTOR/Piraeus storage). The papegaai schematic does not include the DRBD extension.
- **M4:** `talos-patch.template` sets `rotate-server-certificates: true`. This needs a kubelet serving certificate approver (for example, kubelet-serving-cert-approver). Without it, `kubectl logs` and metrics-server fail.
- **M5:** `createCluster.template`: wrong shebang (`#/bin/bash`), spelling (`concontrolPlane...`), a `flux bootstrap github` command for the cluster09 repository (papegaai uses the Flux Operator), and bastion iptables commands.
- **M6:** `talosctl gen config` without `talosctl gen secrets` makes new cluster secrets each time. Then you cannot make the configuration again for the same cluster.
- **M7:** `.gitignore` does not include `controlplane.yaml`, `secrets.yaml`, `kubeconfig` or the generated patches. `createDefinitions.sh` writes to `talos/`, but `.gitignore` uses paths in the current directory.
- **M8:** `helm` is not installed on the workstation. The script needs it (`brew install helm`).

#### Issues in docs/Cilium.md

- **C1:** Spelling: `hl7Proxy` must be `l7Proxy`. "ingres" must be "ingress".
- **C2:** Cilium `1.17.4` is old. The latest release is `1.20.6`.
- **C3:** The IP pool `192.168.4.90` and the Gateway `cluster08` / `cluster08.podzone.cloud` are cluster08/cluster09 values.
- **C4:** It enables the Cilium Ingress controller (as default) and the Cilium Gateway API. papegaai already uses Envoy Gateway (installed by Flux). Two Gateway controllers and a default Ingress class make the design less clear for training.
- **C5:** `gatewayAPI.enabled=true` needs the Gateway API CRDs before Cilium starts. At bootstrap, Flux has not installed them yet.
- **C6:** `cilium.io/v2alpha1` for `CiliumLoadBalancerIPPool` and `CiliumL2AnnouncementPolicy` is old. Cilium 1.20 uses `cilium.io/v2`. [Verify during implementation]
- **C7:** The section "Generating the cilium manifest" is not in STE.

#### Other observations

- The Envoy Gateway LoadBalancer Service has no external IP address now (Flannel has no LB implementation). With Cilium LB IPAM and L2 announcements, it gets an address from the pool.
- `cluster.inlineManifests` are applied by Talos at bootstrap and on each configuration change. If Flux also manages Cilium later, the two can conflict.

#### Questions

- **Q1:** Use Cilium 1.20.x (latest), and Talos v1.15.0 or v1.14.8 (the local talosctl version)?
- **Q2:** Which IP address range in 192.168.0.0/24 can the Cilium LB IPAM pool use? It must be outside the DHCP range of the router.
- **Q3:** Keep cluster secrets stable across rebuilds with `talosctl gen secrets` (recommended), or make new secrets for each rebuild?
- **Q4:** Must `createMachineConfig.sh` only make files (recommended), or also apply the configuration and bootstrap the cluster?
- **Q5:** Commit the generated Cilium manifests (no secrets; useful for training), or ignore them in Git?
- **Q6:** Keep Envoy Gateway as the only Gateway controller, and disable the Cilium Gateway API and Ingress controller (recommended)? Or change to the Cilium Gateway?
- **Q7:** Remove the DRBD kernel modules and `rotate-server-certificates` (recommended), or keep them and add the DRBD extension and a certificate approver?
- **Q8:** After bootstrap, does Talos keep Cilium (inlineManifests), or does Flux take over Cilium with a HelmRelease in a later work package?

### 2027-01-02 — Iteration 2 [DRAFT]

Status: Superseded by the approval entry below.

#### Answers received

- Q1: Latest Cilium. Talos version the same as the local talosctl (v1.14.8).
- Q2: LB IPAM pool `192.168.0.200` to `192.168.0.209`. Router DHCP pool: `192.168.0.100` to `192.168.0.199`.
- Q3: Keep cluster secrets the same across rebuilds with `talosctl gen secrets`.
- Q4: The script makes files, then shows the commands to configure and bootstrap the cluster.
- Q5: The Cilium manifests contain secrets (`cilium-ca`, `hubble-relay-client-certs`, `hubble-server-certs`). Git ignores them. A sanitized copy goes in `manifests/`.
- Q6: For network training, make Cilium Ingress, Cilium Gateway and Envoy Gateway available. Each has its own L2 announcement and VIP.
- Q7a: Keep DRBD for a future storage section. Add to the plan: refactor docs/Talos.md (from cluster09). Comment out hypervisor material and keep it for later iterations.
- Q7b: Add to the plan: refactor docs/Manifests.md. The script downloads kubelet-serving-cert-approver, metrics-server, piraeus-operator and the Gateway API CRDs, makes `cilium.yaml`, and adds all of them as `inlineManifests`.
- Q8: Flux takes over Cilium with a HelmRelease in a later work package.

#### Actions done

- Rewrote Specification.md section 4.1. Added sections 4.2 (Cilium) and 4.3 (LoadBalancer IP addresses).
- Plan.md: rewrote WP-08. Added WP-13 (rebuild), WP-12 (entry points), WP-09 (Talos.md), WP-10 (Manifests.md), WP-11 (Flux manages Cilium) and WP-14 (storage).

#### Risks and items to verify during implementation

- **R1:** Machine configuration size. Five inline manifests (the CRDs for Gateway API and piraeus are large) make a large `controlplane.yaml`. Measure the size. Make sure that `talosctl apply-config` accepts it.
- **R2:** The Envoy Gateway Helm chart also contains Gateway API CRDs. Helm does not change CRDs that exist. The pinned Gateway API version must be supported by Cilium 1.20 and Envoy Gateway.
- **R3:** The Cilium Gateway API can need the experimental `TLSRoute` CRD, depending on the Gateway API version. Select the standard or the experimental channel to match.
- **R4:** rudolfensis (`192.168.0.100`) is in the DHCP pool. Make sure that the router has a reservation for it.
- **R5:** The script sends `schematic.yaml` to the Image Factory. The result is the same ID each time for the same schematic.

#### Questions

- **Q9:** The specification sets VIPs `.200` (Cilium Ingress), `.201` (Cilium Gateway) and `.202` (Envoy Gateway). Do you agree?
- **Q10:** Must the script download the manifests each time, or only when the file does not exist (faster, and the same result each time)?

### 2027-01-02 — Approval

Status: Approved.

- Q9: The VIP assignment is approved.
- Q10: Download only if the file does not exist. Approved.
- New task: extend and maintain docs/KubernetesProvisioning.md (WP-15).
- The user approved the Specification.md and Plan.md drafts. Removed the `[DRAFT]` tags.
- Pinned versions (Specification.md section 4.1): Gateway API v1.6.3 experimental (Cilium 1.20.6 uses v1.6.3, Envoy Gateway uses the experimental channel), kubelet-serving-cert-approver v0.12.1, metrics-server v0.9.2, piraeus-operator v2.12.1.
- Observation: Envoy Gateway runs `1.11.0-rc.0`, because the version constraint `>= 1.8.0-rc.0` accepts pre-releases. Record as issue I9.
- Next work: WP-08.

### 2027-01-02 — WP-08 implementation

Status: Implemented. Not committed.

- Installed helm v4.3.3 and the flux schema plugin (by the user).
- Talos 1.14 uses one configuration document for each component. The cluster09 patches (v1alpha1 `machine.install`, `machine.kubelet`, `cluster.network`, `cluster.proxy`, `cluster.apiServer`, `cluster.extraManifests`) fail validation. Rewrote both templates with `KernelModuleConfig`, `KubeletConfig`, `KubeAPIServerConfig`, `KubeControllerManagerConfig`, `KubeSchedulerConfig`, `KubeProxyConfig`, a delete patch for `KubeFlannelCNIConfig`, and `KubeInlineManifestConfig`. The install disk and image use `talosctl gen config` flags. Specification.md section 4.1 is updated to match.
- `KubeProxyConfig` and `KubeFlannelCNIConfig` are allowed only on control plane machines. They are in the control plane patch.
- `envsubst` replaced `$patch`. The script now replaces only its own variables.
- Downloads and generated manifests go to `manifests/machineconfig/generated/` (ignored by Git).
- Image Factory schematic ID: `1dd900b9ac2d6b9afcfd902957e1bf6997c53f8797bc455077a3874b7e231987` (amd-ucode, realtek-firmware, drbd).
- Made `secrets.yaml` for the next build. It is not in Git. The user must keep a backup.
- Result: both machine configuration files are valid for metal mode. `controlplane.yaml` is 1.77 MB (R1).
- `cilium-values.yaml` does not use `loadBalancerIPs.enable` (from the old docs). It is not a Cilium chart value.
- Cilium 1.20 API versions: `CiliumLoadBalancerIPPool` is `cilium.io/v2`. `CiliumL2AnnouncementPolicy` is still `cilium.io/v2alpha1`.

#### Update: Talos v1.15.0 (2027-01-02)

- `brew install siderolabs/tap/talosctl helm gettext` upgraded talosctl from 1.14.8 to 1.15.0.
- The script uses the local talosctl version (Q1). It now makes the configuration for Talos v1.15.0. Both files are valid for metal mode.
- Updated the version references in Specification.md, README.md, docs/KubernetesProvisioning.md and Plan.md.
- docs/Talos.md and docs/Manifests.md are not in this commit. WP-09 and WP-10 change them.



### 2027-01-02 13:36

Before rebuilding with new images, add auto-bootstrap for flux:

- Add Flux operator manifests to inlineManifests
- Add script variables for `url` and `path` and generate generated/flux-instance.yaml (see manifests/papegaai.yaml) to include in inlineManifests. No .gitignore required.
- Generate generated/github-secret.yaml (add to .gitignore), and add to inlineManifests.


## Change Process Entries: 2027-01-02 13:36

### 2027-01-02 — Iteration 1 [DRAFT]

Status: Superseded by iteration 2.

#### Actions done

- Read the working instruction, `manifests/flux-instance.yaml`, `manifests/papegaai.yaml` and the live FluxInstance.
- Wrote draft Specification.md section 4.4 (Flux auto-bootstrap) and draft work package WP-16 (before WP-13).
- Recorded the user's addition to docs/KubernetesProvisioning.md ("GitOps Bootstrap").

#### Observations

- Flux Operator `install.yaml` v0.66.0 is 117 KB: 4 CRDs, Namespace `flux-system`, RBAC, Service and Deployment. `controlplane.yaml` becomes approximately 1.9 MB.
- The live cluster has ResourceSet `flux-operator`, made by `flux operator install`. It updates the Flux Operator automatically. The live operator is already v0.66.0.
- The live FluxInstance also has `sync.interval: 1m`, `wait: true` and `migrateResources: true` (defaults).
- The repository is public. Flux can read it without a token. The token is necessary only for write access (for example, image update automation).
- `infra-controllers` needs Secret `sops-age` to decrypt the cloudflared credentials. Without it, `infra-controllers` fails and blocks `infra-configs` and `apps`.

#### Risks (verify during WP-13)

- **R6:** The FluxInstance needs the FluxInstance CRD. The CRD is in the `flux-operator` manifest. Talos must apply the CRD, and the CRD must be established, before the FluxInstance is applied. Talos retries failed manifests, but this must be tested.
- **R7:** Talos applies the inline manifests again during `talosctl upgrade-k8s`. This can change the Flux Operator back to the pinned version, or reset changes that Flux made.

#### Questions

- **Q11:** Add Secret `sops-age` as an inline manifest, from a local age key file (recommended, so that the cloudflared credentials decrypt on the first reconciliation)? Which file path? (for example `~/.config/sops/age/keys.txt` or `age.agekey` outside the repository)
- **Q12:** Must the script stop if `GITHUB_TOKEN` is not set (recommended)? Or skip the Secret and `pullSecret`, because the repository is public?
- **Q13:** `generated/` is ignored by Git, and `flux-instance.yaml` has no secrets. Where must the script write it?
  - (a) `generated/flux-instance.yaml`, ignored, made again each time (recommended).
  - (b) `manifests/flux-instance.yaml`, committed. It replaces the two example files `manifests/flux-instance.yaml` and `manifests/papegaai.yaml`.
- **Q14:** Also add the ResourceSet `flux-operator` (automatic Flux Operator updates), as `flux operator install` does?

### 2027-01-02 — Iteration 2 [DRAFT]

Status: Superseded by iteration 3.

#### Answers received

- Q11: The script makes a local age key file in `generated/` (ignored by Git), if one does not exist. Commit the public key. If the key is new, make the cloudflared secret manifests again (credentials from the environment, with secretctl).
- Q12: No GitHub Secret. The script must stop with an error if the cloudflared credentials are not available.
- Q13: Option (a): `generated/flux-instance.yaml`.
- Q14: Add the ResourceSet `flux-operator`.

#### Actions done

- Rewrote draft Specification.md section 4.4. Changed section 5.2 (no pull Secret in the next build).
- Rewrote draft WP-16.

#### Notes

- The script stops with an error only when it makes a new key and the credentials are not available. When the key exists, the committed encrypted file is correct, and the script does not need the credentials.
- The tunnel credentials are only in `~/.cloudflared/a59daf96-a1c8-4b7e-8904-23b08b019b4f.json` now. They are not in the secrets store.

#### Questions

- **Q15 (important):** There is no `generated/age.agekey` now. The private key of the current `age.public` is only in the cluster (Secret `sops-age`). If the script makes a new key now, the new `age.public` and the re-encrypted `credentials.sops.yaml` are committed before the rebuild. Then Flux in the current cluster cannot decrypt the cloudflared Secret, and `infra-controllers` fails until the rebuild. Select one:
  - (a) Copy the current key from the cluster to `generated/age.agekey` one time (`kubectl -n flux-system get secret sops-age ...`). The script uses it. No re-encryption and no change to the current cluster (recommended).
  - (b) Make a new key. Commit the new files only at the time of the rebuild (WP-13).
- **Q16:** May I put the tunnel credentials JSON from `~/.cloudflared/` in the secrets store as `CLOUDFLARED_CREDENTIALS`?

### 2027-01-02 — Iteration 3 [DRAFT]

Status: Superseded by the approval entry below.

#### Answers received

- Q15: Option (a). Use the current key `/Users/martincolley/workspace/papegaai/age.agekey`.
- Q16: Store the tunnel credentials from `~/.cloudflared/` in the secrets store as `CLOUDFLARED_CREDENTIALS`.

#### Actions done

- Verified that the public key of `/Users/martincolley/workspace/papegaai/age.agekey` is the same as `age.public`. (The comparison with the cluster Secret `sops-age` was not possible: the Kubernetes API did not respond.)
- Copied the key to `manifests/machineconfig/generated/age.agekey` (mode 600, ignored by Git).
- Added a note to Specification.md section 4.4.
- `secretctl set` needs the vault master password in an interactive terminal. The agent cannot store `CLOUDFLARED_CREDENTIALS`. The user must run: `secretctl set CLOUDFLARED_CREDENTIALS < ~/.cloudflared/a59daf96-a1c8-4b7e-8904-23b08b019b4f.json`

### 2027-01-02 — Approval

Status: Approved.

- The user stored `CLOUDFLARED_CREDENTIALS` in the secrets store.
- The user approved the Specification.md and Plan.md drafts. Removed the `[DRAFT]` tags.
- Next work: WP-16.

### 2027-01-02 — WP-16 implementation

Status: Implemented. Not committed.

- `createMachineConfig.sh` adds four inline manifests: `flux-operator` (v0.66.0 `install.yaml`), `flux-operator-resourceset`, `flux-instance` and `sops-age`. The ResourceSet is the same as the `flux operator install` template (flux-operator v0.66.0, `internal/install/autoupdate.go`).
- New script variables: `FLUX_OPERATOR_VERSION`, `FLUX_SYNC_URL`, `FLUX_SYNC_REF`, `FLUX_SYNC_PATH`, `TUNNEL_ID`, `TUNNEL_CREDENTIALS_SECRET`.
- New step 4 (SOPS age key): uses `generated/age.agekey`. If it does not exist, the script gets the tunnel credentials first (`CLOUDFLARED_CREDENTIALS`, then `~/.cloudflared/<tunnel-id>.json`). If they are not available, it stops before it makes a key. Otherwise it makes a post-quantum key, updates `age.public` and `.sops.yaml`, and encrypts `credentials.sops.yaml` again.
- The script sets `umask 077`. All generated files are readable only by the owner.
- Tests:
  - Normal run with the current key: nine inline manifests, `controlplane.yaml` 1.91 MB, both files valid for metal mode.
  - In a temporary copy of the repository: without a key and without credentials, the script stopped with the error and did not make a key.
  - In a temporary copy: without a key, with `CLOUDFLARED_CREDENTIALS` from the secrets store: new key, `age.public` and `.sops.yaml` updated, the re-encrypted Secret decrypts with the new key to the correct tunnel ID, `sops-age.yaml` contains the new key. The temporary copy was deleted.
- Note: the ResourceSet patch adds the label `app.kubernetes.io/instance` to the Flux Operator Deployment selector. The selector in `install.yaml` does not have this label. Flux recreates the Deployment one time after bootstrap (`force: true`). This is expected.
- Updated docs/Flux.md, docs/Secrets.md, docs/KubernetesProvisioning.md (STE version of the user's "GitOps bootstrap" line) and README.md. Moved WP-08 to Complete.
- The workstation is on a different network (172.20.10.0/24). The cluster was not reachable during this work.

### 2027-01-02 — WP-13 rebuild

Status: In progress.

- Before the rebuild: three nodes Ready (Talos v1.14.8, Kubernetes v1.37.1). All Flux Kustomizations Ready. `generated/age.agekey` is the same as the cluster Secret `sops-age`. The generated ResourceSet is the same as the live ResourceSet.
- User decisions: remote rebuild. Stage 1: `talosctl upgrade` each node to the new installer (v1.15.0, schematic `1dd900b9…` with drbd). Stage 2: `talosctl reset --system-labels-to-wipe STATE --system-labels-to-wipe EPHEMERAL` (keeps the boot partitions, the node starts in maintenance mode). Stage 3: apply the new configuration and bootstrap. All node addresses are reserved on the router.
- Stage 1 done: all three nodes run Talos v1.15.0 with the extensions amd-ucode, realtek-firmware and drbd (schematic `1dd900b9…`). All nodes Ready. The current cluster still runs (Flannel).
- Stage 2 done: reset all three nodes (STATE and EPHEMERAL only). All nodes in maintenance mode, Talos v1.15.0, in approximately 1 minute.
- Stage 3 done: applied `controlplane.yaml` (1.91 MB, accepted) and `worker.yaml`, then bootstrapped.
  - Kubernetes v1.38.0 (the default for Talos v1.15.0).
  - Talos applied all nine inline manifests. The FluxInstance was applied after its CRD (R6 resolved). R1 resolved.
  - Cilium 1.20.6 OK with kube-proxy replacement. No Flannel and no kube-proxy. Hubble OK. metrics-server OK. 6 kubelet CSRs approved.
  - Flux bootstrapped itself. All 5 Kustomizations Ready approximately 6 minutes after bootstrap. SOPS decryption worked at the first reconciliation.
  - cloudflared 2/2 Running. `https://papegaai.obzerva.co.uk/` returns podinfo. The API hostnames redirect to Cloudflare Access.
  - The Kubernetes API certificate contains `k8s-papegaai.obzerva.co.uk`. The Talos API certificate contains `talos-papegaai.obzerva.co.uk`.
- The new cluster has new secrets (`secrets.yaml`). The old kubeconfig and `/Users/martincolley/workspace/papegaai/talosconfig` do not work with the new cluster. The new files are in `manifests/machineconfig/` (ignored by Git).
- The Envoy Gateway LoadBalancer Service has no external IP address yet. WP-12 adds the IP pool.
- Status: WP-13 complete. Remote API access test moved to WP-17 (needs the user for the Access login).

### 2027-01-02 — WP-09, WP-10 and WP-12

Status: Implemented. Not committed.

- Working instruction from the user: continue with WP-09 and WP-10, then start WP-12.
- WP-09: rewrote docs/Talos.md in STE for papegaai (HP t630 schematic, Talos 1.14+ configuration documents, useful commands, talosctl installation). The hypervisor (Proxmox, QEMU), Cluster API, Internet proxy, VIP and observability material is in HTML comments, for later iterations. Changed the references to the current Talos documentation site (links tested).
- WP-10: rewrote docs/Manifests.md in STE: the nine inline manifests with source, pinned version, secrets and purpose. Removed the cluster09 web server material and the table with the `helm template` command.
- WP-12:
  - Added `infrastructure/configs/cilium-lb.yaml`: IP pool `192.168.0.200-209` (`cilium.io/v2`) and three L2 announcement policies (`cilium.io/v2alpha1`), one for each entry point, selected by the label `papegaai.entrypoint`, on the interfaces `^enp[0-9]+s[0-9]+$`.
  - Added `infrastructure/configs/cilium-gateway.yaml`: GatewayClass `cilium` and Gateway `cilium` (kube-system) with VIP `.201`. The Cilium chart does not make the GatewayClass with `helm template`.
  - Changed `infrastructure/configs/gateway.yaml`: the Envoy Gateway `infrastructure` labels and annotation for VIP `.202`.
  - Changed `apps/staging/podinfo-values.yaml`: Cilium Ingress (`className: cilium`) and HTTPRoute parents for the Envoy Gateway and the Cilium Gateway.
  - The Cilium Ingress Service already has the label and the annotation for VIP `.200` (from `cilium-values.yaml`).
  - Tests: `scripts/validate.sh` passes (40 resources). Server-side dry run passes. The podinfo chart renders the Ingress and the HTTPRoute correctly.
- PR #7 merged. Result after Flux reconciliation:
  - Cilium Ingress `192.168.0.200`, Cilium Gateway `192.168.0.201`, Envoy Gateway `192.168.0.202`. Each has its own L2 announcement lease (the announcing node can be different for each VIP).
  - `curl -H "Host: podinfo.staging"` returns podinfo from all three VIPs. `https://papegaai.obzerva.co.uk/` still returns podinfo through the tunnel.
  - The HTTPRoute is accepted by the Envoy Gateway and the Cilium Gateway.
  - Envoy Gateway copies the `Gateway.spec.infrastructure` labels and annotations to its Service. The `EnvoyProxy` fallback is not necessary.
- Status: WP-09, WP-10 and WP-12 complete. Current work package: WP-17.

### 2027-01-02 — WP-17

Status: WP-17 complete.

- The user tested remote access through the tunnel: `cloudflared access tcp` with the Cloudflare Access login, then `kubectl` (port 6443) and `talosctl` (port 50000) on `127.0.0.1`. The tests were successful.
- Added the remote access procedure to README.md. Moved WP-17 to Complete. There are no current work packages. The backlog has WP-01, WP-11, WP-14 and WP-15.

### 2027-01-02 — Issue I9 and WP-15

Status: Implemented. Not committed.

- Working instruction from the user: resolve issue I9 (change the version constraint), then continue with WP-15.
- I9: changed the Envoy Gateway `OCIRepository` constraint from `>= 1.8.0-rc.0` to `1.10.x` (stable patch releases only). Flux then installs `1.10.1`, a downgrade from `1.11.0-rc.0`. Helm does not downgrade the CRDs in the chart `crds/` directory, thus the `1.11.0-rc.0` CRDs stay. Updated Specification.md section 6.
- WP-15: added three sections to docs/KubernetesProvisioning.md: what happens after the bootstrap, how to change a pinned version, and troubleshooting (from the issues in this log).
- Tests: `scripts/validate.sh -e manifests` passes (40 resources). The server-side dry run of `infrastructure/controllers` passes. Without `-e manifests`, the script also examines the Talos machine configuration files in `manifests/`, which are not Kubernetes resources, and fails.
- After the merge, examine: the HelmRelease `envoy-gateway` version and status, the Gateway `envoy`, the VIP `192.168.0.202`, and `https://papegaai.obzerva.co.uk/`.
- WP-15 stays in the backlog, because it is a maintenance task.
- PR #9 merged. Result after Flux reconciliation:
  - The OCIRepository `gateway-helm` resolves to `1.10.1`. The HelmRelease `envoy-gateway` is deployed (chart `gateway-helm-1.10.1`, revision 2). The Envoy proxy pods rolled over without errors.
  - The Gateways `envoy` (`192.168.0.202`) and `cilium` (`192.168.0.201`) are Programmed. The HTTPRoute `podinfo` is accepted by both. The Service name `envoy-envoy-gateway-system-envoy-c34b7059` did not change.
  - `https://papegaai.obzerva.co.uk/` returns HTTP 200 through the tunnel and the Envoy Gateway.
  - The VIPs: the first test from the workstation failed, because the user had switched the workstation to another network to test k9s through the tunnel (`127.0.0.1:6443`). Back on the local network, `curl -H "Host: podinfo.staging"` returns HTTP 200 from `192.168.0.200`, `.201` and `.202`.
- Status: I9 resolved.
