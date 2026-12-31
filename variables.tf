variable "zone_id" {
  description = "ID of the zone the rulesets belong to. Set either `zone_id` or `account_id`."
  type        = string
  default     = null

  validation {
    condition     = var.zone_id == null || can(regex("^[0-9a-f]{32}$", var.zone_id))
    error_message = "zone_id must be a 32-character Cloudflare zone ID."
  }
}

variable "account_id" {
  description = "ID of the account the rulesets belong to, for account-level rulesets on Enterprise plans. Set either `zone_id` or `account_id`."
  type        = string
  default     = null

  validation {
    condition     = var.account_id == null || can(regex("^[0-9a-f]{32}$", var.account_id))
    error_message = "account_id must be a 32-character Cloudflare account ID."
  }

  validation {
    condition     = (var.zone_id == null) != (var.account_id == null)
    error_message = "Set exactly one of zone_id and account_id."
  }
}

variable "rulesets" {
  description = <<-EOT
    Rulesets, keyed by any name that stays stable:
    - `name`, `description`: shown in the dashboard.
    - `phase`: where the rules run, such as `http_request_firewall_custom` for WAF custom rules, `http_ratelimit`, `http_request_dynamic_redirect`, `http_request_transform`, `http_response_headers_transform`, `http_request_cache_settings`, `http_request_origin` or `http_config_settings`.
    - `kind`: `zone` or `root` for the phase's entry point, which is what runs; `custom` for a ruleset that an entry point executes. Defaults to the entry point of the scope.
    - `rules`: the rules in order, with every argument of the provider: `expression`, `action`, `action_parameters`, `ratelimit`, `logging`, `exposed_credential_check`, `description`, `enabled` and `ref`. Set `ref` to keep a rule's identity when rules are reordered.
    A zone has one entry point per phase, and every rule of the phase belongs in it.
  EOT
  type = map(object({
    name        = string
    phase       = string
    kind        = optional(string)
    description = optional(string)
    rules = optional(
      list(object({
        action = string
        action_parameters = optional(object({
          additional_cacheable_ports = optional(list(number))
          algorithms = optional(list(object({
            name = optional(string)
          })))
          asset_name               = optional(string)
          automatic_https_rewrites = optional(bool)
          autominify = optional(object({
            css  = optional(bool)
            html = optional(bool)
            js   = optional(bool)
          }))
          bic = optional(bool)
          browser_ttl = optional(object({
            default = optional(number)
            mode    = string
          }))
          cache = optional(bool)
          cache_key = optional(object({
            cache_by_device_type  = optional(bool)
            cache_deception_armor = optional(bool)
            custom_key = optional(object({
              cookie = optional(object({
                check_presence = optional(list(string))
                include        = optional(list(string))
              }))
              header = optional(object({
                check_presence = optional(list(string))
                contains       = optional(map(list(string)))
                exclude_origin = optional(bool)
                include        = optional(list(string))
              }))
              host = optional(object({
                resolved = optional(bool)
              }))
              query_string = optional(object({
                exclude = optional(object({
                  all  = optional(bool)
                  list = optional(list(string))
                }))
                include = optional(object({
                  all  = optional(bool)
                  list = optional(list(string))
                }))
              }))
              user = optional(object({
                device_type = optional(bool)
                geo         = optional(bool)
                lang        = optional(bool)
              }))
            }))
            ignore_query_strings_order = optional(bool)
          }))
          cache_reserve = optional(object({
            eligible          = bool
            minimum_file_size = optional(number)
          }))
          content           = optional(string)
          content_converter = optional(bool)
          content_type      = optional(string)
          cookie_fields = optional(list(object({
            name = string
          })))
          disable_apps  = optional(bool)
          disable_rum   = optional(bool)
          disable_zaraz = optional(bool)
          edge_ttl = optional(object({
            default = optional(number)
            mode    = string
            status_code_ttl = optional(list(object({
              status_code = optional(number)
              status_code_range = optional(object({
                from = optional(number)
                to   = optional(number)
              }))
              value = number
            })))
          }))
          email_obfuscation = optional(bool)
          expression        = optional(string)
          fonts             = optional(bool)
          from_list = optional(object({
            key  = string
            name = string
          }))
          from_value = optional(object({
            preserve_query_string = optional(bool)
            status_code           = optional(number)
            target_url = object({
              expression = optional(string)
              value      = optional(string)
            })
          }))
          headers = optional(map(object({
            expression = optional(string)
            operation  = string
            value      = optional(string)
          })))
          host_header        = optional(string)
          hotlink_protection = optional(bool)
          id                 = optional(string)
          immutable = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          increment = optional(number)
          matched_data = optional(object({
            public_key = string
          }))
          max_age = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            value           = optional(number)
          }))
          mirage = optional(bool)
          must_revalidate = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          must_understand = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          no_cache = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            qualifiers      = optional(list(string))
          }))
          no_store = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          no_transform = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          operation                = optional(string)
          opportunistic_encryption = optional(bool)
          origin = optional(object({
            host = optional(string)
            port = optional(number)
          }))
          origin_cache_control       = optional(bool)
          origin_error_page_passthru = optional(bool)
          origin_range_requests = optional(object({
            mode = string
          }))
          overrides = optional(object({
            action = optional(string)
            categories = optional(list(object({
              action            = optional(string)
              category          = string
              enabled           = optional(bool)
              sensitivity_level = optional(string)
            })))
            enabled = optional(bool)
            rules = optional(list(object({
              action            = optional(string)
              enabled           = optional(bool)
              id                = string
              score_threshold   = optional(number)
              sensitivity_level = optional(string)
            })))
            sensitivity_level = optional(string)
          }))
          phases = optional(list(string))
          polish = optional(string)
          private = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            qualifiers      = optional(list(string))
          }))
          products = optional(list(string))
          proxy_revalidate = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          public = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
          }))
          raw_response_fields = optional(list(object({
            name                = string
            preserve_duplicates = optional(bool)
          })))
          read_timeout              = optional(number)
          redirects_for_ai_training = optional(bool)
          request_body_buffering    = optional(string)
          request_fields = optional(list(object({
            name = string
          })))
          respect_strong_etags = optional(bool)
          response = optional(object({
            content      = string
            content_type = string
            status_code  = number
          }))
          response_body_buffering = optional(string)
          response_fields = optional(list(object({
            name                = string
            preserve_duplicates = optional(bool)
          })))
          rocket_loader = optional(bool)
          rules         = optional(map(list(string)))
          ruleset       = optional(string)
          rulesets      = optional(list(string))
          s_maxage = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            value           = optional(number)
          }))
          security_level = optional(string)
          serve_stale = optional(object({
            disable_stale_while_updating = optional(bool)
          }))
          server_side_excludes = optional(bool)
          sni = optional(object({
            value = string
          }))
          ssl = optional(string)
          stale_if_error = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            value           = optional(number)
          }))
          stale_while_revalidate = optional(object({
            cloudflare_only = optional(bool)
            operation       = string
            value           = optional(number)
          }))
          status_code         = optional(number)
          strip_etags         = optional(bool)
          strip_last_modified = optional(bool)
          strip_set_cookie    = optional(bool)
          sxg                 = optional(bool)
          transformed_request_fields = optional(list(object({
            name = string
          })))
          uri = optional(object({
            path = optional(object({
              expression = optional(string)
              value      = optional(string)
            }))
            query = optional(object({
              expression = optional(string)
              value      = optional(string)
            }))
          }))
          values = optional(list(string))
          vary = optional(object({
            default = object({
              action = string
            })
            headers = optional(map(object({
              action      = string
              languages   = optional(list(string))
              media_types = optional(list(string))
            })))
          }))
        }))
        description = optional(string)
        enabled     = optional(bool)
        exposed_credential_check = optional(object({
          password_expression = string
          username_expression = string
        }))
        expression = string
        logging = optional(object({
          enabled = optional(bool)
        }))
        ratelimit = optional(object({
          characteristics            = list(string)
          counting_expression        = optional(string)
          mitigation_timeout         = optional(number)
          period                     = number
          requests_per_period        = optional(number)
          requests_to_origin         = optional(bool)
          score_per_period           = optional(number)
          score_response_header_name = optional(string)
        }))
        ref = optional(string)
      }))
    , [])
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([for ruleset in values(var.rulesets) : contains([
      "ddos_l4", "ddos_l7", "http_config_settings", "http_custom_errors", "http_log_custom_fields", "http_ratelimit",
      "http_request_cache_settings", "http_request_dynamic_redirect", "http_request_firewall_custom",
      "http_request_firewall_managed", "http_request_late_transform", "http_request_origin", "http_request_redirect",
      "http_request_sanitize", "http_request_sbfm", "http_request_transform", "http_response_cache_settings",
      "http_response_compression", "http_response_firewall_managed", "http_response_headers_transform",
      "magic_transit", "magic_transit_ids_managed", "magic_transit_managed", "magic_transit_ratelimit",
    ], ruleset.phase)])
    error_message = "Every ruleset phase must be one of the phases Cloudflare supports, such as http_request_firewall_custom or http_response_headers_transform."
  }

  validation {
    condition     = alltrue([for ruleset in values(var.rulesets) : ruleset.kind == null || contains(["zone", "root", "custom"], coalesce(ruleset.kind, "zone"))])
    error_message = "Every ruleset kind must be zone, root or custom; managed rulesets belong to Cloudflare and are deployed with an execute rule."
  }

  validation {
    condition = length([
      for ruleset in values(var.rulesets) : ruleset.phase if contains(["zone", "root"], coalesce(ruleset.kind, "zone"))
      ]) == length(distinct([
        for ruleset in values(var.rulesets) : ruleset.phase if contains(["zone", "root"], coalesce(ruleset.kind, "zone"))
    ]))
    error_message = "Cloudflare allows one entry point ruleset per phase; put all rules of a phase in one ruleset."
  }

  validation {
    condition = alltrue(flatten([for ruleset in values(var.rulesets) : [for rule in ruleset.rules : contains([
      "block", "challenge", "compress_response", "ddos_dynamic", "execute", "force_connection_close", "js_challenge",
      "log", "log_custom_field", "managed_challenge", "redirect", "rewrite", "route", "score", "serve_error",
      "set_cache_control", "set_cache_settings", "set_cache_tags", "set_config", "skip",
    ], rule.action)]]))
    error_message = "Every rule action must be one of the actions Cloudflare supports, such as block, managed_challenge, redirect, rewrite, skip or execute."
  }

  validation {
    condition     = alltrue(flatten([for ruleset in values(var.rulesets) : [for rule in ruleset.rules : trimspace(rule.expression) != ""]]))
    error_message = "Every rule needs an expression; use true to match all requests."
  }

  validation {
    condition     = alltrue([for ruleset in values(var.rulesets) : length(compact([for rule in ruleset.rules : rule.ref])) == length(distinct(compact([for rule in ruleset.rules : rule.ref])))])
    error_message = "Rule refs must be unique within a ruleset."
  }
}
