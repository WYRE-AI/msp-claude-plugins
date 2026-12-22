# Gorelo Plugin

Claude Code plugin for [Gorelo](https://www.gorelo.io/) PSA through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/gorelo-mcp`](https://github.com/WYRE-AI/gorelo-mcp): tickets, clients, contacts, assets, contracts, and related PSA surfaces.

Prefer **read** tools for reviews. Write tools exist on the connector; destructive deletes must never be recommended (litigation hold: archive, never delete).

## What It Does

- **Ticket SLA and stale-queue review** per client using Gorelo's ticket `Sla` payload and status filters
- **Client / contact / asset lookup** to scope a review
- **API patterns** for cursor pagination, region, and Conduit tiers

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install gorelo
```

This plugin ships no `.mcp.json`. Install `wyre-gateway` (or a workflow pack) for `https://conduit.wyre.ai/v1/mcp`, then connect Gorelo at `https://conduit.wyre.ai/connect/gorelo`.

## Connect Gorelo in Conduit

| Conduit field | Header |
|---|---|
| API key | `X-Gorelo-Api-Key` |
| Region (`us` or `au`) | `X-Gorelo-Region` |

## Skills

- [api-patterns](skills/api-patterns/SKILL.md): auth, cursor paging, ticket filters, destructive-tool policy
- [ticket-sla-review](skills/ticket-sla-review/SKILL.md): SLA first-response gaps and stale open tickets per client

## Key ticket tools

| Tool | Purpose |
|---|---|
| `gorelo_list_clients` | Resolve client ids |
| `gorelo_list_ticket_statuses` | Map status ids (open vs closed) |
| `gorelo_list_tickets` | Cursor-paged tickets with filters |
| `gorelo_get_ticket` | Full ticket including `Sla` |
| `gorelo_list_ticket_comments` | Conversation age / first response context |
| `gorelo_update_ticket` | Write — only with explicit human approval |
| `gorelo_delete_ticket` | Destructive — **never recommend** |

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
