# Persistent volume for sftp data
resource "kubernetes_persistent_volume_claim_v1" "sftp_file_data" {
  metadata {
    name = "sftp-server-data"
  }
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.storage_size
      }
    }
    storage_class_name = var.storage_class_name
  }
  # Dynamic provisioning means you will mount volume when pod requests it
  wait_until_bound = false
}

# Prepare httpasswd file for basic auth in nginx
resource "random_password" "salt" {
  length  = 8
  special = false
}

resource "htpasswd_password" "password" {
  password = var.password
  salt     = random_password.salt.result
}

resource "kubernetes_secret_v1" "nginx_htpasswd" {
  metadata {
    name = "nginx-htpasswd"
  }

  data = {
    ".htpasswd" = "${var.user_name}:${htpasswd_password.password.bcrypt}"
  }

  type = "Opaque"
}

# Prepare persistent host certificates to ensure
resource "tls_private_key" "sftp_host_ecdsa_key" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_private_key" "sftp_host_rsa_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "kubernetes_secret_v1" "sftp_host_keys" {
  metadata {
    name = "sftp-host-keys"
  }

  data = {
    "ssh_host_ecdsa_key"     = "${tls_private_key.sftp_host_ecdsa_key.private_key_openssh}"
    "ssh_host_ecdsa_key.pub" = "${tls_private_key.sftp_host_ecdsa_key.public_key_openssh}"

    "ssh_host_rsa_key"     = "${tls_private_key.sftp_host_rsa_key.private_key_openssh}"
    "ssh_host_rsa_key.pub" = "${tls_private_key.sftp_host_rsa_key.public_key_openssh}"
  }

  type = "Opaque"
}

