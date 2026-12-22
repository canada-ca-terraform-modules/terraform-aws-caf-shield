## Protections: a resource (CloudFront distribution, Route 53 hosted zone, Elastic IP, load balancer, Global Accelerator) under Shield
## Advanced, the groups that aggregate their metrics, and the Route 53 health checks that feed detection. A protection is keyed by name
## and belongs to the resource ARN it is given, in this account.
locals {
  protection-ids = { for k, p in aws_shield_protection.this : k => p.id }
}

resource "aws_shield_protection" "this" {
  for_each = local.protections

  name         = local.protection-names[each.key]
  resource_arn = each.value.resource_arn

  # Tags - Merging tags provided by ESLZ with tags provided by the user. Name is last so the naming standard wins.
  tags = merge(var.tags, try(each.value.tags, {}), local.module_tag, { Name = local.protection-names[each.key] })

  depends_on = [aws_shield_subscription.this]

  lifecycle {
    precondition {
      condition     = length(local.protection-names[each.key]) > 0
      error_message = "The name of protection '${each.key}' is empty: set env and userDefinedString, or the name key, with at least one of [0-9A-Za-z _.-]."
    }
  }
}

resource "aws_shield_protection_group" "this" {
  for_each = local.protection-groups

  protection_group_id = local.protection-group-names[each.key]
  pattern             = each.value.pattern
  aggregation         = each.value.aggregation
  members             = try(each.value.members, null)
  resource_type       = try(each.value.resource_type, null)

  # Tags - Merging tags provided by ESLZ with tags provided by the user. Name is last so the naming standard wins.
  tags = merge(var.tags, try(each.value.tags, {}), local.module_tag, { Name = local.protection-group-names[each.key] })

  depends_on = [aws_shield_protection.this]

  lifecycle {
    precondition {
      condition     = length(local.protection-group-names[each.key]) > 0
      error_message = "The id of protection group '${each.key}' is empty: set env and userDefinedString, or the name key, with at least one of [0-9A-Za-z-]."
    }
    precondition {
      condition     = length(distinct(values(local.protection-group-names))) == length(local.protection-group-names)
      error_message = "The protection group ids must be unique; after the cut to 36 characters two groups share one: ${join(", ", [for k, n in local.protection-group-names : "${k}=${n}"])}."
    }
  }
}

resource "aws_shield_protection_health_check_association" "this" {
  for_each = local.health-check-associations

  shield_protection_id = try(each.value.protection_id, null) != null ? each.value.protection_id : lookup(local.protection-ids, try(each.value.protection_key, ""), null)
  health_check_arn     = each.value.health_check_arn
}
