# Checks

Forty-four checks in seven areas, written for this catalog. Each has a stage
(F = Foundation, E = Established, A = Advanced), a line on what good looks
like, a line on what a gap looks like, and the evidence families that can
answer it. Family names are in
[evidence-sources.md](evidence-sources.md). "Document" means a record that
says it; "Config" means a live tool shows it.

Result labels, evidence types, and scoring rules are in
[evidence-and-scoring.md](evidence-and-scoring.md).

## 1. Ownership and intent

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 1.1 | A named person at the client owns AI decisions | F | A named executive with authority to approve or stop AI use, recorded and current | Nobody named, or the owner left the company | Documentation, ticketing |
| 1.2 | Outcomes are written down | F | A short ranked list of what the client wants from AI, tied to roles or teams | AI adopted because it exists, with no stated goal | Documentation |
| 1.3 | A recurring review is held | E | A regular meeting or QBR slot with dated notes covering AI | No cadence, or notes older than two quarters | Ticketing, documentation |
| 1.4 | The client has said how much AI may do on its own | E | A written limit on what AI may do without a person checking (draft only, send, delete, spend) | Silence, so each user decides | Documentation, interview |
| 1.5 | Spending limits exist | E | A budget or cap for AI subscriptions and usage-billed services, with an owner | Open-ended purchases on cards, trials left running | License data, documentation |

## 2. Approved tools and policy

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 2.1 | There is a list of approved AI tools | F | A current list naming each tool, its owner, and who may use it | No list, or the list differs from what is installed | Documentation, applications, devices |
| 2.2 | Rules for using AI are written and acknowledged | F | A short standard covering what may and may not be entered, with staff sign-off dates | No standard, or signed by a fraction of users | Documentation, training |
| 2.3 | Unapproved tools are found and handled | F | A recent scan, with each finding approved, replaced, or blocked | Nobody has looked, or findings sit untouched | Devices, applications, `shadow-ai` result |
| 2.4 | Each approved tool had a vendor review | E | A record of where data goes, whether it trains models, retention, and contract terms | Tools approved on a demo | Documentation |
| 2.5 | Exceptions have an owner and an end date | E | A register of exceptions, each with a reason and expiry | Exceptions granted in chat and never revisited | Documentation, ticketing |
| 2.6 | Changes go through approval | E | A defined path for adding a tool, connector, or agent, with records of past requests | Anyone can connect anything | Ticketing, applications |
| 2.7 | An approved alternative exists for banned tools | E | Where a tool is blocked, staff are given a sanctioned option | Blocks with nothing offered, which drives workarounds | Documentation, applications |

## 3. Identity, devices, and access

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 3.1 | Strong sign-in protects everyone who can use AI | F | Multi-factor enforced by policy for all AI users, no legacy sign-in path | Users without enrollment, or policy exclusions with no reason | Identity |
| 3.2 | Access is given by role or group | F | AI licenses and access tied to named groups or a named pilot | Licenses assigned one by one, or to the whole tenant by default | Identity, license data |
| 3.3 | Connected apps and add-ons are reviewed | F | Grants to AI apps listed, with owner, scope, and last review date | Broad consent granted by individual users and never reviewed | Applications |
| 3.4 | Admin rights over AI settings are limited | E | Few named admins for AI platforms, reviewed on a schedule | Shared admin accounts, or many standing admins | Identity, AI vendor admin |
| 3.5 | Devices that reach AI meet a baseline | E | Only managed, compliant devices reach company AI tools | Unmanaged or unknown devices sign in freely | Devices, identity |
| 3.6 | Personal AI accounts are kept apart from work | E | Rules or controls stop work data going to personal AI accounts on company devices | Mixed use with no boundary | Devices, applications, documentation |
| 3.7 | Leavers lose AI access quickly | E | Offboarding includes AI tools, with evidence of timing | Accounts and tokens of former staff still active | Identity, ticketing, AI vendor admin |
| 3.8 | Keys used by AI integrations are controlled | A | Keys stored in a vault, owned, and rotated on a schedule | Keys in scripts, chats, or shared notes | Secrets storage, documentation |
| 3.9 | High-risk work is separated | A | Risky or regulated use runs in its own environment with tighter access | Everything shares one workspace | Identity, devices, documentation |

