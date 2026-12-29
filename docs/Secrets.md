# Secrets

Flux applies manifests from a Git repository. This repository is public. Thus, you must encrypt all sensitive data before you put it in Git.

## SOPS with age

- `age` makes and keeps encryption key pairs.
- `SOPS` encrypts the sensitive fields in a file. It uses the age public key.
- Flux decrypts the SOPS-encrypted manifests in the cluster. It uses the age private key, which is in a cluster Secret.

## Install the tools and the key

1. Install age: `brew install age`
2. Make a key pair: `age-keygen -o age.agekey`
3. Put the private key in the cluster:

   ```bash
   cat age.agekey | kubectl create secret generic sops-age --namespace=flux-system --from-file=age.agekey=/dev/stdin
   ```

4. Keep `age.agekey` outside the repository. Do not commit it.
5. Put the public key in `age.public`. The public key is safe to commit.

## Configure SOPS

Add a `.sops.yaml` file to the root of the repository. This rule encrypts only the `data` and `stringData` fields:

```yaml
creation_rules:
  - encrypted_regex: ^(data|stringData)$
    age: <age public key from age.public>
```

## Configure Flux decryption

Each Flux Kustomization that applies encrypted files must have a `decryption` section:

```yaml
spec:
  decryption:
    provider: sops
    secretRef:
      name: sops-age
```

## Example: Cloudflare Tunnel credentials

> This example is not complete. Work package WP-02 in Plan.md completes it.

1. Make the Secret manifest for the tunnel credentials.
2. Encrypt it: `sops --encrypt --in-place <file>`
3. Make sure that the `data` or `stringData` values start with `ENC[`.
4. Commit the encrypted file.
