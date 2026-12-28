---
name: "ops-pack-repeat-ticket-root-cause"
description: >
  Use when looking across closed tickets, not just the open board, for
  recurring problems. Finds problems that keep coming back by grouping 90 days
  of PSA tickets, closed ones included, by device, user and normalized issue
  type: how to pull the history from each PSA family, what counts as a
  pattern, how to separate recurrence from a one-off burst or a single noisy
  user, how to propose one permanent fix per pattern, and how to hand the
  result over as a draft problem ticket for a technician to approve.
when_to_use: >-
  Use when: repeat tickets, recurring issue, same problem every week, keeps
  coming back, printer every Monday, VPN broken after every patch, root cause,
  problem ticket, permanent fix, chronic device, repeat caller, ticket
  recurrence, top ticket generators.
---

# Repeat Ticket Root Cause

## Overview

Each ticket is closed correctly and the problem still returns. This skill reads
closed history across a 90-day window, finds the recurrences, and proposes one
permanent fix per pattern. It is read-only and built to run on a schedule. The
only write is a draft problem ticket created after a technician approves.

## Anti-triggers

- **Duplicates and stale tickets on the open board**, use `ops-pack-board-hygiene`.
- **Investigating one live incident across vendors**, use
  `shared-skills-incident-correlation`.
- **Predicting hardware failure from RMM telemetry** — this skill works from
  ticket text and links, not telemetry.

## Key Concepts

### Three grouping keys

Group the same 90-day set three ways (device, user, issue type) and keep the
views separate — each points at a different fix. See the grouping table in
[REFERENCE.md](./REFERENCE.md). Prefer the key that explains the most tickets.

### What counts as a pattern

Defaults when the org has not documented its own (say which you used):

- **3 or more tickets** in 90 days on the same key.
- At least **2 distinct dates** more than 24 hours apart. One afternoon burst
  is not a recurrence — hand it to `ops-pack-board-hygiene` as duplicates.
- A fresh pattern needs a **closed-and-returned** instance. If every ticket is
  still open, report an open cluster, not a repeat.
- Look for **cadence** (same weekday or time of month) as the lead clue.

### Normalizing issue type

Group on, in order: the PSA's category/sub-category when filled consistently,
then fuzzy subject match after stripping client names, ticket numbers and
hostnames. Match subjects across devices. Never use the linked asset to split
or merge issue-type clusters. If categories are mostly blank or "Other", say
grouping fell back to subject text.

### Not a pattern

Exclude onboarding/offboarding/password resets (volume only), alert-generated
monitoring tickets, and a single noisy user (conversation, not infrastructure).

## Pulling the ticket history

Discover PSA tools with `conduit__search_tools`. Pull 90 days in all statuses
per client (filters/paging in [REFERENCE.md](./REFERENCE.md)). Report the share
of tickets with a linked device. Always pass `pageSize: 500` on Autotask:

```json
{
  "tool": "autotask_search_tickets",
  "arguments": {
    "companyID": 12345,
    "createdAfter": "2026-09-29T00:00:00Z",
    "createdBefore": "2026-12-28T00:00:00Z",
    "pageSize": 500
  }
}
```

If returned count is `>= pageSize`, split the window and pull again
([REFERENCE.md](./REFERENCE.md)).

## Common Workflows

### Weekly sweep (all clients)

1. Discover the PSA tools. Resolve status and category IDs from the PSA's list
   tools rather than assuming their meaning.
2. For each client, pull the 90-day window in all statuses, with device,
   contact, category, subject, created and closed dates.
3. Drop excluded request types and alert-generated tickets into a "volume
   only" count.
4. Group three ways, apply pattern thresholds, and compute cadence. Walk
   qualifying patterns in priority order (issue-type, then device, then user).
   For each pattern, count only tickets still unassigned; reserve those tickets
   only if that remaining set still meets the threshold, otherwise leave them
   for lower-priority patterns. Each reserved ticket counts toward exactly one
   draft; keep other matching keys as supporting evidence.
5. Infer likely root cause from notes and resolutions. The same workaround
   repeated four times is the clearest sign of a missing permanent fix.
6. Rank by total time logged across the pattern's tickets
   (`autotask_search_time_entries`, `cw_search_time_entries`) or by ticket
   count when time is unavailable — never multiply the two.
7. Compare to last week's run if kept; mark each pattern new, continuing, or
   resolved (no new tickets in 30 days after a fix).
8. Produce the report and drafts below.

### One-client or one-device drill-down

Run steps 2–7 for that scope only, and include the full ticket list behind
each pattern, newest first.

## Output

Per client, patterns ranked by cost: key, counts, cadence if any, repeated
workaround, root cause and evidence, one proposed permanent fix, and cost.
Where the cause is a guess, write "hypothesis" and name the confirming check.
See [REFERENCE.md](./REFERENCE.md) for a worked report example.

### Draft problem ticket

One draft per pattern, never per ticket. Include linked ticket numbers, the
evidence and proposed fix; leave assignee empty. Show the draft and stop.
Create only after technician approval, using the PSA create-ticket tool —
all four are Conduit **`write`** (verified in vendor `GOVERNANCE.md`):

- `autotask_create_ticket` (`write`)
- `cw_create_ticket` (`write`)
- `halopsa_tickets_create` (`write`)
- `superops_tickets_create` (`write`)

Autotask field and Problem-type details are in [REFERENCE.md](./REFERENCE.md).
Do not close or merge the original tickets.

## Error Handling

- **No PSA connected:** say there is no history to analyze and stop.
- **No closed tickets returned:** check the closed-status filter. Autotask with
  omitted `status` returns only open tickets (false "no repeats"); closed-only
  pulls miss the open ticket that is the latest return.
- **Window not fully covered:** name partial clients and exclude them from
  ranking. Autotask: always `pageSize: 500` (default 25; `page` ignored); if
  count `>= pageSize`, split with `createdBefore`/`createdAfter`; if a split
  still hits the cap, mark that client partial and exclude it from ranking.
- **Few or no linked devices / missing notes:** fall back to category/subject
  and state what was missing.

## Best Practices

State the window, thresholds and grouping fields in every report. Report what
the data shows and what it does not.

## Related Skills

- [Board Hygiene](../board-hygiene/SKILL.md): open-board duplicates; the burst
  case this skill excludes
- [SLA Escalation Playbooks](../sla-escalation-playbooks/SKILL.md): when a
  recurring problem also keeps putting tickets at SLA risk

## Reference

- [REFERENCE.md](./REFERENCE.md) — PSA history-pull table, grouping keys,
  create-ticket Conduit tiers, Autotask create fields, report example
