variable "aws_region" {
  type = string
  description = "Deployment AWS region"
}

variable "environment" {
  type = string
  description = "Deployment environment for example 'prd'"
}

variable "app_name" {
  type = string
  description = "The name of the application"
}

variable "aws_key_id" {
  type = string
  sensitive = true
  description = "AWS access key ID"
}

variable "aws_secret_key" {
  type = string
  sensitive = true
  description = "AWS secret key"
}

variable "aws_terraform_role_arn" {
  type = string
  description = "ARN of the role Terraform must assume"
}

variable "aws_assume_role_external_id" {
  type = string
  sensitive = true
  description = "Secret required to assume the Terraform role"
}

variable "vpc_id" {
  type = string
  description = "VPC ID where the instance will be deployed"
}

variable "subnet_id" {
  type = string
  description = "Subnet ID where the instance will be deployed"
}

# in an organizational setting this would be a range of corporate IPs
variable "own_ip" {
  type = string
  description = "Your own IP address, so that SSH access can be restricted to just you"
}

variable "ami" {
    type = string
    description = "AMI ID to use for the EC2 instance"
}

variable "instance_type" {
    type = string
    description = "EC2 instance type"
}

variable "fiji_download_url" {
    type = string
    description = "URL to download Fiji from"
}
