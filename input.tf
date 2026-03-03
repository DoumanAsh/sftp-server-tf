variable "deployment_name" {
  description = "Deployment name for sftp server pod"
  type        = string
  default     = "sftp-http-server"
}

variable "http_service_name" {
  description = "Defineces name of the HTTP service in kubernetes"
  type        = string
  default     = "sftp-http-server"
}

variable "http_ext_port" {
  description = "Defineces port of the HTTP service in kubernetes"
  type        = number
  default     = 12223
}

variable "sftp_service_name" {
  description = "Defineces name of the SFTP service in kubernetes"
  type        = string
  default     = "sftp-server"
}

variable "sftp_ext_port" {
  description = "Defineces port of the SFTP service in kubernetes"
  type        = number
  default     = 12222
}

variable "ssh_public_key" {
  description = "SSH public key for authentication"
  type        = string
}

variable "user_name" {
  description = "Username for the SSH user"
  type        = string
  default     = "user"
}

variable "password" {
  description = "Password for the HTTP user. SSH user doesn't have password auth enabled"
  type        = string
  sensitive   = true
}

variable "storage_class_name" {
  description = "Storage class to use to request persistent volume"
  type        = string
  nullable    = true
  default     = null
}

variable "storage_size" {
  description = "Defines storage size to be used to persist data"
  type        = string
  default     = "128Mi"
}

variable "sftp_password_access" {
  description = "Specifies whether to enable password access over SFTP interface"
  type        = bool
  default     = false
}
