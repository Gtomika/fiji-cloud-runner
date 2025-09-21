terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  backend "s3" {} # configured dynamically in the scripts that call terraform init
}

provider "aws" {
  # these credentials do not allow access: for that role must be assumed
  access_key = var.aws_key_id
  secret_key = var.aws_secret_key
  region = var.aws_region

  assume_role {
    role_arn = var.aws_terraform_role_arn
    external_id = var.aws_assume_role_external_id # if you don't use external_id, remove this line
    session_name = "terraform-fiji-cloud-runner-session"
  }

  default_tags {
    tags = {
      application = var.app_name
      environment = var.environment
      managed_by = "Terraform"
      repository = "https://github.com/Gtomika/fiji-cloud-runner"
      owner = "Tamas Gaspar"
    }
  }
}