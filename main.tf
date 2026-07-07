# ── k3s cluster token ───────────────────────────────────
resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

# ── VPC network (optional) ──────────────────────────────
resource "google_compute_network" "cluster" {
  count                   = var.create_network ? 1 : 0
  project                 = var.project_id
  name                    = "${var.cluster_name}-network"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "cluster" {
  count         = var.create_network ? 1 : 0
  project       = var.project_id
  name          = "${var.cluster_name}-subnet"
  network       = google_compute_network.cluster[0].id
  region        = var.region
  ip_cidr_range = var.subnet_cidr
}

locals {
  network_self_link    = var.create_network ? google_compute_network.cluster[0].self_link : "projects/${var.project_id}/global/networks/${var.network_name}"
  subnetwork_self_link = var.create_network ? google_compute_subnetwork.cluster[0].self_link : "projects/${var.project_id}/regions/${var.region}/subnetworks/${var.subnetwork_name}"

  # Static internal IPs for deterministic addressing, mirroring the subnet's host range.
  server_ips        = [for i in range(var.server_count) : cidrhost(var.subnet_cidr, 10 + i)]
  agent_ips         = [for i in range(var.agent_count) : cidrhost(var.subnet_cidr, 100 + i)]
  primary_server_ip = local.server_ips[0]

  network_tag = "${var.cluster_name}-node"
}

# ── Firewall ────────────────────────────────────────────
resource "google_compute_firewall" "ssh" {
  project       = var.project_id
  name          = "${var.cluster_name}-allow-ssh"
  network       = local.network_self_link
  direction     = "INGRESS"
  source_ranges = var.ssh_allowed_cidrs
  target_tags   = [local.network_tag]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "k3s_api" {
  project       = var.project_id
  name          = "${var.cluster_name}-allow-k3s-api"
  network       = local.network_self_link
  direction     = "INGRESS"
  source_ranges = var.k3s_api_allowed_cidrs
  target_tags   = [local.network_tag]

  allow {
    protocol = "tcp"
    ports    = ["6443"]
  }
}

resource "google_compute_firewall" "internal" {
  project       = var.project_id
  name          = "${var.cluster_name}-allow-internal"
  network       = local.network_self_link
  direction     = "INGRESS"
  source_ranges = [var.subnet_cidr]
  target_tags   = [local.network_tag]

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "nodeport" {
  count         = length(var.nodeport_allowed_cidrs) > 0 ? 1 : 0
  project       = var.project_id
  name          = "${var.cluster_name}-allow-nodeport"
  network       = local.network_self_link
  direction     = "INGRESS"
  source_ranges = var.nodeport_allowed_cidrs
  target_tags   = [local.network_tag]

  allow {
    protocol = "tcp"
    ports    = ["30000-32767"]
  }
}

resource "google_compute_firewall" "extra" {
  for_each           = { for idx, rule in var.extra_firewall_rules : idx => rule }
  project            = var.project_id
  name               = "${var.cluster_name}-extra-${each.key}"
  network            = local.network_self_link
  direction          = each.value.direction
  source_ranges      = each.value.direction == "INGRESS" ? each.value.source_ranges : null
  destination_ranges = each.value.direction == "EGRESS" ? each.value.destination_ranges : null
  target_tags        = [local.network_tag]
  description        = try(each.value.description, null)

  allow {
    protocol = each.value.protocol
    ports    = try(each.value.ports, null)
  }
}
