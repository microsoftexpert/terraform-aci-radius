# ── Keystone: the RADIUS provider ────────────────────────────────────────────────
# aaaRadiusProvider is a fabric-scoped AAA object with no tenant/parent DN input
# of its own — it is created directly under uni/userext, at
# uni/userext/radiusext/radiusprovider-{name} (type = "radius") or
# uni/userext/duoext/radiusprovider-{name} (type = "duo"), the sub-container
# chosen by `type` itself. `name` is immutable — a change forces a new provider.
# This is a classic (SDKv2) resource: enum arguments are validated with the
# "expected X to be one of [...], got ..." message shape, and the two AAA
# relations are flat relation_* DN-string attributes, not typed relation_to_*
# objects.
resource "aci_radius_provider" "this" {
  name = var.radius_provider.name
  type = var.radius_provider.type

  auth_port       = tostring(var.radius_provider.auth_port)
  auth_protocol   = var.radius_provider.auth_protocol
  monitor_server  = var.radius_provider.monitor_server ? "enabled" : "disabled"
  monitoring_user = var.radius_provider.monitoring_user
  retries         = tostring(var.radius_provider.retries)
  timeout         = tostring(var.radius_provider.timeout)

  # Secrets — dedicated sensitive variables, never fields on the object input.
  key                 = var.radius_provider_key
  monitoring_password = var.radius_provider_monitoring_password

  # Classic flat relations (plain DN strings).
  relation_aaa_rs_prov_to_epp     = var.radius_provider.reachability_epp_dn
  relation_aaa_rs_sec_prov_to_epg = var.radius_provider.security_epg_dn

  annotation  = var.radius_provider.annotation
  name_alias  = var.radius_provider.name_alias
  description = var.radius_provider.description
}

# ── Sibling: RADIUS provider groups ──────────────────────────────────────────────
# aaaRadiusProviderGroup is also fabric-scoped, always directly under
# uni/userext/radiusext (regardless of the keystone's `type`), with no parent DN
# input and no membership attribute in the current provider schema linking it
# back to a specific aci_radius_provider. It is managed here — alongside the
# provider it will be assigned into an AAA login domain with — rather than in a
# separate module, since the two are authored and reviewed together for a given
# external-authentication rollout. Iterated with for_each over a keyed map
# (never count) so inserting a group never churns the set.
resource "aci_radius_provider_group" "this" {
  for_each = var.provider_groups

  name        = each.value.name
  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}
