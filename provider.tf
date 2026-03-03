terraform {
  required_providers {
    kubernetes = {
      source  = "kubernetes"
      version = ">= 1, <= 3"
    }

    htpasswd = {
      source  = "loafoe/htpasswd"
      version = ">= 1, < 2"
    }
  }
}
