terraform {
  required_providers {
    htpasswd = {
      source  = "loafoe/htpasswd"
      version = ">= 1, < 2"
    }

    kubernetes = {
      source  = "kubernetes"
      version = ">= 1, <= 3"
    }

    random = {
      source  = "random"
      version = ">= 3, < 4"
    }

    tls = {
      source  = "tls"
      version = ">= 3, < 4"
    }
  }
}
