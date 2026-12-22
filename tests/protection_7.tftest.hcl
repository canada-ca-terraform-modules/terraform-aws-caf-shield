# Protections, protection groups, health check associations and automatic application layer response: presence and absence of each,
# and the rejections. A rejection run breaks only the rule it names and sits beside an accepting run of the same fixture.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  env               = "Dev"
  userDefinedString = "shield"
  tags              = { environment = "test" }
  shield = {
    protections = {
      app-1 = { resource_arn = "arn:aws:elasticloadbalancing:ca-central-1:111111111111:loadbalancer/app/app-1/0123456789abcdef" }
    }
  }
}

run "health_check_association_with_an_unknown_protection_key_is_rejected" {
  command = plan

  variables {
    shield = {
      protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } }
      health_check_associations = {
        app-2 = { protection_key = "app-2", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  expect_failures = [var.shield]
}

run "health_check_association_with_a_malformed_protection_id_is_rejected" {
  command = plan

  variables {
    shield = {
      health_check_associations = {
        other = { protection_id = "not-an-id", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  expect_failures = [var.shield]
}

run "health_check_association_without_a_health_check_is_rejected" {
  command = plan

  variables {
    shield = {
      health_check_associations = {
        other = { protection_id = "11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  expect_failures = [var.shield]
}

# ---------------------------------------------------------------------------
# automatic application layer response
# ---------------------------------------------------------------------------
run "automatic_response_is_created_with_its_action" {
  command = plan

  variables {
    shield = {
      protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } }
      application_layer_automatic_response = {
        app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL", action = "COUNT", timeouts = { create = "5m" } }
      }
    }
  }

  assert {
    condition     = aws_shield_application_layer_automatic_response.this["app-1"].action == "COUNT" && aws_shield_application_layer_automatic_response.this["app-1"].resource_arn == "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL"
    error_message = "The automatic response must carry its resource ARN and action"
  }
  assert {
    condition     = aws_shield_application_layer_automatic_response.this["app-1"].timeouts.create == "5m"
    error_message = "The timeouts block must reach the automatic response"
  }
}

run "automatic_response_outputs_are_listed_by_key" {
  command = apply

  variables {
    shield = {
      application_layer_automatic_response = {
        app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL", action = "BLOCK" }
      }
    }
  }

  assert {
    condition     = output.application_layer_automatic_response_actions == { app-1 = "BLOCK" } && output.application_layer_automatic_response_resource_arns == { app-1 = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" }
    error_message = "The automatic response outputs must be keyed by the entry key"
  }
}

run "automatic_response_is_absent_without_the_key" {
  command = plan

  assert {
    condition     = length(aws_shield_application_layer_automatic_response.this) == 0
    error_message = "No automatic response without the key"
  }
}

