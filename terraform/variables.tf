variable "region" {
  description = "Team 04 region"
  type        = string
  default     = "us-east-2"
}

variable "aws_profile" {
  description = "Local AWS CLI profile"
  type        = string
  default     = "nexora"
}

variable "owner" {
  description = "Responsible team/engineer tag for shared PROD resources"
  type        = string
  default     = "team-rigel"
}

variable "team" {
  description = "Lower-case team name used in resource names"
  type        = string
  default     = "rigel"
}

variable "components" {
  description = "Image components that get an ECR repository"
  type        = set(string)
  default     = ["frontend", "backend"]
}

variable "keep_last_images" {
  description = "How many images to keep per repository"
  type        = number
  default     = 10
}

variable "vpc_cidr" {
  description = "Team 04 VPC CIDR (from the AWS guidelines)"
  type        = string
  default     = "10.14.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Single public subnet inside the VPC"
  type        = string
  default     = "10.14.1.0/24"
}

variable "availability_zone" {
  description = "PROD runs in ONE zone, chosen explicitly"
  type        = string
  default     = "us-east-2a"
}

variable "approved_source_cidrs" {
  description = "Approved source ranges (office public IP as /32)"
  type        = list(string)

  validation {
    condition = alltrue([
      for c in var.approved_source_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"
    ])
    error_message = "Use valid CIDRs such as 203.0.113.25/32. 0.0.0.0/0 is not allowed."
  }
}

variable "http_port" {
  description = "OpsFlow HTTP entry point on the instance"
  type        = number
  default     = 80
}

variable "metrics_port" {
  description = "Metrics port scraped by our own Prometheus (decide in DR-4)"
  type        = number
  default     = 9100
}

variable "enable_ssh" {
  description = "Open SSH (22) to approved sources only"
  type        = bool
  default     = true
}

variable "allow_k8s_api" {
  description = "Open the Kubernetes API (6443) to approved sources only (decide in DR-3)"
  type        = bool
  default     = true
}

variable "enable_ssm" {
  description = "Give the instance role Session Manager permissions"
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "PROD EC2 instance type (linux/amd64; t3a.medium fits 4 GiB min & $10 budget)"
  type        = string
  default     = "t3a.medium"

  validation {
    condition     = can(regex("^(t3|t3a)\\.(micro|small|medium|large)$", var.instance_type))
    error_message = "Use an allowed linux/amd64 family and size (t3 or t3a: micro, small, medium, or large)."
  }
}

variable "root_volume_size_gb" {
  description = "Root gp3 EBS volume size in GiB (max 50 GiB per AWS Guidelines)"
  type        = number
  default     = 30

  validation {
    condition     = var.root_volume_size_gb >= 20 && var.root_volume_size_gb <= 50
    error_message = "Root EBS volume size must be between 20 and 50 GiB."
  }
}

variable "ssh_public_key" {
  description = "Public SSH key content for EC2 key pair (never put private keys here)"
  type        = string
}

variable "alert_email" {
  description = "Email for CloudWatch alarm notifications (kept in terraform.tfvars, not committed)"
  type        = string
  default     = ""
}