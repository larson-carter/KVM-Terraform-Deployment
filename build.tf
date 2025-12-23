resource "null_resource" "mkdir_build" {
  provisioner "local-exec" {
    command = "mkdir -p ${local.build_dir}"
  }
}

resource "local_file" "ks_cfg" {
  depends_on = [null_resource.mkdir_build]
  filename   = local.ks_cfg_path

  content = local.ks_cfg_content
}

resource "null_resource" "build_ks_iso" {
  depends_on = [local_file.ks_cfg]

  triggers = {
    ks_sha = sha256(local.ks_cfg_content)
  }

  provisioner "local-exec" {
    command = <<-SH
      set -euo pipefail
      mkisofs -V KS -o "${local.ks_iso_path}" "${local.ks_cfg_path}"
    SH
  }
}

resource "libvirt_volume" "ks_iso" {
  depends_on = [null_resource.build_ks_iso]
  name       = "${var.vm_name}-ks.iso"
  pool       = var.pool

  create = {
    content = {
      url = local.ks_iso_path
    }
  }

  target = {
    format = {
      type = "raw"
    }
  }
}

resource "libvirt_volume" "root_disk" {
  name = "${var.vm_name}.qcow2"
  pool = var.pool

  capacity = var.disk_gb * 1024 * 1024 * 1024

  target = {
    format = {
      type = "qcow2"
    }
  }
}

resource "null_resource" "extract_installer_boot_on_host" {
  triggers = {
    iso_path = var.rhel_iso_host_path
    kpath    = local.host_vmlinuz_path
    ipath    = local.host_initrd_path
  }

  connection {
    type        = "ssh"
    host        = var.hypervisor_host
    user        = var.hypervisor_user
    private_key = file(var.hypervisor_ssh_privkeyfile)
  }

  provisioner "remote-exec" {
    inline = [<<-SH
      set -euo pipefail
      ISO='${var.rhel_iso_host_path}'
      VMLINUX='${local.host_vmlinuz_path}'
      INITRD='${local.host_initrd_path}'

      if [ -s "$VMLINUX" ] && [ -s "$INITRD" ]; then
        echo 'Installer boot artifacts already exist'
        exit 0
      fi

      tmpdir=$(mktemp -d)
      bsdtar -C "$tmpdir" -xf "$ISO" images/pxeboot/vmlinuz images/pxeboot/initrd.img
      install -m 0644 "$tmpdir/images/pxeboot/vmlinuz" "$VMLINUX"
      install -m 0644 "$tmpdir/images/pxeboot/initrd.img" "$INITRD"
      rm -rf "$tmpdir"

      ls -l "$VMLINUX" "$INITRD"
    SH
    ]
  }
}
