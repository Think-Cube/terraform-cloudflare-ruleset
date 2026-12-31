# Security headers on every response, www redirected to the apex, and secrets files blocked.
module "rulesets" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-ruleset.git?ref=v1.0.0"
  source = "../.."

  zone_id = var.zone_id

  rulesets = {
    headers = {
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
            "Permissions-Policy"     = { operation = "set", value = "camera=(), microphone=(), geolocation=()" }
          }
        }
      }]
    }

    redirects = {
      name  = "Redirects"
      phase = "http_request_dynamic_redirect"
      rules = [{
        ref         = "www_to_apex"
        description = "Redirect www to the apex"
        expression  = "http.host eq \"www.example.com\""
        action      = "redirect"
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

    waf = {
      name  = "WAF custom rules"
      phase = "http_request_firewall_custom"
      rules = [{
        ref         = "block_secrets"
        description = "Block requests for files that hold secrets"
        expression  = "http.request.uri.path contains \"/.env\" or http.request.uri.path contains \"/.git/\""
        action      = "block"
      }]
    }
  }
}
