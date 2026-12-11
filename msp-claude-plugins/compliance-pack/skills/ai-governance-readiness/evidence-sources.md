# Evidence Sources

What each capability family can supply for this skill. This is a planning
map, not a promise about any client. Discovery with `conduit__search_tools`
decides what is live. A family with no tool returned is Not assessed for the
checks that need it.

| Family | Typically answers | Usually cannot answer |
|---|---|---|
| Identity and sign-in | Multi-factor enrollment and enforcement, sign-in policies, group membership, role assignments, account status, and license assignment | What users do inside an AI tool |
| Applications and consent | Enterprise apps, consent grants and their scopes, app owners, and who consented | Whether an app is approved by policy |
| Device and endpoint inventory | Installed software, device compliance, and managed or not | Browser-only AI use |
| Documentation | Policies, standards, approved lists, runbooks, review dates, and owners | Whether anyone follows them. Documented evidence only |
| Ticketing | Change requests, offboarding tickets, review meeting follow-ups, and support volume | Intent or quality |
| Data protection and sharing | Labels, sharing links, guest access, site and folder permissions, and loss-prevention rules | Content meaning |
| Logging and alerting | Whether audit logs are on, retention, alert rules, and recent events | Activity in tools that do not send logs |
| Secrets storage | That an entry exists, its owner, and age | Never read or print secret values |
| Training | Course completion, quiz scores, and dates | Real behavior |
| AI vendor administration | Seats, usage counts, workspace settings, connected tools, and admins | Other vendors |
| License and billing data | Seats, spend, and renewals | Value delivered |

## Source precedence

When two sources disagree, prefer the one closest to the system of record (a
live setting over a rollup, a rollup over a document), prefer newer readings,
and report the disagreement as a finding.

## Cross-skill inputs

- `shadow-ai` supplies check 2.1 when it has been run for the client. Quote its
  coverage limits. If it has not been run, offer to run it, and do not repeat
  its scan here.
- `standards-drift` supplies check 4.3 when a baseline exists.
- `evidence-mapping` defines how to weigh Configured against Documented
  evidence for any check in this list.

## Manual evidence

Where a tool cannot supply a reading, the report may list a manual step for a
tech or the client owner (an interview question, a screenshot, an export).
Manual evidence enters the report only when the tech pastes it in, with the
date and who supplied it.
