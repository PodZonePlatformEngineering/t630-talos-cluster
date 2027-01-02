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

### The age key in the next build

- `createMachineConfig.sh` uses `manifests/machineconfig/generated/age.agekey`. Git ignores this file.
- The script puts the key in the Secret `sops-age` as an inline manifest. Thus, Flux can decrypt at the first reconciliation.
- If the file does not exist, the script makes a new key, updates `age.public` and `.sops.yaml`, and encrypts the cluster secrets again (see [KubernetesProvisioning.md](KubernetesProvisioning.md)).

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

The file `infrastructure/controllers/cloudflared/credentials.sops.yaml` is an encrypted Secret. It contains the tunnel credentials.

1. Make the Secret manifest. Its name must end in `.sops.yaml`, so that the `.sops.yaml` rule applies to it. Refer to [Cloudflare.md](Cloudflare.md).
2. Encrypt it: `sops --encrypt --in-place <file>`
3. Make sure that the `data` or `stringData` values start with `ENC[`.
4. Commit the encrypted file.
5. Flux decrypts the file because the `infra-controllers` Kustomization has a `decryption` section.

To read the file on your computer, you need the age private key: `SOPS_AGE_KEY_FILE=age.agekey sops --decrypt <file>`

### Post-quantum age keys

This repository uses a post-quantum age key (the public key starts with `age1pq`). age 1.3 or later and a current SOPS release support it.
