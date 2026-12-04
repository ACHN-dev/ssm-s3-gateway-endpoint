#############################################################
# Outputs for Session Manager + S3 Gateway Endpoint Resources
#############################################################

output "vpc_id" {
  description = "ID of the Frontend VPC"
  value       = aws_vpc.frontend_vpc.id
}

output "custom_ami_id" {
  description = "Latest Packer-built custom AMI ID used for Instance 01"
  value       = data.aws_ami.fe_private_instance1_ami.id
}

output "instance_ids" {
  description = "Instance IDs for Session Manager access"
  value = {
    instance01 = aws_instance.frontend_private_instance01.id
    instance02 = aws_instance.frontend_private_instance02.id
    instance03 = aws_instance.frontend_private_instance03.id
  }
}

output "instance_private_ips" {
  description = "Private IP addresses of the EC2 instances"
  value = {
    instance01 = aws_instance.frontend_private_instance01.private_ip
    instance02 = aws_instance.frontend_private_instance02.private_ip
    instance03 = aws_instance.frontend_private_instance03.private_ip
  }
}

output "session_manager_role_arn" {
  description = "ARN of the Session Manager IAM role"
  value       = aws_iam_role.session_manager_role.arn
}

output "s3_prefix_list_id" {
  description = "AWS-managed S3 prefix list ID used for least-privilege egress"
  value       = data.aws_ec2_managed_prefix_list.s3.id
}

output "vpc_endpoints" {
  description = "VPC Endpoints (Interface and Gateway) for Session Manager"
  value = {
    ssm          = aws_vpc_endpoint.ssm.id
    ssm_messages = aws_vpc_endpoint.ssm_messages.id
    ec2_messages = aws_vpc_endpoint.ec2_messages.id
    s3_gateway   = aws_vpc_endpoint.s3_gateway.id
  }
}

output "session_manager_commands" {
  description = "AWS CLI commands to connect to instances via Session Manager"
  value = {
    instance01 = "aws ssm start-session --target ${aws_instance.frontend_private_instance01.id} --region ${var.region}"
    instance02 = "aws ssm start-session --target ${aws_instance.frontend_private_instance02.id} --region ${var.region}"
    instance03 = "aws ssm start-session --target ${aws_instance.frontend_private_instance03.id} --region ${var.region}"
  }
}
