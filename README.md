![Home lab infrastructure overview](docs/assets/Neon-IaC-Home-Lab%20Infrastruktur%C3%BCbersicht.png)

# Home Lab IaC Project

[![License: AGPLv3](https://img.shields.io/badge/license-AGPLv3-blue)](LICENSE)

**OpenTofu** provisions Linux VMs on the Proxmox node (`10.20.0.50`) and manages
firewall rules, Cloudflare DNS records and NetBird access policies. **Ansible**
configures the Linux guests, including the Docker hosts and the K3s cluster.
The Proxmox host and Windows VMs are managed by hand.

## Layout

```text
tofu/                  OpenTofu root module with an S3 backend
  pve_vm_*.tofu        Proxmox VM definitions
  pve_locals.tofu      VLANs and shared VM settings
  pve_images.tofu      Debian and Ubuntu cloud image downloads
  modules/vm           Linux VM (cloud-init)
ansible/
  inventory/hosts.yml  host groups such as docker_hosts, k8s_control and k8s_worker
  playbooks/           host configuration (list with just playbooks)
  roles/               Linux baseline, Docker, K3s, storage and backups
  compose/             Dockhand on debian-01 and its Hawser agent on debian-02
k3s_setup/             cluster add-ons and backup configuration
helm/                  Helm values for Nextcloud
kubernetes/            test deployment for Traefik ingress
```

Dockhand deploys the application stacks and the per-host backup stacks from
the separate [GitOps-Docker repository](https://github.com/flomanuel/GitOps-Docker).

## Daily use

Run `just --list` from the repository root to see all commands.

| Command | Purpose |
| --- | --- |
| `just plan` | Preview infrastructure changes. |
| `just apply` | Review the plan and apply it. |
| `just ping` | Check Ansible connectivity to Linux hosts. |
| `just site` | Run the host-type playbooks. |
| `just play docker_hosts --limit debian-02` | Configure one Docker host. |

## Runbooks

- [Add a Linux VM](docs/runbooks/new-vm.md)
- [Create a Proxmox API token for OpenTofu](docs/runbooks/proxmox-api-token.md)
- [Build and clone a Windows 11 template in Proxmox](docs/runbooks/windows-template.md)
- [Pass an Intel GPU through to a Debian VM](docs/runbooks/manually_add_gpu.md)
- [Deploy and verify MLflow](docs/runbooks/mlflow.md)

## Roadmap

- Migrate to self-hosted Infisical.
