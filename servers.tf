resource "google_compute_instance" "server" {
  count        = var.server_count
  project      = var.project_id
  name         = "${var.cluster_name}-server-${count.index + 1}"
  zone         = var.zone
  machine_type = var.machine_type_server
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
    network_ip = local.server_ips[count.index]

    dynamic "access_config" {
      for_each = var.assign_public_ip ? [1] : []
      content {}
    }
  }

  service_account {
    email  = var.service_account_email != "" ? var.service_account_email : null
    scopes = var.service_account_scopes
  }

  # "user-data" is read by cloud-init's GCE datasource, present on ubuntu-os-cloud
  # images by default. A custom image without cloud-init must use
  # metadata_startup_script instead.
  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
    user-data = templatefile("${path.module}/templates/server.yaml.tftpl", {
      k3s_token             = random_password.k3s_token.result
      k3s_version           = var.k3s_version
      k3s_server_extra_args = var.k3s_server_extra_args
      flannel_backend       = var.flannel_backend
      k3s_join_url          = count.index == 0 ? "" : "https://${local.primary_server_ip}:6443"
      install_helm          = var.install_helm
      install_k9s           = var.install_k9s
      install_stern         = var.install_stern
    })
  }

  labels = merge({
    cluster    = var.cluster_name
    role       = "server"
    managed-by = "terraform"
  }, var.extra_labels)
}
