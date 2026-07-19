# 💙 Cisco ACI **RADIUS Provider** Terraform Module

> Manage a Cisco ACI **RADIUS authentication provider** (class `aaaRadiusProvider`, DN `uni/userext/radiusext/radiusprovider-{name}` or `uni/userext/duoext/radiusprovider-{name}`) together with its **RADIUS provider groups** (class `aaaRadiusProviderGroup`) as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages a single ACI RADIUS provider and its provider groups as one coherent, secure-by-default
unit:

- 📡 **The RADIUS provider** (`aci_radius_provider.this`) — a fabric-scoped AAA authentication server
  definition, addressed at `uni/userext/radiusext/radiusprovider-{name}` (`type = "radius"`) or
  `uni/userext/duoext/radiusprovider-{name}` (`type = "duo"`).
- 🔐 **Authentication posture** — protocol (`pap` / `chap` / `mschap`), port, retry count, timeout, and
  periodic server monitoring, each with a Cisco-recommended default and plan-time enum/range validation.
- 🗂️ **RADIUS provider groups** (`aci_radius_provider_group.this`) — named containers an AAA login domain
  references to reach a set of RADIUS servers, managed as a `for_each` map alongside the provider they will
  be assigned into.
- 🔑 **Secrets out of band** — the shared secret and monitoring password are accepted only through dedicated
  `sensitive = true` variables, never as plaintext fields on the provider object.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and
  `description` on both resources.
- 🔗 **Classic flat relations** — optional reachability EPP / security EPG DNs wired as plain strings, matching
  this resource's classic (SDKv2) shape.
- 🚫 **No parent DN** — both resources are fabric-scoped AAA objects created directly under `uni/userext`;
  there is no tenant or other parent to wire in.

> 💡 **Why it matters:** RADIUS is a common external-authentication backend for APIC login, and its provider
> and provider-group definitions are meaningless to review in isolation from each other — authoring them
> together keeps an external-authentication change reviewable, versioned, and secure by default.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  radius["terraform-aci-radius (this module)"]:::this
  aaa["aci_radius_provider - class aaaRadiusProvider - DN uni/userext/radiusext|duoext/radiusprovider-{name}"]:::keystone
  epp["fvAREpP (Provider Reachability EPP)"]:::sib
  epg["fvATg (Attachable Target Group / EPG)"]:::sib
  logindomain["AAA login domain (out of scope)"]:::sib

  apic -->|"provider configured by caller"| radius
  radius -->|"manages"| aaa
  epp -->|"reachability_epp_dn"| radius
  epg -->|"security_epg_dn"| radius
  radius -->|"provider_group_dns"| logindomain

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The RADIUS provider is a fabric-root AAA object — it takes no parent DN. It optionally references an
existing Provider Reachability EPP / Attachable Target Group by DN, and emits its own `id` (DN) plus its
provider groups' DNs for an AAA login domain (owned elsewhere) to consume.

## 🧬 What this module builds

