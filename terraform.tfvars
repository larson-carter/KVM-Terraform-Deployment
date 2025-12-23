# Libvirt / hypervisor connection
libvirt_uri = "qemu+ssh://root@kvmhost.example.com/system?sshauth=privkey&keyfile=/Users/me/.ssh/id_rsa&no_verify=1"

# Storage pool paths on the hypervisor
pool      = "default"
pool_path = "/var/lib/libvirt/images"

# VM identity
vm_name  = "rhel96-test01"
hostname = "rhel96-test01"

# Network
bridge_name = "br0"

# RHEL 9.6 ISO location on the hypervisor
rhel_iso_host_path = "/var/lib/libvirt/images/rhel-9.6-x86_64-dvd.iso"

# Static networking for the guest
static_ip = "192.168.10.50"
prefix    = 24
gateway   = "192.168.10.1"
dns       = ["192.168.10.2"]

# Hypervisor SSH details (from the Terraform runner)
hypervisor_host            = "kvmhost.example.com"
hypervisor_user            = "root"
hypervisor_ssh_privkeyfile = "/Users/me/.ssh/id_rsa"

# Guest access
rootpw_hash = "$6$REPLACE_WITH_SHA512_HASH"
ssh_pubkey  = "ssh-ed25519 AAAA... you@host"
