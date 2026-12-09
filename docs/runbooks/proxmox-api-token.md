# One-time: API token for OpenTofu

From a root shell on the Proxmox host, create the API account in the
`pve` realm used by [the environment example](../../.env.example).

```bash
pveum user add tofu@pve
pveum aclmod / -user tofu@pve -role Administrator
pveum user token add tofu@pve tofu --privsep 0
```

The last command prints the token secret **once**. Use the returned token ID
and secret in the repository root's `.env`.

```
PROXMOX_VE_API_TOKEN=tofu@pve!tofu=<the-printed-secret>
```

With `--privsep 0`, the token inherits the user's `Administrator` role.
For a narrower role, select privileges for the operations you use.
[Proxmox provider authentication guide](https://github.com/bpg/terraform-provider-proxmox/blob/v0.112.0/docs/index.md#api-token-authentication)

The provider also uses SSH to upload cloud-init snippets. Set `ssh_username`
and `ssh_keypath` for the Proxmox host in `tofu/terraform.tfvars`.
