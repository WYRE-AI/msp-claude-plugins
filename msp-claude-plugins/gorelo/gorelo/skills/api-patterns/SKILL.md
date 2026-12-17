---
name: "Gorelo API Patterns"
description: >
  Gorelo PSA MCP fundamentals through Conduit: X-Gorelo-Api-Key and us/au
  region, cursor pagination (pageSize 1–200), array filters such as statusIds
  and clientIds, the ticket Sla payload shape, response truncation, retries on
  429, and the rule never to recommend destructive delete tools.
when_to_use: >-
  When calling any Gorelo tool, connecting Gorelo in Conduit, paging ticket or
  client lists, or diagnosing Gorelo 401/403/429 errors. Use when: gorelo api,
  gorelo mcp, gorelo pagination, gorelo region, gorelo cursor, or gorelo
  connection.
---

# Gorelo API Patterns

## Overview

Gorelo is an MSP PSA. The Conduit connector exposes generated tools named
`gorelo_<verb>_<noun>` over Gorelo's REST API. Lists use opaque cursors.
Ticket rows carry a nested `Sla` object used by the SLA review skill.

## Anti-triggers

- **HaloPSA, Autotask, ConnectWise PSA, or Freshdesk queues** — use those
  plugins. Field models differ even when vocabulary overlaps.
- **Whether to delete a ticket or client** — refuse. See Destructive policy.

## Connection

| Header | Required |
|---|---|
| `X-Gorelo-Api-Key` | Yes |
| `X-Gorelo-Region` | No (`us` or `au` only) |

Connect at `/connect/gorelo`. Conduit drops client-supplied `X-Gorelo-*`
headers and injects the stored values.

## Pagination and filters

- Pass `cursor` from the previous page; omit it on the first call.
- `pageSize` is clamped to 1–200 (default 50).
- Multi-value filters (`statusIds`, `clientIds`, `priorityIds`, …) are arrays
  in the tool arguments.
- Ticket sort: `sortBy` `updatedOn` (default) or `createdOn`; `sortOrder`
  `desc` (default) or `asc`.
- Responses over ~100KB may truncate with an explicit marker — narrow filters
  or `pageSize` and continue the cursor.

## Ticket identifiers and SLA shape

Resolve clients with `gorelo_list_clients` / `gorelo_get_client`. Resolve open
statuses with `gorelo_list_ticket_statuses` before filtering `statusIds`.

On `gorelo_list_tickets` / `gorelo_get_ticket`, tickets include `Sla` shaped
like:

```json
{
  "Sla": {
    "FirstResponse": {
      "ElapsedBusinessMinutes": 42
    }
  }
}
```

`ElapsedBusinessMinutes` is null until the ticket has a first response. Priority
public scale: None=0, Urgent=1, High=2, Normal=3, Low=4.

## Destructive policy

Never call or recommend `gorelo_delete_*` tools (tickets, clients, contacts,
time entries, documents, contracts, and similar). For remediation, use status
updates the human approves, or direct them to the Gorelo console. Archive;
never permanently delete.

## Errors

| Status | Meaning |
|---|---|
| 401 | Bad or revoked API key |
| 403 | Key lacks permission for that tool |
| 404 | Unknown id — re-list |
| 429 | Retried by the server (Retry-After); if it still fails, wait and narrow |

## Related Skills

- [ticket-sla-review](../ticket-sla-review/SKILL.md) — SLA breaches and stale tickets per client
