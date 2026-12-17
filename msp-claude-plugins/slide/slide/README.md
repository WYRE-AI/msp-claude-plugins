# Slide Plugin

Claude Code plugin for [Slide](https://slide.tech/) backup/BDR through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/slide-mcp`](https://github.com/WYRE-AI/slide-mcp): read-only agents, devices (Slide Boxes), backups, snapshots, alerts, and restore visibility.

**Read-only v1.** Passphrases and other secrets are stripped by the connector. Every tool is typically **admin-gated** in Conduit because of BCDR sensitivity.

## What It Does

- Backup attempt and snapshot health per agent/client
- Appliance/device (Slide Box) and agent status
- Alert triage and service-verification on snapshots

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install slide
```

Connect at `https://conduit.wyre.ai/connect/slide`.

## Connect Slide in Conduit

| Conduit field | Header |
|---|---|
| API token | `X-Slide-Api-Token` |

Issue a **Read Only** role token in the Slide Console when possible.

## Skills

- [api-patterns](skills/api-patterns/SKILL.md)
- [backup-job-health](skills/backup-job-health/SKILL.md)

## Core tools for health reviews

| Tool | Purpose |
|---|---|
| `slide_list_clients` / `slide_get_client` | Customers |
| `slide_list_devices` / `slide_get_device` | Slide Boxes / appliances |
| `slide_list_agents` / `slide_get_agent` | Protected systems |
| `slide_list_backups` / `slide_get_backup` | Backup attempts |
| `slide_list_snapshots` / `slide_get_snapshot` | Snapshots |
| `slide_get_snapshot_service_verification` | Service verification on a snapshot |
| `slide_list_alerts` / `slide_get_alert` | Alerts |

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
