# Talos

Talos Linux is the operating system of the papegaai nodes. It is made only to run Kubernetes. There is no SSH and no shell. You use the Talos API (`talosctl`) to configure and operate the nodes.

This document describes how papegaai uses Talos. Refer also to [KubernetesProvisioning.md](KubernetesProvisioning.md) for the provisioning procedures.

<!--
Material for later iterations is in HTML comments in this document:
hypervisor (Proxmox, QEMU), Cluster API, Internet proxy and control plane VIP.
-->

## Talos image

- Make the image with the Talos Image Factory: <https://factory.talos.dev>.
- `manifests/machineconfig/schematic.yaml` is the schematic for the HP t630. `createMachineConfig.sh` sends it to the Image Factory to get the schematic ID.

```yaml
customization:
  systemExtensions:
    officialExtensions:
      - siderolabs/amd-ucode        # AMD GX-420GI CPU microcode
      - siderolabs/realtek-firmware # Realtek RTL8111/8168 NIC firmware
      - siderolabs/drbd             # DRBD, for Piraeus/LINSTOR storage
```

- Boot image (ISO): `https://factory.talos.dev/image/<schematic-id>/<talos-version>/metal-amd64.iso`
- Installer image: `factory.talos.dev/metal-installer/<schematic-id>:<talos-version>`

<!--
For Proxmox or other hypervisors, add the QEMU guest agent extension:

```yaml
customization:
    systemExtensions:
        officialExtensions:
            - siderolabs/drbd
            - siderolabs/qemu-guest-agent
```

Use the nocloud installer (`factory.talos.dev/nocloud-installer/...`) and the
Proxmox boot disk (`/dev/vda`).
-->

## Machine configuration

Talos 1.14 and later use one configuration document for each component. `createMachineConfig.sh` makes the configuration with two patches.

### Patch for all nodes (`talos-patch.template`)

| Document | Setting | Reason |
|----------|---------|--------|
| `KernelModuleConfig` | `drbd` (`usermode_helper=disabled`), `drbd_transport_tcp` | DRBD for Piraeus/LINSTOR storage |
| `KubeletConfig` | `serverTLSBootstrap: true` | Rotate the kubelet serving certificates. kubelet-serving-cert-approver approves them. |

The install disk (`/dev/sda`) and the installer image are set with `talosctl gen config` flags.

### Patch for the control plane (`controlplane-patch.template`)

| Document | Setting | Reason |
|----------|---------|--------|
| v1alpha1 `machine.certSANs` | `talos-papegaai.obzerva.co.uk`, node IP, `127.0.0.1` | Talos API access through the Cloudflare Tunnel |
| `KubeAPIServerConfig` | `certExtraSANs`: `k8s-papegaai.obzerva.co.uk`, node IP, `127.0.0.1` | Kubernetes API access through the Cloudflare Tunnel |
| `KubeControllerManagerConfig`, `KubeSchedulerConfig` | `bind-address: 0.0.0.0` | Metrics endpoints for monitoring |
| `KubeFlannelCNIConfig` | `$patch: delete` | No Flannel. Cilium is the CNI. |
| `KubeProxyConfig` | `enabled: false` | No kube-proxy. Cilium replaces it. |
| `KubeInlineManifestConfig` | Nine manifests | Cilium, Flux and other components at bootstrap (see [Manifests.md](Manifests.md)) |

`KubeProxyConfig` and `KubeFlannelCNIConfig` are permitted only on control plane nodes.

<!--
Material for later iterations:

To set a virtual IP address (VIP) for the Kubernetes API server (more than one
control plane node), use a Layer2VIPConfig document (Talos 1.14 and later), or
in v1alpha1: machine.network.interfaces[].vip.ip.

Depending on the target workloads:
- Single node clusters: cluster.allowSchedulingOnControlPlanes
- OpenSearch needs the sysctl vm.max_map_count: 262144 (SysctlConfig document)

To support the Cluster API (CAPI) Talos providers:
- External cloud provider: cluster.externalCloudProvider, and the kubelet argument cloud-provider: external
- Talos API access from Kubernetes: KubeTalosAPIAccessConfig (machine.features.kubernetesTalosAPIAccess),
  allowed roles os:reader, namespace kube-system
- Cloud controller manager manifest:
  https://raw.githubusercontent.com/siderolabs/talos-cloud-controller-manager/main/docs/deploy/cloud-controller-manager.yml
-->

## Useful commands

In these examples, `$CP` is the control plane IP address (`192.168.0.138`). Use the `talosconfig` from `manifests/machineconfig/`, or merge it: `talosctl config merge manifests/machineconfig/talosconfig`.

- Disks: `talosctl -n $CP get disks`
- Extensions: `talosctl -n $CP get extensions`
- Version: `talosctl -n $CP version`
- Dashboard: `talosctl -n $CP dashboard`
- Maintenance mode check (before configuration): `talosctl -n <node-ip> get disks --insecure`

### Logs

- Kernel log: `talosctl -n $CP dmesg`
- Services: `talosctl -n $CP services`
- Service log: `talosctl -n $CP logs machined`
- Kubernetes containers: `talosctl -n $CP containers -k`
- Container log: `talosctl -n $CP logs -k kube-system/<pod-name>:<container-name>:<container-id>`

<!--
Later iteration: an observability cluster with OpenSearch and OpenSearch
Dashboards. Fluent Bit in each cluster sends the logs to it.
-->

## Install talosctl

- macOS: `brew install siderolabs/tap/talosctl`
- Linux: install Homebrew, then `brew install siderolabs/tap/talosctl`. Or download the binary from <https://github.com/siderolabs/talos/releases>.
- `brew upgrade` changes the talosctl version. `createMachineConfig.sh` uses the local talosctl version for the Talos version.
- Use a talosctl version that is the same as, or one minor version after, the Talos version on the nodes.

<!--
## Internet proxy (later iteration)

For the first boot, add kernel arguments to the Image Factory schematic:

```yaml
customization:
    extraKernelArgs:
        - talos.environment=http_proxy=http://<proxy>:3128
        - talos.environment=https_proxy=http://<proxy>:3128
```

At run time, add an EnvironmentConfig document (v1alpha1: machine.env):

```yaml
machine:
  env:
    http_proxy: http://<proxy>:3128
    https_proxy: http://<proxy>:3128
    no_proxy: "localhost,127.0.0.1,<node-subnet>,10.244.0.0/16,10.96.0.0/12"
```
-->

## References

- Talos documentation: <https://docs.siderolabs.com/talos/>
- Image Factory: <https://factory.talos.dev/>
- Production notes: <https://docs.siderolabs.com/talos/latest/getting-started/prodnotes>
- Bare metal installation: <https://docs.siderolabs.com/talos/latest/platform-specific-installations/bare-metal-platforms/>
- Cilium on Talos: <https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium>
- CNI comparison: <https://www.civo.com/blog/calico-vs-flannel-vs-cilium>

<!--
References for later iterations:
- Proxmox: https://www.talos.dev/v1.8/talos-guides/install/virtualized-platforms/proxmox/
- nocloud: https://www.talos.dev/v1.8/talos-guides/install/cloud-platforms/nocloud/
- PXE: https://www.talos.dev/v1.8/talos-guides/install/bare-metal-platforms/pxe/
- KaaS GitOps on Proxmox: https://github.com/kubebn/talos-proxmox-kaas
-->
