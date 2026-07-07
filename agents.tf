resource "google_compute_instance" "agent" {
  count        = var.agent_count
  project      = var.project_id
  name         = "${var.cluster_name}-agent-${count.index + 1}"
  zone         = var.zone
  machine_type = var.machine_type_agent
  tags         = [local.network_tag]

  boot_disk {
    initialize_params {
      image = var.image
      size  = var.disk_size_gb
      type  = var.disk_type
    }
  }

  network_interface {
    subnetwork = local.subnetwork_self_link
    network_ip = local.agent_ips[count.index]

    dynamic "access_config" {
      for_each = var.assign_public_ip ? [1] : []
      content {}
    }
  }

  service_account {
    email  = var.service_account_email != "" ? var.service_account_email : null
    scopes = var.service_account_scopes
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
    user-data = templatefile("${path.module}/templates/agent.yaml.tftpl", {
      k3s_token            = random_password.k3s_token.result
      k3s_version          = var.k3s_version
      k3s_join_url         = "https://${local.primary_server_ip}:6443"
      k3s_agent_extra_args = var.k3s_agent_extra_args
      flannel_backend      = var.flannel_backend
      install_k9s          = var.install_k9s
      install_stern        = var.install_stern
    })
  }

  labels = merge({
    cluster    = var.cluster_name
    role       = "agent"
    managed-by = "terraform"
  }, var.extra_labels)

  depends_on = [google_compute_instance.server]
}
