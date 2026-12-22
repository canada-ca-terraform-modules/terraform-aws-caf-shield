# One run per feature of the subscription, proving both presence (when enabled) and absence (when not). A rejection run breaks only
# the rule it names and sits beside an accepting run of the same fixture.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  env               = "Dev"
  userDefinedString = "shield"
  tags              = { environment = "test" }
  shield            = {}
}

run "nothing_is_created_by_an_empty_shield_object" {
  command = plan

  assert {
    condition     = length(aws_shield_subscription.this) == 0 && length(aws_shield_protection.this) == 0 && length(aws_shield_protection_group.this) == 0
    error_message = "An empty shield object must create no subscription, protection or group"
  }
  assert {
    condition     = length(aws_shield_protection_health_check_association.this) == 0 && length(aws_shield_application_layer_automatic_response.this) == 0
    error_message = "An empty shield object must create no association or automatic response"
  }
  assert {
    condition     = length(aws_iam_role.drt) == 0 && length(aws_shield_drt_access_role_arn_association.this) == 0 && length(aws_shield_drt_access_log_bucket_association.this) == 0 && length(aws_shield_proactive_engagement.this) == 0
    error_message = "An empty shield object must create no DRT access and no proactive engagement"
  }
  assert {
    condition     = output.subscription_id == null && output.drt_role_arn == null && output.proactive_engagement_enabled == null
    error_message = "The single-resource outputs must be null when nothing is configured"
  }
}

run "a_null_shield_object_creates_nothing" {
  command = plan

  variables {
    shield = null
  }

  assert {
    condition     = length(aws_shield_subscription.this) == 0
    error_message = "A null shield object must create nothing"
  }
}

run "subscription_enabled_creates_it" {
  command = apply

  variables {
    shield = { subscription = { enabled = true } }
  }

  assert {
    condition     = length(aws_shield_subscription.this) == 1
    error_message = "subscription.enabled = true must create the subscription"
  }
  assert {
    condition     = output.subscription_id == aws_shield_subscription.this["enabled"].id
    error_message = "The subscription_id output must be the subscription id"
  }
}

run "subscription_disabled_creates_nothing" {
  command = plan

  variables {
    shield = { subscription = { enabled = false } }
  }

  assert {
    condition     = length(aws_shield_subscription.this) == 0
    error_message = "subscription.enabled = false must not create the subscription"
  }
}

run "subscription_arguments_reach_the_resource" {
  command = plan

  variables {
    shield = { subscription = { enabled = true, auto_renew = "DISABLED", skip_destroy = true } }
  }

  assert {
    condition     = aws_shield_subscription.this["enabled"].auto_renew == "DISABLED" && aws_shield_subscription.this["enabled"].skip_destroy == true
    error_message = "auto_renew and skip_destroy must reach the subscription"
  }
}

run "subscription_without_an_explicit_enabled_is_rejected" {
  command = plan

  variables {
    shield = { subscription = { auto_renew = "ENABLED" } }
  }

  expect_failures = [var.shield]
}

run "subscription_with_an_explicit_enabled_is_accepted" {
  command = plan

  variables {
    shield = { subscription = { enabled = true, auto_renew = "ENABLED" } }
  }

  assert {
    condition     = length(aws_shield_subscription.this) == 1
    error_message = "The accepting twin must create the subscription"
  }
}

run "subscription_with_an_unknown_auto_renew_is_rejected" {
  command = plan

  variables {
    shield = { subscription = { enabled = true, auto_renew = "YES" } }
  }

  expect_failures = [var.shield]
}

run "an_unknown_top_level_key_is_rejected" {
  command = plan

  variables {
    shield = { subscription = { enabled = true }, protection = {} }
  }

  expect_failures = [var.shield]
}
