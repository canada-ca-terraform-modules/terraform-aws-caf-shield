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

run "drt_log_buckets_with_a_repeated_name_are_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, log_buckets = ["g3cg-edge-logs", "g3cg-edge-logs"] } }
  }

  expect_failures = [var.shield]
}

run "drt_log_buckets_up_to_ten_are_accepted" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, log_buckets = [for i in range(10) : "g3cg-logs-${i}"] } }
  }

  assert {
    condition     = length(aws_shield_drt_access_log_bucket_association.this) == 10
    error_message = "Ten log buckets are the AWS limit and must be accepted"
  }
}

run "drt_log_buckets_above_ten_are_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, log_buckets = [for i in range(11) : "g3cg-logs-${i}"] } }
  }

  expect_failures = [var.shield]
}
