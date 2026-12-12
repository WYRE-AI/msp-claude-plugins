# Checks

Forty-one checks in five areas, written for this catalog. Each check is a
question the review answers for one client, a stage (F = Foundation,
E = Established, A = Advanced; a review at a stage also covers every earlier
stage's checks), what to pull from the tools or ask the client
owner, and the evidence families that can supply it. Family names are in
[evidence-sources.md](evidence-sources.md).

The areas run from what the tools can show most directly to what depends most
on people. How to turn evidence into Met, Partly met, Gap, or Not assessed is
in [evidence-and-scoring.md](evidence-and-scoring.md).

## 1. What AI can reach

| # | Question | Stage | Pull or ask | Families |
|---|---|---|---|---|
| 1.1 | Is content that every employee can open kept out of AI search? | F | Sites, folders, and libraries shared with the whole company or by open link, and whether the AI search scope includes them | Data protection and sharing |
| 1.2 | Are links and guest accounts that reach outside the company looked at on a schedule? | E | Count of open links and guest users, and the date of the last cleanup ticket | Data protection and sharing, and ticketing |
| 1.3 | Is there a plain list of information types that stay out of AI prompts and uploads, and can staff find it? | F | The list, its date, and where it is published. If none is found, ask the client owner | Documentation |
| 1.4 | Can sensitive files be told apart by a label or category? | E | Label policies, and roughly what share of files in AI-searched stores carry any label | Data protection and sharing |
| 1.5 | Does a warning or block fire when sensitive data heads to an AI site or app? | E | Loss-prevention policies whose scope includes AI destinations or browser uploads | Data protection and sharing, and applications |
| 1.6 | Which apps hold permission to read company data on behalf of an AI product? | F | App grants from AI publishers, their scopes, who consented, and when each was last reviewed | Applications |
| 1.7 | Where do the keys and tokens that AI integrations use live? | A | Vault entries for AI integrations (that they exist, owner, and age). Search documents and tickets for keys pasted in plain text and report the location only, never the value | Secrets storage, documentation, and ticketing |
| 1.8 | Does every store that AI searches have a business person who answers for it, and is old material pruned? | E | Owner fields on sites and libraries, and the date of the last pruning work | Documentation, data protection and sharing, and ticketing |

## 2. AI in use

| # | Question | Stage | Pull or ask | Families |
|---|---|---|---|---|
| 2.1 | Does the client's list of allowed AI tools match what is installed and connected? | F | The allowed list, then installed software and app grants, and the difference between them. Use the `shadow-ai` result if it exists | Documentation, devices, and applications |
| 2.2 | For each allowed product, do we know whether the vendor may train on client data and how long it keeps it? | E | Notes from the vendor review, and the vendor admin setting where the connector exposes it | Documentation, and AI vendor administration |
| 2.3 | Who holds an AI seat, and how many of them use it in a month? | F | Seat assignments compared with monthly active use. Each case maps to one result. Met: both figures are known, and no seat is idle, or idle seats are within the client's own target, or no target is set and a review of idle seats is recorded in the review window. Partly met: only one figure is known, or both are known, idle seats exceed the target, and a review of idle seats is recorded in the review window. Gap: both figures are known, some seats are idle, idle seats exceed the target or no target is set, and no review of idle seats is recorded in the review window. Not assessed: neither figure is known | License and billing, and AI vendor administration |
| 2.4 | Is usage-billed AI capped, and does someone own the bill? | E | Budgets or caps on usage billing, the named owner, and any trials bought on cards found in tickets | License and billing, and ticketing |
| 2.5 | Does AI spend line up with what the client gets out of it? | E | A quarter of spend set against active users and any recorded results | License and billing, and documentation |
| 2.6 | Can every custom assistant or agent be traced to a person, a purpose, the data it touches, and an end date? | A | Agents listed in the vendor admin console compared with any register the client keeps | AI vendor administration, and documentation |
| 2.7 | Are custom builds tried away from live users before release? | A | A separate workspace or environment, and release tickets that show a trial step | AI vendor administration, and ticketing |

## 3. Accounts and devices

| # | Question | Stage | Pull or ask | Families |
|---|---|---|---|---|
| 3.1 | Must every AI user pass a second sign-in factor, with older sign-in methods closed? | F | Factor registration per AI user, sign-in policies that cover AI apps, and any exclusions with their reasons | Identity and sign-in |
| 3.2 | Are AI seats handed out through groups rather than one person at a time? | F | How seats are assigned, and whether a whole-company default is on | Identity and sign-in, and license and billing |
| 3.3 | How many people can change AI settings, and when were they last checked? | E | Admin role holders on AI platforms, shared admin accounts, and the last review date | Identity and sign-in, and AI vendor administration |
| 3.4 | Must a device be managed and healthy before it reaches company AI? | E | Device rules on AI apps, and sign-ins from unmanaged devices | Devices, and identity and sign-in |
| 3.5 | On company devices, is work kept out of personal AI accounts? | E | Browser or app rules that separate work and personal accounts, and installed AI apps signed in with personal accounts where visible | Devices, applications, and documentation |
| 3.6 | When someone leaves, how long until their AI access and tokens are gone? | E | Offboarding tickets, account disable times, and seat removal in AI vendor consoles | Identity and sign-in, ticketing, and AI vendor administration |
| 3.7 | Does the most sensitive AI work happen in a separate space with tighter access? | A | A separate workspace, group, or tenant for the riskiest people or information, and how its access differs | Identity and sign-in, AI vendor administration, and documentation |

## 4. Watch and respond

| # | Question | Stage | Pull or ask | Families |
|---|---|---|---|---|
| 4.1 | Are logs of AI activity switched on, and kept long enough for this client? | F | Audit log status for AI apps and the retention period | Logging and alerting, and AI vendor administration |
| 4.2 | Would anyone be told about odd AI behavior, such as a usage spike, a bulk download, or a new app grant? | E | Alert rules that cover AI apps and grants, and recent alerts | Logging and alerting |
| 4.3 | Are changes to AI settings caught and compared with what was agreed? | E | Setting change history, and the `standards-drift` result if a baseline exists | Logging and alerting |
| 4.4 | If AI leaks data, gives a harmful answer, or an agent misbehaves, does the incident plan say what to do and who to call? | E | The incident plan, searched for AI scenarios and named contacts | Documentation |
| 4.5 | Is AI on the agenda of a regular client meeting, with notes kept? | E | Meeting tickets or notes from the last two quarters that mention AI | Ticketing, and documentation |

## 5. Decisions and people

| # | Question | Stage | Pull or ask | Families |
|---|---|---|---|---|
| 5.1 | Who at the client can say yes or no to AI, and is that person still there? | F | A named decision maker in client records, checked against active accounts | Documentation, and identity and sign-in |
| 5.2 | What does the client want AI to achieve, in order of priority? | F | Goals recorded in QBR notes or planning documents. If none, ask | Documentation |
| 5.3 | Has the client decided which AI actions need a human sign-off before they happen? | E | A recorded decision on actions such as sending, deleting, or paying. If none, ask | Documentation |
| 5.4 | Do staff have written rules for AI use, and have they confirmed reading them? | F | The rules document, its date, and confirmation records | Documentation, and training |
| 5.5 | When someone gets an exception, is it written down with a reason and an end date? | E | Exception records in tickets or documents, and any that have run past their end date | Ticketing, and documentation |
| 5.6 | How does a new tool, connector, or agent get approved, and is there a trail? | E | The approval steps and past requests in tickets | Ticketing, and applications |
| 5.7 | When a tool is blocked, is an allowed tool offered for that task? | E | Block rules compared with the allowed list | Applications, and documentation |
| 5.8 | Did a small group try AI first, and did the trial end with a recorded result? | F | Trial group membership, dates, and the outcome notes | Identity and sign-in, and documentation |
| 5.9 | Could the client switch AI back off quickly if something went wrong? | F | Written steps for removing seats and connectors, and whether anyone has walked through them | Documentation |
| 5.10 | Is there a known route for AI questions, and can the service desk answer the common ones? | E | A help page or runbook, and AI tickets with their outcomes | Ticketing, and documentation |
| 5.11 | Do staff know when they must double-check AI output before using it? | F | Guidance on checking output, and where it is taught | Documentation, and training |
| 5.12 | Has staff AI knowledge been measured, and does guidance differ by job? | E | Assessment results with dates, and job-specific material | Training, and documentation |
| 5.13 | Are there go-to people inside teams that colleagues can ask? | E | Names recorded in client documentation. If none, ask | Documentation |
| 5.14 | For regulated clients, are the sector's rules tied to how AI is used, including which records are kept? | A | A mapping document and log retention settings for AI apps | Documentation, and logging and alerting |

## When tools cannot answer

Ask the client owner the matching question and record the answer as Stated
evidence with the date and who gave it. Stated evidence alone makes a check
Partly met at most, never Met. To reach Met, confirm the answer with a
current record or a live setting, as
[evidence-and-scoring.md](evidence-and-scoring.md) describes.
