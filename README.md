# Fiji Cloud Runner

This demo project shows how to run Fiji (ImageJ) in a cloud environment. Because this environment will have no graphical 
user interface, the traditional Fiji application cannot be used. Instead, Fiji will be run in "headless" mode. This is supported 
by the underlying ImageJ2 framework:

- https://imagej.net/learn/headless

The recommended approach is to write ImageJ2 scripts (e.g. Python) that can be executed in headless mode:

- https://imagej.net/scripting/headless

## Prerequisites

You need to have an AWS account that will be used to create cloud resources. I will be showing 2 ways to set up the
infrastructure: manually using AWS Console (clickops), and using Terraform (infrastructure as code). After this is 
completed, please see the next section: [Running your script in the Cloud](#running-fiji-in-the-cloud).

### Manual Setup (ClickOps)

This is the simplest way to set up your cloud resources, although it's not recommended for a serious use case, as it's 
error-prone and not reproducible. You will need to create the following resources in AWS Console:

- An S3 bucket to store input and output data.
- An EC2 instance to run Fiji. You can use a t3.medium instance (2 vCPU, 4GB RAM) for testing, but for real workloads
  you will need a more powerful instance type. You can use a GPU instance if you want to leverage GPU acceleration in Fiji.
- Make sure your EC2 instances has access to the S3 bucket.
- Make sure your EC2 instance has a security group that allows SSH access from only your IP address and any outgoing traffic.
- Create a key pair to access the EC2 instance via SSH.

Exactly how to do this is out of scope for this document. You can reference the `terraform` folder to see how the 
infrastructure is defined as code, and replicate the setup manually in AWS Console.

### Terraform (IaC)

This section provider instructions for setting up the infrastructure using Terraform (infrastructure as code). Even if you aren't
familiar with Terraform, you can reference the `terraform` folder to see how the infrastructure is defined as code (`variables.tf` and `main.tf` mostly),
and replicate the setup manually in AWS Console.

If you are not going to use Terraform, and instead want to set up the infrastructure manually, you can skip this section.

#### <a name="setup">Setup</a>

You will need to install Terraform:
https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli

You will need some things to get started:

- An S3 bucket to store state files. Create it in AWS Console.
- An IAM role with wide permissions to manage infrastructure in your AWS account. For additional security,
you can create an external ID and restrict the role to be assumed only with this external ID.
- An IAM user with minimum permissions to access the above S3 bucket and assume the above IAM role.
- An SSH key pair to access the EC2 instance. You can create it in AWS Console.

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

This command will apply the changes to your AWS account.

```bash
terraform apply "FijiCloudRunner.tfplan"
```

You can find the outputs (like EC2 instance public IP address, S3 bucket name, etc.) in the terminal after the command completes, 
or by checking them in your AWS Console.

**Depending on your instance type, this may generate costs in your AWS account. Make sure to destroy the resources after you are done testing.
Alternatively, you can turn off the EC2 instance when not in use, to eliminate the majority of the costs.**

### Destroy

When you are done testing, you can destroy the resources to avoid incurring costs.

```bash
terraform apply -auto-approve -destroy
```

If you want to fully clean your account, manually destroy the resources created in [Setup](#setup) section. Although 
I'd recommend keeping the S3 bucket and IAM roles for future use of Terraform.

## <a name="running-fiji-in-the-cloud">Running your script in the Cloud</a>

**Please note that in a real use case, these actions would also be fully automated by a CI/CD pipeline or something like 
Ansible. Manually running the commands is time-consuming and error-prone.**

First, let's upload the script (and any input data, like images to the S3 bucket). You can use AWS S3 console web interface or
[AWS CLI](https://aws.amazon.com/cli/) for this. I will be showing CLI commands.

```bash
aws s3 cp python/fiji_script.py s3://{your-bucket-name}/input/scripts/
```

You can find your bucket name from Terraform outputs or AWS Console. Next up, we will get the Fiji application (stable version) 
for linux x64 from the official Fiji website: `https://downloads.micron.ox.ac.uk/fiji_update/mirrors/fiji-stable/fiji-stable-linux64-jdk.zip`
Let's also upload this file to the S3 bucket (expect this to take some time).

```bash
aws s3 cp C:/your-download-folder/fiji-stable-linux64-jdk.zip s3://{your-bucket-name}/input/
```

**Now we need to connect to the EC2 instance using SSH.** You will need the public IP address of the instance, which you can find in AWS Console or
in the Terraform outputs. If you are on Windows, Putty is recommended, because AWS supports PPK key format that Putty uses.

We will be using the `ec2-user` user to connect. You will see something like this in the terminal after connecting:

```
login as: ec2-user
Authenticating with public key "general-key-pair"
   ,     #_
   ~\_  ####_        Amazon Linux 2023
  ~~  \_#####\
  ~~     \###|
  ~~       \#/ ___   https://aws.amazon.com/linux/amazon-linux-2023
   ~~       V~' '->
    ~~~         /
      ~~._.   _/
         _/ _/
       _/m/'
[ec2-user@ip-10-0-2-231 ~]$
```

The following commands are to be executed on the EC2 instance. Let's download the Fiji application from the S3 bucket and unzip it.
I will be using a `/fiji` folder in the root directory. **Note that AWS CLI is pre-installed in Amazon Linux 2023!**

```bash
sudo mkdir /fiji
sudo chmod -R go+rwx /fiji
cd /fiji
aws s3 cp s3://{your-bucket-name}/input/fiji-stable-linux64-jdk.zip .
unzip fiji-stable-linux64-jdk.zip
```

Let's also get the script:

```bash
aws s3 cp s3://{your-bucket-name}/input/scripts/fiji_script.py .
```

Now you will have the Fiji.app directory and the script in the `/fiji` folder, as you can check with `ls` command:

```
[ec2-user@ip-10-0-2-231 fiji]$ ls
Fiji.app  fiji-stable-linux64-jdk.zip  fiji_script.py
```

Now let's run our sample script using Fiji in headless mode. The command is as follows:

```bash
./Fiji.app/ImageJ-linux64 --ij2 --headless --run fiji_script.py 'name="John Doe"'
```

We have successfully run a Fiji (ImageJ) script in the cloud.

```
[ec2-user@ip-10-0-2-231 fiji]$ ./Fiji.app/ImageJ-linux64 --ij2 --headless --run fiji_script.py 'name="John Doe"'
OpenJDK 64-Bit Server VM warning: ignoring option PermSize=128m; support was removed in 8.0
OpenJDK 64-Bit Server VM warning: Using incremental CMS is deprecated and will likely be removed in a future release
Sep 27, 2025 10:43:30 AM java.util.prefs.FileSystemPreferences$1 run
INFO: Created user preferences directory.
Hello John Doe
```

You can improve on this demo setup by adding more functionality to the script, or increasing the instance type 
to handle more demanding workloads. You can also set up a CI/CD pipeline to automate the deployment of the infrastructure and the execution of the script.

You can use the created S3 bucket to upload any results from the script, or download any input data needed by the script.