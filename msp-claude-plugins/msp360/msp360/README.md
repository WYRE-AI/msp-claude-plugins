# MSP360 Plugin

Claude Code plugin for [MSP360](https://www.msp360.com/) Managed Backup Service through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/msp360-mcp`](https://github.com/WYRE-AI/msp360-mcp).

## What It Does

- Company and managed computer inventory
- Account-wide monitoring of latest plan runs
- Per-computer plan status and history for failed/missed backups

`msp360_start_plan` / `msp360_stop_plan` can change running jobs — require
explicit human approval before calling them. Prefer read tools for health
reviews.

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install msp360
```

Connect at `https://conduit.wyre.ai/connect/msp360`.

## Connect MSP360 in Conduit

| Conduit field | Header |
|---|---|
| Provider portal username | `X-MSP360-Username` |
| Provider portal password | `X-MSP360-Password` |

## Skills

- [api-patterns](skills/api-patterns/SKILL.md)
- [backup-job-health](skills/backup-job-health/SKILL.md)

## Tools

| Tool | Purpose |
|---|---|
| `msp360_list_companies` / `msp360_get_company` | Customers |
| `msp360_list_computers` / `msp360_get_computer` | Endpoints (`hid`) |
| `msp360_list_plans` / `msp360_get_plan` / `msp360_get_plan_info` / `msp360_get_plan_history` | Plans and history |
| `msp360_get_monitoring` / `msp360_get_monitoring_for_user` | Latest plan-run status |
| `msp360_list_licenses` / `msp360_get_license` | License inventory |
| `msp360_start_plan` / `msp360_stop_plan` | Write — approval required |

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
