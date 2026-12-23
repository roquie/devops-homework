terraform {
  required_version = ">= 1.11"

  required_providers {
    maas = {
      source  = "canonical/maas"
      version = "2.10.0"
    }
  }

  # Остальные настройки: terraform/backend.hcl
  backend "s3" {
    key = "prod/servers.tfstate"
  }
}
