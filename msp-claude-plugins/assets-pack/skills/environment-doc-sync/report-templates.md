# Report templates

## Coverage matrix

For each domain (endpoints, network, identity, backup, contacts/sites):

| Domain | Observed source | Documented source | Status |
|---|---|---|---|
| Endpoints | [tool or none] | [tool or none] | Checked / Partial / Not assessed |
| ... | | | |

Partial means truncated pages, missing admin-tier audit tools, or
permission errors. Say which. Do not classify New or Gone for a domain
while either required inventory for that classification is Partial or
Not assessed.

## Drift report (per client)

```
Environment Doc Sync: [Client]
Run: [timestamp]  Staleness threshold: [N] days  Doc system: [IT Glue|Hudu|PSA CI]
Proposal ID: [proposalId]  Sources checked: [list]  Unavailable: [list]

NEW (observed, undocumented; doc inventory complete): [count]
- [identity]  Observed: [fields] via [tool] at [time]  Evidence: Observed

CHANGED (matched; positive evidence both sides; completeness not required): [count]
- [identity]  field [name]
  Documented: [value] ([doc tool], updated [time])
  Observed: [value] ([live tool] at [time])
  Evidence: Observed + Documented

GONE (documented, not seen; live inventory complete): [count]
- [identity]  Documented: [summary] ([doc tool], updated [time])
  Confidence: [low|medium] - [why not seen is not proof of absence]
  Live inventory complete: yes
  Evidence: Documented; live side searched and complete

STALE (record older than threshold, no field conflict): [count]
- [identity]  last updated [time]  ([doc tool])

NOT ASSESSED
- [domain or field]: [reason, including truncated or incomplete inventory]
```

Never list an item under Gone when the live inventory for that domain is
truncated or unavailable. Never list an item under New when the doc
inventory for that domain is truncated or unavailable. Those stay under
NOT ASSESSED.

## Proposed change set

Group by client, then by action. Each item needs an ID for approval.
IDs use `CS-<clientSlug>-<proposalId>-<n>`. `clientSlug` is the normalized
client display name (lowercase, no punctuation, spaces/hyphens collapsed)
plus a stable platform ID suffix from the resolving directory so two
clients that normalize the same stay distinct. A new proposalId
invalidates prior approvals.

```
CHANGE SET: [Client]  proposalId: [proposalId]  (pending approval; nothing applied)

CREATE
- CS-[clientSlug]-[proposalId]-[n]: create [record type] [suggested name]
  Fields: [non-secret field = value, ...]
  Evidence: [tool, timestamp]  Platform: [Hudu|IT Glue|manual]

UPDATE FIELD
- CS-[clientSlug]-[proposalId]-[n]: update [record id/name] field [name]
  From (documented): [value]
  To (observed): [value]
  Evidence: [tool, timestamp]  Platform: [...]
  Apply via: [exact tool name, or "manual - no write tool exposed"]

ARCHIVE CANDIDATE
- CS-[clientSlug]-[proposalId]-[n]: archive [record id/name]
  Reason: Gone with [confidence] confidence; live inventory complete
  Apply via: [archive tool, or "manual - no archive tool / would require delete"]
```

Never include password values, PSKs, config dumps, or credentials found in
free-text notes or article bodies. Redact those as
`[redacted: <kind> present]`. For password metadata gaps, say e.g.
"password record missing for linked asset" or "username present, URL
missing."

## Draft PSA tickets

Only for items that need a human (ambiguous identity match, archive
candidate, or apply-via-manual gap). Default output is draft text. Create
a ticket only after the MSP's own chat message in this session names the
PSA as the platform and the CS-IDs or draft ticket IDs to file, and an
open-duplicate search returns none. An approval that named Hudu or IT
Glue never covers ticket creation. Approval does not carry across
sessions.

```
DRAFT TICKET: [Client]
Title: Doc sync: [short topic]
Body:
  Change set items: CS-[clientSlug]-[proposalId]-[n], ...
  Why human needed: [ambiguous match | archive review | no write tool | IT Glue publish]
  Evidence (non-secret): ...
  Suggested next step: ...
```

## Apply report (after approval)

```
APPLY: [Platform]  approved items: CS-[clientSlug]-[proposalId]-[...]
Approval: MSP chat message in this session naming these CS-IDs and this platform
Proposal ID verified (still the last presented set): [proposalId]
- CS-[...]: [tool] -> success | failure ([error with secrets redacted]) | skipped (not approved)
  Visibility: staged (not live until human publish) | live | n/a
Secrets written: none
Platforms touched this step: [one]
Client IDs verified before each write: [ids]
Pending human follow-up: [IT Glue publish in UI only after explicit publish approval line naming CS-ID/document ID, if any]
Hudu plain-text escape applied: [yes: HTML-escaped < > & and markdown links/images neutralized on all written free-text fields]
Article freshness: [re-read matched approved from-content | aborted conflict, proposal regenerated | n/a]
```

For IT Glue section creates/updates, always mark Visibility as staged and
list publish under Pending human follow-up. Do not call `publish_document`.
Require a separate MSP chat publish approval line before the human
publishes. For every Hudu write, confirm imported free-text was
HTML-escaped (`<`, `>`, `&`) and markdown links/images were neutralized
(rule 11). For Hudu article updates, also record the freshness re-read
result.

Quote tool or API error text only after redacting credentials, tokens, and
other secrets. A failure message never carries a password or key into the
report.
