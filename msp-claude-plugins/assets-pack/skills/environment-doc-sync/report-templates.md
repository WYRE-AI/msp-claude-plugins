# Report templates

## Coverage matrix

For each domain (endpoints, network, identity, backup, contacts/sites):

| Domain | Observed source | Documented source | Status |
|---|---|---|---|
| Endpoints | [tool or none] | [tool or none] | Checked / Partial / Not assessed |
| ... | | | |

Partial means truncated pages, missing admin-tier audit tools, or
permission errors. Say which.

## Drift report (per client)

```
Environment Doc Sync: [Client]
Run: [timestamp]  Staleness threshold: [N] days  Doc system: [IT Glue|Hudu|PSA CI]
Sources checked: [list]  Unavailable: [list]

NEW (observed, undocumented): [count]
- [identity]  Observed: [fields] via [tool] at [time]  Evidence: Observed

CHANGED: [count]
- [identity]  field [name]
  Documented: [value] ([doc tool], updated [time])
  Observed: [value] ([live tool] at [time])
  Evidence: Observed + Documented

GONE (documented, not seen): [count]
- [identity]  Documented: [summary] ([doc tool], updated [time])
  Confidence: [low|medium] - [why not seen is not proof of absence]
  Evidence: Documented; live side Not assessed or not matched

STALE (record older than threshold, no field conflict): [count]
- [identity]  last updated [time]  ([doc tool])

NOT ASSESSED
- [domain or field]: [reason]
```

## Proposed change set

Group by client, then by action. Each item needs an ID for approval.

```
CHANGE SET: [Client]  (pending approval; nothing applied)

CREATE
- CS-[n]: create [record type] [suggested name]
  Fields: [non-secret field = value, ...]
  Evidence: [tool, timestamp]  Platform: [Hudu|IT Glue|manual]

UPDATE FIELD
- CS-[n]: update [record id/name] field [name]
  From (documented): [value]
  To (observed): [value]
  Evidence: [tool, timestamp]  Platform: [...]
  Apply via: [exact tool name, or "manual - no write tool exposed"]

ARCHIVE CANDIDATE
- CS-[n]: archive [record id/name]
  Reason: Gone with [confidence] confidence; [note]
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
  Change set items: CS-[n], ...
  Why human needed: [ambiguous match | archive review | no write tool]
  Evidence (non-secret): ...
  Suggested next step: ...
```

## Apply report (after approval)

```
APPLY: [Platform]  approved items: CS-[...]
Approval: MSP chat message in this session naming these CS-IDs and this platform
- CS-[n]: [tool] -> success | failure ([error with secrets redacted]) | skipped (not approved)
Secrets written: none
Platforms touched this step: [one]
Client IDs verified before each write: [ids]
```

Quote tool or API error text only after redacting credentials, tokens, and
other secrets. A failure message never carries a password or key into the
report.
