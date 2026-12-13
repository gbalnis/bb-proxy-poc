resource "aws_instance" "git_workload" {
  depends_on = [aws_route_table_association.poc, aws_vpc_endpoint.package_repository, aws_vpc_security_group_egress_rule.workload_packages, aws_vpc_security_group_egress_rule.workload_packages_s3, aws_vpc_security_group_egress_rule.workload_dns_udp, aws_vpc_security_group_egress_rule.workload_dns_tcp]

  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.poc.id
  associate_public_ip_address = true
  key_name                    = var.ssh_key_name
  vpc_security_group_ids      = [aws_security_group.workload.id]
  iam_instance_profile        = aws_iam_instance_profile.git_workload.name

  user_data                   = <<-EOF
    #!/bin/bash
    set -euo pipefail
    dnf install -y git openssl ca-certificates awscli-2
  EOF
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = merge(var.tags, { Name = "bb-proxy-poc-git-workload" })
}

resource "aws_instance" "nginx_proxy" {
  depends_on = [aws_route_table_association.poc, aws_vpc_endpoint.package_repository, aws_vpc_security_group_egress_rule.proxy_packages, aws_vpc_security_group_egress_rule.proxy_packages_s3, aws_vpc_security_group_egress_rule.proxy_dns_udp, aws_vpc_security_group_egress_rule.proxy_dns_tcp]

  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.poc.id
  associate_public_ip_address = true
  key_name                    = var.ssh_key_name
  vpc_security_group_ids      = [aws_security_group.proxy.id]
  iam_instance_profile        = aws_iam_instance_profile.nginx_proxy.name

  user_data                   = <<-EOF
    #!/bin/bash
    set -euo pipefail
    dnf install -y nginx gettext openssl awscli-2 ca-certificates
    systemctl enable nginx
  EOF
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = merge(var.tags, { Name = "bb-proxy-poc-nginx-proxy" })
}