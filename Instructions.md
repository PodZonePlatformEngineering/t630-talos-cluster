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
