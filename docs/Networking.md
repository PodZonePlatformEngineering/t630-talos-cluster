# Kubernetes Networking

Kubernetes gives abstractions for networking. This document describes them, and shows how they work together.

The abstractions are:

- The Container Network Interface (CNI). The CNI gives network connectivity to containers.
- The proxy and routing objects: Service, Gateway, HTTPRoute, virtual IP addresses (VIPs) and LoadBalancer. SecurityPolicy objects control these proxies.
- The cluster services: DNS and north-south routing. NetworkPolicy objects control traffic between workloads.

## Design decisions

You make networking decisions at different times:

| Time | Decision |
|------|----------|
| Cluster build | Select the CNI (for example, Flannel or Cilium). |
| Cluster provisioning | Configure the CNI: proxies, Gateway support, observability and security. |
| Run time | Install infrastructure components for ingress and egress (Gateway API, HTTPRoute). |
| Application development | Make application Services and LoadBalancers. |

papegaai uses Flannel (the Talos default) in the current build. The next build uses Cilium, with LB IPAM, L2 announcements, Cilium Ingress and the Cilium Gateway API. Refer to [Cilium.md](Cilium.md).

## The Container Network Interface (CNI)

- When Kubernetes schedules a pod on a node, it calls the CNI. The CNI configures the pod network.
- The CNI also gets a call when Kubernetes deletes a pod.
- Kubernetes proxies give APIs to configure routing.

### extended Berkeley Packet Filter (eBPF)

- Some CNI implementations use eBPF (for example, Cilium).
- eBPF runs network programs in the Linux kernel. These programs are secure, observable and fast.
- eBPF can replace the Kubernetes kube-proxy.
- eBPF can replace the Linux iptables rules.

## How the abstractions work together

Kubernetes networking has three layers. The first layer moves packets. The second layer routes traffic. The third layer gives cluster services and security. Applications do not manage IP addresses, network interfaces or firewall rules. Kubernetes gives these tasks to special interfaces and declarative APIs.

### Layer 1: CNI (the data plane)

The CNI is a specification and a set of plugins. A CNI plugin gives network connectivity when Kubernetes makes or deletes a pod.

- The CNI plugin gives an IP address to each pod.
- It makes a virtual Ethernet (veth) pair, and connects it to the host network namespace.
- It configures routes or overlay networks (for example, VXLAN or BGP). Thus, pods on different nodes can communicate.
- Kubernetes does not do networking itself. It calls a CNI plugin, for example Cilium, Calico or Flannel.
- The Kubernetes network model has two rules:
  - Each pod has its own IP address.
  - Each pod can connect to all other pods without network address translation (NAT).

### Layer 2: proxies and traffic routing

Pods start and stop often. Their IP addresses change. Kubernetes proxies and routing objects give stable endpoints and traffic control.

| Object | Layer | Function |
|--------|-------|----------|
| Service and VIP | L4 (TCP/UDP) | Gives a stable virtual IP address (ClusterIP) and a DNS name to a set of pods. A label selector selects the pods. |
| LoadBalancer | L4 | Extends a Service. It makes an external load balancer (cloud or bare metal) that sends outside traffic into the cluster. |
| Gateway and HTTPRoute | L7 (HTTP/gRPC) | Part of the Gateway API, which replaces Ingress. The Gateway defines the entry point (ports, TLS). The HTTPRoute sends requests to backend Services by hostname, path and header. |
| SecurityPolicy | L7 / edge | A policy that a Gateway controller enforces (for example, Envoy Gateway or Cilium). It controls authentication (OIDC/JWT), rate limits, CORS and WAF rules. |

**How proxies work:** kube-proxy (with iptables or IPVS) or an eBPF data plane (for example, Cilium) gets the traffic for a Service VIP. It sends the traffic to a healthy backend pod.

### Layer 3: cluster services and NetworkPolicy

This layer gives cluster services and security boundaries.

- **Cluster DNS (CoreDNS):** CoreDNS monitors the Kubernetes API for Services and pods. It makes DNS records (A, AAAA and SRV). Workloads use these names (for example, `my-service.my-namespace.svc.cluster.local`) and not IP addresses.
- **North-south routing:** This controls traffic into the cluster (Ingress or Gateway) and out of the cluster (egress NAT gateways).
- **NetworkPolicy:** A firewall specification for L3 and L4. The CNI plugin enforces it. By default, all pods can communicate. NetworkPolicy objects limit ingress and egress traffic by pod label, namespace and IP address range (CIDR).

### Request flow

1. **Entry:** An external client sends a request to a LoadBalancer IP address. The LoadBalancer sends the request to a Gateway.
2. **L7 routing:** The Gateway applies the SecurityPolicy rules (for example, it validates a JWT). Then it uses an HTTPRoute to find the target Service.
3. **L4 translation:** The Service VIP changes the destination to a pod IP address. Internal clients find the Service with Cluster DNS.
4. **Delivery:** The CNI applies the NetworkPolicy rules. If the source is permitted, the CNI sends the packet to the pod network namespace.

## North-south traffic

- **Ingress:** Network traffic from the Internet must have a route into the cluster. Then applications in the cluster can give Internet services.
- **Egress:** Network traffic to the Internet must have a route out of the cluster. Then applications in the cluster can use Internet services.
- By default, the cluster isolates incoming traffic from external networks. NetworkPolicy and SecurityPolicy objects define the permitted routes.
- By default, the host network configuration of each node controls outgoing traffic.
- In an enterprise environment, set outgoing traffic to "deny" by default. Use a special egress solution.
- Kubernetes operators can manage external components, for example Cloudflare or F5 BIG-IP. Then NetworkPolicy and SecurityPolicy objects can define the permitted egress routes.

### Traffic from the Internet

1. A user opens a URL for the application.
2. DNS changes the hostname in the URL to a public IP address.
3. The client makes an HTTPS connection to that IP address. An edge router (for example, Cloudflare or F5 BIG-IP Virtual Edition) receives the connection.
4. The edge router sends the request into the cluster, to the Gateway.
5. After the first page, the application sends more requests to API URLs. These requests use the same route into the cluster.

Kubernetes controllers manage the connection to the edge router.

### Example: papegaai and Cloudflare Tunnel

papegaai has no inbound ports open to the Internet. A cloudflared Deployment in the cluster makes an outbound connection to Cloudflare. Cloudflare sends requests for `papegaai.obzerva.co.uk` through this connection to the Envoy Gateway. Cloudflare terminates TLS. Refer to Specification.md section 6.3.
