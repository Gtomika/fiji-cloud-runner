# Fiji Cloud Runner

This demo project shows how to run Fiji (ImageJ) in a cloud environment. Because this environment will have no graphical 
user interface, the traditional Fiji application cannot be used. Instead, Fiji will be run in "headless" mode. This is supported 
by the underlying ImageJ2 framework:

- https://imagej.net/learn/headless

The recommended approach is to write ImageJ2 scripts (e.g. Python) that can be executed in headless mode:

- https://imagej.net/scripting/headless

## Prerequisites

## Terraform

This section provider instructions for setting up the infrastructure using Terraform. Even if you arent familiar with Terraform,
you can reference the `terraform` folder to see how the infrastructure is defined as code (`variables.tf` and `main.tf` mostly),
and replicate the setup manually in AWS Console.

If you are not going to use Terraform, and instead want to set up the infrastructure manually, you can skip this section.

### Setup

You will need to install Terraform:
https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli

You will need 3 things to get started:

- An S3 bucket to store state files. Create it in AWS Console.
- An IAM role with wide permissions to manage infrastructure in your AWS account. For additional security,
you can create an external ID and restrict the role to be assumed only with this external ID.
- An IAM user with minimum permissions to access the above S3 bucket and assume the above IAM role.

Save access keys for the IAM user and set them as `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` environment variables.

Under the `terraform` folder, create a file `secrets.auto.tfvars` with the following content. Values are omitted for security reasons.

```hcl
aws_key_id = ""
aws_secret_key = ""
aws_terraform_role_arn = ""
aws_assume_role_external_id = "" # remove this line if you don't use an external ID
own_ip = "" # your own IP address, used to restrict SSH access to the EC2 instance
```

### Initialize

Initialize terraform with the following command. You can use environment variables for the values or hardcode them.

- `TERRAFORM_STATE_BUCKET`: The S3 bucket created above.
- `TERRAFORM_STATE_FILE`: The state file name to use, e.g. `FijiCloudRunner.tfstate`.
- `AWS_REGION`: The AWS region to use, e.g. `eu-central-1`.

All terraform commands should be run from the `terraform` folder.

```bash
terraform init -backend-config="bucket=${TERRAFORM_STATE_BUCKET}" -backend-config="key=${TERRAFORM_STATE_FILE}" -backend-config="region=${AWS_REGION}"
```

Now all dependencies should be downloaded and the S3 bucket backend configured.

### Plan

This command will show you what changes will be applied to your AWS account.

```bash
terraform plan -out=FijiCloudRunner.tfplan
```

The changes will be saved to a "plan file" with `FijiCloudRunner.tfplan` name, which will be used in the next step.

### Apply

### Destroy

