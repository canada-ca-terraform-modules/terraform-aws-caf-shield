# terraform-aws-caf-shield

CAF-compliant Terraform module for AWS Shield Advanced: the subscription, resource protections and protection groups, health check associations, automatic application layer mitigation, access of the AWS DDoS Response Team (DRT) and proactive engagement. Supports every `aws_shield_*` resource of aws provider `~> 6.68` (tested against `6.71.0`), all declared through one `shield` object.

## Usage

### ESLZ module block (`ESLZ/shield.tf`)

```hcl
module "shield" {
  source   = "github.com/canada-ca-terraform-modules/terraform-aws-caf-shield.git?ref=v1.0.0"
  for_each = var.shields

  userDefinedString = each.key
  env               = var.env
  shield            = each.value
  tags              = var.tags
}
```

Config is always a map keyed by name. See [`ESLZ/shield.tfvars`](ESLZ/shield.tfvars) for the full set of `shield` object parameters.

### Protect a resource and give the DRT access

```hcl
module "shield" {
  source = "../terraform-aws-caf-shield"

  env               = "Dev"
  userDefinedString = "app-1"

  shield = {
    subscription = { enabled = true }

    protections = {
      web = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJK" }
    }

    drt_access = {
      role        = {}
      log_buckets = ["app-1-waf-logs"]
    }
  }
}
```

The protection is named `Dev-app-1-web` and the role `Dev-app-1-role`. Every key is optional: a key that is left out creates nothing.

## Rules the module enforces

The shape of the object is checked by variable validations, and what AWS requires between resources by preconditions, so a plan fails with a message that names the key.

- **Subscription.** It is created only when `subscription.enabled = true`; the module never subscribes on its own. Without the key it assumes the account is subscribed already (for example by a subscription made elsewhere for the organization) and the resources that need one wait on the subscription only when the module makes it. A subscription is a one-year commitment: AWS refuses to cancel it early, so `skip_destroy = true` leaves it alone on destroy.
- **Protection groups.** `pattern` (`ALL`, `ARBITRARY`, `BY_RESOURCE_TYPE`) and `aggregation` (`SUM`, `MEAN`, `MAX`) have no default. `members` (1 to 10000 resource ARNs) is required for `ARBITRARY` and not allowed otherwise; `resource_type` is required for `BY_RESOURCE_TYPE` and not allowed otherwise. Two groups whose ids are equal after the 36-character cut fail.
- **Health check associations.** Exactly one of `protection_key` (a key of `protections`) or `protection_id` (an existing protection).
- **Automatic application layer response.** `action` (`BLOCK` or `COUNT`) has no default; the resource is a CloudFront distribution or an Application Load Balancer.
- **DRT access.** Exactly one of `role_arn` (an existing role) or `role` (`{}` for the defaults: the module creates the role). The role trusts `drt.shield.amazonaws.com` and carries the AWS managed policy `AWSShieldDRTAccessPolicy` by ARN; the module writes no other policy, so no policy document it renders holds a wildcard action or resource. The association waits for the subscription when the module makes it.
- **Proactive engagement.** It needs the subscription in the same object (it is not configured for an account subscribed outside the module), the DRT access association, at least one emergency contact, and, with `enabled = true`, a phone number on one contact (an AWS requirement).

## Naming

Derived names follow `Documentation/Standards/AWS-Naming-and-Tagging-Suffixes.md`: `<env>-<userDefinedString>-<key>`, letters, digits and hyphens, case kept. The standard lists no suffix for a protection or a protection group, so the key of the map entry is the last part of the name; the DRT access role takes the IAM role suffix, `<env>-<userDefinedString>-role`.

| Resource | AWS limit | Derived name | `name` override |
| -------- | --------- | ------------ | --------------- |
| Protection | 1 to 128 characters from `[ a-zA-Z0-9_.-]` | `<env>-<userDefinedString>-<key>` | `protections.<key>.name` |
| Protection group id | 1 to 36 characters from `[a-zA-Z0-9-]`, unique | `<env>-<userDefinedString>-<key>` | `protection_groups.<key>.name` |
| DRT access role | 1 to 64 characters from `[A-Za-z0-9+=,._@-]` | `<env>-<userDefinedString>-role` | `drt_access.role.name` |

