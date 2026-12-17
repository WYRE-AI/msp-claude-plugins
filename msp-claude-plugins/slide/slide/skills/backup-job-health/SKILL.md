---
name: "slide-backup-job-health"
description: >
  Use when triaging Slide backup attempt failures, snapshot gaps,
  appliance/device and agent status, or service-verification age. Covers
  slide_list_alerts, slide_list_backups, slide_list_snapshots,
  slide_list_agents, and slide_list_devices. Read-only; never deletes
  snapshots or devices.
when_to_use: >-
  When someone asks which Slide backups failed, which agents lack recent
  snapshots, or whether Slide Boxes look healthy. Use when: slide backup
  failed, slide snapshot, slide agent offline, slide device status, slide
  alerts, or slide backup triage.
---

# Slide Backup Job Health

## Overview

Sweep alerts and recent backup attempts, then confirm snapshot currency and
device/agent health per client. All reads.

## Anti-triggers

- **Auth / tool discovery** — `slide-api-patterns`.
- **Other BCDR vendors** — use their plugins.

## Classification

| Class | Rule | Priority |
|---|---|---|
| **Failed backup** | Backup attempt failed / errored; or open critical alert on agent/device | 1 |
| **Snapshot stale** | Newest snapshot older than RPO | 1 |
| **Verification stale** | `slide_get_snapshot_service_verification` missing/old beyond restore-test policy | 2 |
| **Device/agent unhealthy** | Device or agent offline / alerting | 1 |
| **Healthy** | Recent successful backup + snapshot within RPO | none |

Default RPO: 48 hours. Default verification policy age: 30 days (state both).

## Workflow

If Slide tools are missing or a read fails, follow recovery in
`slide-api-patterns`. Distinguish a missing Conduit grant from invalid vendor
credentials. Report incomplete coverage until reads succeed; keep the vendor
token read-only.

1. **Clients.** `slide_list_clients` to scope the portfolio or match a name.
2. **Alerts.** `slide_list_alerts` (unresolved first when the filter allows).
3. **Devices.** `slide_list_devices` / `slide_get_device` for appliance health.
4. **Agents.** `slide_list_agents` filtered by client/device; `slide_get_agent`
   for schedule/retention context.
5. **Backup attempts.** `slide_list_backups` for the agent/device/time window;
   `slide_get_backup` on failures. Example:

```json
{
  "tool": "slide_list_backups",
  "arguments": {
    "agent_id": "agent_01EXAMPLE",
    "backup_started_after": "2026-03-10T00:00:00Z",
    "limit": 50,
    "sort_by": "start_time"
  }
}
```

6. **Snapshots.** `slide_list_snapshots` per agent; note newest age. For
   restore-test age, call `slide_get_snapshot_service_verification` on recent
   snapshots when the human cares about verification, not only existence.
7. Never recommend deleting snapshots, agents, or devices.

## Output

Per-client summary (plus incomplete-coverage if blocked), then work list:
client, device, agent, class, last successful backup/snapshot age, alert
titles, verification age or "not checked".

## Gotchas

- Admin gating may hide the whole Slide tool set on read-only Conduit grants.
- Secret fields are redacted; absence of a passphrase is expected.
- Empty successful lists are "none observed," not "all healthy."
