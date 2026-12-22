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

run "protection_group_without_a_pattern_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { all = { aggregation = "SUM" } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_with_a_pattern_is_accepted" {
  command = plan

  variables {
    shield = { protection_groups = { all = { pattern = "ALL", aggregation = "SUM" } } }
  }

  assert {
    condition     = length(aws_shield_protection_group.this) == 1
    error_message = "The accepting twin must create the group"
  }
}

run "protection_group_with_an_unknown_pattern_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { all = { pattern = "EVERYTHING", aggregation = "SUM" } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_without_an_aggregation_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { all = { pattern = "ALL" } } }
  }

  expect_failures = [var.shield]
}

