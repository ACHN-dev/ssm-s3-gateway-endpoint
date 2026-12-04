# Custom Ubuntu 24.04 AMI (Without SSM Agent)

This Packer template builds an Ubuntu 24.04 LTS AMI in `ap-southeast-1` and strips the pre-installed `amazon-ssm-agent` snap package so Terraform can demonstrate offline agent installation via the S3 Gateway Endpoint.

## Build Steps

```bash
cd amis
packer init .
packer fmt -check .
packer validate -var-file="variables.pkrvars.hcl" .
packer build -var-file="variables.pkrvars.hcl" .
```

The resulting AMI is picked up automatically by `data "aws_ami" "fe_private_instance1_ami"` (`owners = ["self"]`, `most_recent = true`) in `../fe-private-instances.tf`.

## Clean Up

`terraform destroy` does **not** remove custom AMIs or their backing EBS snapshots. Delete them after testing:

```bash
aws ec2 deregister-image --region ap-southeast-1 --image-id <ami-id>
aws ec2 delete-snapshot --region ap-southeast-1 --snapshot-id <snapshot-id>
```
