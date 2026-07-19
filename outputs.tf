output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the RADIUS provider — either
    uni/userext/radiusext/radiusprovider-{name} (type = "radius") or
    uni/userext/duoext/radiusprovider-{name} (type = "duo"). This is the
    primary cross-module reference for any AAA login-domain configuration
    that authenticates against this provider.
  EOT
  value       = aci_radius_provider.this.id
}

output "name" {
  description = "The RADIUS provider's host name or IP address (aaaRadiusProvider.name)."
  value       = aci_radius_provider.this.name
}

output "type" {
  description = "The provider category (aaaRadiusProvider.type) — duo or radius."
  value       = aci_radius_provider.this.type
}

output "provider_group_dns" {
  description = "Map of provider_groups key => RADIUS provider group DN (aaaRadiusProviderGroup) for every managed group."
  value       = { for k, g in aci_radius_provider_group.this : k => g.id }
}

output "provider_group_names" {
  description = "Map of provider_groups key => RADIUS provider group name for every managed group."
  value       = { for k, g in aci_radius_provider_group.this : k => g.name }
}
