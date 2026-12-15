---
description: Recurring per-client environment discovery vs documentation drift report, proposed doc change set, and draft tickets (read-only until approved)
argument-hint: "[client]"
arguments: [client]
---

# Doc Sync

Compares what live systems show for a client against the documentation
system of record, then returns a field-level drift report, a proposed
change set, and draft PSA tickets for human judgment. Read-only by
default. Applies only explicitly approved writes, one platform at a time.
Archives never delete. Never copies secrets.

## Prerequisites

- WYRE MCP Gateway connected (`conduit`)
- At least one live source (RMM, network, identity, or backup) and ideally
 one documentation system (IT Glue, Hudu, or PSA configuration items used
 as docs). Partial coverage is allowed; missing families are Not assessed

## Steps

1. **Discover available tools.** Call `conduit__search_tools` for devices,
  network inventory, users, MFA, licenses, backups, configurations,
  assets, articles, password metadata, contacts, and tickets. Never
  assume a vendor's tool surface.

2. **Resolve scope.** `client` is required for a full change set. If
  omitted, list clients that have both some Observed data and some
  Documented data, show a one-line drift summary per client, and ask
  which client to run in full.

3. **Run the `environment-doc-sync` skill** for that client: pull Observed
  and Documented inventories, match by serial then hostname then IP or
  tag, classify New / Changed / Gone / Stale, and label every field
  Observed, Documented, or Not assessed.

4. **Produce** the coverage matrix, drift report, proposed change set, and
  draft tickets for ambiguous matches, archive candidates, and gaps with
  no write tool. Do not write to any doc platform or create tickets yet.

5. **On explicit approval only:** apply approved change-set items one
  platform at a time, report each write result, then create only approved
  tickets after an open-duplicate search. Never delete doc records; never
  copy secrets.

## Arguments

- `client` (optional for portfolio summary, required for a full sync):
 Client or organization name

## Examples

### Portfolio summary

```
/assets-pack:doc-sync
```

### Single client

```
/assets-pack:doc-sync "Acme Corp"
```

## Output

Coverage matrix, New / Changed / Gone / Stale tables, proposed change set
(pending approval), draft tickets, and Not assessed gaps. See the skill's
`report-templates.md`.

## Related

- Skill: `environment-doc-sync`
- First-time onboarding baseline: `client-discovery-agent` (wyre-gateway)
- Billing/security plane reconciliation: `asset-reconciliation-auditor`
- Single-vendor doc audits: Hudu or IT Glue `documentation-auditor`
