variable "radius_provider" {
  description = <<-EOT
    The RADIUS (or DUO-via-RADIUS) authentication provider to manage (resource
    aci_radius_provider, class aaaRadiusProvider, DN
    uni/userext/radiusext/radiusprovider-{name} for type = "radius", or
    uni/userext/duoext/radiusprovider-{name} for type = "duo").

    This is a fabric-scoped AAA object — it lives directly under uni/userext
    (the user-extensions container) and takes no tenant or other parent DN.
    The minimal call (name + type) produces the safe object: PAP authentication
    (the provider default), periodic server monitoring off, and no forced
    reachability/security-group relations.

    object({
      name           = string                                    # REQUIRED. Host name or IP address of the RADIUS server; also the DN name segment. Immutable — a change forces replacement. 1-64 chars.
      type           = string                                     # REQUIRED. duo | radius. Selects the parent extension context (duoext vs radiusext) baked into the DN.
      auth_port      = optional(number, 1812)                     # 1-65535. Service port for the RADIUS protocol.
      auth_protocol  = optional(string, "pap")                    # chap | mschap | pap.
      monitor_server = optional(bool, false)                      # Periodic server monitoring. false = disabled (provider default).
      monitoring_user = optional(string, "default")               # Username used for periodic server monitoring checks.
      retries        = optional(number, 1)                        # 1-5. Retry count for a failed request.
      timeout        = optional(number, 5)                        # 1-60 seconds. Must be >= 30 when type = "duo".
      annotation     = optional(string, "orchestrator:terraform")
      name_alias     = optional(string, null)
      description    = optional(string, null)

      # Classic (SDKv2) flat relations — plain DN strings, not typed relation_to_* objects.
      reachability_epp_dn = optional(string, null)                # relation_aaa_rs_prov_to_epp -> fvAREpP (a Provider Reachability EPP) the server is reachable through.
      security_epg_dn     = optional(string, null)                # relation_aaa_rs_sec_prov_to_epg -> fvATg (an Attachable Target Group / EPG) the server is reachable through.
    })
  EOT

  type = object({
    name                = string
    type                = string
    auth_port           = optional(number, 1812)
    auth_protocol       = optional(string, "pap")
    monitor_server      = optional(bool, false)
    monitoring_user     = optional(string, "default")
    retries             = optional(number, 1)
    timeout             = optional(number, 5)
    annotation          = optional(string, "orchestrator:terraform")
    name_alias          = optional(string, null)
    description         = optional(string, null)
    reachability_epp_dn = optional(string, null)
    security_epg_dn     = optional(string, null)
  })

  validation {
    condition     = length(var.radius_provider.name) >= 1 && length(var.radius_provider.name) <= 64
    error_message = "radius_provider.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.radius_provider.name))
    error_message = "radius_provider.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
  validation {
    condition     = contains(["duo", "radius"], var.radius_provider.type)
    error_message = "radius_provider.type must be one of: duo, radius."
  }
  validation {
    condition     = contains(["chap", "mschap", "pap"], var.radius_provider.auth_protocol)
    error_message = "radius_provider.auth_protocol must be one of: chap, mschap, pap."
  }
  validation {
    condition     = var.radius_provider.auth_port >= 1 && var.radius_provider.auth_port <= 65535
    error_message = "radius_provider.auth_port must be between 1 and 65535."
  }
  validation {
    condition     = var.radius_provider.retries >= 1 && var.radius_provider.retries <= 5
    error_message = "radius_provider.retries must be between 1 and 5."
  }
  validation {
    condition     = var.radius_provider.timeout >= 1 && var.radius_provider.timeout <= 60
    error_message = "radius_provider.timeout must be between 1 and 60."
  }
  validation {
    condition     = var.radius_provider.type != "duo" || var.radius_provider.timeout >= 30
    error_message = "radius_provider.timeout must be >= 30 when radius_provider.type is \"duo\" (Cisco-documented DUO minimum)."
  }
}

variable "radius_provider_key" {
  type        = string
  description = <<-EOT
    Shared secret (password) for the AAA provider database (aaaRadiusProvider.key).
    Supplied as a dedicated sensitive input — never embedded in radius_provider —
    so the rest of the provider object stays visible in plan output while the
    secret stays protected. Leave null (the default) to manage the provider
    without setting/changing the key here, or provision it out of band.
  EOT
  default     = null
  sensitive   = true
}

variable "radius_provider_monitoring_password" {
  type        = string
  description = <<-EOT
    Password used for periodic server-monitoring checks
    (aaaRadiusProvider.monitoringPassword), paired with
    radius_provider.monitoring_user. Supplied as a dedicated sensitive input —
    never embedded in radius_provider. Only meaningful when
    radius_provider.monitor_server is true; leave null otherwise.
  EOT
  default     = null
  sensitive   = true
}

variable "provider_groups" {
  description = <<-EOT
    RADIUS provider groups (resource aci_radius_provider_group, class
    aaaRadiusProviderGroup, DN uni/userext/radiusext/radiusprovidergroup-{name})
    as a map keyed by a stable natural key (typically the group name). A
    provider group is the named container an AAA login domain references to
    reach a set of RADIUS providers; the current provider schema exposes no
    membership attribute linking a group back to its member providers (see
    Architecture Notes), so this module manages the group container itself.
    Empty (the default) creates none.

    map(object({
      name        = string                                    # REQUIRED. Group name; immutable (force-new). 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    }))
  EOT

  type = map(object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}

  validation {
    condition     = alltrue([for k, g in var.provider_groups : length(g.name) >= 1 && length(g.name) <= 64])
    error_message = "Every provider_groups[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = alltrue([for k, g in var.provider_groups : can(regex("^[a-zA-Z0-9_.:-]+$", g.name))])
    error_message = "Every provider_groups[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
}
