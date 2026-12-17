---
name: "MSP360 Backup Job Health"
description: >
  Find failed or missed MSP360 backup plans and unhealthy endpoints using
  msp360_get_monitoring, msp360_list_companies, msp360_list_computers,
  msp360_list_plans, msp360_get_plan_info, and msp360_get_plan_history.
  Read-first; start/stop plan only with explicit approval.
when_to_use: >-
  When someone asks which MSP360 backups failed, which endpoints missed a run,
  or wants a daily backup health check. Use when: msp360 failed backup,
  msp360 missed backup, msp360 monitoring, msp360 plan history, or msp360
  backup triage.
---

# MSP360 Backup Job Health

## Overview

Start from account-wide monitoring, then drill into company → computer → plan
history for anything unhealthy. Default path uses only read tools.

## Anti-triggers

- **Auth / HID discovery help** — `msp360-api-patterns`.
- **Other backup vendors** — Comet, Slide, Axcient, Cove, Datto plugins.

## Classification

| Class | Rule | Priority |
|---|---|---|
| **Failed** | Latest plan status/monitoring row indicates failure/error | 1 |
| **Missed / stale** | No successful run within RPO window | 1 |
| **Warning** | Completed with warnings/errors | 2 |
| **Offline endpoint** | Computer unreachable while plans are due | 2 |
| **Healthy** | Recent success | none |

Default RPO: 48 hours.

## Workflow

1. **Account pulse.** `msp360_get_monitoring` for latest plan-run status across
   endpoints. Optionally `msp360_get_monitoring_for_user` when scoped.
2. **Map customers.** `msp360_list_companies` to attach company names.
3. **Endpoint scope.** `msp360_list_computers` (and `msp360_get_computer`) for
   HIDs that look failed, stale, or offline.
4. **Plans.** For each HID in the work list: `msp360_list_plans`, then
   `msp360_get_plan_info` / `msp360_get_plan_history` for failing plan ids.
5. **Writes.** Only if the human explicitly asks to retry or stop a run:
   confirm company, computer name, `hid`, and plan `id`, then
   `msp360_start_plan` or `msp360_stop_plan`.
6. Never recommend permanently deleting plan history or computers.

## Output

Summary counts, then a work list: company, computer, HID, plan name/id,
class, last success age, last error snippet when present.

## Gotchas

- Monitoring is the fastest sweep; plan history is the evidence trail.
- HIDs are required — do not guess them from hostnames without a list/get.
