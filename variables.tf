# ── Required ─────────────────────────────────────────────
variable "project_id" {
  description = "GCP project ID to deploy into"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key content (e.g. contents of ~/.ssh/id_ed25519.pub) granted access to all nodes"
  type        = string
}

variable "ssh_user" {
  description = "Username associated with ssh_public_key"
  type        = string
  default     = "ubuntu"
}

# ── Cluster identity ─────────────────────────────────────
variable "cluster_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "digitalis-k3s"
}

# ── Server (control-plane) pool ──────────────────────────
variable "server_count" {
  description = "Number of k3s server (control-plane) nodes"
  type        = number
  default     = 1

  validation {
    condition     = var.server_count >= 1 && var.server_count % 2 == 1
    error_message = "server_count must be an odd number >= 1 for etcd quorum."
  }
}

variable "machine_type_server" {
  description = "GCE machine type for control-plane nodes"
  type        = string
  default     = "e2-medium"
}

# ── Agent (worker) pool ──────────────────────────────────
variable "agent_count" {
  description = "Number of k3s agent (worker) nodes"
  type        = number
  default     = 2

  validation {
    condition     = var.agent_count >= 0
    error_message = "agent_count must be >= 0."
  }
}

variable "machine_type_agent" {
  description = "GCE machine type for agent/worker nodes"
  type        = string
  default     = "e2-medium"
}

# ── Location & image ─────────────────────────────────────
variable "region" {
  description = "GCP region for the subnetwork"
  type        = string
  default     = "europe-west1"
}

variable "zone" {
  description = "GCP zone for compute instances"
  type        = string
  default     = "europe-west1-b"
}

variable "image" {
  description = "Boot image for all nodes, in project/family or project/image form"
  type        = string
  default     = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
}

variable "disk_size_gb" {
  description = "Boot disk size in GB for all nodes"
  type        = number
  default     = 20
}

variable "disk_type" {
  description = "Boot disk type for all nodes"
  type        = string
  default     = "pd-balanced"
}

# ── Networking ───────────────────────────────────────────
variable "create_network" {
  description = "Create a dedicated VPC network and subnetwork for the cluster. When false, supply network_name and subnetwork_name to attach to an existing network."
  type        = bool
  default     = true
}

variable "network_name" {
  description = "Existing VPC network name to use when create_network is false"
  type        = string
  default     = ""
}

variable "subnetwork_name" {
  description = "Existing subnetwork name to use when create_network is false"
  type        = string
  default     = ""
}

variable "subnet_cidr" {
  description = "CIDR for the subnetwork created when create_network is true. Also used to derive static internal IPs for nodes."
  type        = string
  default     = "10.13.1.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid CIDR block."
  }
}

variable "assign_public_ip" {
  description = "Assign an ephemeral public IP to every node"
  type        = bool
  default     = true
}

# ── Firewall ─────────────────────────────────────────────
variable "ssh_allowed_cidrs" {
  description = "CIDRs allowed to SSH into nodes"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "k3s_api_allowed_cidrs" {
  description = "CIDRs allowed to reach the k3s API (port 6443)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "nodeport_allowed_cidrs" {
  description = "CIDRs allowed to reach NodePort services (30000-32767). Set to empty list to disable."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "extra_firewall_rules" {
  description = "Additional firewall rules to apply to all nodes. direction must be \"INGRESS\" or \"EGRESS\""
  type = list(object({
    direction          = string
    protocol           = string
    ports              = optional(list(string))
    source_ranges      = optional(list(string))
    destination_ranges = optional(list(string))
    description        = optional(string)
  }))
  default = []
}

# ── k3s options ──────────────────────────────────────────
variable "k3s_version" {
  description = "k3s version to install (e.g. v1.31.4+k3s1). Empty string installs the stable channel."
  type        = string
  default     = ""
}

variable "k3s_server_extra_args" {
  description = "Extra arguments passed to the k3s server install"
  type        = string
  default     = ""
}

variable "k3s_agent_extra_args" {
  description = "Extra arguments passed to the k3s agent install"
  type        = string
  default     = ""
}

variable "flannel_backend" {
  description = "Flannel backend (vxlan, host-gw, wireguard-native, etc.). GCP VPC already routes pod traffic, so vxlan is the default."
  type        = string
  default     = "vxlan"
}

# ── Optional tool installation ───────────────────────────
variable "install_helm" {
  description = "Install Helm 3 on server nodes"
  type        = bool
  default     = true
}

variable "install_k9s" {
  description = "Install k9s on all nodes"
  type        = bool
  default     = true
}

variable "install_stern" {
  description = "Install Stern on all nodes"
  type        = bool
  default     = true
}

# ── Service account ──────────────────────────────────────
variable "service_account_email" {
  description = "Service account email attached to all nodes. Empty string uses the project's default Compute Engine service account."
  type        = string
  default     = ""
}

variable "service_account_scopes" {
  description = "OAuth scopes granted to the node service account"
  type        = list(string)
  default     = ["https://www.googleapis.com/auth/devstorage.read_only", "https://www.googleapis.com/auth/logging.write", "https://www.googleapis.com/auth/monitoring.write"]
}

# ── Extra labels ─────────────────────────────────────────
variable "extra_labels" {
  description = "Additional labels to apply to all resources. Must comply with GCP label constraints (lowercase letters, numbers, underscores, dashes)"
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k, v in var.extra_labels : can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))])
    error_message = "extra_labels keys and values must be lowercase letters, numbers, underscores, or dashes, matching GCP label constraints."
  }
}
