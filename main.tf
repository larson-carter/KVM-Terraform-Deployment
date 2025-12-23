terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.9.1"
    }
    local = {
      source = "hashicorp/local"
    }
    null = {
      source = "hashicorp/null"
    }
  }
}

provider "libvirt" {
  uri = var.libvirt_uri
}

locals {
  build_dir         = "${path.module}/.build/${var.vm_name}"
  ks_cfg_path       = "${local.build_dir}/ks.cfg"
  ks_iso_path       = "${local.build_dir}/ks.iso"
  host_vmlinuz_path = "${var.pool_path}/${var.vm_name}-vmlinuz"
  host_initrd_path  = "${var.pool_path}/${var.vm_name}-initrd.img"
  ssh_opts          = "-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=3"
  ks_cfg_content    = templatefile("${path.module}/ks.cfg.tftpl", {
    hostname    = var.hostname
    static_ip   = var.static_ip
    prefix      = var.prefix
    gateway     = var.gateway
    dns         = var.dns
    rootpw_hash = var.rootpw_hash
    ssh_pubkey  = var.ssh_pubkey
  })

  cmdline = join(" ", [
    "inst.text",
    "inst.stage2=cdrom",
    "inst.ks=hd:LABEL=KS:/ks.cfg",
    "console=ttyS0,115200n8",
  ])
}
