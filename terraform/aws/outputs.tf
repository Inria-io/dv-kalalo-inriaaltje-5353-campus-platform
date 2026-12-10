output "vpc_id" {
  description = "ID of the course VPC."
  value       = aws_vpc.main.id
}

output "node_ids" {
  description = "EC2 instance IDs for management access."
  value       = { for role, node in aws_instance.node : role => node.id }
}

output "public_url" {
  description = "Public URL after application ingress has been installed."
  value       = "http://${aws_instance.node["server"].public_ip}"
}

output "ecr_repository_url" {
  description = "Registry location for the application image."
  value       = aws_ecr_repository.app.repository_url
}

output "backup_bucket" {
  description = "Private S3 bucket with 14-day expiration."
  value       = aws_s3_bucket.backups.bucket
}

output "app_secret_name" {
  description = "Name of the Secrets Manager entry to populate without Terraform."
  value       = aws_secretsmanager_secret.app.name
}

output "pod_log_group" {
  description = "CloudWatch log destination for Fluent Bit."
  value       = aws_cloudwatch_log_group.pods.name
}
