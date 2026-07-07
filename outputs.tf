output "server_public_ips" {
  description = "Map of server node names to public IPv4 addresses. Empty when assign_public_ip is false."
  value       = { for s in google_compute_instance.server : s.name => try(s.network_interface[0].access_config[0].nat_ip, null) }
}

output "server_private_ips" {
  description = "Map of server node names to private IPs"
  value       = { for s in google_compute_instance.server : s.name => s.network_interface[0].network_ip }
}

output "agent_public_ips" {
  description = "Map of agent node names to public IPv4 addresses. Empty when assign_public_ip is false."
  value       = { for s in google_compute_instance.agent : s.name => try(s.network_interface[0].access_config[0].nat_ip, null) }
}

output "agent_private_ips" {
  description = "Map of agent node names to private IPs"
  value       = { for s in google_compute_instance.agent : s.name => s.network_interface[0].network_ip }
}

output "primary_server_ip" {
  description = "Public IP of the primary server node (for kubectl access). Null when assign_public_ip is false."
  value       = try(google_compute_instance.server[0].network_interface[0].access_config[0].nat_ip, null)
}

output "primary_server_private_ip" {
  description = "Private IP of the primary server node (k3s API endpoint)"
  value       = google_compute_instance.server[0].network_interface[0].network_ip
}

output "k3s_token" {
  description = "k3s cluster token"
  value       = random_password.k3s_token.result
  sensitive   = true
}

output "network_self_link" {
  description = "Self link of the VPC network used by the cluster"
  value       = local.network_self_link
}

output "subnetwork_self_link" {
  description = "Self link of the subnetwork used by the cluster"
  value       = local.subnetwork_self_link
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the primary server"
  value       = "ssh ${var.ssh_user}@${try(google_compute_instance.server[0].network_interface[0].access_config[0].nat_ip, google_compute_instance.server[0].network_interface[0].network_ip)} cat /etc/rancher/k3s/k3s.yaml | sed 's/127.0.0.1/${try(google_compute_instance.server[0].network_interface[0].access_config[0].nat_ip, google_compute_instance.server[0].network_interface[0].network_ip)}/g'"
}
