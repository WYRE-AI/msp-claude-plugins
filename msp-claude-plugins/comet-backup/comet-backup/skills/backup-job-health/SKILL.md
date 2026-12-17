---
name: "comet-backup-backup-job-health"
description: >
  Use when triaging failed or missed Comet Backup jobs, checking
  storage-bucket (vault) health, or reporting restore-related job age.
  Covers comet_backup_list_recent_jobs, comet_backup_list_jobs_for_date_range,
  comet_backup_get_job, and comet_backup_list_storage_buckets. Read-only; no
  restores or deletes.
when_to_use: >-
  When someone asks which Comet backups failed, which jobs were missed, whether
  vaults/buckets look healthy, or how old the last restore-related job is. Use
  when: comet backup failed, comet missed backup, comet vault health, comet
  storage bucket, or comet job triage.
---

# Comet Backup Job Health

## Overview

Daily Comet health for an MSP: which jobs failed, which protected users look
quiet, and whether storage buckets still report sensible size/measurement
data. All tools are non-mutating.

## Anti-triggers

- **Connection or tier problems** — use `comet-backup-api-patterns`.
- **Other BCDR products** — use Slide, MSP360, Axcient, Cove, or Datto plugins.

## Classification

Inspect job objects returned by the list/get tools. Field names vary by Comet
version; classify from status/type/time fields actually present:

| Class | Rule | Priority |
|---|---|---|
| **Failed** | Status indicates failure / error / aborted | 1 |
| **Missed / stale** | No successful backup job for a user/device within the RPO window | 1 |
| **Warning** | Completed with errors / partial | 2 |
| **Vault concern** | Bucket missing, size measurement stalled, or org suspended signals | 2 |
| **Healthy** | Recent success within RPO | none |

Default RPO window: 48 hours (state it). Use 24 hours for multi-daily schedules.

## Workflow

If any required read fails or a needed tool is missing, follow recovery in
`comet-backup-api-patterns`. Distinguish auth/query failure from a successful
empty result. Do not conclude health from an incomplete sweep — report
incomplete coverage instead.

1. **Confirm the console.** `comet_backup_server_info` (and optional
   `comet_backup_server_stats` with the required `Simple` boolean).
2. **Recent failures.** `comet_backup_list_recent_jobs`. Collect failed and
   warning jobs; group by username / device identifiers present on each row.
3. **Windowed sweep.** `comet_backup_list_jobs_for_date_range` with `start` /
   `end` epoch seconds covering at least one RPO window (often 7 days for
   trend). Example:

```json
{
  "tool": "comet_backup_list_jobs_for_date_range",
  "arguments": { "start": 1735689600, "end": 1736294400 }
}
```

4. **Drill in.** `comet_backup_get_job` with `jobId`. Use
   `comet_backup_get_job_log` only when Admin tier is available and the human
   needs error text.
5. **Live devices.** `comet_backup_list_live_devices` to separate "quiet
   because offline" from "quiet while online".
6. **Vault / bucket health.** `comet_backup_list_storage_buckets`, then
   `comet_backup_get_storage_bucket` for buckets that look empty, huge, or
   without a completed size measurement.
7. **Users / orgs (admin).** When granted, `comet_backup_list_users` /
   `comet_backup_get_user` and `comet_backup_list_organizations` to map jobs
   to customers. Skip cleanly if admin tools are absent; note the gap.
8. **Restore-test age.** This connector has **no dedicated restore-test
   registry**. If job type/description fields identify restore jobs, report
   the newest restore job's age per user. Otherwise state that automated
   restore-test age is not available from these tools and must be taken from
   the MSP's restore-test log.

Never recommend deleting jobs, users, or buckets.

## Output

1. Summary counts (failed, missed, warning, buckets checked) plus any
   incomplete-coverage note
2. Work list: user/device, class, last success age, last failure reason if known
3. Vault/bucket notes
4. Restore-test age section (data or explicit gap)

## Gotchas

- Date-range arguments are Unix seconds, not milliseconds.
- Admin tools may be invisible on read-only Conduit grants.
- Storage keys are never returned; do not chase them.
- An empty successful job list is "none observed," not "portfolio healthy."
