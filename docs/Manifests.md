# Inline manifests

When you bootstrap papegaai, Talos applies a set of Kubernetes manifests. These manifests are in the control plane machine configuration, as `KubeInlineManifestConfig` documents. Talos applies them before Flux runs.

`manifests/machineconfig/createMachineConfig.sh` makes the documents. It downloads or makes each manifest into `manifests/machineconfig/generated/`. Git ignores this directory.

## Why inline manifests

- The cluster cannot start workloads without a CNI. Cilium must be installed at bootstrap.
- Some components must exist before Flux runs: the Gateway API CRDs (for Cilium), and Flux itself.
- The manifests are in the machine configuration. Thus, there is no web server to serve them, and the configuration is complete in one file.

## The manifests

Talos applies the manifests in this sequence:

| # | Name | Source | Version | Secrets | Purpose |
|---|------|--------|---------|---------|---------|
| 1 | `gateway-api` | [Gateway API](https://github.com/kubernetes-sigs/gateway-api/releases) `experimental-install.yaml` | v1.6.3 | No | Gateway API CRDs. They must exist before Cilium starts. |
| 2 | `cilium` | `helm template` with `cilium-values.yaml` (see [Cilium.md](Cilium.md)) | 1.20.6 | Yes | CNI, kube-proxy replacement, LB IPAM, Ingress and Gateway API controller |
| 3 | `kubelet-serving-cert-approver` | [kubelet-serving-cert-approver](https://github.com/alex1989hu/kubelet-serving-cert-approver) `deploy/standalone-install.yaml` | v0.12.1 | No | Approves the kubelet serving certificates (`serverTLSBootstrap`) |
| 4 | `metrics-server` | [metrics-server](https://github.com/kubernetes-sigs/metrics-server/releases) `components.yaml` | v0.9.2 | No | Resource metrics (`kubectl top`) |
| 5 | `piraeus-operator` | [Piraeus Operator](https://github.com/piraeusdatastore/piraeus-operator/releases) `manifest.yaml` | v2.12.1 | No | Storage operator for DRBD/LINSTOR (future storage section) |
| 6 | `flux-operator` | [Flux Operator](https://github.com/controlplaneio-fluxcd/flux-operator/releases) `install.yaml` | v0.66.0 | No | Installs and manages Flux |
| 7 | `flux-operator-resourceset` | Made by the script | — | No | Updates the Flux Operator automatically |
| 8 | `flux-instance` | Made by the script from `FLUX_SYNC_URL`, `FLUX_SYNC_REF` and `FLUX_SYNC_PATH` | Flux 2.x | No | The Flux distribution and the Git repository to apply |
| 9 | `sops-age` | Made by the script from `generated/age.agekey` | — | Yes | The age private key. Flux uses it to decrypt SOPS-encrypted files. |

The versions are settings at the start of the script.

## Downloads

- The script downloads a manifest only if the file does not exist. Thus, each run gives the same result.
- To get a new version, change the version setting in the script. Then delete the file in `generated/` and run the script again.
- The script makes `cilium.yaml` again only if the file does not exist. Delete it to make it again.

## Manifests with secrets

- `cilium.yaml` contains the Cilium CA and the Hubble certificates. `manifests/cilium.example.yaml` is a copy with the Secret data removed, for training.
- `sops-age.yaml` contains the age private key.
- Thus, `controlplane.yaml` also contains secrets. Git ignores it.

## The size of the machine configuration

- `controlplane.yaml` is approximately 1.9 MB. The Gateway API CRDs are 1.4 MB of this.
- Talos v1.15.0 accepted this size (rebuild on 2027-01-02).

## After bootstrap

- Talos applies the inline manifests again when you run `talosctl upgrade-k8s`. This can change components back to the versions in the machine configuration. For example, the Flux Operator, which the ResourceSet updates.
- Later, Flux will manage Cilium with a HelmRelease (Plan.md WP-11).

## Example: the KubeInlineManifestConfig document

```yaml
apiVersion: v1alpha1
kind: KubeInlineManifestConfig
name: metrics-server
manifest: |-
    apiVersion: v1
    kind: ServiceAccount
    metadata:
      labels:
        k8s-app: metrics-server
      name: metrics-server
      namespace: kube-system
    ---
    ...
```
