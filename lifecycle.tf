resource "null_resource" "wait_for_vm_ssh" {
  depends_on = [libvirt_domain.vm]

  provisioner "local-exec" {
    command = <<-SH
      set -euo pipefail
      IP="${var.static_ip}"
      echo "Waiting for SSH on ${var.static_ip}..."
      for i in $(seq 1 240); do
        if ssh ${local.ssh_opts} root@"$IP" 'echo up' >/dev/null 2>&1; then
          echo "SSH is up on $IP"
          exit 0
        fi
        sleep 5
      done
      echo "Timed out waiting for SSH on $IP" >&2
      exit 1
    SH
  }
}

resource "null_resource" "finalize_domain" {
  depends_on = [null_resource.wait_for_vm_ssh]

  connection {
    type        = "ssh"
    host        = var.hypervisor_host
    user        = var.hypervisor_user
    private_key = file(var.hypervisor_ssh_privkeyfile)
  }

  provisioner "remote-exec" {
    inline = [<<-SH
      set -euo pipefail
      VM='${var.vm_name}'
      XML='/tmp/${var.vm_name}.xml'

      virsh shutdown "$VM" || true
      for i in $(seq 1 90); do
        state=$(virsh domstate "$VM" 2>/dev/null || true)
        echo "state=$state"
        echo "$state" | grep -qi shut && break
        sleep 2
      done

      virsh dumpxml "$VM" > "$XML"
      sed -i '/<kernel>/d; /<initrd>/d; /<cmdline>/d' "$XML"
      perl -0777 -i -pe 's#<disk[^>]*device=.cdrom.[^>]*>.*?</disk>##gs' "$XML"
      virsh define "$XML"
      virsh start "$VM"
    SH
    ]
  }
}

resource "null_resource" "wait_for_vm_ssh_final" {
  depends_on = [null_resource.finalize_domain]

  provisioner "local-exec" {
    command = <<-SH
      set -euo pipefail
      IP="${var.static_ip}"
      echo "Waiting for SSH again after domain finalization..."
      for i in $(seq 1 240); do
        if ssh ${local.ssh_opts} root@"$IP" 'echo ready' >/dev/null 2>&1; then
          echo "VM is up and ready on $IP"
          exit 0
        fi
        sleep 5
      done
      echo "Timed out waiting for SSH on $IP after finalize" >&2
      exit 1
    SH
  }
}
