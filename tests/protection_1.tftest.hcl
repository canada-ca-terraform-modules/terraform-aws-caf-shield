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

run "protection_is_created_with_a_derived_name_and_tags" {
  command = plan

  variables {
    shield = {
      protections = {
        app-1 = {
          resource_arn = "arn:aws:elasticloadbalancing:ca-central-1:111111111111:loadbalancer/app/app-1/0123456789abcdef"
          tags         = { workload = "app-1", Name = "from-object" }
        }
      }
    }
  }

  assert {
    condition     = length(aws_shield_protection.this) == 1 && aws_shield_protection.this["app-1"].name == "Dev-shield-app-1"
    error_message = "A protection must be named <env>-<userDefinedString>-<key>"
  }
  assert {
    condition     = aws_shield_protection.this["app-1"].resource_arn == "arn:aws:elasticloadbalancing:ca-central-1:111111111111:loadbalancer/app/app-1/0123456789abcdef"
    error_message = "The protection must guard the given resource ARN"
  }
  assert {
    condition     = aws_shield_protection.this["app-1"].tags == tomap({ environment = "test", workload = "app-1", module = "terraform-aws-caf-shield", Name = "Dev-shield-app-1" })
    error_message = "Tags are the module tags, the entry tags and the module tag, with the Name tag following the naming standard"
  }
}

run "protections_are_absent_without_the_key" {
  command = plan

  variables {
    shield = {}
  }

  assert {
    condition     = length(aws_shield_protection.this) == 0 && length(aws_shield_protection_group.this) == 0
    error_message = "No protection or group without their keys"
  }
}

run "protection_outputs_are_listed_by_key" {
  command = apply

  assert {
    condition     = output.protection_names == { app-1 = "Dev-shield-app-1" } && contains(keys(output.protection_ids), "app-1") && contains(keys(output.protection_arns), "app-1")
    error_message = "The protection outputs must be keyed by the protection key"
  }
}

run "protection_without_a_resource_arn_is_rejected" {
  command = plan

  variables {
    shield = { protections = { app-1 = { name = "App-1" } } }
  }

  expect_failures = [var.shield]
}

run "protection_with_an_arn_is_accepted" {
  command = plan

  variables {
    shield = { protections = { app-1 = { name = "App-1", resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } } }
  }

  assert {
    condition     = aws_shield_protection.this["app-1"].name == "App-1"
    error_message = "The accepting twin must create the protection"
  }
}

run "protection_with_a_resource_that_is_not_an_arn_is_rejected" {
  command = plan

  variables {
    shield = { protections = { app-1 = { resource_arn = "distribution/E1ABCDEFGHIJKL" } } }
  }

  expect_failures = [var.shield]
}

run "protection_with_an_unknown_key_is_rejected" {
  command = plan

  variables {
    shield = { protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL", resource = "x" } } }
  }

  expect_failures = [var.shield]
}

# ---------------------------------------------------------------------------
# protection groups
# ---------------------------------------------------------------------------
run "protection_group_all_is_created" {
  command = plan

  variables {
    shield = {
      protection_groups = {
        everything = { pattern = "ALL", aggregation = "SUM", tags = { scope = "all" } }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_group.this["everything"].protection_group_id == "Dev-shield-everything" && aws_shield_protection_group.this["everything"].pattern == "ALL" && aws_shield_protection_group.this["everything"].aggregation == "SUM"
    error_message = "An ALL group must be created with its derived id, pattern and aggregation"
  }
  assert {
    condition     = aws_shield_protection_group.this["everything"].members == null && aws_shield_protection_group.this["everything"].resource_type == null
    error_message = "An ALL group has no members and no resource_type"
  }
  assert {
    condition     = aws_shield_protection_group.this["everything"].tags["Name"] == "Dev-shield-everything" && aws_shield_protection_group.this["everything"].tags["scope"] == "all"
    error_message = "The group carries the entry tags and a Name tag following its id"
  }
}

run "protection_group_arbitrary_takes_members" {
  command = plan

  variables {
    shield = {
      protection_groups = {
        web = { pattern = "ARBITRARY", aggregation = "MAX", members = ["arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL"] }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_group.this["web"].pattern == "ARBITRARY" && length(aws_shield_protection_group.this["web"].members) == 1 && aws_shield_protection_group.this["web"].aggregation == "MAX"
    error_message = "An ARBITRARY group must carry its members"
  }
}

run "protection_group_by_resource_type_takes_a_resource_type" {
  command = plan

  variables {
    shield = {
      protection_groups = {
        lbs = { pattern = "BY_RESOURCE_TYPE", aggregation = "MEAN", resource_type = "APPLICATION_LOAD_BALANCER" }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_group.this["lbs"].resource_type == "APPLICATION_LOAD_BALANCER" && aws_shield_protection_group.this["lbs"].aggregation == "MEAN"
    error_message = "A BY_RESOURCE_TYPE group must carry its resource type"
  }
}

