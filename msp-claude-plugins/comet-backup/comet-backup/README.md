# Comet Backup Plugin

Claude Code plugin for [Comet Backup](https://www.cometbackup.com/) Management Console REST API through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/comet-backup-mcp`](https://github.com/WYRE-AI/comet-backup-mcp). Works for Self-Hosted and Comet-Hosted consoles (Comet's Integrated MCP is Self-Hosted Advanced/Enterprise only).

**Non-mutating.** No restores, deletes, or console admin writes.

## What It Does

- **Backup/restore job health** from recent jobs and date-range queries
- **Storage bucket (vault) inventory** with allow-listed metadata only
- **Live device and user/org visibility** (some tools admin-gated)

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install comet-backup
```

Connect at `https://conduit.wyre.ai/connect/comet-backup` after installing `wyre-gateway`.

## Connect Comet Backup in Conduit

| Conduit field | Header | Notes |
|---|---|---|
| Management Console URL | `X-Comet-Server-URL` | HTTPS origin of the customer's console |
| Username | `X-Comet-Username` | Dedicated API admin recommended |
| API token | `X-Comet-Api-Token` | Admin personal token (`AuthType=Token`) |

Do not use Comet Account Portal bearer tokens.

## Skills

- [api-patterns](skills/api-patterns/SKILL.md): headers, SSRF-safe server URL, tiers, tool catalog
- [backup-job-health](skills/backup-job-health/SKILL.md): failed/missed jobs, vault/bucket health, restore-job age limits

## Tools

| Tool | Conduit tier |
|---|---|
| `comet_backup_server_info` | read |
| `comet_backup_server_stats` | read |
| `comet_backup_list_live_devices` | read |
| `comet_backup_list_recent_jobs` | read |
| `comet_backup_list_user_jobs` | read |
| `comet_backup_list_jobs_for_date_range` | read |
| `comet_backup_get_job` | read |
| `comet_backup_list_storage_buckets` | read |
| `comet_backup_get_storage_bucket` | read |
| `comet_backup_list_policies` | read |
| `comet_backup_list_users` | admin |
| `comet_backup_get_user` | admin |
| `comet_backup_get_job_log` | admin |
| `comet_backup_list_organizations` | admin |

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
