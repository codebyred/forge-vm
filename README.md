# Proxmox VM Automation with Terraform

Automate Ubuntu Server 24.04 VM provisioning on Proxmox VE using Terraform. Designed for repeated deployments where only the hostname changes — ideal for IoT nodes, lab environments, or any fleet of identically-specced VMs.

---

## Goal

Instead of manually creating VMs through the Proxmox UI every time, define the configuration once and deploy with a single command. Each VM gets:

- 2 CPU cores
- 2 GB RAM
- 50 GB storage
- Ubuntu Server 24.04 (via cloud-init)
- User `iot` with your configured password
- DHCP networking
- Auto-assigned VM ID

---

## Requirements

| Requirement | Details |
|---|---|
| [Proxmox VE](https://www.proxmox.com/en/proxmox-virtual-environment) | 8.x recommended |
| [Terraform](https://developer.hashicorp.com/terraform/install) | v1.5 or newer |
| Proxmox API token | Created in Proxmox UI (see setup below) |
| Ubuntu 24.04 cloud-init template | Created once on the Proxmox host (see setup below) |

---

## Project Structure

```
proxmox-terraform/
├── main.tf              # Terraform provider and backend config
├── variables.tf         # Variable declarations (types, descriptions, defaults)
├── vm.tf                # VM resource definition (clone, hardware, cloud-init)
├── outputs.tf           # Displays VM ID and IP after apply
├── terraform.tfvars     # Your actual values — NOT committed to git
├── .gitignore           # Excludes tfvars, state files, and .terraform/
└── README.md            # This file
```

> `terraform.tfvars` is excluded from git because it contains credentials. See the setup section below for how to create it.

---

## One-Time Setup

### 1. Install Terraform

**Ubuntu / Debian:**
```bash
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
sudo tee /etc/apt/sources.list.d/hashicorp.list

sudo apt update && sudo apt install terraform -y
```

**Fedora / Oracle Linux / RHEL:**
```bash
sudo dnf install -y dnf-plugins-core
sudo dnf config-manager --add-repo https://rpm.releases.hashicorp.com/fedora/hashicorp.repo
sudo dnf install terraform -y
```

Verify: `terraform -version`

---

### 2. Create a Proxmox API Token

In the Proxmox web UI:

```
Datacenter → Permissions → API Tokens → Add
```

| Field | Value |
|---|---|
| User | `root@pam` |
| Token ID | `terraform` |
| Privilege Separation | **Unchecked** |

Save the token secret — it is only shown once. Your full token string will look like:

```
root@pam!terraform=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

---

### 3. Create the Ubuntu Cloud-Init Template on Proxmox

SSH into your Proxmox host as root and run the following commands. This is a one-time step.

```bash
# Download Ubuntu 24.04 cloud image
cd /tmp
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

# Create template VM (ID 9000 is a convention for templates)
qm create 9000 \
  --name "ubuntu-2404-cloud-template" \
  --memory 2048 \
  --cores 2 \
  --net0 virtio,bridge=vmbr0 \
  --ostype l26

# Import the cloud image disk
qm importdisk 9000 /tmp/noble-server-cloudimg-amd64.img local-lvm

# Attach disk and configure boot
qm set 9000 --scsihw virtio-scsi-pci --scsi0 local-lvm:vm-9000-disk-0
qm set 9000 --ide2 local-lvm:cloudinit
qm set 9000 --boot c --bootdisk scsi0
qm set 9000 --serial0 socket --vga serial0
qm set 9000 --agent enabled=1

# Convert to template
qm template 9000
```

Verify it was created:
```bash
qm list | grep 9000
```

---

### 4. Create `terraform.tfvars`

This file is excluded from git. Create it manually in the project root:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Then edit `terraform.tfvars` with your values:

```hcl
# Proxmox connection
proxmox_url       = "https://YOUR_PROXMOX_IP:8006/"
proxmox_api_token = "root@pam!terraform=YOUR-TOKEN-SECRET-HERE"
proxmox_node      = "pve"

# VM to create — change this for each deployment
vm_hostname = "iot-node-01"

# VM credentials
vm_password = "YourPasswordHere"

# Optional: add your SSH public key for passwordless login
# vm_ssh_public_key = "ssh-rsa AAAA... user@machine"
```

> To find your Proxmox node name, check the left panel in the Proxmox UI. It is commonly `pve`.

---

### 5. Initialize Terraform

Run once after cloning the project to download the provider:

```bash
terraform init
```

---

## Deploying a VM

**Preview what will be created:**
```bash
terraform plan
```

**Create the VM:**
```bash
terraform apply
```

Type `yes` when prompted. The VM will be created and started within 1–2 minutes. After apply completes, Terraform prints the assigned VM ID and IP address.

**To deploy the next VM**, edit `terraform.tfvars`, change `vm_hostname`, then run `terraform apply` again.

---

## Variable Reference

All variables are declared in `variables.tf`. The table below shows what each one does and whether it has a default.

| Variable | Description | Default |
|---|---|---|
| `proxmox_url` | Proxmox API endpoint URL | — required |
| `proxmox_api_token` | API token (`user@realm!id=secret`) | — required |
| `proxmox_node` | Proxmox node name | `pve` |
| `template_vm_id` | VM ID of the cloud-init template | `9000` |
| `vm_hostname` | Hostname for the new VM | — required |
| `vm_cores` | Number of CPU cores | `2` |
| `vm_memory_mb` | RAM in MB | `2048` |
| `vm_disk_size_gb` | Root disk size in GB | `50` |
| `vm_storage` | Proxmox storage pool name | `local-lvm` |
| `vm_bridge` | Network bridge | `vmbr0` |
| `vm_username` | Username created inside the VM | `iot` |
| `vm_password` | Password for the VM user | — required |
| `vm_ssh_public_key` | SSH public key (optional) | `""` |

To override a default, add the variable to your `terraform.tfvars`.

---

## Common Errors

| Error | Cause | Fix |
|---|---|---|
| `Permission check failed (VM.Clone)` | API token missing clone permission | Disable Privilege Separation on the token in Proxmox UI |
| `clone: 9000 not found` | Template does not exist | Re-run the template creation commands in Step 3 |
| `401 Unauthorized` | Wrong API token format | Token must be `user@realm!tokenid=secret` |
| VM has no IP after boot | Guest agent not running yet | Wait 2–3 minutes for cloud-init to finish on first boot |
| `disk already in use` | Partial failed apply left a lock | Run `qm unlock <vmid>` on the Proxmox host |

---

## Destroying a VM

To remove a VM that Terraform created:

```bash
terraform destroy
```

> This permanently deletes the VM and its disk. Use with caution.

---

## Notes

- VM IDs are auto-assigned by Proxmox — no need to track them manually.
- Each `terraform apply` manages one VM. To manage multiple VMs independently, use separate project folders or Terraform workspaces.
- The `terraform.tfstate` file tracks what Terraform has created. Do not delete it while VMs are running. Back it up if using this in production.
- If you add an SSH public key to `vm_ssh_public_key`, you can log in without a password: `ssh iot@<vm-ip>`
