## Proactive engagement: the Shield Response Team contacts the listed people when a protected resource is under attack. AWS needs an active
## subscription, and for `enabled = true` the DRT access role association and at least one contact with a phone number, which this
## module checks so a plan fails before the API call does. The contacts are always required, enabled or not.
locals {
  emergency-contacts = try(local.proactive-engagement.emergency_contacts, [])
}

resource "aws_shield_proactive_engagement" "this" {
  for_each = local.proactive-engagement != null ? { enabled = true } : {}

  enabled = local.proactive-engagement.enabled

  dynamic "emergency_contact" {
    for_each = local.emergency-contacts

    content {
      email_address = emergency_contact.value.email_address
      phone_number  = try(emergency_contact.value.phone_number, null)
      contact_notes = try(emergency_contact.value.contact_notes, null)
    }
  }

  depends_on = [aws_shield_subscription.this, aws_shield_drt_access_role_arn_association.this]

  lifecycle {
    precondition {
      condition     = try(local.subscription.enabled, false) == true
      error_message = "proactive_engagement needs an active Shield Advanced subscription: set subscription = { enabled = true } in the same shield object."
    }
    precondition {
      condition     = !try(local.proactive-engagement.enabled, false) || local.drt-enabled
      error_message = "proactive_engagement with enabled = true needs the DRT access role association: set drt_access (role_arn, or role to create one)."
    }
    precondition {
      condition     = length(local.emergency-contacts) > 0
      error_message = "proactive_engagement needs at least one emergency_contacts entry (an email address, and a phone number when enabled)."
    }
    precondition {
      condition     = !try(local.proactive-engagement.enabled, false) || anytrue([for c in local.emergency-contacts : try(c.phone_number, null) != null])
      error_message = "proactive_engagement with enabled = true needs at least one emergency contact with a phone_number (AWS requirement)."
    }
  }
}
