## Automatic application layer DDoS mitigation of a protected CloudFront distribution or Application Load Balancer: Shield Advanced
## creates, verifies and applies AWS WAF rules in a Shield rule group of the web ACL associated with the resource. The resource needs a
## protection (made here, in `protections`, or already existing) and an associated web ACL; `action` is BLOCK or COUNT, always explicit.
resource "aws_shield_application_layer_automatic_response" "this" {
  for_each = local.application-layer-response

  resource_arn = each.value.resource_arn
  action       = each.value.action

  dynamic "timeouts" {
    for_each = try(each.value.timeouts, null) != null ? { enabled = each.value.timeouts } : {}

    content {
      create = try(timeouts.value.create, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }

  depends_on = [aws_shield_subscription.this, aws_shield_protection.this]
}