```mermaid
graph TD
  n["radius_provider.name / .type (required)"]:::in
  auth["auth_port / auth_protocol / monitor_server / monitoring_user / retries / timeout"]:::in
  meta["annotation / name_alias / description"]:::in
  rel["reachability_epp_dn / security_epg_dn (classic flat)"]:::in
  sec["radius_provider_key / radius_provider_monitoring_password (sensitive)"]:::in
  groups["provider_groups (map)"]:::in
  this["aci_radius_provider.this (keystone, aaaRadiusProvider)"]:::this
  grp["aci_radius_provider_group.this (for_each, aaaRadiusProviderGroup)"]:::this
  oid["output: id (DN)"]:::out
  ogd["output: provider_group_dns"]:::out

  n --> this
  auth --> this
  meta --> this
  rel --> this
  sec --> this
  groups --> grp
  this --> oid
  grp --> ogd

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_radius_provider` | `this` | 1 (keystone) | The RADIUS/DUO authentication provider (`aaaRadiusProvider`). |
| `aci_radius_provider_group` | `this` | 0-N (`for_each`) | Named provider groups for AAA login-domain use (`aaaRadiusProviderGroup`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — both resources are fabric-scoped AAA objects with no parent DN. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`radius_provider.name` and every `provider_groups[*].name` are immutable.** Changing either forces
  replacement.
- ⚠️ **No parent DN on either resource.** Neither `aci_radius_provider` nor `aci_radius_provider_group`
  exposes `parent_dn`, `tenant_dn`, or any other parent-linking attribute — both are created directly under
  `uni/userext`. There is nothing deprecated to avoid here; there simply is no parent input.
- ℹ️ **`type` drives the DN, not a variable of its own.** `radius_provider.type = "radius"` places the
  object under `uni/userext/radiusext/...`; `type = "duo"` places it under `uni/userext/duoext/...`.
- ⚠️ **Provider groups only ever live under `radiusext`.** `aci_radius_provider_group` has no `duoext`
  counterpart in the live schema — pair `provider_groups` with a `type = "radius"` keystone for a
  meaningful grouping; a `type = "duo"` provider and this module's groups are not linked at the API level.
- ℹ️ **No membership attribute.** The live schema for `aci_radius_provider_group` exposes only
  `name` / `annotation` / `name_alias` / `description` — there is no attribute assigning member providers
  into a group. That assignment is made by the AAA login domain, outside this module.
- ℹ️ **Both resources are classic (SDKv2).** Enum arguments (`type`, `auth_protocol`, `monitor_server`) are
  validated with the classic `expected X to be one of [...], got ...` message shape, and the provider's two
  AAA relations (`relation_aaa_rs_prov_to_epp`, `relation_aaa_rs_sec_prov_to_epg`) are flat DN-string
  attributes, not typed `relation_to_*` objects.
- ⚠️ **Numeric ranges aren't enforced offline.** `auth_port` (1-65535), `retries` (1-5), and `timeout`
  (1-60) are provider-typed as strings; the live schema does not reject out-of-range values at plan time
  (confirmed by probing the live provider) — this module enforces the documented ranges client-side via
  `number`-typed inputs with `validation {}` blocks.
- ⚠️ **DUO timeout floor.** Cisco documents `timeout >= 30` when `type = "duo"`; this module enforces that
  cross-field rule at plan time.
- 🔒 **Secrets are dedicated variables.** `key` and `monitoring_password` are accepted only through
  `radius_provider_key` / `radius_provider_monitoring_password`, both `sensitive = true`, never as fields on
  `radius_provider`.

## 🔑 Required APIC Roles & Privileges

- Role `aaa` (or a custom role with **aaa** write privilege) scoped to the `all` security domain — RADIUS
  providers and provider groups are fabric-wide AAA configuration, not tenant-scoped.
- **Read** on any Provider Reachability EPP / Attachable Target Group referenced by
  `reachability_epp_dn` / `security_epg_dn`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g.
`ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the
  provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- If `reachability_epp_dn` or `security_epg_dn` is set, the referenced object must exist (or be created in
  the same configuration) so the provider's DN validation passes.
- For `type = "duo"` providers, the fabric's DUO proxy integration is configured out of band — this module
  only manages the ACI-side provider object.

## 📁 Module Structure

```
terraform-aci-radius/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # radius_provider + provider_groups objects, dedicated sensitive secret variables
├── main.tf          # aci_radius_provider.this (keystone) + aci_radius_provider_group.this (for_each)
├── outputs.tf       # id (the DN) first, then name/type/provider group DN & name maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name = "10.1.1.50"
    type = "radius"
  }
  radius_provider_key = var.radius_shared_secret # sensitive, provisioned out of band
}

output "radius_provider_dn" {
  value = module.radius.id # pass to AAA login-domain configuration
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `radius_provider` | `object({...})` | caller (host/type + auth posture + metadata + classic relation DNs) |
| `radius_provider_key` | `string`, sensitive | caller (out of band; the RADIUS shared secret) |
| `radius_provider_monitoring_password` | `string`, sensitive | caller (out of band; periodic-monitoring password) |
| `provider_groups` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | RADIUS provider DN — primary reference | AAA login-domain configuration (out of scope here) |
| `name` | RADIUS provider host name / IP | composition / audit |
| `type` | Provider category (`duo` \| `radius`) | audit |
| `provider_group_dns` | Map of `provider_groups` key → group DN | AAA login-domain configuration (out of scope here) |
| `provider_group_names` | Map of `provider_groups` key → group name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a RADIUS provider with secure defaults</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name = "10.1.1.50"
    type = "radius"
  }
}
```

> 💡 The minimal call creates only the provider, with PAP authentication, port 1812, one retry, a 5-second
> timeout, and monitoring off. `annotation` is preserved as `orchestrator:terraform`.
</details>

<details><summary><strong>2 · Setting the shared secret</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name = "10.1.1.50"
    type = "radius"
  }
  radius_provider_key = var.radius_shared_secret
}
```

