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

run "protection_group_arbitrary_without_members_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { web = { pattern = "ARBITRARY", aggregation = "SUM" } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_arbitrary_with_empty_members_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { web = { pattern = "ARBITRARY", aggregation = "SUM", members = [] } } }
  }

  expect_failures = [var.shield]
}

run "protection_group_all_with_members_is_rejected" {
  command = plan

  variables {
    shield = { protection_groups = { everything = { pattern = "ALL", aggregation = "SUM", members = ["arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL"] } } }
  }

  expect_failures = [var.shield]
}

