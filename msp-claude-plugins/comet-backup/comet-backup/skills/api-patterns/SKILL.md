---
name: "comet-backup-api-patterns"
description: >
  Use when connecting or calling Comet Backup through Conduit. Covers
  X-Comet-Server-URL, X-Comet-Username, and X-Comet-Api-Token headers,
  Self-Hosted vs Comet-Hosted consoles, the 14 non-mutating tools and which
  four are admin-gated, Unix-epoch job date ranges, storage-bucket
  allow-listing, and common errors.
when_to_use: >-
  When connecting Comet Backup in Conduit, calling any comet_backup_* tool, or
  diagnosing auth, tier, or server-URL failures. Use when: comet backup api,
  comet mcp, comet server url, comet api token, or comet admin tier.
---

# Comet Backup API Patterns

## Overview

This connector talks to the customer's Comet Management Console REST API. It
is deliberately separate from Comet Integrated MCP, which only exists on some
Self-Hosted editions. All fourteen tools are non-mutating.

## Anti-triggers

- **MSP360, Slide, Axcient, Cove, or Datto BCDR** — different backup products.
- **Starting a restore or deleting a vault** — not available; use the Comet
  console.

## Connection

| Header | Required |
|---|---|
| `X-Comet-Server-URL` | Yes — HTTPS Management Console origin |
| `X-Comet-Username` | Yes |
| `X-Comet-Api-Token` | Yes — admin personal API token |

Connect at `/connect/comet-backup`. Account Portal tokens are wrong for this
API.

## Tool surface and tiers

| Tier | Tools |
|---|---|
| read | `comet_backup_server_info`, `comet_backup_server_stats`, `comet_backup_list_live_devices`, `comet_backup_list_recent_jobs`, `comet_backup_list_user_jobs`, `comet_backup_list_jobs_for_date_range`, `comet_backup_get_job`, `comet_backup_list_storage_buckets`, `comet_backup_get_storage_bucket`, `comet_backup_list_policies` |
| admin | `comet_backup_list_users`, `comet_backup_get_user`, `comet_backup_get_job_log`, `comet_backup_list_organizations` |

If an admin tool is missing from the tool list, say Conduit Admin access is
required. Do not work around it.

## Job queries

- `comet_backup_list_recent_jobs` — console-wide recent jobs
- `comet_backup_list_user_jobs` — requires `username`
- `comet_backup_list_jobs_for_date_range` — requires `start` and `end` as Unix
  epoch **seconds**
- `comet_backup_get_job` — requires `jobId` (GUID)
- `comet_backup_get_job_log` — admin; large logs may arrive truncated

**Example — date-range jobs (Unix seconds):**

```json
{
  "tool": "comet_backup_list_jobs_for_date_range",
  "arguments": {
    "start": 1735689600,
    "end": 1736294400
  }
}
```

**Example — single job:**

```json
{
  "tool": "comet_backup_get_job",
  "arguments": {
    "jobId": "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
  }
}
```

## Storage buckets (vaults)

`comet_backup_list_storage_buckets` and `comet_backup_get_storage_bucket`
(`bucketId`) return allow-listed bucket metadata and size measurements only.
Never expect storage keys in the result.

## Error recovery

| Symptom | Usual cause | Resolution |
|---|---|---|
| 401 / auth failed | Bad username, token, or wrong server URL | Confirm Self-Hosted vs Comet-Hosted origin; Conduit admin updates the Comet connection — do not paste tokens into chat |
| Tool missing from the list | Read grant hides admin tools, or connector not granted | Say which tier/grant is missing; ask a Conduit org admin. Do not invent a workaround |
| Empty job list with HTTP success | No jobs in window, or filters too narrow | Widen `start`/`end` once; if still empty, report "no jobs observed," not "all healthy" |
| Timeout / 5xx / truncated log | Transient console or oversized log | Retry once; narrow the window or use `comet_backup_get_job` without the full log. Mark the sweep incomplete until the read succeeds |

A failed or incomplete read is not a health conclusion. Health reviews must
link here and report incomplete coverage until required tools succeed.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md) — failed/missed jobs and vault health