> 🔒 `radius_provider_key` is a dedicated `sensitive = true` variable — never a plaintext field inside
> `radius_provider`. Provision `var.radius_shared_secret` from a secrets manager, not a `.tfvars` file in
> version control.
</details>

<details><summary><strong>3 · A non-default authentication protocol</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name          = "10.1.1.50"
    type          = "radius"
    auth_protocol = "chap"
  }
  radius_provider_key = var.radius_shared_secret
}
```

> ℹ️ `auth_protocol` must be one of `chap`, `mschap`, `pap` — validated at plan time.
</details>

<details><summary><strong>4 · A custom port and retry/timeout posture</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name      = "10.1.1.50"
    type      = "radius"
    auth_port = 1645
    retries   = 3
    timeout   = 10
  }
}
```

> ℹ️ `auth_port` (1-65535), `retries` (1-5), and `timeout` (1-60) are enforced client-side at plan time even
> though the live provider schema does not reject out-of-range values offline.
</details>

<details><summary><strong>5 · Periodic server monitoring</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name            = "10.1.1.50"
    type            = "radius"
    monitor_server  = true
    monitoring_user = "svc-monitor"
  }
  radius_provider_key                 = var.radius_shared_secret
  radius_provider_monitoring_password = var.radius_monitoring_password
}
```

> 💡 `monitor_server = true` enables periodic reachability checks against the provider using
> `monitoring_user` / `radius_provider_monitoring_password`. Both password inputs stay sensitive and
> independent.
</details>

<details><summary><strong>6 · A DUO-backed RADIUS provider</strong></summary>

```hcl
module "duo" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name    = "duo-proxy.example.com"
    type    = "duo"
    timeout = 30
  }
  radius_provider_key = var.duo_radius_secret
}
```

> ⚠️ `type = "duo"` requires `timeout >= 30` — Cisco's documented DUO minimum — enforced here at plan time.
> The object is created at `uni/userext/duoext/radiusprovider-{name}`, not `radiusext`.
</details>

<details><summary><strong>7 · Referencing a reachability EPP</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name                 = "10.1.1.50"
    type                 = "radius"
    reachability_epp_dn  = "uni/tn-core-prod/houserext-fake" # illustrative — use a real fvAREpP DN
  }
}
```

> ⚠️ The referenced DN must exist (or be created in the same apply) — the provider's `validate_relation_dn`
> default of `true` fails apply on a dangling reference.
</details>

<details><summary><strong>8 · Referencing a security EPG</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name             = "10.1.1.50"
    type             = "radius"
    security_epg_dn  = module.mgmt_epg.id
  }
}
```

> ℹ️ `security_epg_dn` (`relation_aaa_rs_sec_prov_to_epg`) points at the EPG through which the provider
> server is reachable — a plain DN string, since this is a classic flat relation.
</details>

<details><summary><strong>9 · GUI alias and description</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name        = "10.1.1.50"
    type        = "radius"
    name_alias  = "hq-radius-primary"
    description = "Primary RADIUS server for HQ APIC login"
  }
}
```

</details>

<details><summary><strong>10 · A single provider group</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name = "10.1.1.50"
    type = "radius"
  }

  provider_groups = {
    "hq-radius" = { name = "hq-radius" }
  }
}
```

> 💡 Provider groups are keyed by a stable natural key (typically the group name) so inserting another
> group never churns the set.
</details>

<details><summary><strong>11 · Multiple provider groups with metadata</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name = "10.1.1.50"
    type = "radius"
  }

  provider_groups = {
    "hq-radius"   = { name = "hq-radius", description = "HQ site RADIUS group" }
    "dr-radius"   = { name = "dr-radius", description = "DR site RADIUS group" }
  }
}
```

</details>

<details><summary><strong>12 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = { name = "10.1.1.50", type = "radius" }
  provider_groups = { "hq-radius" = { name = "hq-radius" } }
}

output "radius_provider_dn"    { value = module.radius.id }
output "radius_provider_group" { value = module.radius.provider_group_dns["hq-radius"] }
```

</details>

<details><summary><strong>13 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to AAA administration only —
# not a fabric-wide admin — for day-2 RADIUS configuration changes.
provider "aci" {
  # username    = "svc-aaa-admin"      # an aaa-scoped role, write-scoped to the all security domain
  # private_key = var.apic_private_key # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "radius" {
  source          = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"
  radius_provider = { name = "10.1.1.50", type = "radius" }
}
```