## 4. Data exposure

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 4.1 | Data that must never go into AI is defined | F | A short list of data classes that stay out, known to staff | No line drawn | Documentation |
| 4.2 | Sensitive content is labeled or classified | E | A labeling scheme in use and applied to a meaningful share of content | No scheme, or labels exist but almost nothing carries one | Data protection |
| 4.3 | Over-shared content was cleaned up before AI search | F | Broadly shared sites and folders reviewed and tightened | Everyone-can-read content within reach of AI search | Data protection |
| 4.4 | External sharing is reviewed | E | A periodic review of links and guests, with removals recorded | Anyone-with-the-link sharing is common | Data protection |
| 4.5 | Loss-prevention rules cover AI destinations | E | Rules or controls that block or warn on sensitive data heading to AI tools | No rules reach AI destinations | Data protection, applications |
| 4.6 | Old and wrong content is cleaned from AI-searched stores | E | A cleanup routine and an owner for each searched repository | Stale drafts and duplicates fed to AI answers | Documentation, data protection |
| 4.7 | Data owners are named | E | Each searched repository has a named business owner | Repositories with no owner | Documentation |

## 5. Monitoring and evidence

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 5.1 | Usage is measured | F | A report of active users and how often, with a baseline | No idea who uses AI | AI vendor admin, license data |
| 5.2 | Logs of AI activity are on and kept | F | Audit logging enabled with a retention period that fits the client | Logging off, or retained for days | Logging, AI vendor admin |
| 5.3 | Risky patterns raise alerts | E | Alerts for unusual volume, odd data movement, or new connections | Nothing alerts | Logging |
| 5.4 | Cost and value are tracked | E | Spend compared with use and results, reviewed regularly | Spend visible only on an invoice | License data, documentation |
| 5.5 | Settings changes are reviewed | E | Changes to AI settings are logged and reviewed against an accepted baseline | Settings drift unnoticed | Logging, `standards-drift` |
| 5.6 | Incident steps cover AI | E | A written plan for a data leak, a harmful output, or a rogue agent, with named contacts | The incident plan never mentions AI | Documentation |

## 6. Rollout and support

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 6.1 | A defined pilot group goes first | F | A named group, an end date, and success measures | Rolled to everyone at once | Identity, documentation |
| 6.2 | The rollout has a way back | F | A written rollback path, tested or at least reviewed | No plan to undo | Documentation |
| 6.3 | Support is ready | E | A runbook, a place to ask for help, and a service desk that can answer first questions | Users on their own after launch | Ticketing, documentation |
| 6.4 | Custom assistants and agents are registered | A | A list with owner, purpose, data reached, and retirement date | Agents nobody can account for | AI vendor admin, documentation |
| 6.5 | Custom builds move through test before use | A | A separate test step and a release check | Built and used in the same place | Documentation, AI vendor admin |

## 7. People and habits

| # | Check | Stage | Good looks like | Gap looks like | Families |
|---|---|---|---|---|---|
| 7.1 | Staff knowledge was measured | E | A baseline of what staff know, with a date | Training assumed | Training |
| 7.2 | Guidance fits each role | E | Role-specific examples and limits | One generic slide for everyone | Training, documentation |
| 7.3 | Local champions exist | E | Named people in teams who help others | No peer help | Documentation |
| 7.4 | Output checking is a rule | F | A standard for when a person must verify AI output before use | Output pasted into client work unchecked | Documentation, training |
| 7.5 | Regulated work is mapped | A | Rules that apply to the client's data and sector are mapped to AI use, with retention and audit trails | Regulated data in scope and no mapping | Documentation, logging |

## Manual evidence interview

When tools cannot answer a check, ask the client owner the matching question
and record the answer as Stated evidence with the date. A Stated answer can
make a check Partly met. It cannot make it Met unless the check is about
having a decision or a person, and the person named is confirmed.
