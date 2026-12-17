---
name: "slide-api-patterns"
description: >
  Use when connecting or calling Slide BCDR through Conduit. Covers
  X-Slide-Api-Token auth, admin gating of the read-only tool surface,
  client → device → agent hierarchy, backup and snapshot listing filters,
  secret redaction, and restore visibility tools that must not be confused
  with starting a restore.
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
lists. List tools page with `offset` / `limit` (defaults 0 / 10).

**Example — agents for one client:**

```json
{
  "tool": "slide_list_agents",
  "arguments": {
    "client_id": "client_01EXAMPLE",
    "limit": 50,
    "offset": 0,
    "sort_by": "hostname"
  }
}
```

**Example response shape (abridged, fake ids):**

```json
{
  "data": [
    {
      "id": "agent_01EXAMPLE",
      "hostname": "fs01.contoso.local",
      "client_id": "client_01EXAMPLE",
      "device_id": "device_01EXAMPLE"
    }
  ]
}
```

## Restore visibility vs restore execution

Tools such as `slide_list_file_restores`, `slide_get_file_restore`,
`slide_list_image_exports`, and `slide_list_virtual_machines` **read** existing
restore artifacts. They do not start restores. Say so if the operator asks to
recover a system.

## Error recovery

| Symptom | Usual cause | Resolution |
|---|---|---|
| Slide tools missing from the tool list | No Conduit Slide grant, or read grant hides admin-gated Slide tools | Ask a Conduit org admin for the needed Slide grant/tier. Prefer a Read Only Slide console role for the token — do not rotate the token yourself |
| 401 / auth failed | Invalid or revoked API token | Conduit admin repairs the Slide connection credentials. Keep the vendor token read-only; never paste it into chat |
| Empty list with HTTP success | No matching rows, or filters too narrow | Widen filters once; report "none observed," not healthy |
| Timeout / 5xx | Transient Slide API | Retry once; mark the review incomplete until reads succeed |

Until required reads succeed, report incomplete coverage — not a clean bill of
health.

## Related Skills

- [backup-job-health](../backup-job-health/SKILL.md)
