---
name: "Slide API Patterns"
description: >
  Slide BCDR MCP fundamentals through Conduit: X-Slide-Api-Token auth, admin
  gating of the read-only tool surface, client → device → agent hierarchy,
  backup and snapshot listing filters, secret redaction, and restore visibility
  tools that must not be confused with starting a restore.
when_to_use: >-
  When connecting Slide, calling slide_* tools, or diagnosing Slide auth or
  admin-tier failures. Use when: slide api, slide mcp, slide api token, slide
  agent, slide device, or slide connection.
---

# Slide API Patterns

## Overview

Slide protects systems with **agents** backed up to **devices** (Slide Boxes),
organized under **clients**. The connector exposes 43 read-only GET tools.
Passphrases and similar secrets are stripped before results reach you.

## Anti-triggers

- **Starting backups, restores, or rebooting a Slide Box** — not available on
  this read-only surface; use the Slide console.
- **Comet / MSP360 / Axcient / Cove** — different products.

## Connection

| Header | Required |
|---|---|
| `X-Slide-Api-Token` | Yes |

Prefer a Read Only console role for the token.

## Hierarchy

| Layer | List / get tools |
|---|---|
| Account | `slide_list_accounts`, `slide_get_account` |
| Client | `slide_list_clients`, `slide_get_client` |
| Device (appliance) | `slide_list_devices`, `slide_get_device`, `slide_get_device_network` |
| Agent | `slide_list_agents`, `slide_get_agent` |
| Backup attempts | `slide_list_backups`, `slide_get_backup` |
| Snapshots | `slide_list_snapshots`, `slide_get_snapshot`, `slide_get_snapshot_service_verification` |
| Alerts | `slide_list_alerts`, `slide_get_alert` |

Agents and backups accept filters such as device, client, agent, and time
range arguments as defined on each tool. Pass only arguments the tool schema
lists.

## Restore visibility vs restore execution

Tools such as `slide_list_file_restores`, `slide_get_file_restore`,
`slide_list_image_exports`, and `slide_list_virtual_machines` **read** existing
restore artifacts. They do not start restores. Say so if the operator asks to
recover a system.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md)
