resource "aws_ecr_repository" "app" {
  name                 = "${var.resource_prefix}-app"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_s3_bucket" "backups" {
  bucket = "${var.resource_prefix}-backup-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket                  = aws_s3_bucket.backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lab exception: use S3-managed encryption for the private demonstration backup bucket
# to avoid a customer-managed key and its separate IAM policy and charges.
#trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "${var.resource_prefix}-expire-backups"
    status = "Enabled"

    filter {}

    expiration {
      days = 14
    }
  }
}

resource "aws_secretsmanager_secret" "join" {
  name                    = "${var.resource_prefix}-k3s-join"
  description             = "K3s agent token written by the EC2 server bootstrap"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret" "app" {
  name                    = "${var.resource_prefix}-app"
  description             = "Application secrets populated outside Terraform"
  recovery_window_in_days = 0
}

resource "aws_cloudwatch_log_group" "pods" {
  name              = "${var.resource_prefix}-pods"
  retention_in_days = 7
}
