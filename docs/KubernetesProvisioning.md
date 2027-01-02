# Kubernetes Provisioning

This document compares ways to make a Kubernetes cluster. It also describes how papegaai is provisioned, in three walk-throughs.

## Kubernetes distributions

| Type | Example | Description |
|------|---------|-------------|
| Upstream, not changed | kubeadm | The Kubernetes project tool. You install and manage the operating system, the container runtime and the CNI. |
| Vendor distribution with defaults | MicroK8s, k3s | One package with a container runtime, a CNI and add-ons. Easy to start. |
| Operating system distribution | Talos Linux | The operating system is made for Kubernetes only. An API configures it. There is no SSH and no shell. |
| Development, training and proof of concept | Docker Desktop, KIND | Kubernetes in containers on a workstation. Fast to make and delete. |

## Desktop development

- **Docker Desktop:** Has an optional single-node Kubernetes cluster. Use it to run containers and small tests.
- **KIND (Kubernetes in Docker):** Makes clusters with one or more nodes. Each node is a Docker container. Use it to test manifests, Helm charts and Flux configuration before you apply them to papegaai.
  - Install: `brew install kind`
  - Make a cluster: `kind create cluster --name test`
  - Delete the cluster: `kind delete cluster --name test`

## Talos Linux

- Talos runs Kubernetes on a Linux kernel. The Talos API controls the nodes (`talosctl`).
- **Provisioning:** Boot the Talos image. Then use the Talos API to apply the machine configuration and to bootstrap the cluster.
- **Configuration:** The machine configuration files declare the cluster and node configuration. Talos 1.14 and later use one configuration document for each component (for example `KubeletConfig`, `KubeAPIServerConfig` and `KubeInlineManifestConfig`).
- **Omni:** Sidero Labs gives an optional managed service, Omni, for machine configuration and cluster management. papegaai does not use Omni.

Refer to [Talos.md](Talos.md).

## Provisioning walk-throughs

papegaai is provisioned in three walk-throughs. Each walk-through adds automation.

| Walk-through | Method | Status |
|--------------|--------|--------|
| 1. Manual | Upstream Talos documentation, commands in README.md | Done (Talos 1.14.8). Flannel CNI, default settings. |
| 2. Scripted | `manifests/machineconfig/createMachineConfig.sh` | Done 2027-01-02 (Talos 1.15.0). Cilium CNI, Flux auto-bootstrap. |
| 3. Cluster API | Cluster API with the Talos providers | Future |

### 1. Manual provisioning

- Follow the steps in [README.md](../README.md).
- Default Talos settings where possible: Flannel CNI and kube-proxy.
- Use this walk-through to learn each step.

### 2. Scripted provisioning

Why use a script:

- **Settings in one place:** The script starts with one block of settings (IP addresses, versions, hostnames). There are no environment variables to remember.
- **Same result each time:** The versions are pinned. The cluster secrets stay the same across rebuilds (`talosctl gen secrets`). Downloaded files are used again.
- **Control of complexity:** The script makes the Image Factory schematic ID, the Cilium manifest, the patches and the machine configuration, and validates them.
- **GitOps bootstrap:** The script makes the manifests that install Flux at bootstrap. Flux gets the cluster configuration from the Git repository. Thus, you do not need direct access to the cluster to install the infrastructure and the workloads.

How to use it:

1. Install the tools: `brew install siderolabs/tap/talosctl helm gettext age sops`
2. Change the settings at the start of `manifests/machineconfig/createMachineConfig.sh`, if necessary.
3. Run the script: `manifests/machineconfig/createMachineConfig.sh`
4. Follow the next steps that the script shows: boot the nodes from the ISO, apply the configuration and bootstrap. Flux installs itself.

The script does not change the cluster. It only makes files. Git ignores the files that contain secrets.

| File | Purpose |
|------|---------|
| `schematic.yaml` | Image Factory schematic: amd-ucode, realtek-firmware, drbd |
| `cilium-values.yaml` | Helm values for Cilium (see [Cilium.md](Cilium.md)) |
| `talos-patch.template` | Patch for all nodes: DRBD kernel modules, kubelet certificate rotation |
| `controlplane-patch.template` | Patch for the control plane: certificate SANs, no Flannel, no kube-proxy |
| `generated/` | Downloaded and generated manifests and patches (ignored by Git) |
| `generated/age.agekey` | SOPS age private key. Keep a backup. (ignored by Git) |
| `secrets.yaml`, `controlplane.yaml`, `worker.yaml`, `talosconfig` | Generated files with secrets (ignored by Git) |

The control plane configuration has nine inline manifests. Talos applies them at bootstrap:

1. Gateway API CRDs (experimental channel)
2. Cilium
3. kubelet-serving-cert-approver
4. metrics-server
5. piraeus-operator
6. Flux Operator
7. ResourceSet `flux-operator` (automatic Flux Operator updates)
8. FluxInstance `flux` (the Git repository and path to apply)
9. Secret `sops-age` (the age private key, for SOPS decryption)

If `generated/age.agekey` does not exist, the script makes a new key. Then it also updates `age.public` and `.sops.yaml`, and encrypts the cloudflared credentials again. It gets the credentials from the secrets store: `secretctl run -k CLOUDFLARED_CREDENTIALS -- manifests/machineconfig/createMachineConfig.sh`. Commit the three changed files.

Refer to [Manifests.md](Manifests.md).

### Rebuild an existing cluster without USB drives

Use this procedure to rebuild papegaai from this workstation. It deletes all cluster data. Flux installs everything again from Git.

1. Run `createMachineConfig.sh`.
2. Upgrade each node to the new installer image (workers first, then the control plane). Use the old `talosconfig`:

   ```bash
   talosctl -e <control-plane-ip> -n <node-ip> upgrade --schematic-id <schematic-id> --talos-version <talos-version>
   ```

3. Reset each node. Keep the boot partitions, so that the node starts in maintenance mode:

   ```bash
   talosctl -e <node-ip> -n <node-ip> reset --graceful=false --reboot \
     --system-labels-to-wipe STATE --system-labels-to-wipe EPHEMERAL --wait=false
   ```

   Do not use the default `--wipe-mode all`. It deletes the boot partitions, and the node cannot start without an ISO.

4. Make sure that the nodes are in maintenance mode: `talosctl -n <node-ip> get disks --insecure`
5. Apply `controlplane.yaml` and `worker.yaml` with `talosctl apply-config --insecure`.
6. Bootstrap: `talosctl --talosconfig ./talosconfig bootstrap`
7. Do a health check: `talosctl --talosconfig ./talosconfig health`. Get the kubeconfig. Monitor Flux: `flux get kustomizations`.

On 2027-01-02, the rebuild took approximately 30 minutes. Flux was Ready approximately 6 minutes after the bootstrap.

### 3. Cluster API provisioning (future)

- The Cluster API (CAPI) manages clusters with Kubernetes resources, from a management cluster.
- The Talos providers for CAPI make the machine configuration and bootstrap the cluster.
- This walk-through is not specified yet.
