data "aws_caller_identity" "current" {}

locals {
  oidc_url = "https://token.actions.githubusercontent.com"

  oidc_provider_arn = var.oidc_provider_arn != null ? var.oidc_provider_arn : (
    var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"
  )

  environment_subjects = [
    for repo in var.repositories : "repo:${repo}:environment:${var.environment}"
  ]

  branch_subjects = flatten([
    for repo in var.repositories : [
      for branch in var.branches : "repo:${repo}:ref:refs/heads/${branch}"
    ]
  ])

  trusted_subjects = distinct(concat(local.environment_subjects, local.branch_subjects))

  service_arns = [
    for service_name in values(var.service_names) :
    "arn:aws:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:service/${var.cluster_name}/${service_name}"
  ]

  pass_role_arns = distinct(concat([var.execution_role_arn], values(var.task_role_arns)))
}

resource "aws_iam_openid_connect_provider" "github" {
  count = var.enabled && var.create_oidc_provider ? 1 : 0

  url             = local.oidc_url
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.oidc_thumbprints

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-github-actions-oidc"
  })
}

data "aws_iam_policy_document" "assume_github" {
  count = var.enabled ? 1 : 0

  statement {
    sid     = "AllowGitHubActionsOidc"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = local.trusted_subjects
    }
  }
}

resource "aws_iam_role" "deploy" {
  count = var.enabled ? 1 : 0

  name               = "${var.name_prefix}-github-deploy"
  assume_role_policy = data.aws_iam_policy_document.assume_github[0].json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-github-deploy"
  })
}

data "aws_iam_policy_document" "deploy" {
  count = var.enabled ? 1 : 0

  statement {
    sid       = "GetEcrAuthorizationToken"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid = "PushImagesToServiceRepositories"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:ListImages",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = values(var.ecr_repository_arns)
  }

  statement {
    sid = "ForceEcsServiceDeployments"
    actions = [
      "ecs:DescribeServices",
      "ecs:UpdateService",
    ]
    resources = local.service_arns
  }

  statement {
    sid = "DescribeEcsCluster"
    actions = [
      "ecs:DescribeClusters",
    ]
    resources = [var.cluster_arn]
  }

  statement {
    sid = "RegisterTaskDefinitions"
    actions = [
      "ecs:DescribeTaskDefinition",
      "ecs:RegisterTaskDefinition",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "PassEcsTaskRoles"
    actions   = ["iam:PassRole"]
    resources = local.pass_role_arns

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "deploy" {
  count = var.enabled ? 1 : 0

  name   = "${var.name_prefix}-github-deploy"
  role   = aws_iam_role.deploy[0].id
  policy = data.aws_iam_policy_document.deploy[0].json
}
