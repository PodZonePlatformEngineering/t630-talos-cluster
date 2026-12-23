# t630-talos-cluster
A Talos kubernetes cluster running on HP t630 thin clients


## HP t630 resources

- Memory: 24 GB RAM (8 + 16)
- Disk: 120GB + 240GB

## Talos

### Image factory

- Burn a bootable Talos ISO onto a USB Flash drive:
- URL: <https://factory.talos.dev/>
- For the HP t630 with AMD GX-420GI SoC, and Realtek RTL8111/8168 Gigabit NIC, use amd-ucode, and realtek-firmware Siderolabs extensions

### talosctl and kubectl

API clients for talos, and the kubernetes cluster api:

- `brew install siderolabs/tap/talosctl`: talosctl (1.14.8)
- `brew install kubectl`

### IP Addresses

- export ERGASTER_IP=192.168.0.138
- export DENISOVER_IP=192.168.0.139
- export RUDOLFENSIS_IP=192.168.0.100

### Architecture

Using one control plane (ergaster) and two worker nodes (denisova and rudolfensis):

- export CONTROL_PLANE_IP=192.168.0.138
- export WORKER_IP=("192.168.0.139" "192.168.0.100")


### Disks

- talosctl get disks --insecure --nodes $CONTROL_PLANE_IP
- installing to sda on all devices

## Cluster Configuration

export CLUSTER_NAME=papegaai
export DISK_NAME=sda
- Generate config files `talosctl gen config $CLUSTER_NAME https://$CONTROL_PLANE_IP:6443 --install-disk /dev/$DISK_NAME`
- Apply control plane config: `talosctl apply-config --insecure --nodes $CONTROL_PLANE_IP --file controlplane.yaml`
- Apply worker config

```bash
for ip in "${WORKER_IP[@]}"; do
    echo "Applying config to worker node: $ip"
    talosctl apply-config --insecure --nodes "$ip" --file worker.yaml
done
```

- Configure endpoints: `talosctl --talosconfig=./talosconfig config endpoints $CONTROL_PLANE_IP`
- Bootstrap cluster: `talosctl bootstrap --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig`
- Extract kubectl config: `talosctl kubeconfig --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig`
- Cluster health check: `talosctl --nodes $CONTROL_PLANE_IP --talosconfig=./talosconfig health`
- Get nodes via kubernetes API: `kubectl get nodes`

 
  
