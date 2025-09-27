data "aws_caller_identity" "current" {}

# You may create VPC, Subnet, IGW and routing tables here too
# I have those set up from another project, so they will be passed as variables instead

resource "aws_security_group" "fiji_instance_security_group" {
    name        = "${var.app_name}-${var.environment}-security-group"
    description = "Security group for ${var.app_name} EC2 instances"
    vpc_id      = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4" {
    security_group_id = aws_security_group.fiji_instance_security_group.id
    # in an organizational setting this would be a range of corporate IPs
    cidr_ipv4         = "${var.own_ip}/32"
    from_port         = 22
    to_port           = 22
    ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
    security_group_id = aws_security_group.fiji_instance_security_group.id
    cidr_ipv4         = "0.0.0.0/0"
    ip_protocol       = "-1" # semantically equivalent to all ports
}

resource "aws_s3_bucket" "data_bucket" {
    bucket = "${var.app_name}-${var.environment}-data-bucket"
    force_destroy = true
}

# we will be able to look up the bucket name from SSM Parameter Store
# if your scripts need direct access to upload/download files from the bucket
resource "aws_ssm_parameter" "data-bucket-name-parameter" {
    name = "/${var.app_name}/${var.environment}/data-bucket-name"
    value = aws_s3_bucket.data_bucket.bucket
    type = "String"
}

resource "aws_iam_instance_profile" "fiji-instance-profile" {
    name = "${var.app_name}-${var.environment}-instance-profile"
    role = aws_iam_role.fiji-instance-role.name
}

# this will determine what actions can be performed on behalf of the EC2 instance
data aws_iam_policy_document "fiji-instance-policy-document" {
    statement {
        sid = "AllowListDataBucket"
        actions = ["s3:ListBucket"]
        resources = [aws_s3_bucket.data_bucket.arn]
    }
    statement {
        sid = "AllowDataBucketActions"
        actions = [
            "s3:PutObject",
            "s3:GetObject",
            "s3:DeleteObject",
        ]
        resources = ["${aws_s3_bucket.data_bucket.arn}/*"]
    }
    statement {
        sid = "AllowSSMParameterRead"
        actions = [
            "ssm:GetParameter",
            "ssm:GetParameters",
            "ssm:GetParametersByPath",
        ]
        # allow by '/app_name/environment/*' prefix
        resources = ["arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.app_name}/${var.environment}/*"]
    }
}

data "aws_iam_policy_document" "assume-role-policy-document" {
  statement {
      sid = "AllowEC2ServiceToAssumeRole"
      effect = "Allow"
      principals {
          type        = "Service"
          identifiers = ["ec2.amazonaws.com"]
      }
      actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "fiji-instance-role" {
    name = "${var.app_name}-${var.environment}-instance-role"
    assume_role_policy = data.aws_iam_policy_document.assume-role-policy-document.json
}

resource "aws_iam_policy" "fiji-instance-policy" {
    name = "${var.app_name}-${var.environment}-instance-policy"
    policy = data.aws_iam_policy_document.fiji-instance-policy-document.json
}

resource "aws_iam_role_policy_attachment" "fiji-instance-role-attachment" {
    policy_arn = aws_iam_policy.fiji-instance-policy.arn
    role       = aws_iam_role.fiji-instance-role.name
}

resource "aws_instance" "fiji_instance" {
    ami = var.ami
    instance_type = var.instance_type
    iam_instance_profile = aws_iam_instance_profile.fiji-instance-profile.name
    subnet_id = var.subnet_id

    # instance will be reachable from the internet so we can SSH into it
    # it's safe, because security group allows access only from my IP
    associate_public_ip_address = true
    vpc_security_group_ids = [aws_security_group.fiji_instance_security_group.id]

    # this key pair will allow SSH access. You can create it in Terraform or manually in the AWS console
    # I already have one created, so I'll just use that
    key_name = "general-key-pair"

    user_data = templatefile("./user_data.sh.tpl", {
    })

    tags = {
        Name = "${var.app_name}-${var.environment}-instance"
    }
}
