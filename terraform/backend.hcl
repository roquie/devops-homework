# State лежит на удалённой площадке: он переживёт потерю ЦОД.
# terraform init -backend-config=../../../backend.hcl
# Ключи доступа берутся из AWS_ACCESS_KEY_ID и AWS_SECRET_ACCESS_KEY.
bucket                      = "tfstate"
region                      = "us-east-1"
endpoints                   = { s3 = "https://offsite-s3.example.internal:8333" }
encrypt                     = true
use_lockfile                = true
use_path_style              = true
skip_credentials_validation = true
skip_metadata_api_check     = true
skip_region_validation      = true
skip_requesting_account_id  = true
