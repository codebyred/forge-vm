# ============================================================
# outputs.tf — Values shown after terraform apply completes.
#              Useful for knowing the VM ID Proxmox assigned.
# ============================================================

output "vm_id" {
  description = "The VM ID auto-assigned by Proxmox"
  value       = proxmox_virtual_environment_vm.iot_vm.vm_id
}

output "vm_name" {
  description = "Hostname of the created VM"
  value       = proxmox_virtual_environment_vm.iot_vm.name
}

output "vm_ip_address" {
  description = "IP address assigned by DHCP (requires QEMU guest agent)"
  value       = proxmox_virtual_environment_vm.iot_vm.ipv4_addresses
}