# Pass an Intel Arc A310 through to a Debian 13 VM

## Attach the GPU in Proxmox

Create a PCI resource mapping for the card under **Datacenter → Resource
Mappings** in Proxmox. In the VM's OpenTofu module block, use the mapping
name and the `q35` machine type. These are the settings for `debian-01`.

```hcl
machine     = "q35"
pci_devices = [{ mapping = "arc-a310" }]
```

Review the change with `just plan` and apply it with `just apply`. Changing
the machine type on an existing VM reboots it.
[VM definition](../../tofu/pve_vm_debian-01_docker.tofu)

## Enable the GPU in the Debian guest

1. Check the `Components:` lines in `/etc/apt/sources.list.d/debian.sources`.
   If `non-free-firmware` is missing, add it alongside `main` for the Debian
   binary package sources. [Debian graphics firmware](https://wiki.debian.org/GraphicsCard)

2. Install the generic amd64 kernel, Intel firmware and the PCI inspection tool.

   ```bash
   sudo apt update
   sudo apt install linux-image-amd64 firmware-intel-graphics pciutils
   ```

3. Reboot with the Proxmox console open. In GRUB's **Advanced options for
   Debian GNU/Linux**, select the new kernel entry ending in `-amd64`, without
   `-cloud-` or recovery mode. Once logged in, verify the running kernel, GPU
   driver and render device.

   ```bash
   uname -r
   lspci -nnk | grep -EA3 'VGA compatible controller|Display controller'
   ls -l /dev/dri/by-path/*-render
   ```

   The Arc A310 should show `Kernel driver in use: i915` and a render node.
   The Jellyfin Compose stack on `debian-01` expects `/dev/dri/renderD128`.

4. To keep booting the generic kernel, remove the cloud kernel packages
   **after** verifying the generic kernel works. List the installed cloud
   packages with `apt list --installed 'linux-image-*cloud-amd64'`. Pass the
   installed cloud metapackage and versioned cloud image names to
   `sudo apt purge`. Keep `linux-image-amd64` and the running kernel installed.
