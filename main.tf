# ============================================================
# main.tf — Terraform provider and backend configuration
# ============================================================

terraform {
    required_version = ">=1.5"

    required_providers {
        proxmox = {
            source = "bpg/proxmox"
            version = "~> 0.73"
        }
    }

}

provider "proxmox" {
    endpoint = var.proxmox_url

    # API token in format: user@realm!tokenid=secret
    api_token = var.proxmox_api_token

    # Set to true if using self-signed certificate (default Proxmox setup)
    # Set to false only if you have a valid TLS cert installed
    insecure = true 

    # Optional: SSH access for operations that require it (e.g. disk imports)
    # Not required for basic VM cloning from a template
    ssh {
        agent    = false
        username = "root"
    }
}
