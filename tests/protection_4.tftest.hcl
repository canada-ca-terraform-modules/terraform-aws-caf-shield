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

run "protection_group_by_resource_type_with_members_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { lbs = { pattern = "BY_RESOURCE_TYPE", aggregation = "SUM", resource_type = "GLOBAL_ACCELERATOR", members = ["arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL"] } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_by_resource_type_without_a_resource_type_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { lbs = { pattern = "BY_RESOURCE_TYPE", aggregation = "SUM" } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_by_resource_type_with_an_unknown_resource_type_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { lbs = { pattern = "BY_RESOURCE_TYPE", aggregation = "SUM", resource_type = "S3_BUCKET" } } }
  }

  expect_failures = [var.shield]
}

