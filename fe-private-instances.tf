#############################################################
# Frontend Private Instance 01 (Custom AMI without SSM Agent)
#############################################################

# Automatically selects the latest Packer-built AMI in the current AWS account
data "aws_ami" "fe_private_instance1_ami" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["*-ubuntu-no-ssm-agent-*"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "frontend_private_instance01" {
  ami                         = data.aws_ami.fe_private_instance1_ami.id
  instance_type               = var.fe_instance_type
  subnet_id                   = aws_subnet.frontend_private_subnet01.id
  iam_instance_profile        = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids      = [aws_security_group.session_manager_sg.id]
  associate_public_ip_address = false

  # User data script to install SSM Agent privately via S3 Gateway Endpoint
  user_data_base64 = base64encode(<<-EOF
#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -x

echo "$(date): Starting offline SSM Agent installation..."

echo "$(date): Verifying air-gapped network (expected to fail)..."
ping -c 3 -W 2 8.8.8.8 || echo "No internet connectivity, as designed"

URL="https://s3.${var.region}.amazonaws.com/amazon-ssm-${var.region}/latest/debian_amd64/amazon-ssm-agent.deb"
cd /tmp

echo "$(date): Downloading SSM Agent from S3 Gateway Endpoint: $URL"
for i in $(seq 1 30); do
  if wget -q -O amazon-ssm-agent.deb "$URL"; then
    echo "$(date): Downloaded SSM Agent successfully on attempt $i"
    break
  fi
  echo "$(date): Download attempt $i failed, retrying in 5 seconds..."
  sleep 5
done

if [ ! -s /tmp/amazon-ssm-agent.deb ]; then
  echo "$(date): ERROR - Failed to download SSM Agent from S3"
  exit 1
fi

echo "$(date): Installing SSM Agent package..."
dpkg -i /tmp/amazon-ssm-agent.deb

echo "$(date): Enabling and starting amazon-ssm-agent..."
systemctl enable --now amazon-ssm-agent
systemctl status amazon-ssm-agent --no-pager

echo "$(date): SSM Agent bootstrap completed successfully"
EOF
  )

  tags = {
    Name        = "${var.frontend_prefix}-private-instance01"
    environment = var.frontend_environment
  }

  depends_on = [
    aws_vpc_endpoint.s3_gateway,
    aws_vpc_endpoint.ssm,
    aws_vpc_endpoint.ssm_messages,
    aws_vpc_endpoint.ec2_messages
  ]
}

#############################################################
# Frontend Private Instance 02 (Ubuntu 24.04 - Pre-installed)
#############################################################

data "aws_ami" "fe_private_instance2_ami" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "frontend_private_instance02" {
  ami                         = data.aws_ami.fe_private_instance2_ami.id
  instance_type               = var.fe_instance_type
  subnet_id                   = aws_subnet.frontend_private_subnet02.id
  iam_instance_profile        = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids      = [aws_security_group.session_manager_sg.id]
  associate_public_ip_address = false

  tags = {
    Name        = "${var.frontend_prefix}-private-instance02"
    environment = var.frontend_environment
  }

  depends_on = [
    aws_vpc_endpoint.ssm,
    aws_vpc_endpoint.ssm_messages,
    aws_vpc_endpoint.ec2_messages
  ]
}

#############################################################
# Frontend Private Instance 03 (Amazon Linux 2 - Pre-installed)
#############################################################

data "aws_ami" "fe_private_instance3_ami" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-2.0*-x86_64-gp2"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "frontend_private_instance03" {
  ami                         = data.aws_ami.fe_private_instance3_ami.id
  instance_type               = var.fe_instance_type
  subnet_id                   = aws_subnet.frontend_private_subnet03.id
  iam_instance_profile        = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids      = [aws_security_group.session_manager_sg.id]
  associate_public_ip_address = false

  tags = {
    Name        = "${var.frontend_prefix}-private-instance03"
    environment = var.frontend_environment
  }

  depends_on = [
    aws_vpc_endpoint.ssm,
    aws_vpc_endpoint.ssm_messages,
    aws_vpc_endpoint.ec2_messages
  ]
}
