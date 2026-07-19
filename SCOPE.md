# SCOPE.md — terraform-aci-radius

## Design intent

Manage a Cisco ACI **RADIUS authentication provider** together with the **RADIUS provider group(s)** used to
reference it from an AAA login domain, as one coherent unit. Both objects are fabric-scoped AAA
configuration — they live directly under `uni/userext`, not under any tenant — and are typically defined,
reviewed, and rolled out together as part of the same external-authentication change. The provider
(`aci_radius_provider`, class `aaaRadiusProvider`) is the keystone; the provider group
(`aci_radius_provider_group`, class `aaaRadiusProviderGroup`) is a named container an AAA login domain
points at to reach a set of RADIUS servers. The current provider schema exposes no membership attribute
linking a group back to its member providers (see Provider gotchas), so this module manages the group
container itself; the login domain that assigns providers into that group is owned elsewhere.

## In scope

- `aci_radius_provider.this` — the RADIUS provider (single keystone), including its authentication
  protocol/port/retry/timeout posture, the metadata tail, and its two classic flat AAA relations
  (`relation_aaa_rs_prov_to_epp`, `relation_aaa_rs_sec_prov_to_epg`).
- `aci_radius_provider_group.this` — RADIUS provider groups, created with `for_each` over a typed
  `provider_groups` map keyed by a stable natural key (typically the group name).

## Out of scope / consumed by DN

- Any Provider Reachability EPP (`fvAREpP`) or Attachable Target Group / EPG (`fvATg`) referenced by
  `radius_provider.reachability_epp_dn` / `radius_provider.security_epg_dn` — owned by their own modules and
  consumed as a plain DN string.
- The AAA login domain that assigns this provider into a provider group (`aaaProviderRef` membership) — not
  exposed by the current provider schema and not managed by this module; consumed by reference once
  available.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `radius_provider` | object({...}) | caller (host/type + auth posture + metadata + classic relation DNs) |
| `radius_provider_key` | string, sensitive | caller (out of band; the RADIUS shared secret) |
| `radius_provider_monitoring_password` | string, sensitive | caller (out of band; periodic-monitoring password) |
| `provider_groups` | map(object({...})) | caller |

This module takes **no parent DN** — both resources are fabric-scoped AAA objects created directly under
`uni/userext`, never a tenant.

## 🔑 Required APIC Roles & Privileges

- Role `aaa` (or a custom role with **aaa** write privilege) scoped to the `all` security domain — RADIUS
  providers and provider groups are fabric-wide AAA configuration, not tenant-scoped, and typically require
  fabric-administrator privilege to create or modify.
- **Read** on any Provider Reachability EPP / Attachable Target Group referenced by the classic relations.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider
  configured and authenticated by the caller (never in this module); in production, `insecure = false` with
  proper CA trust.
- If `radius_provider.reachability_epp_dn` or `radius_provider.security_epg_dn` is set, the referenced EPP /
  EPG must exist (or be created in the same apply) so the provider's DN validation passes.
- For `radius_provider.type = "duo"`, the fabric's DUO integration prerequisites (a DUO proxy reachable from
  the APIC) are configured out of band — this module only manages the ACI-side provider object.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | RADIUS provider DN (`uni/userext/radiusext/radiusprovider-{name}` or `uni/userext/duoext/radiusprovider-{name}`) | AAA login-domain configuration (out of scope here) |
| `name` | RADIUS provider host name / IP | composition / audit |
| `type` | Provider category (`duo` \| `radius`) | audit |
| `provider_group_dns` | Map of `provider_groups` key → group DN | AAA login-domain configuration (out of scope here) |
| `provider_group_names` | Map of `provider_groups` key → group name | composition / audit |

## Provider gotchas

- `radius_provider.name` is immutable (force-new) — a change replaces the provider. `provider_groups[*].name`
  is likewise immutable per group.
- **No parent DN on either resource.** Neither `aci_radius_provider` nor `aci_radius_provider_group` exposes
  a `parent_dn`, `tenant_dn`, or any other parent-linking attribute in the live schema — both are created
  directly under `uni/userext`, confirmed against the live provider schema (not a doc assumption).
- **`type` determines the DN, not a parent variable.** Setting `radius_provider.type = "radius"` places the
  object under `uni/userext/radiusext/...`; `type = "duo"` places it under `uni/userext/duoext/...`. There is
  no separate variable for this — it is entirely driven by `type`.
- **Provider groups always live under `radiusext`, even for a `type = "duo"` provider.**
  `aci_radius_provider_group` is only ever addressed at `uni/userext/radiusext/radiusprovidergroup-{name}` —
  the live schema gives it no `duoext` counterpart. Pairing this module's `provider_groups` with a
  `type = "duo"` keystone does not create an API-level link between the two; group with `type = "radius"`
  providers for a meaningful pairing.
- **No membership linkage exposed.** The live schema for `aci_radius_provider_group` carries only
  `name` / `annotation` / `name_alias` / `description` — no attribute (typed `relation_to_*` or classic
  flat `relation_*`) assigns member providers into a group. That assignment happens through the AAA login
  domain, which is out of this module's scope.
- Both resources are **classic (SDKv2) resources**: enum arguments (`type`, `auth_protocol`,
  `monitor_server`) are validated with the classic `expected X to be one of [...], got ...` message shape
  (confirmed by probing the live provider), and the provider's two AAA relations are flat
  `relation_aaa_rs_prov_to_epp` / `relation_aaa_rs_sec_prov_to_epg` DN-string attributes, not typed
  `relation_to_*` objects.
- `auth_port`, `retries`, and `timeout` are provider-typed as strings; the live schema does not enforce their
  documented numeric ranges (1-65535, 1-5, 1-60) at plan time (confirmed by probing the live provider), so
  this module enforces them client-side via `number`-typed inputs with `validation {}` blocks, then converts
  with `tostring()`. A real APIC still enforces these server-side regardless.
- **DUO timeout floor.** Cisco documents that `timeout` must be `>= 30` when `type = "duo"`; this module
  enforces that cross-field rule at plan time even though the schema does not.
- `key` (the RADIUS shared secret) and `monitoring_password` are accepted only through the dedicated
  `radius_provider_key` / `radius_provider_monitoring_password` sensitive variables, never embedded in the
  `radius_provider` object, so the rest of the provider stays visible in plan output.
- `validate_relation_dn` (provider default `true`) fails apply if `reachability_epp_dn` or `security_epg_dn`
  points at a DN that does not exist — fix the missing object rather than disabling validation.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_radius_provider.this` and provider
  groups are a `for_each` map keyed by a stable natural key (never `count`), so adding a group never churns
  the set.
- Per this suite's secure-by-default convention, the minimal call (`name` + `type`) yields PAP authentication,
  periodic server monitoring off, and no forced reachability/security-group relation — nothing permissive by
  omission.
- Per this suite's secrets convention, the shared secret and monitoring password are supplied only as
  dedicated `sensitive = true` variables, never as plaintext fields inside `radius_provider`.
- Per this suite's type-is-the-contract convention, every closed enum and every documented numeric range is
  validated at plan time with an actionable `error_message`, even where the live provider schema does not
  enforce the numeric ranges client-side.
- Per this suite's identity convention, the keystone `id` (its DN) is emitted first, followed by `name`,
  `type`, and the provider-group DN/name maps, for downstream wiring into AAA login-domain configuration.
