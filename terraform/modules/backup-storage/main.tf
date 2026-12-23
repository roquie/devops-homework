# Бакет в SeaweedFS. Сам сервер S3 ставит ansible/s3.yml.
resource "aws_s3_bucket" "this" {
  bucket              = var.bucket
  object_lock_enabled = var.lock_days > 0

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Режим COMPLIANCE: до конца срока версию не удалит даже администратор хранилища
resource "aws_s3_bucket_object_lock_configuration" "this" {
  count  = var.lock_days > 0 ? 1 : 0
  bucket = aws_s3_bucket.this.id

  rule {
    default_retention {
      mode = "COMPLIANCE"
      days = var.lock_days
    }
  }
}

# rclone ничего не удаляет, поэтому старые копии убирает само хранилище
resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count  = var.lock_days > 0 ? 1 : 0
  bucket = aws_s3_bucket.this.id

  rule {
    id     = "expire-old-copies"
    status = "Enabled"

    filter {
      prefix = ""
    }
    expiration {
      days = var.lock_days + 15
    }
    noncurrent_version_expiration {
      noncurrent_days = 1
    }
  }
}