A derived name is cut at the limit and the hyphen a cut can leave is trimmed, so it never ends with one; the role base is capped so that `-role` always fits. A `name` replaces the derived one, keeps the whole charset of its resource, is cut at the limit and is never trimmed; a `name` that is empty after sanitizing falls back to the derived name. The `Name` tag always follows the name.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.68 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_iam_role.drt](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.drt](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_shield_application_layer_automatic_response.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_application_layer_automatic_response) | resource |
| [aws_shield_drt_access_log_bucket_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_drt_access_log_bucket_association) | resource |
| [aws_shield_drt_access_role_arn_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_drt_access_role_arn_association) | resource |
| [aws_shield_proactive_engagement.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_proactive_engagement) | resource |
| [aws_shield_protection.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_protection) | resource |
| [aws_shield_protection_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_protection_group) | resource |
| [aws_shield_protection_health_check_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_protection_health_check_association) | resource |
| [aws_shield_subscription.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/shield_subscription) | resource |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_env"></a> [env](#input\_env) | (Required) env value used in name generation | `string` | n/a | yes |
| <a name="input_shield"></a> [shield](#input\_shield) | (Required) Object describing the Shield Advanced subscription, protections, protection groups, health check associations, automatic application layer response, DRT access and proactive engagement (see TFVars Parameters in the README). The optional `name` key of a protection, a protection group and of drt\_access.role overrides the auto-derived "<env>-<userDefinedString>-<key>" ("<env>-<userDefinedString>-role") name. | `any` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the protections, the protection groups and the DRT access role (merged with the tags of each entry) | `map(string)` | `{}` | no |
| <a name="input_userDefinedString"></a> [userDefinedString](#input\_userDefinedString) | (Required) UserDefinedString part of the names of the protections, protection groups and DRT access role | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_application_layer_automatic_response_actions"></a> [application\_layer\_automatic\_response\_actions](#output\_application\_layer\_automatic\_response\_actions) | Returns the action (BLOCK or COUNT) of the automatic application layer mitigation, keyed by their key in shield.application\_layer\_automatic\_response |
| <a name="output_application_layer_automatic_response_resource_arns"></a> [application\_layer\_automatic\_response\_resource\_arns](#output\_application\_layer\_automatic\_response\_resource\_arns) | Returns the ARN of the resource with automatic application layer mitigation, keyed by their key in shield.application\_layer\_automatic\_response |
| <a name="output_drt_log_bucket_association_ids"></a> [drt\_log\_bucket\_association\_ids](#output\_drt\_log\_bucket\_association\_ids) | Returns the IDs of the DRT log bucket associations, keyed by bucket name |
| <a name="output_drt_role_arn"></a> [drt\_role\_arn](#output\_drt\_role\_arn) | Returns the ARN of the role the DRT assumes: the role the module created or the given shield.drt\_access.role\_arn (null without drt\_access) |
| <a name="output_drt_role_association_id"></a> [drt\_role\_association\_id](#output\_drt\_role\_association\_id) | Returns the ID of the DRT access role association (null without drt\_access) |
| <a name="output_drt_role_name"></a> [drt\_role\_name](#output\_drt\_role\_name) | Returns the name of the DRT access role the module created (null when drt\_access gives an existing role\_arn or is absent) |
| <a name="output_health_check_association_ids"></a> [health\_check\_association\_ids](#output\_health\_check\_association\_ids) | Returns the IDs of the protection health check associations, keyed by their key in shield.health\_check\_associations |
| <a name="output_object"></a> [object](#output\_object) | Returns the attributes of the resources the module made (ids, ARNs and names, no whole resource object) |
| <a name="output_proactive_engagement_enabled"></a> [proactive\_engagement\_enabled](#output\_proactive\_engagement\_enabled) | Returns whether proactive engagement is enabled (null without shield.proactive\_engagement) |
| <a name="output_protection_arns"></a> [protection\_arns](#output\_protection\_arns) | Returns the ARNs of the protections, keyed by their key in shield.protections |
| <a name="output_protection_group_arns"></a> [protection\_group\_arns](#output\_protection\_group\_arns) | Returns the ARNs of the protection groups, keyed by their key in shield.protection\_groups |
| <a name="output_protection_group_ids"></a> [protection\_group\_ids](#output\_protection\_group\_ids) | Returns the IDs (the names) of the protection groups, keyed by their key in shield.protection\_groups |
| <a name="output_protection_ids"></a> [protection\_ids](#output\_protection\_ids) | Returns the IDs of the protections, keyed by their key in shield.protections |
| <a name="output_protection_names"></a> [protection\_names](#output\_protection\_names) | Returns the names of the protections, keyed by their key in shield.protections |
| <a name="output_subscription_id"></a> [subscription\_id](#output\_subscription\_id) | Returns the ID of the Shield Advanced subscription made by the module (null when shield.subscription.enabled is not true) |
<!-- END_TF_DOCS -->

## TFVars Parameters

Every key of the `shield` object. A key that is not listed here is rejected.

### Subscription (`module.tf`)

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `subscription.enabled` | bool | none (required in the object) | `true` creates the subscription, `false` creates nothing. |
| `subscription.auto_renew` | string | provider default | `ENABLED` or `DISABLED`. |
| `subscription.skip_destroy` | bool | provider default | Leave the subscription alone on destroy. |

### Protections and protection groups (`protection.tf`)

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `protections.<key>.resource_arn` | string | none (required) | ARN of the resource to protect (at most 2048 characters). |
| `protections.<key>.name` | string | derived | Replaces the derived name; see Naming. |
| `protections.<key>.tags` | map(string) | `{}` | Merged with `tags` and the module tag. |
| `protection_groups.<key>.pattern` | string | none (required) | `ALL`, `ARBITRARY` or `BY_RESOURCE_TYPE`. |
| `protection_groups.<key>.aggregation` | string | none (required) | `SUM`, `MEAN` or `MAX`. |
| `protection_groups.<key>.members` | list(string) | `null` | Resource ARNs; required for `ARBITRARY`, not allowed otherwise. |
| `protection_groups.<key>.resource_type` | string | `null` | `CLOUDFRONT_DISTRIBUTION`, `ROUTE_53_HOSTED_ZONE`, `ELASTIC_IP_ALLOCATION`, `CLASSIC_LOAD_BALANCER`, `APPLICATION_LOAD_BALANCER` or `GLOBAL_ACCELERATOR`; required for `BY_RESOURCE_TYPE`, not allowed otherwise. |
| `protection_groups.<key>.name` | string | derived | Replaces the derived group id; see Naming. |
| `protection_groups.<key>.tags` | map(string) | `{}` | Merged with `tags` and the module tag. |
| `health_check_associations.<key>.health_check_arn` | string | none (required) | ARN of the Route 53 health check. |
| `health_check_associations.<key>.protection_key` | string | `null` | Key of an entry of `protections`; exactly one of this or `protection_id`. |
| `health_check_associations.<key>.protection_id` | string | `null` | ID (36 characters) of an existing protection. |

### Automatic application layer response (`automatic_response.tf`)

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `application_layer_automatic_response.<key>.resource_arn` | string | none (required) | A CloudFront distribution or an Application Load Balancer. |
| `application_layer_automatic_response.<key>.action` | string | none (required) | `BLOCK` or `COUNT`. |
| `application_layer_automatic_response.<key>.timeouts` | object | `null` | `create`, `update` and `delete` timeouts. |

### DRT access (`drt_access.tf`)

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `drt_access.role_arn` | string | `null` | An existing role; exactly one of this or `role`. |
| `drt_access.role` | object | `null` | `{}` makes the module create the role; exactly one of this or `role_arn`. |
| `drt_access.role.name` | string | derived | Replaces `<env>-<userDefinedString>-role`; see Naming. |
| `drt_access.role.description`, `path`, `max_session_duration`, `permissions_boundary` | string, string, number, string | provider default | Arguments of the role. |
| `drt_access.role.tags` | map(string) | `{}` | Merged with `tags` and the module tag; the `Name` tag follows the role name. |
| `drt_access.log_buckets` | list(string) | `[]` | S3 bucket names (at most 10, distinct) the DRT may read. |
| `drt_access.timeouts`, `drt_access.log_bucket_timeouts` | object | `null` | Timeouts of the role association (`create`, `update`, `delete`) and of the log bucket associations (`create`, `delete`). |

### Proactive engagement (`proactive_engagement.tf`)

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `proactive_engagement.enabled` | bool | none (required in the object) | Whether the DRT contacts the emergency contacts on an event. |
| `proactive_engagement.emergency_contacts` | list(object) | none (required) | At most 10 contacts: `email_address` (required, at most 150 characters), `phone_number` (E.164: `+` and 2 to 15 digits; one contact needs it when enabled) and `contact_notes` (1 to 1024 characters). |

## Outputs beyond the resources

Each output is keyed by the key of its entry: `protection_ids`, `protection_arns`, `protection_names`, `protection_group_ids`, `protection_group_arns`, `health_check_association_ids`, `application_layer_automatic_response_resource_arns`, `application_layer_automatic_response_actions` and `drt_log_bucket_association_ids` (keyed by bucket name). `subscription_id`, `drt_role_arn` (the created or the given role), `drt_role_name` (the created role), `drt_role_association_id` and `proactive_engagement_enabled` are `null` when their key is not set. `object` lists the same attributes; it never returns a whole resource.

## Scope

`scripts/coverage_check.sh hashicorp/aws 6.71.0 aws_shield_ .` reports every `aws_shield_*` resource as covered; nothing is excluded.

| File | Resources |
| ---- | --------- |
| `module.tf` | `aws_shield_subscription` |
| `protection.tf` | `aws_shield_protection`, `aws_shield_protection_group`, `aws_shield_protection_health_check_association` |
| `automatic_response.tf` | `aws_shield_application_layer_automatic_response` |
| `drt_access.tf` | `aws_iam_role` and `aws_iam_role_policy_attachment` (the DRT access role), `aws_shield_drt_access_role_arn_association`, `aws_shield_drt_access_log_bucket_association` |
| `proactive_engagement.tf` | `aws_shield_proactive_engagement` |
