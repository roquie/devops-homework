# Запускается после Ansible: провайдеру нужен работающий сервер S3.
provider "aws" {
  region                      = "us-east-1"
  profile                     = "dev-backup"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = "https://backup-s3.dev.example.internal:8333"
  }
}

module "backup" {
  source = "../../../modules/backup-storage"
  bucket = "pg-backups"
}
