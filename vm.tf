# ============================================================
# vm.tf — Defines the VM resource cloned from the template.
#         VM ID is intentionally omitted so Proxmox
#         auto-assigns the next available ID.
# ============================================================

resource "proxmox_virtual_environment_vm" "iot_vm" {

    # --- Identity ---
    name = var.vm_hostname
    node_name = var.proxmox_node
    # vm_id is NOT set here — Proxmox will auto-assign the next available ID
    # starting from 100. This avoids ID conflicts when creating multiple VMs.

    # --- Clone from Template ---
    # --- Clone from Template ---
    clone {
        vm_id = var.template_vm_id  # Must match the template created in Step 3
        full  = true                # Full clone (independent copy, not linked clone)
    }

    # --- CPU ---
    cpu {
        cores   = var.vm_cores
        sockets = 1
        type    = "host"  # Good default for modern Ubuntu; use "host" for best performance
                                    # but "host" prevents live migration between different CPU hosts
    }

    # --- Memory ---
    memory {
        dedicated = var.vm_memory_mb  # Fixed RAM allocation in MB
        # floating = 1024            # Uncomment to enable ballooning (dynamic RAM)
    }

    # --- Root Disk ---
    disk {
        datastore_id = var.vm_storage
        size         = var.vm_disk_size_gb
        interface    = "scsi0"      # Must match what was set on the template
        discard      = "on"         # Enable TRIM/discard for SSD-backed storage
        ssd          = true         # Hint to guest OS that this is SSD-backed
    }

    # --- Network ---
    network_device {
        bridge = var.vm_bridge
        model  = "virtio"           # VirtIO NIC: best performance on KVM/QEMU
    }

    # --- Cloud-Init Configuration ---
    # This block configures the VM on first boot via cloud-init.
    # Requires the cloud-init drive (ide2) on the template.
    initialization {

        # User account created inside the VM
        user_account {
        username = var.vm_username
        password = var.vm_password
        # SSH key for passwordless login (optional but recommended)
        keys     = var.vm_ssh_public_key != "" ? [var.vm_ssh_public_key] : []
        }

        # Network: DHCP on first interface
        # Change to static if your environment requires fixed IPs:
        # ipv4 { address = "192.168.1.50/24"; gateway = "192.168.1.1" }
        ip_config {
        ipv4 {
            address = "dhcp"
        }
        }

        # Optional: Set custom DNS servers
        # dns {
        #   servers = ["8.8.8.8", "1.1.1.1"]
        # }
    }

    # --- OS Type ---
    operating_system {
        type = "l26"  # Linux 2.6+ kernel (correct for Ubuntu)
    }

    # --- QEMU Guest Agent ---
    # Allows Proxmox to get VM's IP, graceful shutdown, etc.
    # Requires qemu-guest-agent installed inside the VM.
    # Cloud images usually include it; cloud-init installs it on first boot.
    agent {
        enabled = true
        timeout = "15m"  # Wait up to 15 min for agent on first boot (cloud-init takes time)
    }

    # --- Boot Order ---
    boot_order = ["scsi0"]

    # --- Misc ---
    on_boot   = false  # Don't auto-start VM when Proxmox host boots
                        # Set to true if this is a production VM
    started   = true   # Start VM immediately after creation
}