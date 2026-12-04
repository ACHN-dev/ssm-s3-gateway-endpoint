# AWS SSM Session Manager + S3 Gateway Endpoint Demo

This project demonstrates how to bootstrap and manage private EC2 instances across 3 Availability Zones in `ap-southeast-1` using **AWS Systems Manager (SSM) Session Manager** — with **no Internet Gateway, no NAT Gateway, no public IP addresses, no SSH port 22, and no SSH key pairs**.

Even when a custom AMI does **not** have `amazon-ssm-agent` pre-installed, the instance downloads the official `.deb` installer privately at boot via a **free S3 Gateway Endpoint** and connects to SSM via **three PrivateLink Interface Endpoints**.

## Architecture

```text
User Laptop (AWS CLI + session-manager-plugin)
   │  (IAM Authentication / HTTPS)
   ▼
AWS Systems Manager Control Plane
   │  (AWS PrivateLink)
   ▼
frontend-vpc (10.0.0.0/16) — No IGW, No NAT Gateway
   ├── Private Subnets (3 AZs: 10.0.253.0/24, 10.0.254.0/24, 10.0.255.0/24)
   │     ├── ① Boot-time Bootstrap (Custom AMI)
   │     │     └── instance01 ──443 (S3 Prefix List)──► Private Route Tables ──► S3 Gateway Endpoint (Free) ──► S3 (amazon-ssm-agent.deb)
   │     │
   │     ├── ② Session Manager Runtime
   │     │     └── instances 01..03 ──443 (SG-to-SG)──► Interface Endpoints (ssm, ssmmessages, ec2messages)
   │     │
   │     └── EC2 Fleet (t3.micro)
   │           ├── frontend-private-instance01 (Custom Ubuntu 24.04 AMI - no SSM agent, installed via user_data)
   │           ├── frontend-private-instance02 (Canonical Ubuntu 24.04 LTS - pre-installed snap agent)
   │           └── frontend-private-instance03 (Amazon Linux 2 - pre-installed agent)
   └── ✗ Internet (no route)
```

## Project Structure

| File / Directory | Description |
| :--- | :--- |
| `amis/` | Packer template (`aws_linux_image.pkr.hcl`) to build an Ubuntu 24.04 AMI with `amazon-ssm-agent` removed |
| `versions.tf` | Terraform (`>= 1.12`) and AWS provider (`>= 6.0.0`) constraints |
| `providers.tf` | AWS provider configuration (`var.region`) |
| `variables.tf` | Input variables (`ap-southeast-1`, `10.0.0.0/16`, private subnet CIDRs, `t3.micro`) |
| `fe-vpc.tf` | VPC (`enable_dns_support = true`, `enable_dns_hostnames = true`), 3 private subnets, 3 private route tables |
| `s3-gateway-endpoint.tf` | S3 Gateway Endpoint (`com.amazonaws.<region>.s3`) attached to private route tables + S3 Managed Prefix List data source |
| `session-manager.tf` | IAM role/instance profile, least-privilege SG rules (VPCE SG + S3 Prefix List), and 3 Interface VPC Endpoints |
| `fe-private-instances.tf` | Auto AMI lookup (`owners = ["self"]`) + 3 private EC2 instances (`user_data` S3 bootstrap on Instance 01) |
| `outputs.tf` | VPC ID, custom AMI ID, instance IDs, private IPs, S3 prefix list ID, endpoint IDs, and `start-session` commands |
| `notes.md` | Reference notes comparing S3 Gateway vs Interface endpoints and SSM package locations |

## Prerequisites

- **Terraform** `>= 1.12`
- **Packer** `>= 1.9` (with default VPC available in `ap-southeast-1` for the temporary build instance)
- **AWS CLI v2** configured with valid credentials
- **AWS Session Manager Plugin** installed locally

### Install Session Manager Plugin (macOS Apple Silicon)

```bash
curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/mac_arm64/session-manager-plugin.pkg" -o "session-manager-plugin.pkg"
sudo installer -pkg session-manager-plugin.pkg -target /
sudo ln -sf /usr/local/sessionmanagerplugin/bin/session-manager-plugin /usr/local/bin/session-manager-plugin
rm -f session-manager-plugin.pkg
session-manager-plugin --version
```

## Usage

### Step 1: Build the Custom AMI with Packer

```bash
cd amis
packer init .
packer validate -var-file="variables.pkrvars.hcl" .
packer build -var-file="variables.pkrvars.hcl" .
cd ..
```

Terraform automatically selects the latest custom AMI created in your account (`owners = ["self"]`, `most_recent = true`).

### Step 2: Deploy Infrastructure with Terraform

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

### Step 3: Verify & Connect

Wait 2–4 minutes for Instance 01 to download and install the SSM Agent from S3, then check registration (`PingStatus: Online`):

```bash
aws ssm describe-instance-information --region ap-southeast-1 --output table
terraform output session_manager_commands
aws ssm start-session --target <instance-id> --region ap-southeast-1
```

Inside Instance 01, verify offline bootstrap and private routing:

```bash
sudo cat /var/log/user-data.log          # Confirms S3 download succeeded with no internet
systemctl status amazon-ssm-agent --no-pager
dpkg -l amazon-ssm-agent                 # Installed from .deb package
snap list                                # No amazon-ssm-agent snap present
ping -c 2 -W 2 8.8.8.8                   # Expected to fail (air-gapped)
nslookup ssm.ap-southeast-1.amazonaws.com # Resolves to private ENI IP (Interface Endpoint)
nslookup s3.ap-southeast-1.amazonaws.com  # Resolves to public IP (routed via S3 Gateway Endpoint)
```

### Step 4: Clean Up

```bash
terraform destroy
```

Also deregister the custom Packer AMI and delete its backing EBS snapshot to avoid storage charges:

```bash
aws ec2 deregister-image --region ap-southeast-1 --image-id <custom-ami-id>
aws ec2 delete-snapshot --region ap-southeast-1 --snapshot-id <snapshot-id>
```
