## Names that are derived follow Documentation/Standards/AWS-Naming-and-Tagging-Suffixes.md: <env>-<userDefinedString>-<key>, letters, digits
## and hyphens, case kept. The standard lists no suffix for a Shield protection or a protection group, so the key of the map entry is the
## last part of the name; the DRT access role takes the IAM Role suffix (role): <env>-<userDefinedString>-role.
##
## AWS limits (AWS Shield Advanced API Reference, no begin/end rule on any of them):
##   protection name      1-128 characters from [ a-zA-Z0-9_.-]
##   protection group id  1-36 characters from [a-zA-Z0-9-], unique
##   IAM role name        1-64 characters from [A-Za-z0-9+=,._@-], case-insensitive uniqueness
## A derived name is cut at the limit and the hyphen the cut (or an empty env) can leave is trimmed. The `name` of an entry (the `name` of
## drt_access.role) replaces the derived one, keeps the whole charset of its resource and is cut at the limit, never trimmed. A name
## that is empty after sanitizing falls back to the derived one.
locals {
  name-regex                = "/[^0-9A-Za-z-]/"
  protection-name-regex     = "/[^0-9A-Za-z _.-]/"
  iam-name-regex            = "/[^0-9A-Za-z+=,._@-]/"
  env-compliant             = replace(var.env, local.name-regex, "")
  name-compliant            = replace(var.userDefinedString, local.name-regex, "")
  base-name                 = "${local.env-compliant}-${local.name-compliant}"
  protection-name-max       = 128
  protection-group-name-max = 36
  role-name-max             = 64

  protection-names = {
    for k, p in local.protections : k => (
      trimspace(substr(replace(try(p.name, null) != null ? p.name : "", local.protection-name-regex, ""), 0, local.protection-name-max)) != ""
      ? trimspace(substr(replace(p.name, local.protection-name-regex, ""), 0, local.protection-name-max))
      : trim(substr("${local.base-name}-${replace(k, local.name-regex, "")}", 0, local.protection-name-max), "-")
    )
  }

  protection-group-names = {
    for k, g in local.protection-groups : k => (
      substr(replace(try(g.name, null) != null ? g.name : "", local.name-regex, ""), 0, local.protection-group-name-max) != ""
      ? substr(replace(g.name, local.name-regex, ""), 0, local.protection-group-name-max)
      : trim(substr("${local.base-name}-${replace(k, local.name-regex, "")}", 0, local.protection-group-name-max), "-")
    )
  }

  # The base is capped so that "<base>-role" fits.
  role-name-custom = substr(replace(try(local.drt-role.name, null) != null ? local.drt-role.name : "", local.iam-name-regex, ""), 0, local.role-name-max)
  role-name        = local.role-name-custom != "" ? local.role-name-custom : trim("${trim(substr(local.base-name, 0, local.role-name-max - 5), "-")}-role", "-")
}
