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
  source         = "../../"
  project_id     = var.project_id
  ssh_public_key = var.ssh_public_key
}

output "primary_ip" {
  value = module.k3s.primary_server_ip
}

output "kubeconfig_cmd" {
  value = module.k3s.kubeconfig_command
}
