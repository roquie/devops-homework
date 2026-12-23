terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }

  # Остальные настройки: terraform/backend.hcl
  backend "s3" {
    key = "prod/storage.tfstate"
  }
}
