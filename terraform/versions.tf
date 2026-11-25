terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Optional: remote state in S3 (recommended by the guidelines).
  # Create the bucket first (nexora-rigel-tfstate-<suffix>), then uncomment.
  # backend "s3" {
  #   bucket       = "nexora-rigel-tfstate-<suffix>"
  #   key          = "prod/terraform.tfstate"
  #   region       = "us-east-2"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

provider "aws" {
  region  = var.region
  profile = var.aws_profile

  default_tags {
    tags = {
      Team        = "t04-rigel"
      Project     = "nexora-opsflow"
      Environment = "prod"
      Owner       = var.owner
      ManagedBy   = "terraform"
    }
  }
}