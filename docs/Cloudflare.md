# Cloudflare Tunnel

A Cloudflare Tunnel connects the cluster to the Cloudflare network. The cloudflared pods make outbound connections to Cloudflare. The cluster has no inbound ports open to the Internet.

## Design

- The tunnel `papegaai` is **locally managed**. The routes are in Git, in `infrastructure/controllers/cloudflared/config.yaml`. They are not set in the Cloudflare dashboard.
- Flux makes a ConfigMap from `config.yaml`. The ConfigMap name has a hash. Thus, a change to the routes restarts the cloudflared pods.
- The tunnel credentials are in Secret `cloudflared-credentials`. The Secret is encrypted with SOPS (see [Secrets.md](Secrets.md)).
- Cloudflare terminates TLS. The tunnel sends HTTP to the Envoy Gateway.

| Public hostname | Target | Status |
|-----------------|--------|--------|
| `papegaai.obzerva.co.uk` | Envoy Gateway Service, port 80 | Enabled |
| `k8s-papegaai.obzerva.co.uk` | Kubernetes API, `192.168.0.138:6443` | Enabled. Cloudflare Access protects it. |
| `talos-papegaai.obzerva.co.uk` | Talos API, `192.168.0.138:50000` | Enabled. Cloudflare Access protects it. |

Use one subdomain level only (for example, `k8s-papegaai`, not `k8s.papegaai`). The free Cloudflare Universal SSL certificate covers `*.obzerva.co.uk` only.

## Make the tunnel

You can use the cloudflared CLI. Log in to the correct zone first:

1. Log in: `cloudflared tunnel login`. Select the zone `obzerva.co.uk`.
2. Make the tunnel: `cloudflared tunnel create papegaai`. This writes the credentials file to `~/.cloudflared/<tunnel-id>.json`.
3. Make the DNS records:

   ```bash
   cloudflared tunnel route dns papegaai papegaai.obzerva.co.uk
   cloudflared tunnel route dns papegaai k8s-papegaai.obzerva.co.uk
   cloudflared tunnel route dns papegaai talos-papegaai.obzerva.co.uk
   ```

   Each record is a proxied CNAME to `<tunnel-id>.cfargotunnel.com`.

4. Put the tunnel ID in `config.yaml`.
5. Make the credentials Secret and encrypt it:

   ```bash
   kubectl create secret generic cloudflared-credentials \
     --namespace cloudflared \
     --from-file=credentials.json=$HOME/.cloudflared/<tunnel-id>.json \
     --dry-run=client -o yaml > infrastructure/controllers/cloudflared/credentials.sops.yaml
   sops --encrypt --in-place infrastructure/controllers/cloudflared/credentials.sops.yaml
   ```

6. Commit and push. Flux applies the Namespace, the ConfigMap, the Secret and the Deployment.

> **Caution:** If the same commit adds the `decryption` section to a Flux Kustomization and also adds the first encrypted file, Flux can apply the file before it reads the new `decryption` section. The Secret in the cluster then contains `ENC[...]` values, and cloudflared stops with "invalid JSON". To correct it, run `flux reconcile kustomization infra-controllers -n flux-system`. To prevent it, add the `decryption` section in an earlier commit.

## Test

1. Show the pods: `kubectl -n cloudflared get pods`
2. Show the logs: `kubectl -n cloudflared logs deploy/cloudflared`
3. Show the tunnel connections: `cloudflared tunnel info papegaai`
4. Send a request: `curl https://papegaai.obzerva.co.uk/`. podinfo sends a JSON response.

## Cloudflare Access

- Zero Trust team domain: `podzone.cloudflareaccess.com`.
- Access applications (type self-hosted): "papegaai Kubernetes API" and "papegaai Talos API".
- Reusable policy "papegaai API admins": allows one email address. Session duration: 24 hours.
- Login method: one-time PIN sent to the email address.
- Do not add a TCP route to `config.yaml` before an Access application protects its hostname.
- To test the protection: `curl -I https://k8s-papegaai.obzerva.co.uk/`. The response must be a redirect (302) to `podzone.cloudflareaccess.com`.

## Remote access to the APIs

1. On the client, start a local TCP connection for each API:

   ```bash
   cloudflared access tcp --hostname k8s-papegaai.obzerva.co.uk --url 127.0.0.1:6443
   cloudflared access tcp --hostname talos-papegaai.obzerva.co.uk --url 127.0.0.1:50000
   ```

   cloudflared opens a browser for the Access login.

2. Use the local ports with `kubectl` and `talosctl`. The API certificates must accept the names that you use (see Plan.md WP-07).
