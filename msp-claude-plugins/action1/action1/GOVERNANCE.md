# Action1 plugin — governance and safety model

Unofficial. Community-built plugin for Action1 through Conduit. Not affiliated
with, endorsed by, or sponsored by Action1.

## What it connects as

This plugin does not hold credentials. It reaches Action1 through the WYRE
Conduit gateway (`https://conduit.wyre.ai/v1/mcp`).

- No Action1 API secret is stored on the technician's machine or in this repo.
- The credential is an Action1 API key + secret with an optional default org.
- Every call carries operator identity in the gateway audit log.

## Tool permission groups

Confirm the live grant in the Conduit access editor.

| Group | What it can do | Tools |
|---|---|---|
| **Read** | Inventory and patch visibility only | `action1_list_organizations`, `action1_list_endpoints`, `action1_get_endpoint`, `action1_list_missing_updates`, `action1_list_policies` |
| **Write** | *Empty in this plugin* | None |
| **Delete** | *Empty* | None |

**This plugin documents a read-only v1 surface.** Patch deploy and policy
mutation are out of scope. Recommend console actions; do not imply a write
happened.

## Data handling

- Endpoint hostnames, users, IPs, and patch inventories are customer operational
  data. Share only with people allowed to see that client.
- Never paste API keys or secrets into chat, tickets, or reports.
- Archive evidence; never recommend permanently deleting Action1 records.
