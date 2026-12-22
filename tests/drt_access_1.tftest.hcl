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

run "drt_access_creates_the_role_its_policy_attachment_and_the_association" {
  command = plan

  assert {
    condition     = aws_iam_role.drt["enabled"].name == "Dev-shield-role"
    error_message = "The DRT access role must be named <env>-<userDefinedString>-role"
  }
  assert {
    condition     = jsondecode(aws_iam_role.drt["enabled"].assume_role_policy) == { Version = "2012-10-17", Statement = [{ Effect = "Allow", Principal = { Service = "drt.shield.amazonaws.com" }, Action = "sts:AssumeRole" }] }
    error_message = "The role must trust drt.shield.amazonaws.com only"
  }
  assert {
    condition     = aws_iam_role_policy_attachment.drt["enabled"].policy_arn == "arn:aws:iam::aws:policy/service-role/AWSShieldDRTAccessPolicy"
    error_message = "The role must carry the AWS managed policy AWSShieldDRTAccessPolicy by ARN"
  }
  assert {
    condition     = length(aws_shield_drt_access_role_arn_association.this) == 1 && length(aws_shield_drt_access_log_bucket_association.this) == 0
    error_message = "The association exists and no log bucket association without log_buckets"
  }
  assert {
    condition     = aws_iam_role.drt["enabled"].tags == tomap({ environment = "test", module = "terraform-aws-caf-shield", Name = "Dev-shield-role" })
    error_message = "The role carries the module tags, the module tag and a Name tag following the role name"
  }
}

run "drt_role_documents_have_no_wildcard_action_or_resource" {
  command = plan

  variables {
    shield = {
      drt_access = { role = { permissions_boundary = "arn:aws:iam::111111111111:policy/boundary" } }
    }
  }

  assert {
    condition = alltrue(flatten([
      for s in jsondecode(aws_iam_role.drt["enabled"].assume_role_policy).Statement : [
        for v in concat(tolist(try(tolist(s.Action), [s.Action])), tolist(try(tolist(s.Resource), [try(s.Resource, "none")]))) : !strcontains(v, "*")
      ]
    ]))
    error_message = "No action or resource of any IAM policy document the module renders may hold a wildcard"
  }
  assert {
    condition     = aws_iam_role.drt["enabled"].permissions_boundary == "arn:aws:iam::111111111111:policy/boundary"
    error_message = "A permissions boundary must reach the role"
  }
}

run "drt_role_arguments_reach_the_role" {
  command = plan

  variables {
    shield = {
      drt_access = {
        role = {
          description          = "Access of the DDoS response team"
          path                 = "/security/"
          max_session_duration = 7200
          tags                 = { owner = "security", Name = "from-object" }
        }
      }
    }
  }

  assert {
    condition     = aws_iam_role.drt["enabled"].description == "Access of the DDoS response team" && aws_iam_role.drt["enabled"].path == "/security/" && aws_iam_role.drt["enabled"].max_session_duration == 7200
    error_message = "description, path and max_session_duration must reach the role"
  }
  assert {
    condition     = aws_iam_role.drt["enabled"].tags == tomap({ environment = "test", owner = "security", module = "terraform-aws-caf-shield", Name = "Dev-shield-role" })
    error_message = "The Name tag follows the naming standard, not the object tags"
  }
}

run "drt_association_uses_the_created_role" {
  command = apply

  assert {
    condition     = aws_shield_drt_access_role_arn_association.this["enabled"].role_arn == aws_iam_role.drt["enabled"].arn && output.drt_role_arn == aws_iam_role.drt["enabled"].arn
    error_message = "The association and the drt_role_arn output must use the created role"
  }
  assert {
    condition     = output.drt_role_name == "Dev-shield-role" && output.drt_role_association_id == aws_shield_drt_access_role_arn_association.this["enabled"].id
    error_message = "The role name and the association id outputs must be those of the resources"
  }
}

run "drt_access_takes_an_existing_role_arn" {
  command = plan

  variables {
    shield = {
      subscription = { enabled = true }
      drt_access   = { role_arn = "arn:aws:iam::111111111111:role/existing-drt-role" }
    }
  }

  assert {
    condition     = length(aws_iam_role.drt) == 0 && length(aws_iam_role_policy_attachment.drt) == 0
    error_message = "An existing role_arn must create no role and no attachment"
  }
  assert {
    condition     = aws_shield_drt_access_role_arn_association.this["enabled"].role_arn == "arn:aws:iam::111111111111:role/existing-drt-role" && output.drt_role_name == null
    error_message = "The association must use the given role ARN"
  }
}

run "drt_access_is_absent_without_the_key" {
  command = plan

  variables {
    shield = { subscription = { enabled = true } }
  }

  assert {
    condition     = length(aws_iam_role.drt) == 0 && length(aws_shield_drt_access_role_arn_association.this) == 0 && length(aws_shield_drt_access_log_bucket_association.this) == 0
    error_message = "No role, association or log bucket association without drt_access"
  }
}

run "drt_access_without_a_subscription_of_this_module_still_associates_the_role" {
  command = plan

  variables {
    shield = { drt_access = { role = {} } }
  }

  assert {
    condition     = length(aws_shield_subscription.this) == 0 && length(aws_shield_drt_access_role_arn_association.this) == 1
    error_message = "A subscription made elsewhere is allowed: the association is created and waits on the subscription only when the module makes it"
  }
}

run "drt_log_buckets_are_associated_by_name" {
  command = apply

  variables {
    shield = {
      subscription = { enabled = true }
      drt_access = {
        role                = {}
        log_buckets         = ["g3cg-edge-logs", "g3cg-waf-logs"]
        log_bucket_timeouts = { create = "5m" }
      }
    }
  }

  assert {
    condition     = length(aws_shield_drt_access_log_bucket_association.this) == 2 && aws_shield_drt_access_log_bucket_association.this["g3cg-edge-logs"].log_bucket == "g3cg-edge-logs"
    error_message = "Each log bucket must have its association, keyed by its name"
  }
  assert {
    condition     = aws_shield_drt_access_log_bucket_association.this["g3cg-waf-logs"].role_arn_association_id == aws_shield_drt_access_role_arn_association.this["enabled"].id
    error_message = "A log bucket association must use the role association"
  }
  assert {
    condition     = sort(keys(output.drt_log_bucket_association_ids)) == tolist(["g3cg-edge-logs", "g3cg-waf-logs"])
    error_message = "The log bucket association outputs must be keyed by bucket name"
  }
}

run "drt_access_with_both_a_role_arn_and_a_role_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role = {}, role_arn = "arn:aws:iam::111111111111:role/existing-drt-role" } }
  }

  expect_failures = [var.shield]
}

run "drt_access_with_neither_a_role_arn_nor_a_role_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { log_buckets = ["g3cg-edge-logs"] } }
  }

  expect_failures = [var.shield]
}

run "drt_access_with_a_role_arn_is_accepted" {
  command = plan

  variables {
    shield = { drt_access = { role_arn = "arn:aws:iam::111111111111:role/existing-drt-role", log_buckets = ["g3cg-edge-logs"] } }
  }

  assert {
    condition     = length(aws_shield_drt_access_role_arn_association.this) == 1 && length(aws_shield_drt_access_log_bucket_association.this) == 1
    error_message = "The accepting twin must create the association and the log bucket association"
  }
}

run "drt_access_with_a_role_arn_that_is_not_a_role_is_rejected" {
  command = plan

  variables {
    shield = { drt_access = { role_arn = "arn:aws:iam::111111111111:policy/not-a-role" } }
  }

  expect_failures = [var.shield]
}

