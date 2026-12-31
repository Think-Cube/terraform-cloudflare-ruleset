# The zone's request pipeline: managed WAF rules, custom WAF rules, rate limiting, redirects,
# request and response transforms, cache rules, origin rules and configuration rules.

# The Cloudflare Managed Ruleset needs a Pro plan or higher; look up its ID instead of hard-coding it.
data "cloudflare_rulesets" "zone" {
  zone_id = var.zone_id
}

locals {
  managed_ruleset_id = one([for ruleset in data.cloudflare_rulesets.zone.rulesets : ruleset.id if ruleset.name == "Cloudflare Managed Ruleset"])
}

module "rulesets" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-ruleset.git?ref=v1.0.0"
  source = "../.."

  zone_id = var.zone_id

  rulesets = {
    managed_waf = {
      name  = "Managed WAF"
      phase = "http_request_firewall_managed"
      rules = [{
        ref         = "cloudflare_managed"
        description = "Cloudflare Managed Ruleset"
        expression  = "true"
        action      = "execute"
        action_parameters = {
          id = local.managed_ruleset_id
        }
      }]
    }

    waf = {
      name  = "WAF custom rules"
      phase = "http_request_firewall_custom"
      rules = [
        {
          ref         = "allow_monitoring"
          description = "Let the uptime monitor through the other rules"
          expression  = "ip.src in {192.0.2.10}"
          action      = "skip"
          action_parameters = {
            ruleset = "current"
          }
          logging = {
            enabled = true
          }
        },
        {
          ref         = "admin_from_office"
          description = "Allow the admin area only from the office"
          expression  = "starts_with(http.request.uri.path, \"/admin\") and not ip.src in {198.51.100.0/24}"
          action      = "block"
        },
        {
          ref         = "challenge_unexpected_countries"
          description = "Challenge countries the site has no customers in"
          expression  = "ip.src.country in {\"KP\" \"IR\"}"
          action      = "managed_challenge"
        },
      ]
    }

    ratelimit = {
      name  = "Rate limits"
      phase = "http_ratelimit"
      rules = [{
        ref         = "login"
        description = "Slow down password guessing"
        expression  = "http.request.uri.path eq \"/login\" and http.request.method eq \"POST\""
        action      = "block"
        ratelimit = {
          characteristics     = ["ip.src", "cf.colo.id"]
          period              = 60
          requests_per_period = 10
          mitigation_timeout  = 600
        }
      }]
    }

    redirects = {
      name  = "Redirects"
      phase = "http_request_dynamic_redirect"
      rules = [{
        ref         = "old_blog"
        description = "Move the old blog to the new path"
        expression  = "starts_with(http.request.uri.path, \"/blog/\")"
        action      = "redirect"
        action_parameters = {
          from_value = {
            status_code           = 301
            preserve_query_string = true
            target_url = {
              expression = "regex_replace(http.request.uri.path, \"^/blog/\", \"/articles/\")"
            }
          }
        }
      }]
    }

    request_transforms = {
      name  = "URL rewrites"
      phase = "http_request_transform"
      rules = [{
        ref         = "api_version"
        description = "Serve /api from the versioned path on the origin"
        expression  = "starts_with(http.request.uri.path, \"/api/\")"
        action      = "rewrite"
        action_parameters = {
          uri = {
            path = {
              expression = "concat(\"/v2\", http.request.uri.path)"
            }
          }
        }
      }]
    }

    response_headers = {
      name  = "Security headers"
      phase = "http_response_headers_transform"
      rules = [{
        ref         = "security_headers"
        description = "Security headers on every response"
        expression  = "true"
        action      = "rewrite"
        action_parameters = {
          headers = {
            "X-Frame-Options"        = { operation = "set", value = "DENY" }
            "X-Content-Type-Options" = { operation = "set", value = "nosniff" }
            "Referrer-Policy"        = { operation = "set", value = "strict-origin-when-cross-origin" }
            "Server"                 = { operation = "remove" }
          }
        }
      }]
    }

    cache = {
      name  = "Cache rules"
      phase = "http_request_cache_settings"
      rules = [
        {
          ref         = "static_assets"
          description = "Cache static assets for a day"
          expression  = "http.request.uri.path.extension in {\"css\" \"js\" \"png\" \"svg\" \"woff2\"}"
          action      = "set_cache_settings"
          action_parameters = {
            cache = true
            edge_ttl = {
              mode    = "override_origin"
              default = 86400
            }
            browser_ttl = {
              mode    = "override_origin"
              default = 3600
            }
          }
        },
        {
          ref         = "no_cache_api"
          description = "Never cache the API"
          expression  = "starts_with(http.request.uri.path, \"/api/\")"
          action      = "set_cache_settings"
          action_parameters = {
            cache = false
          }
        },
      ]
    }

    origin = {
      name  = "Origin rules"
      phase = "http_request_origin"
      rules = [{
        ref         = "api_origin"
        description = "Send the API to its own origin"
        expression  = "starts_with(http.request.uri.path, \"/api/\")"
        action      = "route"
        action_parameters = {
          host_header = "api-origin.example.com"
          origin = {
            host = "api-origin.example.com"
          }
        }
      }]
    }

    config = {
      name  = "Configuration rules"
      phase = "http_config_settings"
      rules = [{
        ref         = "strict_tls_for_api"
        description = "Strict TLS to the origin for the API"
        expression  = "starts_with(http.request.uri.path, \"/api/\")"
        action      = "set_config"
        action_parameters = {
          ssl = "strict"
        }
      }]
    }
  }
}
