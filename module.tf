## The Shield Advanced subscription, and the configuration the other files read. The subscription is created only when
## `shield.subscription.enabled = true`; without it the module assumes the account is subscribed already (a subscription made outside this
## module) and creates no subscription. The resources that need a subscription wait
## on it with depends_on, which is a no-op when the module does not make it. Proactive engagement is the exception: it is configured only
## with the subscription in the same object (proactive_engagement.tf).
## A subscription is a one-year commitment: destroying it asks AWS to cancel it, which AWS refuses during the commitment period,
## and `skip_destroy = true` leaves the subscription alone on destroy.
locals {
  # The defaults are overlaid with the keys the caller set; a key set to null is the default. Values are read as they are (no try or lookup
  # over the whole map), so an ARN known only after the apply keeps the keys of every map known.
  cfg = merge(
    {
      subscription                         = null
      protections                          = {}
      protection_groups                    = {}
      health_check_associations            = {}
      application_layer_automatic_response = {}
      drt_access                           = null
      proactive_engagement                 = null
    },
    { for k, v in merge({}, var.shield) : k => v if v != null }
  )

  subscription               = local.cfg.subscription
  protections                = local.cfg.protections
  protection-groups          = local.cfg.protection_groups
  health-check-associations  = local.cfg.health_check_associations
  application-layer-response = local.cfg.application_layer_automatic_response
  drt-access                 = local.cfg.drt_access
  proactive-engagement       = local.cfg.proactive_engagement
}

resource "aws_shield_subscription" "this" {
  for_each = try(local.subscription.enabled, false) == true ? { enabled = true } : {}

  auto_renew   = try(local.subscription.auto_renew, null)
  skip_destroy = try(local.subscription.skip_destroy, null)
}
