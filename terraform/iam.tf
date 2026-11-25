data "aws_caller_identity" "current" {}

locals {
  boundary_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/BJIT-ACADEMY-YSD6-DEVOPS-CLOUD-TEAM-BOUNDARY"
  log_group_arn = "arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:/nexora/${var.team}/*"
}

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2" {
  name                 = "nexora-${var.team}-ec2"
  assume_role_policy   = data.aws_iam_policy_document.ec2_assume.json
  permissions_boundary = local.boundary_arn

  tags = { TeamName = var.team }
}

data "aws_iam_policy_document" "ec2_permissions" {
  # Needed to log in to ECR. AWS requires "*" for this one action.
  statement {
    sid       = "EcrAuthToken"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # Pull-only access to OUR two repositories
  statement {
    sid = "EcrPullOwnRepos"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
    ]
    resources = [for r in aws_ecr_repository.opsflow : r.arn]
  }

  # Write logs to OUR log groups only
  statement {
    sid = "WriteOwnLogs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
    ]
    resources = [local.log_group_arn, "${local.log_group_arn}:*"]
  }

  # Optional: Session Manager (only if the team picks SSM instead of SSH)
  dynamic "statement" {
    for_each = var.enable_ssm ? [1] : []
    content {
      sid = "SessionManager"
      actions = [
        "ssm:UpdateInstanceInformation",
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel",
        "ec2messages:AcknowledgeMessage",
        "ec2messages:DeleteMessage",
        "ec2messages:FailMessage",
        "ec2messages:GetEndpoint",
        "ec2messages:GetMessages",
        "ec2messages:SendReply",
      ]
      resources = ["*"]
    }
  }
}

resource "aws_iam_policy" "ec2" {
  name   = "nexora-${var.team}-ec2"
  policy = data.aws_iam_policy_document.ec2_permissions.json
}

resource "aws_iam_role_policy_attachment" "ec2" {
  role       = aws_iam_role.ec2.name
  policy_arn = aws_iam_policy.ec2.arn
}

resource "aws_iam_instance_profile" "ec2" {
  name = "nexora-${var.team}-ec2"
  role = aws_iam_role.ec2.name

  tags = { TeamName = var.team }
}