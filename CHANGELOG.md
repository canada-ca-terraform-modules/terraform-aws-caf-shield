# Changelog

All notable changes to this module are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This file must be updated as part of every change to this module.

## [Unreleased]

### Added

- Initial module: AWS Shield Advanced declared with a single `shield = each.value`, covering every `aws_shield_*` resource
  of aws provider 6.71.0: `aws_shield_subscription`, `aws_shield_protection`, `aws_shield_protection_group`,
  `aws_shield_protection_health_check_association`, `aws_shield_application_layer_automatic_response`,
  `aws_shield_drt_access_role_arn_association`, `aws_shield_drt_access_log_bucket_association` and
  `aws_shield_proactive_engagement`.
- The subscription is created only when `shield.subscription.enabled = true`; without the key the module assumes the account is
  subscribed already and creates none.
- DRT access with either an existing `role_arn` or a role the module creates (trust `drt.shield.amazonaws.com`, the AWS managed
  policy `AWSShieldDRTAccessPolicy` attached by ARN, no policy document of its own), and DRT access to S3 log buckets by name.
- Proactive engagement with preconditions for what AWS requires: the subscription, the DRT access association, at least one
  emergency contact, and a phone number on one of them when it is enabled. The subscription must be in the same object, so
  proactive engagement is not configured for an account subscribed outside the module (documented in the README).
- Explicit choices with no default: the subscription and proactive engagement `enabled`, the protection group `pattern` and
  `aggregation` (with `members` only for `ARBITRARY` and `resource_type` only for `BY_RESOURCE_TYPE`), and the automatic
  application layer response `action`.
- Derived names `<env>-<userDefinedString>-<key>` (protection, protection group) and `<env>-<userDefinedString>-role` (DRT access
  role), cut at the AWS limit of each resource and trimmed of the hyphens a cut can leave; a `name` on an entry replaces them,
  with the case kept and the characters its resource allows.
- Outputs for every resource's id, ARN or name, and `object` (attributes only, no whole resource).
