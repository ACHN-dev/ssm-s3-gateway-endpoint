# Notes: SSM Agent & S3 Gateway Endpoints

## Gateway vs Interface VPC Endpoints for Amazon S3

- **Gateway Endpoint (`com.amazonaws.<region>.s3`)**:
  - Uses Route Table prefix list entries (`pl-...`) to redirect S3 traffic through the AWS backbone.
  - Does **not** create ENIs or use AWS PrivateLink.
  - Does **not** use Private Hosted Zones (resolves public S3 DNS names).
  - Security Group rules must permit HTTPS (443) outbound to the AWS-managed S3 prefix list (`data.aws_ec2_managed_prefix_list.s3.id`).
  - Cost: **Free** (no hourly or data processing charges).

- **Interface Endpoint (`ssm`, `ssmmessages`, `ec2messages`)**:
  - Creates ENIs inside your subnets and uses AWS PrivateLink.
  - Uses Private DNS (`private_dns_enabled = true`) so service hostnames resolve to private ENI IPs.
  - Controlled directly by Security Groups on TCP 443.
  - Cost: **Billed** (hourly per AZ ENI + data processing).

## SSM Agent Package Locations in S3

AWS hosts official SSM Agent packages per region in S3:

```bash
aws s3 ls s3://amazon-ssm-ap-southeast-1/latest/debian_amd64/ --region ap-southeast-1
```

Key files include:
- `amazon-ssm-agent.deb` (used by `user_data` on Debian/Ubuntu)
- `amazon-ssm-agent.snap`
- `install-deb.sh`, `install-snap.sh`, `ssm-setup-cli`

## Ubuntu Snap SSM Agent Paths

- On Ubuntu Server (18.04–24.04), pre-installed snap agent binaries/config live in `/snap/amazon-ssm-agent/current/`.
- When installed via `.deb` (`dpkg -i`), the service runs as `amazon-ssm-agent` via `systemd` (`systemctl status amazon-ssm-agent`).
