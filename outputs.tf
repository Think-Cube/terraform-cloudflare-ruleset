output "ids" {
  description = "IDs of the rulesets, by the keys of `rulesets`, for example to execute a custom ruleset from an entry point."
  value       = { for key, ruleset in cloudflare_ruleset.this : key => ruleset.id }
}

output "rule_ids" {
  description = "IDs of the rules, by the keys of `rulesets` and then by rule `ref`, for rules that set one."
  value = {
    for key, ruleset in cloudflare_ruleset.this : key => {
      for rule in coalesce(ruleset.rules, []) : rule.ref => rule.id if rule.ref != null
    }
  }
}

output "resources" {
  description = "The whole `cloudflare_ruleset` resources, by the keys of `rulesets`, for attributes without a dedicated output."
  value       = cloudflare_ruleset.this
}
