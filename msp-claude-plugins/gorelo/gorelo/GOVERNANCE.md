# Gorelo plugin — governance and safety model

Unofficial. Community-built plugin for Gorelo through Conduit. Not affiliated
with, endorsed by, or sponsored by Gorelo.

## What it connects as

Credentials live only in Conduit. The gateway injects `X-Gorelo-Api-Key` and
optional `X-Gorelo-Region` (`us` / `au`).

## Destructive operations

Gorelo's connector can expose delete tools (`gorelo_delete_ticket`,
`gorelo_delete_client`, and others). **Never recommend permanently deleting
tickets, clients, contacts, time entries, or documents.** Prefer status
changes, closing, or archiving workflows the human already uses. Litigation
hold: archive, never delete.

## Recommended agent policy

- Read tools: allow for SLA and queue reviews
- Write tools (`gorelo_create_*`, `gorelo_update_*`): human approval before each
  mutating call
- Destructive tools: refuse. Do not suggest a permanent delete, even when the
  operator says it is required. Prefer archive or an approved status change.
