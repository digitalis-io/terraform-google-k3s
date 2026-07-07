terraform {
  required_version = ">= 1.5.0, < 2.0.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key content granted access to all nodes"
  type        = string
}

provider "google" {
  project = var.project_id
}

module "k3s" {
  source = "../../"

  project_id     = var.project_id
  ssh_public_key = var.ssh_public_key
  cluster_name   = "production-k3s"
  region         = "europe-west1"
  zone           = "europe-west1-b"

  # HA control plane (3 servers for etcd quorum)
  server_count        = 3
  machine_type_server = "e2-standard-2"

  # Worker pool
  agent_count        = 5
  machine_type_agent = "e2-standard-4"

  # Custom network range
  subnet_cidr = "10.50.1.0/24"

  # Restrict access to your office/VPN
  ssh_allowed_cidrs     = ["203.0.113.0/24"]
  k3s_api_allowed_cidrs = ["203.0.113.0/24"]

  # Only install helm on servers, skip k9s and stern
  install_helm  = true
  install_k9s   = false
  install_stern = false

  extra_labels = {
    environment = "production"
    team        = "platform"
  }
}

output "server_ips" {
  value = module.k3s.server_public_ips
}

output "agent_ips" {
  value = module.k3s.agent_public_ips
}

output "kubeconfig_cmd" {
  value = module.k3s.kubeconfig_command
}
