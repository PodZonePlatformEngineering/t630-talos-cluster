# t630-talos-cluster

This repository defines papegaai, a Talos Kubernetes cluster. The cluster runs on HP t630 thin clients.

This repository is training material. Specification.md contains the requirements. The docs/ directory contains more training documents.

## HP t630 resources

Each node has:

- Memory: 24 GB RAM (8 GB + 16 GB)
- Disks: 120 GB + 240 GB

## Talos

### Image Factory

- Make a bootable Talos ISO image with the Talos Image Factory: <https://factory.talos.dev/>.
- The HP t630 has an AMD GX-420GI SoC and a Realtek RTL8111/8168 Gigabit NIC. Add these Siderolabs extensions to the image:
  - `amd-ucode`
  - `realtek-firmware`
- Write the ISO image to a USB flash drive.

### talosctl and kubectl

Install the API clients for Talos and for the Kubernetes API:

- `brew install siderolabs/tap/talosctl` installs talosctl. The current build used 1.14.8. `brew upgrade` changes the version, and the machine configuration script uses the local version.
- `brew install kubectl` installs kubectl.

### IP addresses

```bash
export ERGASTER_IP=192.168.0.138
export DENISOVA_IP=192.168.0.139
export RUDOLFENSIS_IP=192.168.0.100
```

### Architecture

The cluster has one control plane node (ergaster) and two worker nodes (denisova and rudolfensis):

```bash
export CONTROL_PLANE_IP=192.168.0.138
export WORKER_IP=("192.168.0.139" "192.168.0.100")
```

### Disks

- To show the disks on a node, use: `talosctl get disks --insecure --nodes $CONTROL_PLANE_IP`
- Talos is installed on disk `sda` on all nodes.

## Cluster configuration

Set the cluster name and the install disk:

```bash
export CLUSTER_NAME=papegaai
export DISK_NAME=sda
```

1. Make the configuration files:

   ```bash
   talosctl gen config $CLUSTER_NAME https://$CONTROL_PLANE_IP:6443 --install-disk /dev/$DISK_NAME
   ```

   These files contain secrets. Keep them outside the repository. The files in `manifests/` are examples with the secrets removed.

2. Apply the control plane configuration:

   ```bash
   talosctl apply-config --insecure --nodes $CONTROL_PLANE_IP --file controlplane.yaml
   ```

3. Apply the worker configuration:

   ```bash
   for ip in "${WORKER_IP[@]}"; do
       echo "Applying config to worker node: $ip"
       talosctl apply-config --insecure --nodes "$ip" --file worker.yaml
   done
   ```

4. Set the endpoints: `talosctl --talosconfig=./talosconfig config endpoints $CONTROL_PLANE_IP`
5. Start (bootstrap) the cluster: `talosctl bootstrap --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig`
6. Get the kubectl configuration: `talosctl kubeconfig --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig`
7. Do a cluster health check: `talosctl --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig health`
8. Show the nodes through the Kubernetes API: `kubectl get nodes`

## Next build: scripted provisioning with Cilium

The next build uses a script to make the machine configuration. The script adds Cilium, the Gateway API CRDs, kubelet-serving-cert-approver, metrics-server, piraeus-operator and Flux as inline manifests. Flux installs itself at bootstrap and applies this repository.

- Run `manifests/machineconfig/createMachineConfig.sh`. Then follow the steps that it shows.
- Refer to [docs/KubernetesProvisioning.md](docs/KubernetesProvisioning.md) and [docs/Cilium.md](docs/Cilium.md).

## Remote access through the Cloudflare Tunnel

You can use the Kubernetes API and the Talos API from outside the local network. Cloudflare Access protects both hostnames (one-time PIN login). Refer to [docs/Cloudflare.md](docs/Cloudflare.md).

1. Install cloudflared: `brew install cloudflared`
2. Start a local TCP connection for each API, in separate terminals. cloudflared opens a browser for the Access login:

   ```bash
   cloudflared access tcp --hostname k8s-papegaai.obzerva.co.uk --url 127.0.0.1:6443
   cloudflared access tcp --hostname talos-papegaai.obzerva.co.uk --url 127.0.0.1:50000
   ```

3. Use the local ports:

   ```bash
   kubectl --server https://127.0.0.1:6443 get nodes
   talosctl --talosconfig manifests/machineconfig/talosconfig -e 127.0.0.1 -n 192.168.0.138 version
   ```

The API certificates contain `127.0.0.1` and the tunnel hostnames. Thus, the TLS verification passes.

## Next steps

- Install Flux: see [docs/Flux.md](docs/Flux.md).
- Manage secrets: see [docs/Secrets.md](docs/Secrets.md).
- Connect the cluster to Cloudflare: see [docs/Cloudflare.md](docs/Cloudflare.md).
- Learn about cluster networking: see [docs/Networking.md](docs/Networking.md) and [docs/Cilium.md](docs/Cilium.md).
- Learn about provisioning: see [docs/KubernetesProvisioning.md](docs/KubernetesProvisioning.md).
