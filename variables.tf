variable "tags" {
  description = "Tags applied to the protections, the protection groups and the DRT access role (merged with the tags of each entry)"
  type        = map(string)
  default     = {}
}

variable "env" {
  description = "(Required) env value used in name generation"
  type        = string
}

variable "userDefinedString" {
  description = "(Required) UserDefinedString part of the names of the protections, protection groups and DRT access role"
  type        = string
}

variable "shield" {
  description = "(Required) Object describing the Shield Advanced subscription, protections, protection groups, health check associations, automatic application layer response, DRT access and proactive engagement (see TFVars Parameters in the README). The optional `name` key of a protection, a protection group and of drt_access.role overrides the auto-derived \"<env>-<userDefinedString>-<key>\" (\"<env>-<userDefinedString>-role\") name."
  type        = any
  default     = {}

  validation {
    condition     = var.shield == null || try(length(setsubtract(keys(var.shield), ["subscription", "protections", "protection_groups", "health_check_associations", "application_layer_automatic_response", "drt_access", "proactive_engagement"])) == 0, false)
    error_message = "shield must be an object whose keys are among subscription, protections, protection_groups, health_check_associations, application_layer_automatic_response, drt_access and proactive_engagement."
  }

  validation {
    condition = alltrue([
      for s in [try(var.shield.subscription, null)] :
      try(length(setsubtract(keys(s), ["enabled", "auto_renew", "skip_destroy"])) == 0, false) &&
      (try(s.enabled, null) == true || try(s.enabled, null) == false) &&
      (try(s.auto_renew, null) == null || contains(["ENABLED", "DISABLED"], try(s.auto_renew, ""))) &&
      (try(s.skip_destroy, null) == null || try(s.skip_destroy, null) == true || try(s.skip_destroy, null) == false)
      if s != null
    ])
    error_message = "shield.subscription must be an object with enabled = true or false (explicit: the subscription is created only when true), and optionally auto_renew (ENABLED or DISABLED) and skip_destroy (bool)."
  }

  validation {
    condition = alltrue([
      for k, p in try(var.shield.protections, {}) :
      try(length(setsubtract(keys(p), ["name", "resource_arn", "tags"])) == 0, false) &&
      try(can(regex("^arn:aws", p.resource_arn)) && length(p.resource_arn) <= 2048, false)
    ])
    error_message = "Every shield.protections entry must be an object with a resource_arn (an ARN, at most 2048 characters) and optionally name and tags; no other key."
  }

  validation {
    condition = alltrue([
      for k, g in try(var.shield.protection_groups, {}) :
      try(length(setsubtract(keys(g), ["name", "pattern", "aggregation", "members", "resource_type", "tags"])) == 0, false) &&
      contains(["ALL", "ARBITRARY", "BY_RESOURCE_TYPE"], try(g.pattern, "")) &&
      contains(["SUM", "MEAN", "MAX"], try(g.aggregation, ""))
    ])
    error_message = "Every shield.protection_groups entry must be an object with an explicit pattern (ALL, ARBITRARY or BY_RESOURCE_TYPE) and aggregation (SUM, MEAN or MAX), and optionally name, members, resource_type and tags; no other key."
  }

  validation {
    condition = alltrue([
      for k, g in try(var.shield.protection_groups, {}) :
      try(g.pattern, "") == "ARBITRARY"
      ? try(length(g.members) > 0 && length(g.members) <= 10000 && alltrue([for m in g.members : can(regex("^arn:aws", m)) && length(m) <= 2048]), false)
      : try(g.members, null) == null
    ])
    error_message = "A shield.protection_groups entry needs members (1 to 10000 resource ARNs) when its pattern is ARBITRARY, and must not set members for ALL or BY_RESOURCE_TYPE."
  }

  validation {
    condition = alltrue([
      for k, g in try(var.shield.protection_groups, {}) :
      try(g.pattern, "") == "BY_RESOURCE_TYPE"
      ? contains(["CLOUDFRONT_DISTRIBUTION", "ROUTE_53_HOSTED_ZONE", "ELASTIC_IP_ALLOCATION", "CLASSIC_LOAD_BALANCER", "APPLICATION_LOAD_BALANCER", "GLOBAL_ACCELERATOR"], try(g.resource_type, ""))
      : try(g.resource_type, null) == null
    ])
    error_message = "A shield.protection_groups entry needs resource_type (CLOUDFRONT_DISTRIBUTION, ROUTE_53_HOSTED_ZONE, ELASTIC_IP_ALLOCATION, CLASSIC_LOAD_BALANCER, APPLICATION_LOAD_BALANCER or GLOBAL_ACCELERATOR) when its pattern is BY_RESOURCE_TYPE, and must not set it for ALL or ARBITRARY."
  }

  validation {
    condition = alltrue([
      for k, a in try(var.shield.health_check_associations, {}) :
      try(length(setsubtract(keys(a), ["protection_key", "protection_id", "health_check_arn"])) == 0, false) &&
      try(can(regex("^arn:aws", a.health_check_arn)), false) &&
      (try(a.protection_key, null) != null) != (try(a.protection_id, null) != null) &&
      (try(a.protection_key, null) == null || contains(keys(try(var.shield.protections, {})), try(a.protection_key, ""))) &&
      (try(a.protection_id, null) == null || can(regex("^[a-zA-Z0-9-]{36}$", a.protection_id)))
    ])
    error_message = "Every shield.health_check_associations entry needs a health_check_arn and exactly one of protection_key (a key of shield.protections) or protection_id (the 36-character id of an existing protection)."
  }

  validation {
    condition = alltrue([
      for k, a in try(var.shield.application_layer_automatic_response, {}) :
      try(length(setsubtract(keys(a), ["resource_arn", "action", "timeouts"])) == 0, false) &&
      try(can(regex("^arn:aws", a.resource_arn)), false) &&
      contains(["BLOCK", "COUNT"], try(a.action, ""))
    ])
    error_message = "Every shield.application_layer_automatic_response entry needs a resource_arn (a CloudFront distribution or an Application Load Balancer) and an explicit action (BLOCK or COUNT), and optionally timeouts; no other key."
  }

  validation {
    condition = alltrue([
      for d in [try(var.shield.drt_access, null)] :
      try(length(setsubtract(keys(d), ["role_arn", "role", "log_buckets", "timeouts", "log_bucket_timeouts"])) == 0, false) &&
      (try(d.role_arn, null) != null) != (try(d.role, null) != null)
      if d != null
    ])
    error_message = "shield.drt_access needs exactly one of role_arn (an existing role) or role (an object, {} for the defaults: the module creates the role), and optionally log_buckets, timeouts and log_bucket_timeouts; no other key."
  }

  validation {
    condition = alltrue([
      for d in [try(var.shield.drt_access, null)] :
      try(d.role_arn, null) == null || can(regex("^arn:aws:iam::[0-9]{12}:role/?[a-zA-Z0-9_+=,.@/-]+$", d.role_arn))
      if d != null
    ])
    error_message = "shield.drt_access.role_arn must be the ARN of an IAM role (arn:aws:iam::<account id>:role/<name>)."
  }

  validation {
    condition = alltrue([
      for d in [try(var.shield.drt_access, null)] :
      try(d.role, null) == null || try(length(setsubtract(keys(d.role), ["name", "description", "path", "max_session_duration", "permissions_boundary", "tags"])) == 0, false)
      if d != null
    ])
    error_message = "shield.drt_access.role must be an object with the optional keys name, description, path, max_session_duration, permissions_boundary and tags; no other key."
  }

  validation {
    condition = alltrue([
      for d in [try(var.shield.drt_access, null)] :
      try(d.log_buckets, null) == null || try(length(d.log_buckets) <= 10 && length(distinct(d.log_buckets)) == length(d.log_buckets) && alltrue([for b in d.log_buckets : can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", b)) && !can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+$", b))]), false)
      if d != null
    ])
    error_message = "shield.drt_access.log_buckets must be a list of at most 10 distinct S3 bucket names (3 to 63 characters of lowercase letters, digits, dots and hyphens, not an IP address)."
  }

  validation {
    condition = alltrue([
      for e in [try(var.shield.proactive_engagement, null)] :
      try(length(setsubtract(keys(e), ["enabled", "emergency_contacts"])) == 0, false) &&
      (try(e.enabled, null) == true || try(e.enabled, null) == false)
      if e != null
    ])
    error_message = "shield.proactive_engagement must be an object with enabled = true or false (explicit) and emergency_contacts; no other key."
  }

  validation {
    condition = alltrue([
      for e in [try(var.shield.proactive_engagement, null)] :
      try(
        length(e.emergency_contacts) <= 10 && alltrue([
          for c in e.emergency_contacts :
          length(setsubtract(keys(c), ["email_address", "phone_number", "contact_notes"])) == 0 &&
          can(regex("^\\S+@\\S+\\.\\S+$", c.email_address)) && length(c.email_address) <= 150 &&
          (try(c.phone_number, null) == null || can(regex("^\\+[1-9][0-9]{1,14}$", c.phone_number))) &&
          (try(c.contact_notes, null) == null || (length(c.contact_notes) >= 1 && length(c.contact_notes) <= 1024 && can(regex("^[\\w\\s.,:/()+@-]*$", c.contact_notes))))
        ]),
        false
      )
      if e != null && try(e.emergency_contacts, null) != null
    ])
    error_message = "shield.proactive_engagement.emergency_contacts must be a list of at most 10 objects with an email_address (at most 150 characters) and optionally a phone_number (E.164: + and 2 to 15 digits) and contact_notes (1 to 1024 characters from letters, digits, spaces and . , : / ( ) + @ -)."
  }
}
