shields = {
  protect = { # Key defines the userDefinedString: it is part of the names of the protections, the protection groups and the DRT access role

    # The subscription is created only when enabled is true; leave the key out when the account is subscribed already (for example by an
    # organization-wide subscription), and the module then creates no subscription.
    subscription = {
      enabled = true # Required inside the object: true creates the subscription, false creates nothing
      # auto_renew   = "ENABLED" # Optional: ENABLED or DISABLED
      # skip_destroy = true      # Optional: leave the subscription alone on destroy (it is a one-year commitment AWS refuses to cancel early)
    }

    protections = {
      app-1 = {                                                                      # Key: last part of the derived name "<env>-<userDefinedString>-app-1"
        resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJK" # Required: the resource to protect (a CloudFront distribution here)
        # name       = "custom-protection-name"                                                                      # Optional: replaces the derived name (1 to 128 characters of letters, digits, space, _ . -)
        tags = { workload = "app-1" } # Optional: merged with the module tags
      }
    }

    protection_groups = {
      all-web = {                                 # Key: last part of the derived group id (at most 36 characters of letters, digits and hyphens)
        pattern       = "BY_RESOURCE_TYPE"        # Required, explicit: ALL, ARBITRARY (needs members) or BY_RESOURCE_TYPE (needs resource_type)
        aggregation   = "SUM"                     # Required, explicit: SUM, MEAN or MAX
        resource_type = "CLOUDFRONT_DISTRIBUTION" # Only for BY_RESOURCE_TYPE: CLOUDFRONT_DISTRIBUTION, ROUTE_53_HOSTED_ZONE, ELASTIC_IP_ALLOCATION, CLASSIC_LOAD_BALANCER, APPLICATION_LOAD_BALANCER or GLOBAL_ACCELERATOR
        # members     = ["arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJK"] # Only for ARBITRARY: 1 to 10000 resource ARNs
      }
    }

    # health_check_associations = {
    #   app-1 = {
    #     protection_key   = "app-1"                                                            # Exactly one of protection_key (a key of protections) ...
    #     # protection_id  = "11111111-2222-3333-4444-555555555555"                             # ... or protection_id (the 36-character id of an existing protection)
    #     health_check_arn = "arn:aws:route53:::healthcheck/11111111-2222-3333-4444-555555555555" # Required: the Route 53 health check
    #   }
    # }

    # application_layer_automatic_response = {
    #   app-1 = {
    #     resource_arn = "arn:aws:cloudfront::111111111111:distribution/E1ABCDEFGHIJK" # Required: a CloudFront distribution or an Application Load Balancer
    #     action       = "COUNT"                                                      # Required, explicit: BLOCK or COUNT
    #   }
    # }

    drt_access = { # Access of the AWS DDoS Response Team: exactly one of role (the module creates it) or role_arn (an existing role)
      role = {}    # {} creates the role "<env>-<userDefinedString>-role" that drt.shield.amazonaws.com assumes, with AWSShieldDRTAccessPolicy attached
      # role_arn = "arn:aws:iam::111111111111:role/shield-drt" # Instead of role: an existing role
      log_buckets = ["app-1-waf-logs"] # Optional: S3 buckets (at most 10, by name) the DRT may read
    }

    proactive_engagement = {
      enabled = true # Required inside the object: needs the subscription and drt_access, and a contact with a phone number
      emergency_contacts = [
        {
          email_address = "oncall@example.com" # Required: at most 150 characters
          phone_number  = "+15555550100"       # E.164; needed on at least one contact when enabled
          contact_notes = "Primary on-call"    # Optional: 1 to 1024 characters
        },
      ]
    }
  }
}
