import {
  for_each = var.existing_vpc_id != "" ? { poc = var.existing_vpc_id } : {}
  to       = aws_vpc.poc
  id       = each.value
}

import {
  for_each = var.existing_subnet_id != "" ? { poc = var.existing_subnet_id } : {}
  to       = aws_subnet.poc
  id       = each.value
}

resource "aws_vpc" "poc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, { Name = "bb-proxy-poc-vpc" })
}

resource "aws_internet_gateway" "poc" {
  vpc_id = aws_vpc.poc.id

  tags = merge(var.tags, { Name = "bb-proxy-poc-igw" })
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_subnet" "poc" {
  vpc_id                  = aws_vpc.poc.id
  cidr_block              = var.subnet_cidr
  availability_zone       = coalesce(var.subnet_availability_zone, data.aws_availability_zones.available.names[0])
  map_public_ip_on_launch = true

  tags = merge(var.tags, { Name = "bb-proxy-poc-subnet" })
}

resource "aws_route_table" "poc" {
  vpc_id = aws_vpc.poc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.poc.id
  }

  tags = merge(var.tags, { Name = "bb-proxy-poc-public-rt" })
}

resource "aws_route_table_association" "poc" {
  subnet_id      = aws_subnet.poc.id
  route_table_id = aws_route_table.poc.id
}

data "aws_partition" "current" {}

data "aws_ec2_managed_prefix_list" "s3" {
  count = var.package_repository_s3_bucket != "" ? 1 : 0
  name  = "com.amazonaws.${var.aws_region}.s3"
}

resource "aws_vpc_endpoint" "package_repository" {
  count             = var.package_repository_s3_bucket != "" ? 1 : 0
  vpc_id            = aws_vpc.poc.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.poc.id]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "arn:${data.aws_partition.current.partition}:s3:::${var.package_repository_s3_bucket}/*"
    }]
  })

  tags = merge(var.tags, { Name = "bb-proxy-poc-package-repository-endpoint" })
}

resource "aws_security_group" "workload" {
  name        = "bb-proxy-poc-workload"
  description = "SSH administration and HTTPS to the POC proxy only."
  vpc_id      = aws_vpc.poc.id

  tags = merge(var.tags, { Name = "bb-proxy-poc-workload" })
}

resource "aws_security_group" "proxy" {
  name        = "bb-proxy-poc-proxy"
  description = "SSH administration and mTLS ingress from the POC workload."
  vpc_id      = aws_vpc.poc.id

  tags = merge(var.tags, { Name = "bb-proxy-poc-proxy" })
}

resource "aws_security_group" "aws_api_endpoints" {
  name        = "bb-proxy-poc-aws-endpoints"
  description = "HTTPS access to SSM Parameter Store and KMS from the proxy."
  vpc_id      = aws_vpc.poc.id

  tags = merge(var.tags, { Name = "bb-proxy-poc-aws-endpoints" })
}

resource "aws_vpc_security_group_ingress_rule" "workload_ssh" {
  security_group_id = aws_security_group.workload.id
  description       = "Approved operator SSH access."
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "workload_to_proxy" {
  security_group_id            = aws_security_group.workload.id
  description                  = "Git HTTPS requests to the NGINX proxy only."
  referenced_security_group_id = aws_security_group.proxy.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "workload_aws_endpoints" {
  security_group_id            = aws_security_group.workload.id
  description                  = "SSM API access for verifying the workload role is denied token retrieval."
  referenced_security_group_id = aws_security_group.aws_api_endpoints.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "workload_packages" {
  for_each = toset(var.package_repository_cidrs)

  security_group_id = aws_security_group.workload.id
  description       = "Approved HTTPS package repositories only."
  cidr_ipv4         = each.value
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "workload_packages_s3" {
  count             = var.package_repository_s3_bucket != "" ? 1 : 0
  security_group_id = aws_security_group.workload.id
  description       = "HTTPS to the S3 package repository endpoint."
  prefix_list_id    = data.aws_ec2_managed_prefix_list.s3[0].id
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "workload_dns_udp" {
  security_group_id = aws_security_group.workload.id
  description       = "VPC DNS resolution for package repositories and the proxy endpoint."
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  from_port         = 53
  ip_protocol       = "udp"
  to_port           = 53
}

resource "aws_vpc_security_group_egress_rule" "workload_dns_tcp" {
  security_group_id = aws_security_group.workload.id
  description       = "VPC DNS resolution for package repositories and the proxy endpoint."
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  from_port         = 53
  ip_protocol       = "tcp"
  to_port           = 53
}

resource "aws_vpc_security_group_ingress_rule" "proxy_ssh" {
  security_group_id = aws_security_group.proxy.id
  description       = "Approved operator SSH access."
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "proxy_mtls" {
  security_group_id            = aws_security_group.proxy.id
  description                  = "mTLS from the Git workload only."
  referenced_security_group_id = aws_security_group.workload.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "proxy_https" {
  for_each = toset(var.proxy_egress_cidrs)

  security_group_id = aws_security_group.proxy.id
  description       = "Approved HTTPS destinations for Bitbucket and package repositories."
  cidr_ipv4         = each.value
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "proxy_packages" {
  for_each = toset(var.package_repository_cidrs)

  security_group_id = aws_security_group.proxy.id
  description       = "Approved HTTPS package repositories only."
  cidr_ipv4         = each.value
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "proxy_packages_s3" {
  count             = var.package_repository_s3_bucket != "" ? 1 : 0
  security_group_id = aws_security_group.proxy.id
  description       = "HTTPS to the S3 package repository endpoint."
  prefix_list_id    = data.aws_ec2_managed_prefix_list.s3[0].id
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "proxy_aws_endpoints" {
  security_group_id            = aws_security_group.proxy.id
  description                  = "SSM and KMS VPC interface endpoints."
  referenced_security_group_id = aws_security_group.aws_api_endpoints.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "aws_endpoints_from_proxy" {
  security_group_id            = aws_security_group.aws_api_endpoints.id
  description                  = "Proxy-only access to SSM and KMS interface endpoints."
  referenced_security_group_id = aws_security_group.proxy.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "aws_endpoints_from_workload" {
  security_group_id            = aws_security_group.aws_api_endpoints.id
  description                  = "Workload may reach SSM only to verify its IAM denial."
  referenced_security_group_id = aws_security_group.workload.id
  from_port                    = 443
  ip_protocol                  = "tcp"
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "proxy_dns_udp" {
  security_group_id = aws_security_group.proxy.id
  description       = "VPC DNS resolution for approved upstream hosts."
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  from_port         = 53
  ip_protocol       = "udp"
  to_port           = 53
}

resource "aws_vpc_security_group_egress_rule" "proxy_dns_tcp" {
  security_group_id = aws_security_group.proxy.id
  description       = "VPC DNS resolution for approved upstream hosts."
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  from_port         = 53
  ip_protocol       = "tcp"
  to_port           = 53
}

resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = aws_vpc.poc.id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = [aws_subnet.poc.id]
  security_group_ids  = [aws_security_group.aws_api_endpoints.id]

  tags = merge(var.tags, { Name = "bb-proxy-poc-ssm-endpoint" })
}

resource "aws_vpc_endpoint" "kms" {
  vpc_id              = aws_vpc.poc.id
  service_name        = "com.amazonaws.${var.aws_region}.kms"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = [aws_subnet.poc.id]
  security_group_ids  = [aws_security_group.aws_api_endpoints.id]

  tags = merge(var.tags, { Name = "bb-proxy-poc-kms-endpoint" })
}