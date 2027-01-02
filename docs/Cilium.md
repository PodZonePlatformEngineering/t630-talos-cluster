# Cilium

Cilium is the CNI for the next papegaai build. It replaces Flannel and kube-proxy. Cilium uses eBPF (see [Networking.md](Networking.md)).

This document describes how papegaai installs and uses Cilium. Specification.md sections 4.2 and 4.3 contain the requirements.

## How papegaai installs Cilium

1. `manifests/machineconfig/createMachineConfig.sh` makes `cilium.yaml` with `helm template` and the values in `manifests/machineconfig/cilium-values.yaml`.
2. The script adds `cilium.yaml` to the control plane machine configuration as a `KubeInlineManifestConfig` document.
3. When you bootstrap the cluster, Talos applies the inline manifests. The nodes become `Ready` when Cilium runs.
4. Later, Flux manages Cilium with a HelmRelease (Plan.md WP-11).

The Gateway API CRDs are also an inline manifest. Talos applies them before Cilium. Thus, the Cilium Gateway API controller starts correctly.

### The Cilium manifest contains secrets

`helm template` makes certificates and keys for Cilium and Hubble. They are in these Secrets:

- `cilium-ca`
- `hubble-relay-client-certs`
- `hubble-server-certs`

Thus, Git ignores the generated `cilium.yaml`. The script also makes `manifests/cilium.example.yaml`. This copy has the Secret data removed. Use it for training.

## Helm values

- Version: Cilium 1.20.6.
- Values file: `manifests/machineconfig/cilium-values.yaml`.

The script uses this command:

```bash
helm template cilium cilium \
  --repo https://helm.cilium.io \
  --version 1.20.6 \
  --namespace kube-system \
  --values cilium-values.yaml > cilium.yaml
```

### Values for Talos

Talos needs these values:

| Value | Setting | Reason |
|-------|---------|--------|
| `ipam.mode` | `kubernetes` | Use the pod CIDRs that Kubernetes gives to each node. |
| `kubeProxyReplacement` | `true` | Talos does not install kube-proxy. Cilium does its work. |
| `k8sServiceHost`, `k8sServicePort` | `localhost`, `7445` | Connect to the Kubernetes API through KubePrism. Cilium starts before cluster DNS and Services work. |
| `cgroup.autoMount.enabled`, `cgroup.hostRoot` | `false`, `/sys/fs/cgroup` | Talos mounts cgroup v2. Cilium must not mount it again. |
| `securityContext.capabilities.*` | Reduced list | Talos does not permit `SYS_MODULE`. |

### Features

| Feature | Values |
|---------|--------|
| Hubble, Hubble Relay and Hubble UI | `hubble.relay.enabled`, `hubble.ui.enabled` |
| L7 proxy (Envoy) | `l7Proxy`, `envoyConfig.enabled`, `loadBalancer.l7.backend=envoy` |
| L2 announcements | `l2announcements.*`, `k8sClientRateLimit.*` |
| Cilium Ingress controller (shared load balancer) | `ingressController.*` |
| Cilium Gateway API | `gatewayAPI.*` |

## LoadBalancer IP addresses

Cilium LB IPAM gives IP addresses to LoadBalancer Services. L2 announcements make these addresses available on the local network (ARP).

- Pool: `192.168.0.200` to `192.168.0.209`. The router DHCP pool is `192.168.0.100` to `192.168.0.199`.
- Each entry point has its own VIP and its own L2 announcement policy:

| Entry point | VIP | Service label |
|-------------|-----|---------------|
| Cilium Ingress (shared) | `192.168.0.200` | `papegaai.entrypoint: cilium-ingress` |
| Cilium Gateway | `192.168.0.201` | `papegaai.entrypoint: cilium-gateway` |
| Envoy Gateway | `192.168.0.202` | `papegaai.entrypoint: envoy-gateway` |

Flux applies the pool and the policies from `infrastructure/configs/cilium-lb.yaml`. Examples:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: papegaai
spec:
  blocks:
    - start: "192.168.0.200"
      stop: "192.168.0.209"
---
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: cilium-ingress
spec:
  serviceSelector:
    matchLabels:
      papegaai.entrypoint: cilium-ingress
  loadBalancerIPs: true
```

A Service asks for a specific address with the annotation `lbipam.cilium.io/ips`. For example, `cilium-values.yaml` sets `lbipam.cilium.io/ips: "192.168.0.200"` on the Cilium Ingress Service.

## Cilium Gateway

The Cilium Helm chart does not make the GatewayClass when you use `helm template`. Thus, Flux applies the GatewayClass and the Gateway from `infrastructure/configs/cilium-gateway.yaml`. The Gateway asks for VIP `192.168.0.201`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: cilium
spec:
  controllerName: io.cilium/gateway-controller
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: cilium
  namespace: kube-system
spec:
  gatewayClassName: cilium
  infrastructure:
    labels:
      papegaai.entrypoint: cilium-gateway
    annotations:
      lbipam.cilium.io/ips: "192.168.0.201"
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: All
```

To add HTTPS, add a listener with `protocol: HTTPS` and a certificate from cert-manager. Refer to the cert-manager Gateway documentation in the references.

## Test the three entry points

podinfo is available through all three entry points with the hostname `podinfo.staging`. From a computer on the local network:

```bash
curl -H "Host: podinfo.staging" http://192.168.0.200/   # Cilium Ingress
curl -H "Host: podinfo.staging" http://192.168.0.201/   # Cilium Gateway
curl -H "Host: podinfo.staging" http://192.168.0.202/   # Envoy Gateway
```

- The Ingress is in the podinfo HelmRelease values (`ingress.className: cilium`).
- The HTTPRoute has two `parentRefs`: the Envoy Gateway and the Cilium Gateway.
- To see which node announces a VIP: `kubectl -n kube-system get leases | grep cilium-l2announce`.

## Diagnostics

- Status: `kubectl -n kube-system exec ds/cilium -- cilium-dbg status --verbose`
- Service list: `kubectl -n kube-system exec ds/cilium -- cilium-dbg service list`
- Monitor traffic: `kubectl -n kube-system exec ds/cilium -- cilium-dbg monitor`
- LB IPAM: `kubectl get ciliumloadbalancerippools` and `kubectl get svc -A --field-selector spec.type=LoadBalancer`
- L2 announcements: `kubectl -n kube-system get leases | grep cilium-l2announce`
- Hubble UI: `kubectl -n kube-system port-forward svc/hubble-ui 12000:80`, then open <http://localhost:12000/>.

## References

- Talos and Cilium: <https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium>
- LB IPAM: <https://docs.cilium.io/en/stable/network/lb-ipam/>
- L2 announcements: <https://docs.cilium.io/en/stable/network/l2-announcements/>
- Cilium Ingress: <https://docs.cilium.io/en/stable/network/servicemesh/ingress/>
- Cilium Gateway API: <https://docs.cilium.io/en/stable/network/servicemesh/gateway-api/gateway-api/>
- TLS termination: <https://docs.cilium.io/en/stable/network/servicemesh/tls-termination/>
- Gateway API: <https://gateway-api.sigs.k8s.io/>
- cert-manager and Gateway API: <https://cert-manager.io/docs/usage/gateway/>
- Migrate from MetalLB to Cilium: <https://isovalent.com/blog/post/migrating-from-metallb-to-cilium/>
- Cilium Helm values: <https://github.com/cilium/cilium/blob/v1.20.6/install/kubernetes/cilium/values.yaml>
