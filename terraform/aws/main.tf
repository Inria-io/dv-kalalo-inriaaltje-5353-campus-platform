terraform {
  required_version = ">= 1.10, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project = var.resource_prefix
    }
  }
}

variable "resource_prefix" {
  description = "Assigned prefix for all course resources."
  type        = string
  default     = "dv-kalalo-inriaaltje-5353"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,37}[a-z0-9]$", var.resource_prefix))
    error_message = "Use 3 to 39 lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "instance_type" {
  description = "Learner Lab EC2 size per node. Review pricing and lab limits before applying."
  type        = string
  default     = "t3.large"
}

variable "availability_zone" {
  description = "Availability zone for both nodes and the NAT gateway."
  type        = string
  default     = "us-east-1a"
}

data "aws_caller_identity" "current" {}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}
