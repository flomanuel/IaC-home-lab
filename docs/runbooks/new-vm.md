# Runbook: new Linux VM

1. **Define the VM.** From the repository root, copy the example to an active
   OpenTofu file.

   ```bash
   cp tofu/pve_vm_example_detail.tofu.disabled tofu/pve_vm_myapp.tofu
   ```

   - Rename the module, VM, output and its `module.example.summary` reference.
     Set the CPU, memory and disk size.
   - Set `image = "debian"` and uncomment `snippet = "qemu_guest_agent_debian"`.
     For Ubuntu, use `image = "ubuntu"` and `snippet = "qemu_guest_agent_ubuntu"`.
     The Linux module requires a snippet for cloud-init.
   - Give each entry in `networks` a free address in CIDR notation. The first
     NIC gets the default gateway. Add a `data` NIC for TrueNAS NFS and a
     `mgmt` NIC for a Hawser agent that listens on the management address.
   - Replace the example Cloudflare record's resource label, DNS name and
     placeholder address, or remove that block if the VM needs no record.

2. **Provision the VM.** Review the changes to the VM and any DNS records
   before approving the apply.

   ```bash
   just plan   # review
   just apply
   ```

3. **Add the host to the inventory.** In `ansible/inventory/hosts.yml`, add
   the host to the existing group for its role. This example adds a Docker
   host. Use the reachable address assigned in step 1.

   ```yaml
   docker_hosts:
     hosts:
       myapp:
         ansible_host: 10.50.1.10
   ```

4. **Configure host-specific services.** For a Docker host managed through
   Hawser, set its assigned management IP in `ansible/inventory/host_vars/myapp.yml`.

   ```yaml
   mgmt_ip: 10.20.1.10
   compose_services:
     - hawser
   ```

   Set `hawser_token` in the Ansible inventory secrets. Dockhand on debian-01
   needs to reach the agent on TCP port 2376. For a host that mounts TrueNAS
   exports, add `nfs_mounts` entries with the export in `src` and the local
   mount point in `path`. [Docker host example](../../ansible/inventory/host_vars/debian-02.yml)

5. **Configure the guest over SSH.** For the Docker example, run the playbook
   against the new host.

   ```bash
   just play docker_hosts --limit myapp
   ```

   In Dockhand, register the Hawser environment with the management IP, agent
   token and CA certificate from `/opt/hawser/tls/ca.crt` on the new host.
   Dockhand deploys application stacks from GitOps-Docker. For a Linux host
   that only needs the baseline, run `just play base --limit myapp`.

To retire the VM, remove `tofu/pve_vm_myapp.tofu` and any references to its
module or outputs. Review the planned removals with `just plan`, run
`just apply`, then remove its inventory entry and host variables.

## New Windows VM

Copy the commented Windows module block from `tofu/pve_vm_example_detail.tofu.disabled`
into a new `.tofu` file under `tofu/` and uncomment it. Set the module label,
VM name, network and `template_vm_id` for the template you built. Run
`just plan` and `just apply`, then configure the guest OS manually.
[Windows template runbook](windows-template.md)
