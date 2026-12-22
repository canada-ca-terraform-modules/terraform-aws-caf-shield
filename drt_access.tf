## Access of the AWS DDoS Response Team (DRT) to the account: the role the DRT assumes, the association that authorizes it, and the S3
## buckets it may read. Configured by `drt_access`: either `role_arn` (a role that exists) or `role` (the module creates the role: trust
## drt.shield.amazonaws.com and the AWS managed policy AWSShieldDRTAccessPolicy attached by ARN; no policy document of the module has a
## wildcard action or resource), never both. The association needs the subscription, so it waits on it.
data "aws_partition" "current" {}

locals {
  drt-enabled        = local.drt-access != null
  drt-role           = try(local.drt-access.role, null)
  drt-role-arn-given = try(local.drt-access.role_arn, null)
  drt-create-role    = local.drt-role != null
  drt-log-buckets    = try(local.drt-access.log_buckets, [])
  drt-role-arn       = local.drt-create-role ? aws_iam_role.drt["enabled"].arn : local.drt-role-arn-given

  drt-trust-policy = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "drt.shield.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  }
}

resource "aws_iam_role" "drt" {
  for_each = local.drt-create-role ? { enabled = true } : {}

  name                 = local.role-name
  assume_role_policy   = jsonencode(local.drt-trust-policy)
  description          = try(local.drt-role.description, null)
  path                 = try(local.drt-role.path, null)
  max_session_duration = try(local.drt-role.max_session_duration, null)
  permissions_boundary = try(local.drt-role.permissions_boundary, null)

  # Tags - Merging tags provided by ESLZ with tags provided by the user. Name is last so the naming standard wins.
  tags = merge(var.tags, try(local.drt-role.tags, {}), local.module_tag, { Name = local.role-name })
}

resource "aws_iam_role_policy_attachment" "drt" {
  for_each = local.drt-create-role ? { enabled = true } : {}

  role       = aws_iam_role.drt["enabled"].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSShieldDRTAccessPolicy"
}

resource "aws_shield_drt_access_role_arn_association" "this" {
  for_each = local.drt-enabled ? { enabled = true } : {}

  role_arn = local.drt-role-arn

  dynamic "timeouts" {
    for_each = try(local.drt-access.timeouts, null) != null ? { enabled = local.drt-access.timeouts } : {}

    content {
      create = try(timeouts.value.create, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }

  depends_on = [aws_shield_subscription.this, aws_iam_role_policy_attachment.drt]
}

resource "aws_shield_drt_access_log_bucket_association" "this" {
  for_each = toset(local.drt-log-buckets)

  log_bucket              = each.value
  role_arn_association_id = aws_shield_drt_access_role_arn_association.this["enabled"].id

  dynamic "timeouts" {
    for_each = try(local.drt-access.log_bucket_timeouts, null) != null ? { enabled = local.drt-access.log_bucket_timeouts } : {}

    content {
      create = try(timeouts.value.create, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
