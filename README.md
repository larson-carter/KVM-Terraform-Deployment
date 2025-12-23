# RHEL 9.6 Unattended KVM Install with Terraform (One Apply)

This repository provisions a **fully installed RHEL 9.6 virtual machine on KVM/libvirt using a single `terraform apply`**.

By the time Terraform finishes:

* The VM is created
* RHEL 9.6 is installed **unattended via Kickstart**
* The VM reboots and boots from disk
* A **static IP and hostname are configured**
* SSH is reachable
* The VM is ready for post-provisioning (e.g., Ansible)

## What This Solves

Terraform does **not** natively “install an OS from ISO”. This project bridges that gap by:

1. **Direct kernel booting** the RHEL installer (vmlinuz + initrd)
2. Passing deterministic Anaconda boot arguments:

   * `inst.stage2=cdrom`
   * `inst.ks=hd:LABEL=KS:/ks.cfg`
3. Generating the Kickstart file **inside Terraform**
4. Packaging Kickstart into a tiny ISO attached as a second CD-ROM
5. Installing RHEL from the host’s ISO (air-gapped friendly)
6. Automatically converting the VM into a normal disk-booting VM afterward

All in one Terraform run.

## Architecture Overview

**During install:**

* VM boots using the installer kernel + initrd
* RHEL ISO provides installation content
* Kickstart ISO provides automation
* Network is bridged directly to the host LAN

**After install:**

* Terraform removes:

  * Direct kernel boot configuration
  * CD-ROM devices
* VM reboots normally from disk
* Static IP is already applied via `%post`

Terraform then **ignores further changes** to OS and devices to avoid drift.

## Requirements

### On the Terraform runner (your machine / CI)

* Terraform ≥ 1.3
* `mkisofs`
* SSH access to the KVM host

### On the KVM host

* libvirt + KVM
* Existing **Linux bridge** (e.g. `br0`) attached to a physical NIC
* RHEL 9.6 ISO already present on disk
* `bsdtar` 
* `virsh`
* SSH access (root or equivalent)

> ⚠️ No DHCP or DNS is required anywhere.

## Repository Layout

```
.
├── main.tf            # Providers + shared locals
├── build.tf           # Kickstart render/ISO + installer artifacts/disks
├── domain.tf          # Libvirt domain definition
├── lifecycle.tf       # Wait/finalize steps after install
├── variables.tf       # All inputs
├── outputs.tf         # VM name + IP
├── terraform.tfvars   # Example variable values
└── ks.cfg.tftpl       # Kickstart template
```

Terraform creates a temporary `.build/` directory during execution.

## How It Works (High-Level Flow)

1. Terraform renders `ks.cfg` from `ks.cfg.tftpl`
2. Terraform builds a tiny `ks.iso` containing only `ks.cfg`
3. Terraform uploads `ks.iso` to the libvirt storage pool
4. Terraform SSHs to the hypervisor and extracts:

   * `vmlinuz`
   * `initrd.img`
     from the existing RHEL ISO
5. Terraform creates the VM:

   * Root qcow2 disk (128 GB)
   * Bridged NIC (no NAT)
   * RHEL ISO attached
   * Kickstart ISO attached
   * Direct kernel boot with Anaconda arguments
6. RHEL installs unattended
7. `%post`:

   * Sets hostname
   * Configures static IP via NetworkManager
   * Enables SSH
8. Terraform waits for SSH on the static IP
9. Terraform finalizes the VM:

   * Removes kernel/initrd/cmdline
   * Removes CD-ROM devices
   * Reboots the VM
10. Terraform waits again for SSH
11. Apply completes

## Configuration

Edit `terraform.tfvars` with values for your hypervisor, storage pool, network, and credentials. A starter file is included in this repo—update it before running.

### Generating a Root Password Hash

```bash
python3 - <<EOF
import crypt
print(crypt.crypt("YourPassword", crypt.mksalt(crypt.METHOD_SHA512)))
EOF
```

## Running It

```bash
terraform init
terraform apply
```

That’s it.

There is **no second apply**.

## Outputs

After completion:

```bash
terraform output
```

You’ll get:

* VM name
* Static IP address

The VM is immediately usable via SSH.
