---
name: "Comet Backup API Patterns"
description: >
  Comet Backup MCP fundamentals through Conduit: X-Comet-Server-URL,
  X-Comet-Username, and X-Comet-Api-Token headers, Self-Hosted vs Comet-Hosted
  consoles, the 14 non-mutating tools and which four are admin-gated, Unix-epoch
  job date ranges, storage-bucket allow-listing, and common errors.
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

## Storage buckets (vaults)

`comet_backup_list_storage_buckets` and `comet_backup_get_storage_bucket`
(`bucketId`) return allow-listed bucket metadata and size measurements only.
Never expect storage keys in the result.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md) — failed/missed jobs and vault health
