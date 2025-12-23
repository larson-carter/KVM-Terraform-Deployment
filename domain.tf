resource "libvirt_domain" "vm" {
  depends_on = [
    null_resource.extract_installer_boot_on_host,
    libvirt_volume.root_disk,
    libvirt_volume.ks_iso,
  ]

  name = var.vm_name
  type = "kvm"

  memory = var.memory_mb
  vcpu   = var.vcpu

  os = {
    kernel  = local.host_vmlinuz_path
    initrd  = local.host_initrd_path
    cmdline = local.cmdline
    type    = "hvm"
  }

  devices = {
    interfaces = [
      {
        type  = "bridge"
        model = { type = "virtio" }
        source = {
          bridge = { bridge = var.bridge_name }
        }
      }
    ]

    disks = [
      {
        source = {
          volume = {
            pool   = var.pool
            volume = libvirt_volume.root_disk.name
          }
        }
        target = { dev = "vda", bus = "virtio" }
      },
      {
        device    = "cdrom"
        read_only = true
        source = {
          file = { file = var.rhel_iso_host_path }
        }
        target = { dev = "sda", bus = "sata" }
      },
      {
        device    = "cdrom"
        read_only = true
        source = {
          volume = {
            pool   = var.pool
            volume = libvirt_volume.ks_iso.name
          }
        }
        target = { dev = "sdb", bus = "sata" }
      },
    ]

    consoles = [
      {
        type = "pty"
        target = {
          port = "0"
          type = "serial"
        }
      }
    ]
  }

  lifecycle {
    ignore_changes = [
      os,
      devices,
    ]
  }
}
