data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "git_workload" {
  name               = "bb-proxy-poc-git-workload"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = var.tags
}

resource "aws_iam_instance_profile" "git_workload" {
  name = "bb-proxy-poc-git-workload"
  role = aws_iam_role.git_workload.name
}

resource "aws_iam_role" "nginx_proxy" {
  name               = "bb-proxy-poc-nginx-proxy"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = var.tags
}

resource "aws_iam_instance_profile" "nginx_proxy" {
  name = "bb-proxy-poc-nginx-proxy"
  role = aws_iam_role.nginx_proxy.name
}

data "aws_iam_policy_document" "proxy_token_read" {
  statement {
    sid       = "ReadExactBitbucketTokenParameter"
    effect    = "Allow"
    actions   = ["ssm:GetParameter"]
    resources = ["arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${trimprefix(var.bitbucket_token_parameter_name, "/")}"]
  }

  statement {
    sid       = "DecryptBitbucketToken"
    effect    = "Allow"
    actions   = ["kms:Decrypt"]
    resources = [var.bitbucket_token_kms_key_arn]
  }
}

resource "aws_iam_role_policy" "proxy_token_read" {
  name   = "read-bb-proxy-poc-token"
  role   = aws_iam_role.nginx_proxy.id
  policy = data.aws_iam_policy_document.proxy_token_read.json
}