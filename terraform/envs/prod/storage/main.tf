# Запускается после Ansible: провайдеру нужны работающие серверы S3.
provider "aws" {
  region                      = "us-east-1"
  profile                     = "prod-backup"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = "https://backup-s3.example.internal:8333"
  }
}

provider "aws" {
  alias                       = "offsite"
  region                      = "us-east-1"
  profile                     = "prod-offsite"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = "https://offsite-s3.example.internal:8333"
  }
}

module "backup" {
  source = "../../../modules/backup-storage"
  bucket = "pg-backups"
}

module "offsite" {
  source    = "../../../modules/backup-storage"
  bucket    = "pg-offsite"
  lock_days = 30

  providers = {
    aws = aws.offsite
  }
}
