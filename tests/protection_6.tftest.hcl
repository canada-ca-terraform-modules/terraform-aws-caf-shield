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

run "protection_group_ids_that_collide_after_the_cut_are_rejected" {
  command = plan

  # "Dev-shield-" is 11 characters: the keys differ only after the 36th, so both ids are cut to the same 36 characters.
  variables {
    shield = {
      protection_groups = {
        "${join("", [for i in range(25) : "x"])}1" = { pattern = "ALL", aggregation = "SUM" }
        "${join("", [for i in range(25) : "x"])}2" = { pattern = "ALL", aggregation = "SUM" }
      }
    }
  }

  expect_failures = [aws_shield_protection_group.this]
}

run "protection_group_ids_that_differ_before_the_cut_are_accepted" {
  command = plan

  variables {
    shield = {
      protection_groups = {
        "1${join("", [for i in range(25) : "x"])}" = { pattern = "ALL", aggregation = "SUM" }
        "2${join("", [for i in range(25) : "x"])}" = { pattern = "ALL", aggregation = "SUM" }
      }
    }
  }

  assert {
    condition     = length(aws_shield_protection_group.this) == 2
    error_message = "The accepting twin must create both groups"
  }
}

run "protection_group_outputs_are_listed_by_key" {
  command = apply

  variables {
    shield = { protection_groups = { everything = { pattern = "ALL", aggregation = "SUM" } } }
  }

  assert {
    condition     = output.protection_group_ids == { everything = "Dev-shield-everything" } && contains(keys(output.protection_group_arns), "everything")
    error_message = "The group outputs must be keyed by the group key"
  }
}

# ---------------------------------------------------------------------------
# health check associations
# ---------------------------------------------------------------------------
run "health_check_association_by_protection_key" {
  command = plan

  variables {
    shield = {
      protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } }
      health_check_associations = {
        app-1 = { protection_key = "app-1", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_health_check_association.this["app-1"].health_check_arn == "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555"
    error_message = "The association must carry the health check ARN"
  }
}

run "health_check_association_resolves_the_protection_id" {
  command = apply

  variables {
    shield = {
      protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } }
      health_check_associations = {
        app-1 = { protection_key = "app-1", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_health_check_association.this["app-1"].shield_protection_id == aws_shield_protection.this["app-1"].id
    error_message = "A protection_key must resolve to the id of the protection of the same module"
  }
  assert {
    condition     = contains(keys(output.health_check_association_ids), "app-1")
    error_message = "The association outputs must be keyed by the association key"
  }
}

run "health_check_association_by_literal_protection_id" {
  command = plan

  variables {
    shield = {
      health_check_associations = {
        other = { protection_id = "11111111-2222-3333-4444-555555555555", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  assert {
    condition     = aws_shield_protection_health_check_association.this["other"].shield_protection_id == "11111111-2222-3333-4444-555555555555"
    error_message = "A literal protection_id must reach the association"
  }
}

run "health_check_associations_are_absent_without_the_key" {
  command = plan

  assert {
    condition     = length(aws_shield_protection_health_check_association.this) == 0
    error_message = "No association without the key"
  }
}

run "health_check_association_with_both_a_key_and_an_id_is_rejected" {
  command = plan

  variables {
    shield = {
      protections = { app-1 = { resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJKL" } }
      health_check_associations = {
        app-1 = { protection_key = "app-1", protection_id = "11111111-2222-3333-4444-555555555555", health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  expect_failures = [var.shield]
}

run "health_check_association_with_neither_a_key_nor_an_id_is_rejected" {
  command = plan

  variables {
    shield = {
      health_check_associations = {
        app-1 = { health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" }
      }
    }
  }

  expect_failures = [var.shield]
}

