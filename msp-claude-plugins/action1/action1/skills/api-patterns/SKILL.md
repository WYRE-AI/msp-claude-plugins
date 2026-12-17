---
name: "action1-api-patterns"
description: >
  Use when connecting or calling Action1 through Conduit. Covers OAuth
  client-credentials regions, the X-Action1-* headers, organization scoping,
  the five read-only tools (organizations, endpoints, missing updates,
  policies), reboot_required and missing-update fields on endpoints,
  pagination limits, and common errors.
when_to_use: >-
  When calling any Action1 tool, connecting Action1 in Conduit, choosing a
  region or organization, or diagnosing a failed Action1 call. Use when:
  action1 api, action1 mcp, action1 authentication, action1 region,
  action1 organization, action1 pagination, or action1 401.
---

# Action1 API Patterns

## Overview

Action1 is a cloud patch-management platform. One Conduit connection is one
Action1 API credential that can see one or more organizations (tenants). The
MCP surface is read-only in v1: inventory endpoints, list missing patches, and
list policy instances. Nothing deploys updates or changes automations.

## Anti-triggers

- **NinjaOne, Atera, Datto RMM, or other RMM patch queues** — different
  products. Use those vendors' plugins; this skill only speaks Action1 tools.
- **Deploying or approving patches** — not available on this connector. Say
  the change must be made in the Action1 console.

## Connection

Claude Code reaches Action1 through Conduit (`https://conduit.wyre.ai/v1/mcp`).
Conduit stores the credential at `/connect/action1` and sends:

| Header | Purpose |
|---|---|
| `X-Action1-API-Key` | Client ID |
| `X-Action1-Secret` | Client secret |
| `X-Action1-Region` | Optional; defaults per connection |
| `X-Action1-Default-Org-Id` | Optional default organization |

Valid regions: `NorthAmerica`, `NorthAmerica-2`, `Europe`, `Australia`. There
is no AsiaPacific host; do not invent one. A wrong region usually looks like a
bad credential (401), so confirm region before asking for a new secret.

## Tool surface

| Tool | Required args | Notes |
|---|---|---|
| `action1_list_organizations` | *(none)* | Resolve org ids and names first |
| `action1_list_endpoints` | `organization_id?`, `limit?` | Default limit 100, max 500 |
| `action1_get_endpoint` | `endpoint_id`, `organization_id?` | Includes `reboot_required`, missing-update counters |
| `action1_list_missing_updates` | `organization_id?`, `limit?` | Org-wide missing patches |
| `action1_list_policies` | `organization_id?` | Automation/policy instances |

If `organization_id` is omitted, the server uses `X-Action1-Default-Org-Id`.
When that is unset, the call fails — list organizations and pass an id.

Conduit refuses vendor `*_navigate` tools. Do not call `action1_navigate`. Use
`conduit__my_access` to see granted Action1 tools.

## Endpoint fields that matter for compliance

From `action1_get_endpoint` / list rows (names as returned by Action1):

| Field | Use |
|---|---|
| `reboot_required` | Reboot-pending flag (boolean or yes/no string) |
| `missing_critical_updates` | Critical patch debt on the device |
| `missing_other_updates` | Non-critical patch debt |
| `last_seen` / `status` | Stale or offline agents |
| `name` / `hostname` | Display name |

## Errors

| Symptom | Usual cause | What to do |
|---|---|---|
| 401 / OAuth token failed | Bad key/secret or wrong region | Confirm region; ask for a new secret |
| organization_id required | No default org on the connection | Pass `organization_id` from `action1_list_organizations` |
| 403 on a path that should exist | Action1 often answers unknown routes with 403 | Check the org id and tool name before assuming permissions |

## Related Skills

- [patch-compliance](../patch-compliance/SKILL.md) — missing patches and reboot-pending endpoints per client org
