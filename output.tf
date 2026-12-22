output "subscription_id" {
  description = "Returns the ID of the Shield Advanced subscription made by the module (null when shield.subscription.enabled is not true)"
  value       = try(aws_shield_subscription.this["enabled"].id, null)
}

output "protection_ids" {
  description = "Returns the IDs of the protections, keyed by their key in shield.protections"
  value       = { for k, p in aws_shield_protection.this : k => p.id }
}

output "protection_arns" {
  description = "Returns the ARNs of the protections, keyed by their key in shield.protections"
  value       = { for k, p in aws_shield_protection.this : k => p.arn }
}

output "protection_names" {
  description = "Returns the names of the protections, keyed by their key in shield.protections"
  value       = { for k, p in aws_shield_protection.this : k => p.name }
}

output "protection_group_ids" {
  description = "Returns the IDs (the names) of the protection groups, keyed by their key in shield.protection_groups"
  value       = { for k, g in aws_shield_protection_group.this : k => g.protection_group_id }
}

output "protection_group_arns" {
  description = "Returns the ARNs of the protection groups, keyed by their key in shield.protection_groups"
  value       = { for k, g in aws_shield_protection_group.this : k => g.protection_group_arn }
}

output "health_check_association_ids" {
  description = "Returns the IDs of the protection health check associations, keyed by their key in shield.health_check_associations"
  value       = { for k, a in aws_shield_protection_health_check_association.this : k => a.id }
}

output "application_layer_automatic_response_resource_arns" {
  description = "Returns the ARN of the resource with automatic application layer mitigation, keyed by their key in shield.application_layer_automatic_response"
  value       = { for k, a in aws_shield_application_layer_automatic_response.this : k => a.resource_arn }
}

output "application_layer_automatic_response_actions" {
  description = "Returns the action (BLOCK or COUNT) of the automatic application layer mitigation, keyed by their key in shield.application_layer_automatic_response"
  value       = { for k, a in aws_shield_application_layer_automatic_response.this : k => a.action }
}

output "drt_role_arn" {
  description = "Returns the ARN of the role the DRT assumes: the role the module created or the given shield.drt_access.role_arn (null without drt_access)"
  value       = local.drt-enabled ? local.drt-role-arn : null
}

output "drt_role_name" {
  description = "Returns the name of the DRT access role the module created (null when drt_access gives an existing role_arn or is absent)"
  value       = try(aws_iam_role.drt["enabled"].name, null)
}

output "drt_role_association_id" {
  description = "Returns the ID of the DRT access role association (null without drt_access)"
  value       = try(aws_shield_drt_access_role_arn_association.this["enabled"].id, null)
}

output "drt_log_bucket_association_ids" {
  description = "Returns the IDs of the DRT log bucket associations, keyed by bucket name"
  value       = { for k, a in aws_shield_drt_access_log_bucket_association.this : k => a.id }
}

output "proactive_engagement_enabled" {
  description = "Returns whether proactive engagement is enabled (null without shield.proactive_engagement)"
  value       = try(aws_shield_proactive_engagement.this["enabled"].enabled, null)
}

output "object" {
  description = "Returns the attributes of the resources the module made (ids, ARNs and names, no whole resource object)"
  value = {
    subscription_id = try(aws_shield_subscription.this["enabled"].id, null)
    protections = {
      for k, p in aws_shield_protection.this : k => { id = p.id, arn = p.arn, name = p.name, resource_arn = p.resource_arn, tags_all = p.tags_all }
    }
    protection_groups = {
      for k, g in aws_shield_protection_group.this : k => { id = g.protection_group_id, arn = g.protection_group_arn, pattern = g.pattern, aggregation = g.aggregation, tags_all = g.tags_all }
    }
    drt_role_arn            = local.drt-enabled ? local.drt-role-arn : null
    drt_role_association_id = try(aws_shield_drt_access_role_arn_association.this["enabled"].id, null)
  }
}
