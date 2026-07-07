<p align="center">
  <a href="https://digitalis.io">
    <img src="https://cdn.prod.website-files.com/68370d67a3c849c28c22f703/68370d67a3c849c28c22f803_digitalis-logo.svg" alt="Digitalis.IO" width="300">
  </a>
</p>

<p align="center">
  <em>Built and maintained by <a href="https://digitalis.io">Digitalis.IO</a></em>
</p>

# terraform-google-k3s

A Terraform module to deploy production-ready [k3s](https://k3s.io/) Kubernetes clusters on [Google Cloud](https://cloud.google.com/).

## Features

- Separate control-plane (server) and worker (agent) node pools with independent sizing
- HA-capable: run 3+ server nodes for etcd quorum
- Automatic cluster joining — agents and additional servers join the primary automatically
- Module-managed firewall with configurable CIDR allowlists for SSH, k3s API, and NodePort services
- Dedicated VPC and subnetwork with static internal IP assignment, or attach to an existing network
- Optional tool installation: Helm, k9s, Stern
- Works with any GCE machine type (x86_64 or ARM `t2a`) and any Ubuntu boot image

## Quick Start

Authenticate to Google Cloud (e.g. `gcloud auth application-default login`), then create a minimal configuration:

```hcl
provider "google" {
  project = "my-gcp-project"
}

module "k3s" {
  source         = "github.com/digitalis-io/terraform-google-k3s"
  project_id     = "my-gcp-project"
  ssh_public_key = file("~/.ssh/id_ed25519.pub")
}

output "primary_ip" {
  value = module.k3s.primary_server_ip
}

output "kubeconfig_cmd" {
  value = module.k3s.kubeconfig_command
}
```

This creates a 3-node cluster (1 server + 2 agents) using `e2-medium` instances in `europe-west1-b`.

> **Note:** `ssh_public_key` is injected via instance metadata (`ssh-keys`), matched against `ssh_user` (default `ubuntu`). There is no separate SSH key resource to register beforehand, unlike on Hetzner Cloud.

## Accessing the Cluster

After `terraform apply`, fetch the kubeconfig:

```bash
# Use the output command directly
$(terraform output -raw kubeconfig_cmd) > ~/.kube/config

# Or manually
ssh ubuntu@<primary_ip> cat /etc/rancher/k3s/k3s.yaml | \
  sed "s/127.0.0.1/<primary_ip>/g" > ~/.kube/config
```

## HA Control Plane

For high availability, run an odd number of server nodes (3 or 5):

```hcl
module "k3s" {
  source         = "github.com/digitalis-io/terraform-google-k3s"
  project_id     = "my-gcp-project"
  ssh_public_key = file("~/.ssh/id_ed25519.pub")

  server_count        = 3
  machine_type_server = "e2-standard-2"

  agent_count        = 5
  machine_type_agent = "e2-standard-4"
}
```

The first server bootstraps the cluster; additional servers automatically join via the private network.

## Restricting Access

By default, SSH and the k3s API are open to all IPs. Restrict them to your network:

```hcl
module "k3s" {
  source         = "github.com/digitalis-io/terraform-google-k3s"
  project_id     = "my-gcp-project"
  ssh_public_key = file("~/.ssh/id_ed25519.pub")

  ssh_allowed_cidrs     = ["203.0.113.0/24"]
  k3s_api_allowed_cidrs = ["203.0.113.0/24"]

  # Disable NodePort access from the internet
  nodeport_allowed_cidrs = []
}
```

## Custom Firewall Rules

Add extra rules using the `extra_firewall_rules` variable:

```hcl
module "k3s" {
  source         = "github.com/digitalis-io/terraform-google-k3s"
  project_id     = "my-gcp-project"
  ssh_public_key = file("~/.ssh/id_ed25519.pub")

  extra_firewall_rules = [
    {
      direction     = "INGRESS"
      protocol      = "tcp"
      ports         = ["443"]
      source_ranges = ["0.0.0.0/0"]
      description   = "Allow HTTPS"
    }
  ]
}
```

## Using an Existing VPC

By default the module creates a dedicated VPC network and subnetwork. To attach to a network you already manage:

```hcl
module "k3s" {
  source          = "github.com/digitalis-io/terraform-google-k3s"
  project_id      = "my-gcp-project"
  ssh_public_key  = file("~/.ssh/id_ed25519.pub")
  create_network  = false
  network_name    = "shared-vpc"
  subnetwork_name = "shared-subnet"
}
```

When `create_network = false`, no `google_compute_network` or `google_compute_subnetwork` resources are created; nodes attach to the network/subnetwork you name.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5.0 |
| google provider | ~> 6.0 |
| random provider | ~> 3.5 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `project_id` | GCP project ID to deploy into | `string` | — | **yes** |
| `ssh_public_key` | SSH public key content granted access to all nodes | `string` | — | **yes** |
| `ssh_user` | Username associated with `ssh_public_key` | `string` | `"ubuntu"` | no |
| `cluster_name` | Name prefix for all resources | `string` | `"digitalis-k3s"` | no |
| `server_count` | Number of control-plane nodes (must be odd) | `number` | `1` | no |
| `machine_type_server` | GCE machine type for control-plane nodes | `string` | `"e2-medium"` | no |
| `agent_count` | Number of worker nodes | `number` | `2` | no |
| `machine_type_agent` | GCE machine type for worker nodes | `string` | `"e2-medium"` | no |
| `region` | GCP region for the subnetwork | `string` | `"europe-west1"` | no |
| `zone` | GCP zone for compute instances | `string` | `"europe-west1-b"` | no |
| `image` | Boot image for all nodes | `string` | `"ubuntu-os-cloud/ubuntu-2404-lts-amd64"` | no |
| `disk_size_gb` | Boot disk size in GB | `number` | `20` | no |
| `disk_type` | Boot disk type | `string` | `"pd-balanced"` | no |
| `create_network` | Create a dedicated VPC network and subnetwork | `bool` | `true` | no |
| `network_name` | Existing VPC network name (when `create_network = false`) | `string` | `""` | no |
| `subnetwork_name` | Existing subnetwork name (when `create_network = false`) | `string` | `""` | no |
| `subnet_cidr` | CIDR for the created subnetwork; also used to derive static internal IPs | `string` | `"10.13.1.0/24"` | no |
| `assign_public_ip` | Assign an ephemeral public IP to every node | `bool` | `true` | no |
| `ssh_allowed_cidrs` | CIDRs allowed to SSH into nodes | `list(string)` | `["0.0.0.0/0"]` | no |
| `k3s_api_allowed_cidrs` | CIDRs allowed to reach the k3s API (6443) | `list(string)` | `["0.0.0.0/0"]` | no |
| `nodeport_allowed_cidrs` | CIDRs allowed to reach NodePort services (30000-32767) | `list(string)` | `["0.0.0.0/0"]` | no |
| `extra_firewall_rules` | Additional firewall rules for all nodes | `list(object)` | `[]` | no |
| `k3s_version` | k3s version (e.g. `v1.31.4+k3s1`). Empty = stable channel | `string` | `""` | no |
| `k3s_server_extra_args` | Extra arguments for k3s server install | `string` | `""` | no |
| `k3s_agent_extra_args` | Extra arguments for k3s agent install | `string` | `""` | no |
| `flannel_backend` | Flannel backend | `string` | `"vxlan"` | no |
| `install_helm` | Install Helm 3 on server nodes | `bool` | `true` | no |
| `install_k9s` | Install k9s on all nodes | `bool` | `true` | no |
| `install_stern` | Install Stern on all nodes | `bool` | `true` | no |
| `service_account_email` | Service account email attached to all nodes. Empty uses the project default | `string` | `""` | no |
| `service_account_scopes` | OAuth scopes granted to the node service account | `list(string)` | see `variables.tf` | no |
| `extra_labels` | Additional labels for all resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `server_public_ips` | Map of server node names to public IPv4 addresses |
| `server_private_ips` | Map of server node names to private IPs |
| `agent_public_ips` | Map of agent node names to public IPv4 addresses |
| `agent_private_ips` | Map of agent node names to private IPs |
| `primary_server_ip` | Public IP of the primary server node |
| `primary_server_private_ip` | Private IP of the primary server node |
| `k3s_token` | k3s cluster token (sensitive) |
| `network_self_link` | Self link of the VPC network used by the cluster |
| `subnetwork_self_link` | Self link of the subnetwork used by the cluster |
| `kubeconfig_command` | Command to fetch kubeconfig from the primary server |

## Architecture

The module creates the following resources:

- **VPC network and subnetwork** (optional — can attach to an existing one instead)
- **Firewall rules** for SSH, k3s API, inter-node traffic, and NodePort services
- **Server instances** running k3s in server mode (control plane + etcd)
- **Agent instances** running k3s in agent mode (workers only)
- **Static internal IPs** — servers get `.10`, `.11`, `.12`..., agents get `.100`, `.101`, `.102`... within the subnet

All nodes are provisioned via cloud-init (GCE `user-data` metadata) with automatic k3s installation and cluster joining.

## Contact

Maintained by [Digitalis.io](https://digitalis.io). Support at [digitalis.io/contact](https://digitalis.io/contact).

## License

See [LICENSE](LICENSE) for details.
