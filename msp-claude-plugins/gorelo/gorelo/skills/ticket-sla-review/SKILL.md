---
name: "gorelo-ticket-sla-review"
description: >
  Use when finding SLA first-response gaps and stale open tickets per
  Gorelo client. Covers gorelo_list_clients, gorelo_list_ticket_statuses,
  gorelo_list_tickets, and gorelo_get_ticket. Ranks breaches and aging
  queues; never deletes tickets.
when_to_use: >-
  When someone asks which Gorelo tickets breached SLA, which clients have stale
  open tickets, or wants a morning SLA / aging queue review. Use when: gorelo
  sla, gorelo first response, stale tickets, aging tickets, ticket backlog
  gorelo, or sla breach report.
---

# Gorelo Ticket SLA Review

## Overview

Gorelo tickets expose an `Sla.FirstResponse.ElapsedBusinessMinutes` value once
a first response exists, and stay null while waiting. Combined with status,
priority, and `UpdatedOn`, that is enough for an MSP SLA and stale-queue
sweep. This skill is read-first. Closing or reassigning tickets needs explicit
human approval before any `gorelo_update_ticket` call. Never delete tickets.

## Anti-triggers

- **Auth, paging, or region setup** — use `gorelo-api-patterns`.
- **SLA reporting in HaloPSA / Autotask / ConnectWise** — use those plugins.

## Classification

Defaults (state them in the report; adjust when the user gives contract times):

| Class | Rule | Priority |
|---|---|---|
| **First-response SLA risk** | Open ticket, `Sla.FirstResponse.ElapsedBusinessMinutes` is null, and business-time age since `CreatedOn` exceeds the first-response target (see below — never use calendar age against a business-minute target) | 1 |
| **Needs SLA verification** | Open ticket, `ElapsedBusinessMinutes` is null, and no reliable business-time source is available | 2 |
| **Slow first response** | `ElapsedBusinessMinutes` present and greater than the first-response target | 1 |
| **Stale open** | Open ticket, `UpdatedOn` older than the stale threshold | 2 |
| **Waiting on them** | `IsWaitingOnThem` true — note separately; do not treat as tech breach without context | 3 |
| **Healthy open** | Open, recently updated, first response within target | none |

Default first-response target: 240 business minutes (4 hours) when the contract
is unknown. Default stale threshold: 3 days since `UpdatedOn`. Closed statuses
are excluded after you resolve them via `gorelo_list_ticket_statuses`.

When `ElapsedBusinessMinutes` is null, do **not** compare calendar age since
`CreatedOn` to the business-minute target (nights and weekends inflate
calendar age and create false breaches). Prefer business minutes from the
ticket payload if another SLA field supplies them, or from the tenant's
business calendar when the operator provides one. If neither is available,
classify the ticket as **Needs SLA verification**, not as a breach.

## Workflow

1. **Resolve clients.** `gorelo_list_clients` (follow `cursor` until done). For
   one named client, match and confirm ambiguous names.
2. **Map statuses.** `gorelo_list_ticket_statuses`. Build the open-status id
   list (anything not clearly closed/resolved/cancelled for this tenant).
3. **List open tickets.** `gorelo_list_tickets` with `statusIds`, optional
   `clientIds`, `pageSize` 100–200, `sortBy` `updatedOn`, `sortOrder` `asc`
   for oldest activity first. Page with `cursor` until exhausted or you hit a
   stated page budget.
4. **Classify** each row using `CreatedOn`, `UpdatedOn`, `Priority`, `Sla`,
   and `IsWaitingOnThem`.
5. **Drill in** on priority 1 tickets with `gorelo_get_ticket` and, when
   first-response timing is unclear, `gorelo_list_ticket_comments` (oldest
   first) to see whether any public reply exists.
6. **Report.** Do not call `gorelo_delete_ticket` or any other delete tool.

## Output

1. **Summary**: clients in scope, open tickets checked, counts per class,
   targets used, check time (UTC).
2. **Per-client table**: breaches, slow first responses, stale opens.
3. **Work list**: ticket `DisplayNumber` / `Number`, title, client, priority,
   class, age, `ElapsedBusinessMinutes`, or "needs SLA verification" when
   business time is unavailable (never label those as breaches).
4. **Suggested operator actions**: reassign, add a public reply, or update
   status — only after the human approves any write.

## Gotchas

- Gorelo's published `Sla` model currently exposes first-response timing, not
  a separate resolution-due clock. Do not invent resolution SLA fields.
- Priority ids are the public scale (Urgent=1 … Low=4), not a 1–5 severity
  borrowed from another PSA.
- A full page with a next cursor means the queue continues — say so if you
  stop early.
- Never recommend permanent deletion of tickets (litigation hold).
