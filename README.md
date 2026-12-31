# terraform-cloudflare-ruleset

[![CI](https://github.com/Think-Cube/terraform-cloudflare-ruleset/actions/workflows/module.yml/badge.svg)](https://github.com/Think-Cube/terraform-cloudflare-ruleset/actions/workflows/module.yml)
[![Release](https://img.shields.io/github/v/release/Think-Cube/terraform-cloudflare-ruleset)](https://github.com/Think-Cube/terraform-cloudflare-ruleset/releases)
[![License](https://img.shields.io/github/license/Think-Cube/terraform-cloudflare-ruleset)](LICENSE)

Terraform module for Cloudflare rulesets: WAF custom and managed rules, rate limiting, redirects, URL and header transforms, cache rules, origin rules, configuration rules, compression, custom errors and every other phase of the Rulesets engine, for a zone or an account.

Every argument of the provider's `cloudflare_ruleset` rules is available, including all action parameters, so whatever the dashboard or the API can configure, the module can too.

## Usage

```hcl
module "rulesets" {
  source = "git::https://github.com/Think-Cube/terraform-cloudflare-ruleset.git?ref=v1.0.0"

  zone_id = module.zone.id

  rulesets = {
    waf = {
      name  = "WAF custom rules"
      phase = "http_request_firewall_custom"
      rules = [{
        ref         = "block_secrets"
        description = "Block requests for files that hold secrets"
        expression  = "http.request.uri.path contains \"/.env\""
        action      = "block"
      }]
    }
  }
}
```

Pin `ref` to a release tag. Dependabot's `terraform` ecosystem proposes new releases of modules sourced this way.

The module does not configure the `cloudflare` provider; configure it in your root module, for example with an API token in `CLOUDFLARE_API_TOKEN`. The token needs the permissions of the phases it manages, such as `Zone WAF:Edit`, `Config Rules:Edit`, `Cache Rules:Edit`, `Dynamic URL Redirects:Edit`, `Transform Rules:Edit` or `Origin Rules:Edit`, on the zone, or the matching account permissions for account rulesets.

The zone itself comes from [terraform-cloudflare-zone](https://github.com/Think-Cube/terraform-cloudflare-zone) or from any other source of a zone ID.

### Phases and entry points

Cloudflare runs rules by phase. Each phase of a zone has one entry point ruleset, which holds all the rules that run in that phase, so this module creates one ruleset per phase you list. `kind` defaults to the entry point, `zone` for a zone and `root` for an account.

A ruleset with `kind = "custom"` does not run by itself; an entry point runs it with an `execute` rule that refers to its ID from the `ids` output. Custom rulesets need an Enterprise plan.

| Phase | Dashboard name |
| ----- | -------------- |
| `http_request_firewall_custom` | WAF custom rules |
| `http_request_firewall_managed` | WAF managed rules |
| `http_ratelimit` | Rate limiting rules |
| `http_request_dynamic_redirect` | Single redirects |
| `http_request_transform` | URL rewrites |
| `http_request_late_transform` | Request header modification |
| `http_response_headers_transform` | Response header modification |
| `http_request_cache_settings` | Cache rules |
| `http_request_origin` | Origin rules |
| `http_config_settings` | Configuration rules |
| `http_response_compression` | Compression rules |
| `http_custom_errors` | Custom error rules |

### Plans

Every plan can use rulesets; plans differ in how many rules each phase accepts and in the fields and actions the expressions can use. The provider passes the rules to the API unchanged, so a rule that the plan does not allow fails at apply with Cloudflare's own error. Managed WAF rules beyond the Free managed ruleset need a Pro plan or higher, and the complete example looks up the Cloudflare Managed Ruleset by name instead of hard-coding its ID.

### Rule order and refs

Rules run in the order of the list. Give every rule a `ref`: Cloudflare keeps the rule's identity by ref when rules are added, removed or reordered, which keeps analytics and logs tied to the same rule. The `rule_ids` output lists rule IDs by ref.

### Bring existing rules under Terraform

A phase that already has rules from the dashboard has an entry point. Import it before the first apply, or the create fails because the phase already has one:

```hcl
import {
  to = module.rulesets.cloudflare_ruleset.this["waf"]
  id = "zones/<zone_id>/<ruleset_id>"
}
```

Copy the existing rules into `rules`, and run `terraform plan` until it shows the import and no other changes.

### Not covered

`webmcp_enabled` and `webmcp_packs`, which provider 5.30 added to configuration rules, are not in the module yet, because the module supports provider 5.27. They come with the release that raises the minimum provider version.

More in [examples](examples):

- [basic](examples/basic): security headers, a www redirect and a WAF rule, on every plan.
- [complete](examples/complete): managed and custom WAF rules, rate limiting, redirects, URL rewrites, response headers, cache, origin and configuration rules.

## Development

The module is tested with `terraform test` against a mocked `cloudflare` provider, so no Cloudflare account is needed:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform test
terraform-docs .
```

Pull requests also run TFLint, a Trivy misconfiguration scan and the tests on the oldest and newest supported Terraform and provider versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.14 |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [cloudflare_ruleset.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/ruleset) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| account_id | ID of the account the rulesets belong to, for account-level rulesets on Enterprise plans. Set either `zone_id` or `account_id`. | `string` | `null` | no |
| rulesets | Rulesets, keyed by any name that stays stable:<br/>- `name`, `description`: shown in the dashboard.<br/>- `phase`: where the rules run, such as `http_request_firewall_custom` for WAF custom rules, `http_ratelimit`, `http_request_dynamic_redirect`, `http_request_transform`, `http_response_headers_transform`, `http_request_cache_settings`, `http_request_origin` or `http_config_settings`.<br/>- `kind`: `zone` or `root` for the phase's entry point, which is what runs; `custom` for a ruleset that an entry point executes. Defaults to the entry point of the scope.<br/>- `rules`: the rules in order, with every argument of the provider: `expression`, `action`, `action_parameters`, `ratelimit`, `logging`, `exposed_credential_check`, `description`, `enabled` and `ref`. Set `ref` to keep a rule's identity when rules are reordered.<br/>A zone has one entry point per phase, and every rule of the phase belongs in it. | <pre>map(object({<br/>    name        = string<br/>    phase       = string<br/>    kind        = optional(string)<br/>    description = optional(string)<br/>    rules = optional(<br/>      list(object({<br/>        action = string<br/>        action_parameters = optional(object({<br/>          additional_cacheable_ports = optional(list(number))<br/>          algorithms = optional(list(object({<br/>            name = optional(string)<br/>          })))<br/>          asset_name               = optional(string)<br/>          automatic_https_rewrites = optional(bool)<br/>          autominify = optional(object({<br/>            css  = optional(bool)<br/>            html = optional(bool)<br/>            js   = optional(bool)<br/>          }))<br/>          bic = optional(bool)<br/>          browser_ttl = optional(object({<br/>            default = optional(number)<br/>            mode    = string<br/>          }))<br/>          cache = optional(bool)<br/>          cache_key = optional(object({<br/>            cache_by_device_type  = optional(bool)<br/>            cache_deception_armor = optional(bool)<br/>            custom_key = optional(object({<br/>              cookie = optional(object({<br/>                check_presence = optional(list(string))<br/>                include        = optional(list(string))<br/>              }))<br/>              header = optional(object({<br/>                check_presence = optional(list(string))<br/>                contains       = optional(map(list(string)))<br/>                exclude_origin = optional(bool)<br/>                include        = optional(list(string))<br/>              }))<br/>              host = optional(object({<br/>                resolved = optional(bool)<br/>              }))<br/>              query_string = optional(object({<br/>                exclude = optional(object({<br/>                  all  = optional(bool)<br/>                  list = optional(list(string))<br/>                }))<br/>                include = optional(object({<br/>                  all  = optional(bool)<br/>                  list = optional(list(string))<br/>                }))<br/>              }))<br/>              user = optional(object({<br/>                device_type = optional(bool)<br/>                geo         = optional(bool)<br/>                lang        = optional(bool)<br/>              }))<br/>            }))<br/>            ignore_query_strings_order = optional(bool)<br/>          }))<br/>          cache_reserve = optional(object({<br/>            eligible          = bool<br/>            minimum_file_size = optional(number)<br/>          }))<br/>          content           = optional(string)<br/>          content_converter = optional(bool)<br/>          content_type      = optional(string)<br/>          cookie_fields = optional(list(object({<br/>            name = string<br/>          })))<br/>          disable_apps  = optional(bool)<br/>          disable_rum   = optional(bool)<br/>          disable_zaraz = optional(bool)<br/>          edge_ttl = optional(object({<br/>            default = optional(number)<br/>            mode    = string<br/>            status_code_ttl = optional(list(object({<br/>              status_code = optional(number)<br/>              status_code_range = optional(object({<br/>                from = optional(number)<br/>                to   = optional(number)<br/>              }))<br/>              value = number<br/>            })))<br/>          }))<br/>          email_obfuscation = optional(bool)<br/>          expression        = optional(string)<br/>          fonts             = optional(bool)<br/>          from_list = optional(object({<br/>            key  = string<br/>            name = string<br/>          }))<br/>          from_value = optional(object({<br/>            preserve_query_string = optional(bool)<br/>            status_code           = optional(number)<br/>            target_url = object({<br/>              expression = optional(string)<br/>              value      = optional(string)<br/>            })<br/>          }))<br/>          headers = optional(map(object({<br/>            expression = optional(string)<br/>            operation  = string<br/>            value      = optional(string)<br/>          })))<br/>          host_header        = optional(string)<br/>          hotlink_protection = optional(bool)<br/>          id                 = optional(string)<br/>          immutable = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          increment = optional(number)<br/>          matched_data = optional(object({<br/>            public_key = string<br/>          }))<br/>          max_age = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            value           = optional(number)<br/>          }))<br/>          mirage = optional(bool)<br/>          must_revalidate = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          must_understand = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          no_cache = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            qualifiers      = optional(list(string))<br/>          }))<br/>          no_store = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          no_transform = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          operation                = optional(string)<br/>          opportunistic_encryption = optional(bool)<br/>          origin = optional(object({<br/>            host = optional(string)<br/>            port = optional(number)<br/>          }))<br/>          origin_cache_control       = optional(bool)<br/>          origin_error_page_passthru = optional(bool)<br/>          origin_range_requests = optional(object({<br/>            mode = string<br/>          }))<br/>          overrides = optional(object({<br/>            action = optional(string)<br/>            categories = optional(list(object({<br/>              action            = optional(string)<br/>              category          = string<br/>              enabled           = optional(bool)<br/>              sensitivity_level = optional(string)<br/>            })))<br/>            enabled = optional(bool)<br/>            rules = optional(list(object({<br/>              action            = optional(string)<br/>              enabled           = optional(bool)<br/>              id                = string<br/>              score_threshold   = optional(number)<br/>              sensitivity_level = optional(string)<br/>            })))<br/>            sensitivity_level = optional(string)<br/>          }))<br/>          phases = optional(list(string))<br/>          polish = optional(string)<br/>          private = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            qualifiers      = optional(list(string))<br/>          }))<br/>          products = optional(list(string))<br/>          proxy_revalidate = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          public = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>          }))<br/>          raw_response_fields = optional(list(object({<br/>            name                = string<br/>            preserve_duplicates = optional(bool)<br/>          })))<br/>          read_timeout              = optional(number)<br/>          redirects_for_ai_training = optional(bool)<br/>          request_body_buffering    = optional(string)<br/>          request_fields = optional(list(object({<br/>            name = string<br/>          })))<br/>          respect_strong_etags = optional(bool)<br/>          response = optional(object({<br/>            content      = string<br/>            content_type = string<br/>            status_code  = number<br/>          }))<br/>          response_body_buffering = optional(string)<br/>          response_fields = optional(list(object({<br/>            name                = string<br/>            preserve_duplicates = optional(bool)<br/>          })))<br/>          rocket_loader = optional(bool)<br/>          rules         = optional(map(list(string)))<br/>          ruleset       = optional(string)<br/>          rulesets      = optional(list(string))<br/>          s_maxage = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            value           = optional(number)<br/>          }))<br/>          security_level = optional(string)<br/>          serve_stale = optional(object({<br/>            disable_stale_while_updating = optional(bool)<br/>          }))<br/>          server_side_excludes = optional(bool)<br/>          sni = optional(object({<br/>            value = string<br/>          }))<br/>          ssl = optional(string)<br/>          stale_if_error = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            value           = optional(number)<br/>          }))<br/>          stale_while_revalidate = optional(object({<br/>            cloudflare_only = optional(bool)<br/>            operation       = string<br/>            value           = optional(number)<br/>          }))<br/>          status_code         = optional(number)<br/>          strip_etags         = optional(bool)<br/>          strip_last_modified = optional(bool)<br/>          strip_set_cookie    = optional(bool)<br/>          sxg                 = optional(bool)<br/>          transformed_request_fields = optional(list(object({<br/>            name = string<br/>          })))<br/>          uri = optional(object({<br/>            path = optional(object({<br/>              expression = optional(string)<br/>              value      = optional(string)<br/>            }))<br/>            query = optional(object({<br/>              expression = optional(string)<br/>              value      = optional(string)<br/>            }))<br/>          }))<br/>          values = optional(list(string))<br/>          vary = optional(object({<br/>            default = object({<br/>              action = string<br/>            })<br/>            headers = optional(map(object({<br/>              action      = string<br/>              languages   = optional(list(string))<br/>              media_types = optional(list(string))<br/>            })))<br/>          }))<br/>        }))<br/>        description = optional(string)<br/>        enabled     = optional(bool)<br/>        exposed_credential_check = optional(object({<br/>          password_expression = string<br/>          username_expression = string<br/>        }))<br/>        expression = string<br/>        logging = optional(object({<br/>          enabled = optional(bool)<br/>        }))<br/>        ratelimit = optional(object({<br/>          characteristics            = list(string)<br/>          counting_expression        = optional(string)<br/>          mitigation_timeout         = optional(number)<br/>          period                     = number<br/>          requests_per_period        = optional(number)<br/>          requests_to_origin         = optional(bool)<br/>          score_per_period           = optional(number)<br/>          score_response_header_name = optional(string)<br/>        }))<br/>        ref = optional(string)<br/>      }))<br/>    , [])<br/>  }))</pre> | `{}` | no |
| zone_id | ID of the zone the rulesets belong to. Set either `zone_id` or `account_id`. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| ids | IDs of the rulesets, by the keys of `rulesets`, for example to execute a custom ruleset from an entry point. |
| resources | The whole `cloudflare_ruleset` resources, by the keys of `rulesets`, for attributes without a dedicated output. |
| rule_ids | IDs of the rules, by the keys of `rulesets` and then by rule `ref`, for rules that set one. |
<!-- END_TF_DOCS -->

## License

This project is licensed under the [MIT License](LICENSE).
