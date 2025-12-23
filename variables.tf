variable "libvirt_uri" {
  type        = string
  description = "libvirt URI (qemu+ssh...)"
}

variable "pool" {
  type        = string
  default     = "default"
  description = "libvirt storage pool name"
}

variable "pool_path" {
  type        = string
  default     = "/var/lib/libvirt/images"
  description = "Filesystem path backing the pool on the hypervisor"
}

variable "vm_name" {
  type = string
}

variable "hostname" {
  type = string
}

variable "bridge_name" {
  type        = string
  default     = "br0"
  description = "Existing host bridge device (no NAT)"
}

# VM sizing
variable "vcpu" {
  type    = number
  default = 4
}
variable "memory_mb" {
  type    = number
  default = 8192
}

variable "disk_gb" {
  type    = number
  default = 128
}

# Host ISO path (must exist on the KVM host)
variable "rhel_iso_host_path" {
  type        = string
  description = "Absolute path to RHEL 9.6 ISO on the KVM host"
}

# Static networking (applied post-install)
variable "static_ip" { type = string }
variable "prefix" { type = number }
variable "gateway" { type = string }
variable "dns" {
  type    = list(string)
  default = []
}

# Hypervisor SSH (used for extracting vmlinuz/initrd and finalizing the domain)
variable "hypervisor_host" { type = string } # e.g. kvmhost.example.com or IP
variable "hypervisor_user" {
  type    = string
  default = "root"
}
variable "hypervisor_ssh_privkeyfile" { type = string } # private key path on your TF runner machine

# Initial access
variable "rootpw_hash" {
  type        = string
  description = "SHA-512 crypt hash for rootpw (NOT plaintext)"
}

variable "ssh_pubkey" {
  type        = string
  description = "SSH public key to authorize for root"
}
