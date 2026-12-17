---
name: "MSP360 API Patterns"
description: >
  MSP360 Managed Backup MCP fundamentals through Conduit: provider username and
  password headers, company and computer (HID) identifiers, monitoring vs
  per-plan tools, plan history date filters, and when start/stop plan writes
  require human approval.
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

## Tool groups

| Group | Tools |
|---|---|
| Companies | `msp360_list_companies`, `msp360_get_company` |
| Computers | `msp360_list_computers`, `msp360_get_computer` |
| Plans (read) | `msp360_list_plans`, `msp360_get_plan`, `msp360_get_plan_info`, `msp360_get_plan_history` |
| Monitoring | `msp360_get_monitoring`, `msp360_get_monitoring_for_user` (`userId`) |
| Licenses | `msp360_list_licenses`, `msp360_get_license` |
| Writes | `msp360_start_plan`, `msp360_stop_plan` |

`msp360_get_plan_history` optionally accepts `year`, `month`, `day`.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md)
