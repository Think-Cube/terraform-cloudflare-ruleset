mock_provider "cloudflare" {}

variables {
  zone_id = "0123456789abcdef0123456789abcdef"
}

run "no_rulesets" {
  command = plan

  assert {
    condition     = length(cloudflare_ruleset.this) == 0
    error_message = "No ruleset may be created by default."
  }
}

run "zone_rulesets" {
  command = plan

  variables {
    rulesets = {
      waf = {
        name  = "WAF custom rules"
        phase = "http_request_firewall_custom"
        rules = [
          {
            ref         = "block_admin"
            description = "Block the admin area outside the office"
            expression  = "starts_with(http.request.uri.path, \"/wp-admin\") and not ip.src in {192.0.2.0/24}"
            action      = "block"
          },
          {
            ref         = "challenge_bots"
            description = "Challenge likely bots"
            expression  = "cf.bot_management.score lt 30"
            action      = "managed_challenge"
            enabled     = false
          },
        ]
      }
      ratelimit = {
        name  = "Rate limits"
        phase = "http_ratelimit"
        rules = [{
          ref        = "login"
          expression = "http.request.uri.path eq \"/login\""
          action     = "block"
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
          ref        = "www_to_apex"
          expression = "http.host eq \"www.example.com\""
          action     = "redirect"
          action_parameters = {
            from_value = {
              status_code           = 301
              preserve_query_string = true
              target_url = {
                expression = "concat(\"https://example.com\", http.request.uri.path)"
              }
            }
          }
        }]
      }
      headers = {
        name  = "Security headers"
        phase = "http_response_headers_transform"
        rules = [{
          ref        = "security_headers"
          expression = "true"
          action     = "rewrite"
          action_parameters = {
            headers = {
              "X-Frame-Options"        = { operation = "set", value = "DENY" }
              "Referrer-Policy"        = { operation = "set", value = "strict-origin-when-cross-origin" }
              "X-Content-Type-Options" = { operation = "set", value = "nosniff" }
              "Server"                 = { operation = "remove" }
            }
          }
        }]
      }
      cache = {
        name  = "Cache rules"
        phase = "http_request_cache_settings"
        rules = [{
          ref        = "static_assets"
          expression = "http.request.uri.path.extension in {\"css\" \"js\" \"png\" \"svg\"}"
          action     = "set_cache_settings"
          action_parameters = {
            cache = true
            edge_ttl = {
              mode    = "override_origin"
              default = 86400
            }
          }
        }]
      }
    }
  }

  assert {
    condition     = length(cloudflare_ruleset.this) == 5
    error_message = "Every ruleset must be created."
  }

  assert {
    condition     = alltrue([for ruleset in cloudflare_ruleset.this : ruleset.kind == "zone" && ruleset.zone_id == var.zone_id && ruleset.account_id == null])
    error_message = "Zone rulesets must be zone entry points."
  }

  assert {
    condition     = cloudflare_ruleset.this["waf"].rules[0].action == "block" && cloudflare_ruleset.this["waf"].rules[1].enabled == false
    error_message = "Rules must keep their order and arguments."
  }

  assert {
    condition     = cloudflare_ruleset.this["ratelimit"].rules[0].ratelimit.requests_per_period == 10
    error_message = "Rate limit settings must be passed through."
  }

  assert {
    condition     = cloudflare_ruleset.this["redirects"].rules[0].action_parameters.from_value.status_code == 301
    error_message = "Redirect parameters must be passed through."
  }

  assert {
    condition     = cloudflare_ruleset.this["headers"].rules[0].action_parameters.headers["Server"].operation == "remove"
    error_message = "Header transforms must be passed through."
  }

  assert {
    condition     = cloudflare_ruleset.this["cache"].rules[0].action_parameters.edge_ttl.default == 86400
    error_message = "Cache settings must be passed through."
  }

  assert {
    condition     = output.rule_ids["waf"] != null && length(output.rule_ids["waf"]) == 2
    error_message = "rule_ids must list the rules that set a ref."
  }
}

run "account_entry_point" {
  command = plan

  variables {
    zone_id    = null
    account_id = "fedcba9876543210fedcba9876543210"
    rulesets = {
      shared = {
        name  = "Shared WAF rules"
        phase = "http_request_firewall_custom"
        kind  = "custom"
        rules = [{ expression = "http.request.uri.path contains \"/.env\"", action = "block" }]
      }
      entry = {
        name  = "Account WAF entry point"
        phase = "http_request_firewall_managed"
        rules = [{ expression = "true", action = "log" }]
      }
    }
  }

  assert {
    condition     = cloudflare_ruleset.this["entry"].kind == "root" && cloudflare_ruleset.this["shared"].kind == "custom"
    error_message = "Account rulesets must default to the root entry point and keep an explicit kind."
  }

  assert {
    condition     = cloudflare_ruleset.this["entry"].account_id == "fedcba9876543210fedcba9876543210" && cloudflare_ruleset.this["entry"].zone_id == null
    error_message = "Account rulesets must belong to the account."
  }
}

run "neither_scope" {
  command = plan

  variables {
    zone_id = null
  }

  expect_failures = [var.account_id]
}

run "both_scopes" {
  command = plan

  variables {
    account_id = "fedcba9876543210fedcba9876543210"
  }

  expect_failures = [var.account_id]
}

run "invalid_phase" {
  command = plan

  variables {
    rulesets = {
      bad = { name = "Bad", phase = "http_request_firewall", rules = [] }
    }
  }

  expect_failures = [var.rulesets]
}

run "two_entry_points_for_a_phase" {
  command = plan

  variables {
    rulesets = {
      one = { name = "One", phase = "http_request_firewall_custom", rules = [{ expression = "true", action = "log" }] }
      two = { name = "Two", phase = "http_request_firewall_custom", rules = [{ expression = "true", action = "log" }] }
    }
  }

  expect_failures = [var.rulesets]
}

run "invalid_action" {
  command = plan

  variables {
    rulesets = {
      bad = { name = "Bad", phase = "http_request_firewall_custom", rules = [{ expression = "true", action = "deny" }] }
    }
  }

  expect_failures = [var.rulesets]
}

run "empty_expression" {
  command = plan

  variables {
    rulesets = {
      bad = { name = "Bad", phase = "http_request_firewall_custom", rules = [{ expression = " ", action = "block" }] }
    }
  }

  expect_failures = [var.rulesets]
}

run "duplicate_refs" {
  command = plan

  variables {
    rulesets = {
      bad = {
        name  = "Bad"
        phase = "http_request_firewall_custom"
        rules = [
          { ref = "same", expression = "true", action = "log" },
          { ref = "same", expression = "true", action = "block" },
        ]
      }
    }
  }

  expect_failures = [var.rulesets]
}