# Deploy sftp + nginx together
resource "kubernetes_deployment_v1" "sftp_http_server" {
  metadata {
    name = var.deployment_name
  }
  spec {
    replicas = 1
    strategy {
      type = "Recreate"
    }
    selector {
      match_labels = {
        app = var.deployment_name
      }
    }
    template {
      metadata {
        labels = {
          app = var.deployment_name
        }
      }
      spec {
        container {
          name  = var.deployment_name
          image = "docker.io/douman/nginx-sftp:3.25"

          port {
            container_port = var.http_ext_port
          }
          port {
            container_port = var.sftp_ext_port
          }

          # Define readiness by SSH service
          readiness_probe {
            tcp_socket {
              port = var.sftp_ext_port
            }
            initial_delay_seconds = 10
            period_seconds        = 10
          }

          # Ping HTTP for probing liveness just in case
          liveness_probe {
            http_get {
              path = "/"
              port = var.http_ext_port
            }
            initial_delay_seconds = 15
            period_seconds        = 30
          }

          # no need for heavy usage so minimize resources limits
          resources {
            requests = {
              cpu    = "100m"
              memory = "128Mi"
            }

            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
          }

          # Common definitions for user account
          env {
            name  = "USER_NAME"
            value = var.user_name
          }
          env {
            name  = "SUDO_ACCESS"
            value = "true"
          }

          env {
            name  = "PUID"
            value = "2000"
          }
          env {
            name  = "PGID"
            value = "2000"
          }
          env {
            name  = "UMASK"
            value = "0022"
          }

          env {
            name  = "TZ"
            value = "Etc/UTC"
          }

          # SSH settings
          env {
            name  = "SSH_PORT"
            value = var.sftp_ext_port
          }

          env {
            name  = "PUBLIC_KEY"
            value = var.ssh_public_key
          }

          env {
            name  = "PASSWORD_ACCESS"
            value = var.sftp_password_access ? "true" : "false"
          }

          # Define how to serve static files
          env {
            name  = "HTTP_PORT"
            value = var.http_ext_port
          }

          env {
            name  = "HTTP_SERVE_ROUTE"
            value = "/sftp"
          }

          env {
            name  = "HTTP_SERVE_FOLDER"
            value = "/sftp-data"
          }

          volume_mount {
            name       = "shared-data"
            mount_path = "/sftp-data"
          }

          volume_mount {
            name       = "htpasswd"
            mount_path = "/config/nginx/.htpasswd/"
            sub_path   = ".htpasswd"
          }

          volume_mount {
            name       = "config-folder"
            mount_path = "/config"
          }

          # SFTP host keys
          volume_mount {
            name       = "ssh-host-ecdsa-key"
            mount_path = "/config/ssh_host_keys/ssh_host_ecdsa_key"
            sub_path   = "ssh_host_ecdsa_key"
          } # ssh-host-ecdsa-key
          volume_mount {
            name       = "ssh-host-ecdsa-key-pub"
            mount_path = "/config/ssh_host_keys/ssh_host_ecdsa_key.pub"
            sub_path   = "ssh_host_ecdsa_key.pub"
          } # ssh-host-ecdsa-key-pub

          volume_mount {
            name       = "ssh-host-rsa-key"
            mount_path = "/config/ssh_host_keys/ssh_host_rsa_key"
            sub_path   = "ssh_host_rsa_key"
          } # ssh-host-rsa-key
          volume_mount {
            name       = "ssh-host-rsa-key-pub"
            mount_path = "/config/ssh_host_keys/ssh_host_rsa_key.pub"
            sub_path   = "ssh_host_rsa_key.pub"
          } # ssh-host-rsa-key-pub
        }

        security_context {
          fs_group = 2000
        }

        volume {
          name = "shared-data"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.sftp_file_data.metadata[0].name
          }
        } //shared-data

        volume {
          name = "htpasswd"
          secret {
            secret_name = kubernetes_secret_v1.nginx_htpasswd.metadata[0].name
            items {
              key  = ".htpasswd"
              path = ".htpasswd"
            }
          }
        } //httpasswd

        volume {
          name = "config-folder"
          empty_dir {
            size_limit = "32Mi"
          }
        } //config-folder

        volume {
          name = "ssh-host-ecdsa-key"
          secret {
            secret_name = kubernetes_secret_v1.sftp_host_keys.metadata[0].name
            items {
              key  = "ssh_host_ecdsa_key"
              path = "ssh_host_ecdsa_key"
            }
          }
        } //ssh-host-ecdsa-key

        volume {
          name = "ssh-host-ecdsa-key-pub"
          secret {
            secret_name = kubernetes_secret_v1.sftp_host_keys.metadata[0].name
            items {
              key  = "ssh_host_ecdsa_key.pub"
              path = "ssh_host_ecdsa_key.pub"
            }
          }
        } //ssh-host-ecdsa-key-pub

        volume {
          name = "ssh-host-rsa-key"
          secret {
            secret_name = kubernetes_secret_v1.sftp_host_keys.metadata[0].name
            items {
              key  = "ssh_host_rsa_key"
              path = "ssh_host_rsa_key"
            }
          }
        } //ssh-host-rsa-key

        volume {
          name = "ssh-host-rsa-key-pub"
          secret {
            secret_name = kubernetes_secret_v1.sftp_host_keys.metadata[0].name
            items {
              key  = "ssh_host_rsa_key.pub"
              path = "ssh_host_rsa_key.pub"
            }
          }
        } //ssh-host-rsa-key-pub

      }
    }
  }
}

######
## Services
######
resource "kubernetes_service_v1" "openssh_server" {
  metadata {
    name = var.sftp_service_name
  }

  spec {
    selector = {
      app = kubernetes_deployment_v1.sftp_http_server.metadata.0.name
    }

    port {
      port        = var.sftp_ext_port
      target_port = var.sftp_ext_port
      protocol    = "TCP"
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_service_v1" "http_server" {
  wait_for_load_balancer = true

  metadata {
    name = var.http_service_name
  }

  spec {
    selector = {
      app = kubernetes_deployment_v1.sftp_http_server.metadata.0.name
    }

    port {
      port        = var.http_ext_port
      target_port = var.http_ext_port
      protocol    = "TCP"
    }

    type = "ClusterIP"
  }
}
