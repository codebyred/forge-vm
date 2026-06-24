# ============================================================
# variables.tf — All input variable declarations with types,
#                descriptions, and defaults where applicable
# ============================================================

# --- Proxmox Connection ---

variable "proxmox_url" {
  description = "Full URL to the Proxmox API endpoint"
  type        = string
  # Example: "https://192.168.1.100:8006/"
}

variable "proxmox_api_token" {
  description = "Proxmox API token in format: user@realm!tokenid=secret"
  type        = string
  sensitive   = true  # Prevents value from being shown in logs/output
}

variable "proxmox_node" {
  description = "Name of the Proxmox node to create VMs on"
  type        = string
  default     = "pve"  # Change if your node has a different name
}

# --- Template Reference ---

variable "template_vm_id" {
  description = "VM ID of the Ubuntu cloud-init template to clone from"
  type        = number
  default     = 9000
}

# --- VM Identity ---

variable "vm_hostname" {
  description = "Hostname for the new VM (only thing that changes per deployment)"
  type        = string
  # Example: "iot-node-01"
}

# --- VM Hardware Specs ---
# These have defaults matching your standard IoT VM config.
# Override in tfvars only if a specific VM needs different specs.

variable "vm_cores" {
  description = "Number of CPU cores"
  type        = number
  default     = 2
}

variable "vm_memory_mb" {
  description = "RAM in megabytes"
  type        = number
  default     = 2048  # 2GB
}

variable "vm_disk_size_gb" {
  description = "Root disk size in gigabytes"
  type        = number
  default     = 50
}

variable "vm_storage" {
  description = "Proxmox storage pool for the VM disk"
  type        = string
  default     = "local-lvm"
}

variable "vm_bridge" {
  description = "Network bridge to attach the VM's NIC to"
  type        = string
  default     = "VLAN_Trunk"
}

# --- Cloud-Init / OS User ---

variable "vm_username" {
  description = "Username to create inside the VM via cloud-init"
  type        = string
  default     = "iot"
}

variable "vm_password" {
  description = "Password for the VM user (cloud-init)"
  type        = string
  sensitive   = true  # Marks as sensitive so it won't appear in plain text logs
}

variable "vm_ssh_public_key" {
  description = "Optional SSH public key to inject (leave empty string to skip)"
  type        = string
  default     = ""  # Replace with your ~/.ssh/id_rsa.pub content for key-based login
}