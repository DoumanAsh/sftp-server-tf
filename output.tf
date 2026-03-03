output "sftp_service_port" {
  description = "Internal Port of the SSH service"
  value       = var.sftp_ext_port
}

output "sftp_service_name" {
  description = "Service name of the SSH service"
  value       = kubernetes_service_v1.openssh_server.metadata.0.name
}

output "http_service_port" {
  description = "External Port of the HTTP service"
  value       = var.http_ext_port
}

output "http_service_name" {
  description = "Service name of the HTTP service"
  value       = kubernetes_service_v1.http_server.metadata.0.name
}
