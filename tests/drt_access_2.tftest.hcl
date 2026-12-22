# DRT access: the role the module creates or an existing one, the association (which needs the subscription), and the log bucket
# associations. A rejection run breaks only the rule it names and sits beside an accepting run of the same fixture.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/shield-drt" }
  }
}

variables {
  env               = "Dev"
  userDefinedString = "shield"
  tags              = { environment = "test" }
  shield = {
    subscription = { enabled = true }
    drt_access   = { role = {} }
  }
}

run "drt_access_with_an_unknown_key_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, bucket = "g3cg-edge-logs" } }
  }

  expect_failures = [var.shield]
}

run "drt_role_with_an_unknown_key_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = { policy = "x" } } }
  }

  expect_failures = [var.shield]
}

run "drt_log_bucket_with_an_invalid_name_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, log_buckets = ["Not_A_Bucket"] } }
  }

  expect_failures = [var.shield]
}

