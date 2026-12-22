terraform {
  required_version = ">= 1.9"
}

variable "shields" {
  description = "Shield Advanced configurations to deploy, keyed by name"
  type        = any
  default     = {}
}

module "shield" {
  source   = "github.com/canada-ca-terraform-modules/terraform-aws-caf-shield.git?ref=v1.0.0"
  for_each = var.shields

  userDefinedString = each.key
  env               = var.env
  shield            = each.value
  tags              = var.tags
}
