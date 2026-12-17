---
name: "Action1 Patch Compliance"
description: >
  Review missing or failed patches per Action1 organization (client) and find
  reboot-pending endpoints, using action1_list_organizations,
  action1_list_missing_updates, action1_list_endpoints, and
  action1_get_endpoint. Produces a ranked work list; does not deploy patches.
when_to_use: >-
  When someone asks which Action1 clients are behind on patches, which
  endpoints need a reboot after patching, or wants a patch compliance sweep.
  Use when: action1 missing updates, action1 patch compliance, reboot
  pending, reboot required, missing critical updates, or action1 patch report.
---

# Action1 Patch Compliance

## Overview

Action1's headline value is patch visibility across managed endpoints. This
skill turns that into an MSP work list: which organizations have the most
missing critical updates, which devices still need a reboot, and what to fix
first. Everything is read-only. Deploying updates or forcing reboots happens
in the Action1 console.

## Anti-triggers

- **Connecting Action1 or diagnosing auth/region errors** — use
  `action1-api-patterns`.
- **RMM patch jobs in NinjaOne/Atera/Datto** — different products; use those
  plugins.

## Classification

| Class | Rule | Priority |
|---|---|---|
| **Critical missing** | Org or endpoint shows missing critical updates | 1 |
| **Reboot pending** | `reboot_required` is true / yes | 1 |
| **Other missing** | Non-critical missing updates only | 2 |
| **Stale agent** | Endpoint offline or `last_seen` older than the stale threshold | 2 |
| **Healthy** | No missing critical/other counters and no reboot flag | none |

Default stale threshold: 7 days. State the threshold you used.

## Workflow

1. **Resolve organizations.** Call `action1_list_organizations`. For a named
   client, match the org name and confirm when two names are similar.
2. **Org-wide missing patches.** For each in-scope org, call
   `action1_list_missing_updates` with `organization_id` and `limit` 100–500.
   Page conceptually by raising limit only when the result count equals the
   limit (the tool has no cursor).
3. **Endpoint inventory.** Call `action1_list_endpoints` for the same org.
   Collect hostnames, status, and ids.
4. **Reboot and per-device debt.** For endpoints that look risky (or a sample
   when the fleet is large), call `action1_get_endpoint` and read
   `reboot_required`, `missing_critical_updates`, and
   `missing_other_updates`.
5. **Optional context.** `action1_list_policies` shows which automations exist;
   use it to separate "no policy covering this" from "policy present but
   devices still missing patches".
6. **Report** (see Output). Do not call delete or write tools — none exist on
   this connector, and never recommend permanently deleting endpoint history.

## Output

1. **Summary**: orgs checked, total missing-update rows, reboot-pending count,
   stale-agent count, time of check.
2. **Per-client table**: organization, critical missing (count or top titles),
   other missing, reboot-pending endpoints, stale agents.
3. **Work list**: priority-ordered endpoints with hostname, org, class, and
   the concrete missing update titles when available from
   `action1_list_missing_updates`.
4. **Console next steps**: phrase remediation as operator actions in Action1
   (approve update, schedule reboot). Do not imply the assistant applied them.

## Gotchas

- Missing-update lists are org-scoped. There is no cross-org single call —
  loop organizations deliberately and say when a page may be truncated by
  `limit`.
- `reboot_required` can arrive as a boolean or a yes/no string; treat both.
- A device can be both reboot-pending and critically missing patches. Report
  it once under the higher priority and mention both facts.
- Conduit will not expose `action1_navigate`. Ignore any docs that mention it
  as callable through the gateway.
