variable "aws_region" {
  description = "AWS region for the POC resources."
  type        = string
}

variable "existing_vpc_id" {
  description = "Existing POC VPC to import, or empty to create a VPC."
  type        = string
  default     = ""

  validation {
    condition     = (var.existing_vpc_id == "") == (var.existing_subnet_id == "")
    error_message = "Provide both existing_vpc_id and existing_subnet_id, or leave both empty."
  }
}

variable "existing_subnet_id" {
  description = "Existing POC subnet to import, or empty to create a subnet."
  type        = string
  default     = ""
}

variable "vpc_cidr" {
  description = "Non-overlapping CIDR block for the isolated POC VPC."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR block for the single POC subnet; must be inside vpc_cidr."
  type        = string

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid IPv4 CIDR block."
  }
}

variable "subnet_availability_zone" {
  description = "Availability zone for the POC subnet, or null to use the first available zone."
  type        = string
  default     = null
}

variable "admin_cidr" {
  description = "Approved operator source CIDR for SSH access to the instances."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0))
    error_message = "admin_cidr must be a valid IPv4 CIDR block, preferably a single approved /32."
  }
}

variable "proxy_egress_cidrs" {
  description = "Approved CIDRs for HTTPS egress from the proxy to Bitbucket Data Center."
  type        = list(string)

  validation {
    condition     = length(var.proxy_egress_cidrs) > 0 && alltrue([for cidr in var.proxy_egress_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Provide explicit approved HTTPS egress CIDRs for Bitbucket Data Center."
  }
}

variable "package_repository_cidrs" {
  description = "Approved package-repository CIDRs needed to install Linux prerequisites on the instances, or an empty list when using the S3 repository endpoint."
  type        = list(string)

  validation {
    condition     = (length(var.package_repository_cidrs) > 0 || var.package_repository_s3_bucket != "") && alltrue([for cidr in var.package_repository_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Provide approved HTTPS package-repository CIDRs or an S3 repository bucket; do not use unrestricted egress."
  }
}

variable "package_repository_s3_bucket" {
  description = "Regional S3 bucket hosting the approved package repository, or empty to disable its gateway endpoint."
  type        = string
  default     = ""
}

variable "ami_id" {
  description = "Approved Linux AWS AMI ID for both POC instances."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type used for both feasibility-test instances."
  type        = string
  default     = "t3.small"
}

variable "ssh_key_name" {
  description = "Name of an approved pre-existing EC2 key pair for SSH administration."
  type        = string
}

variable "bitbucket_base_url" {
  description = "Bitbucket Data Center origin URL; supply only through a local ignored tfvars file."
  type        = string

  validation {
    condition     = can(regex("^https://[A-Za-z0-9.-]+(:[0-9]{1,5})?$", var.bitbucket_base_url))
    error_message = "bitbucket_base_url must be an HTTPS origin without a path."
  }
}

variable "bitbucket_repository_path" {
  description = "Approved non-production repository path below the Bitbucket origin."
  type        = string

  validation {
    condition     = can(regex("^/[A-Za-z0-9._/-]+$", var.bitbucket_repository_path)) && !strcontains(var.bitbucket_repository_path, "..")
    error_message = "bitbucket_repository_path must be an absolute repository path without query, fragment, or dot segments."
  }
}

variable "bitbucket_token_parameter_name" {
  description = "Exact SSM SecureString parameter name containing the disposable repository token."
  type        = string
}

variable "bitbucket_token_kms_key_arn" {
  description = "KMS key ARN allowed to decrypt the token SecureString."
  type        = string
}

variable "tags" {
  description = "Tags applied to POC resources."
  type        = map(string)
  default = {
    Project     = "bb-proxy-poc"
    Environment = "poc"
  }
}