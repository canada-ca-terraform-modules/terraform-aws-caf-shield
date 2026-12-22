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

run "automatic_response_without_an_action_is_rejected" {
  command = plan

  variables {
    shield = { application_layer_automatic_response = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } } }
  }

  expect_failures = [var.shield]
}

run "automatic_response_with_an_action_is_accepted" {
  command = plan

  variables {
    shield = { application_layer_automatic_response = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL", action = "BLOCK" } } }
  }

  assert {
    condition     = length(aws_shield_application_layer_automatic_response.this) == 1
    error_message = "The accepting twin must create the automatic response"
  }
}

run "automatic_response_with_an_unknown_action_is_rejected" {
  command = plan

  variables {
    shield = { application_layer_automatic_response = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL", action = "ALLOW" } } }
  }

  expect_failures = [var.shield]
}