> 🔒 RADIUS provider configuration is fabric-wide AAA; scope the caller's login to `aaa` write privilege
> rather than a general fabric admin where the APIC's role model allows it. Prefer signature-based (X.509)
> auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>14 · Many providers from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  radius_servers = {
    "10.1.1.50" = { name = "10.1.1.50", description = "HQ primary RADIUS" }
    "10.1.1.51" = { name = "10.1.1.51", description = "HQ secondary RADIUS" }
  }
}

module "radius_providers" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"
  for_each = local.radius_servers

  radius_provider      = merge(each.value, { type = "radius" })
  radius_provider_key  = var.radius_shared_secret
}

output "radius_provider_dns" {
  value = { for k, m in module.radius_providers : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` at the caller level to manage a fleet of RADIUS providers from a
> single, auditable map — each with its own provider group set if needed.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → EPG → RADIUS provider referencing it</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) A tenant and application EPG that will front the RADIUS server's reachability.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "infra-mgmt" }
}

# 2) The RADIUS provider, referencing the EPG it is reachable through, plus a
#    provider group for the AAA login domain to assign it into.
module "radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-radius.git?ref=v1.0.0"

  radius_provider = {
    name            = "10.1.1.50"
    type            = "radius"
    auth_protocol   = "pap"
    security_epg_dn = module.ap.id # illustrative — normally an EPG DN, not the AP itself
  }
  radius_provider_key = var.radius_shared_secret

  provider_groups = {
    "core-prod-radius" = { name = "core-prod-radius", description = "Core production RADIUS group" }
  }
}

output "radius_provider_dn" { value = module.radius.id }
output "radius_group_dn"    { value = module.radius.provider_group_dns["core-prod-radius"] }
```

> 🏗️ A tenant-scoped EPG in; a fabric-wide RADIUS provider and provider group out — ready for an AAA login
> domain (owned elsewhere) to assign the provider into the group for APIC login authentication.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `radius_provider` | `object({...})` | ✅ | — | The RADIUS provider: `name` + `type` (required) plus auth posture, metadata, and classic relation DNs. |
| `radius_provider_key` | `string`, sensitive | ❌ | `null` | The RADIUS shared secret. |
| `radius_provider_monitoring_password` | `string`, sensitive | ❌ | `null` | Password for periodic server monitoring. |
| `provider_groups` | `map(object({...}))` | ❌ | `{}` | RADIUS provider groups keyed by a stable natural key. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "radius_provider" {
  type = object({
    name                 = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    type                 = string                                     # REQUIRED. duo | radius
    auth_port            = optional(number, 1812)                     # 1-65535
    auth_protocol        = optional(string, "pap")                    # chap | mschap | pap
    monitor_server       = optional(bool, false)
    monitoring_user      = optional(string, "default")
    retries              = optional(number, 1)                        # 1-5
    timeout              = optional(number, 5)                        # 1-60; >= 30 when type = "duo"
    annotation           = optional(string, "orchestrator:terraform")
    name_alias           = optional(string, null)
    description          = optional(string, null)
    reachability_epp_dn  = optional(string, null)                     # relation_aaa_rs_prov_to_epp
    security_epg_dn      = optional(string, null)                     # relation_aaa_rs_sec_prov_to_epg
  })
}

variable "radius_provider_key" {
  type      = string
  default   = null
  sensitive = true
}

variable "radius_provider_monitoring_password" {
  type      = string
  default   = null
  sensitive = true
}

variable "provider_groups" {
  type = map(object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | RADIUS provider Distinguished Name | Primary cross-module reference. |
| `name` | RADIUS provider host name / IP | For composition / audit. |
| `type` | Provider category (`duo` \| `radius`) | For audit. |
| `provider_group_dns` | Map of `provider_groups` key → group DN | For AAA login-domain wiring. |
| `provider_group_names` | Map of `provider_groups` key → group name | For composition / audit. |

## 🧠 Architecture Notes

- **One keystone, one sibling collection, no true MIT parent-child link.** `aci_radius_provider.this` and
  `aci_radius_provider_group.this` both sit directly under `uni/userext` — the group is not a child of the
  provider's DN. They are managed in the same module because they are authored and reviewed together for a
  given external-authentication rollout, not because the live schema nests one under the other.
- **No membership attribute to wire.** Unlike `terraform-aci-bridge-domain`'s `relation_to_vrf` or similar typed
  relations, the current `aci_radius_provider_group` schema has no attribute assigning member providers into
  a group — `main.tf` therefore does not attempt to link `aci_radius_provider.this` to
  `aci_radius_provider_group.this` beyond co-locating them in the same configuration.
- **Classic (SDKv2) shape throughout.** Both resources use flat attributes: `auth_port` / `retries` /
  `timeout` are string-typed on the wire despite carrying documented numeric ranges, and the AAA relations
  are flat DN strings (`relation_aaa_rs_prov_to_epp`, `relation_aaa_rs_sec_prov_to_epg`), not typed
  `relation_to_*` objects.
- **Bool-as-enum surfacing.** `monitor_server` is a `"disabled"`/`"enabled"` string in the provider; the
  module surfaces it as `bool` (`monitor_server = true` → `"enabled"`) for ergonomics, matching this suite's
  convention for other yes/no-style provider fields.
- **Secrets isolated from the typed object.** `key` and `monitoring_password` are wired from dedicated
  `sensitive = true` variables rather than fields inside `radius_provider`, so the rest of the object stays
  visible in `terraform plan` output.
- **Immutable identity.** `radius_provider.name`, `radius_provider.type` (which changes the DN's parent
  segment), and every `provider_groups[*].name` are force-new — the two `validation` blocks on
  `radius_provider.name` reject ACI-illegal names at plan time, not apply time.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `radius_provider.auth_protocol` | `pap` (provider default) | Set `chap` or `mschap` explicitly. |
| `radius_provider.monitor_server` | `false` (disabled) — no forced periodic checks | Set `true` and supply `monitoring_user` / `radius_provider_monitoring_password`. |
| `radius_provider.reachability_epp_dn` / `security_epg_dn` | `null` — no relation forced | Set either to bind a reachability EPP or security EPG by DN. |
| Secrets (`key`, `monitoring_password`) | Never embedded in `radius_provider`; accepted only as dedicated `sensitive = true` variables | Provision from a secrets manager and pass via the sensitive variable, or leave `null`. |
| `annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `radius_provider` and `provider_groups` object
  types, runs every `validation` block, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): server-side
  enforcement of the documented `auth_port` / `retries` / `timeout` ranges, DN validation of
  `reachability_epp_dn` / `security_epg_dn` (server-side `validate_relation_dn`), and the computed DN
  returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                   = "uni/userext/radiusext/radiusprovider-10.1.1.50"
name                 = "10.1.1.50"
type                 = "radius"
provider_group_dns   = {
  "hq-radius" = "uni/userext/radiusext/radiusprovidergroup-hq-radius"
}
provider_group_names = {
  "hq-radius" = "hq-radius"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `radius_provider.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character host name / IP. |
| `radius_provider.type must be one of: duo, radius` | Unsupported `type` value | Use exactly `duo` or `radius`. |
| `radius_provider.timeout must be >= 30 when radius_provider.type is "duo"` | DUO providers require a longer timeout | Set `timeout = 30` or higher for `type = "duo"`. |
| `radius_provider.auth_port must be between 1 and 65535` (or `retries`/`timeout` range errors) | Value outside the documented range | Correct the value; the live schema does not reject these offline, so this module's own `validation` blocks are the plan-time guardrail. |
| Changing `name` or `type` wants to destroy/recreate the provider | Both are immutable (force-new) | Treat a rename or protocol switch as a migration; expect replacement. |
| Provider group isn't picked up by the AAA login domain | No membership attribute exists in this schema version to assign providers into a group | Assign the provider into the group through the AAA login-domain configuration (out of this module's scope), using this module's `id` / `provider_group_dns` outputs. |
| Apply fails validating `reachability_epp_dn` / `security_epg_dn` | The referenced EPP/EPG does not exist | Create the referenced object first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_radius_provider`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/radius_provider)
- Cisco ACI provider — [`aci_radius_provider_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/radius_provider_group)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `aaaRadiusProvider` and `aaaRadiusProviderGroup` (fabric-wide AAA
  authentication configuration).
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-application-profile`, `terraform-aci-application-epg`
  (for any referenced reachability EPP / security EPG).
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
