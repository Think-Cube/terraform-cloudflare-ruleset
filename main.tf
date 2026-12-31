resource "cloudflare_ruleset" "this" {
  for_each = var.rulesets

  zone_id     = var.zone_id
  account_id  = var.account_id
  name        = each.value.name
  description = each.value.description
  phase       = each.value.phase
  # The entry point is what runs: "zone" for a zone, "root" for an account.
  kind  = coalesce(each.value.kind, var.zone_id != null ? "zone" : "root")
  rules = each.value.rules
}
