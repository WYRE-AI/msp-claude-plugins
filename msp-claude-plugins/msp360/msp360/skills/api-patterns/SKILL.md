---
name: "msp360-api-patterns"
description: >
  Use when connecting or calling MSP360 Managed Backup through Conduit.
  Covers provider username and password headers, company and computer (HID)
  identifiers, monitoring vs per-plan tools, plan history date filters, and
  when start/stop plan writes require write-tier access plus human approval.
when_to_use: >-
  When connecting MSP360, calling msp360_* tools, resolving a computer HID, or
  diagnosing MSP360 auth failures. Use when: msp360 api, msp360 mcp, msp360
  hid, msp360 monitoring, or msp360 connection.
---

# MSP360 API Patterns

## Overview

MSP360 Managed Backup (formerly CloudBerry) organizes **companies** →
**computers** (HID) → **backup/restore plans**. Monitoring tools summarize the
latest plan runs across endpoints.

## Anti-triggers

- **Comet, Slide, Axcient, Cove** — different BCDR products.
- **Starting or stopping a plan without approval** — those are writes.

## Connection

| Header | Required |
|---|---|
| `X-MSP360-Username` | Yes |
| `X-MSP360-Password` | Yes |

The server exchanges them for a short-lived bearer token itself.

## Identifiers

| You have | You need | Tool |
|---|---|---|
| Customer name | company id | `msp360_list_companies` |
| Company | computers | `msp360_list_computers` |
| Computer | `hid` | `msp360_get_computer` / list row |
| HID | plans | `msp360_list_plans` with `hid` |

Almost every plan tool requires `hid`. Plan detail tools also need plan `id`
(GUID).

## Tool groups and Conduit tiers

| Group | Tools | Conduit tier |
|---|---|---|
| Companies | `msp360_list_companies`, `msp360_get_company` | read |
| Computers | `msp360_list_computers`, `msp360_get_computer` | read |
| Plans (read) | `msp360_list_plans`, `msp360_get_plan`, `msp360_get_plan_info`, `msp360_get_plan_history` | read |
| Monitoring | `msp360_get_monitoring`, `msp360_get_monitoring_for_user` (`userId`) | read |
| Licenses | `msp360_list_licenses`, `msp360_get_license` | read |
| Writes | `msp360_start_plan`, `msp360_stop_plan` | **write** |

`msp360_start_plan` and `msp360_stop_plan` are Conduit **write** tier. A
write-tier grant and explicit human approval are separate requirements — both
are required before either call. If the tools are missing from the tool list,
say a write-tier MSP360 grant is required.

`msp360_get_plan_history` optionally accepts `year`, `month`, `day`.

**Example — list plans for a computer HID:**

```json
{
  "tool": "msp360_list_plans",
  "arguments": {
    "hid": "COMPUTER-HID-EXAMPLE-001"
  }
}
```

**Example — plan history for one calendar day:**

```json
{
  "tool": "msp360_get_plan_history",
  "arguments": {
    "hid": "COMPUTER-HID-EXAMPLE-001",
    "id": "b2c3d4e5-f6a7-8901-bcde-f12345678901",
    "year": 2026,
    "month": 3,
    "day": 15
  }
}
```

## Error recovery

| Symptom | Usual cause | Resolution |
|---|---|---|
| 401 / login failed | Bad provider username/password | Conduit admin updates the MSP360 connection; do not ask for the password in chat |
| Tool missing (reads) | Connector not granted | Ask a Conduit org admin for an MSP360 grant |
| `msp360_start_plan` / `msp360_stop_plan` missing | No write-tier grant | Ask for write-tier MSP360 access; keep the review read-only until then |
| Empty monitoring/history with success | No recent runs, or wrong HID/plan id | Re-list companies → computers → plans; report "none observed," not healthy |
| Timeout / 5xx | Transient vendor API | Retry once; mark the sweep incomplete until the read succeeds |

A failed read is not a health conclusion. Link health workflows here.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md)
