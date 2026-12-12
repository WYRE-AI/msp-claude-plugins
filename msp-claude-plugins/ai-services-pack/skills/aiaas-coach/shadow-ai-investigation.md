# Module: Shadow AI investigations

Coach note: the MSP drafts their own plan first. Use the lists below to compare afterward, one section at a time.

## Goal of the module
The MSP can discover which unsanctioned AI tools a customer's people use, gather the right data without overreaching, and present findings in a way that leads to better decisions and not to blame.

## Definition
Shadow AI is any AI tool or feature people use for work without the organization's knowledge or approval. Examples: personal accounts on public AI chat sites, browser extensions that read pages, meeting note-takers connected to calendars, AI features switched on inside business apps, and unsanctioned agents or connectors.

## Principles to coach
- Get written authorization before you look. Agree scope, tools, data handled, and who sees results.
- Prefer metadata (which tools, how often, and which accounts) over content (what people typed). Looking at content raises privacy, employment, and legal questions the customer must decide on with their attorney.
- Say up front that the goal is learning, not catching people.
- Start with a pilot group or a read-only pass before any blocking.
- It is a repeating process, not a one-time report. New tools appear constantly.

## Preparation steps to coach
1. Scope: which customer, which users or departments, which systems, how long?
2. Authorization: who at the customer signs off, and what will staff be told?
3. Sources: which data sources are available to you and which need new tools?
4. Handling: where will findings be stored, who can see them, how long will you keep them?
5. Presentation: who will hear the findings and what decisions will they make?
Ask the MSP to draft each answer. Hints: "What is the least data that would still answer the question?" "Who might be upset if they found out how this was done?"

## Where to look (data sources)
Not every customer has every source. Ask the MSP which they can reach today.
- Identity and SaaS connections: apps that people have connected to the business identity provider or productivity suite, and the permissions each one received (read mail, read files, send mail, and offline access).
- Browser and endpoint inventory: installed AI apps, browser extensions, and web visits to known AI sites, from tools the MSP already runs (endpoint security, RMM, DNS or web filtering, and browser management).
- Network and web logs: DNS or proxy logs showing visits to AI services. These show that a site was visited, not what was typed.
- Billing and expenses: subscriptions paid on cards or expense reports for AI services.
- AI features inside existing apps: settings in business software where AI features are on by default or can be switched on.
- Staff survey: a short, anonymous or named survey asking which tools people use, for what, and what they wish they could do. Surveys under-report, so combine with other sources.
- Interviews: short conversations with department leads and a few staff.
- Meeting tools and note-takers: bots that join meetings or connect to calendars.

If the MSP uses a discovery or governance product, they can use it for several of these. See the tools-to-consider list in agents-and-models.md.

## What data to gather (per tool found)
- Tool name and vendor, and the plan or account type (personal free, personal paid, or business)
- Who uses it (count and departments, names only if the customer has agreed)
- How often (daily, weekly, or occasional)
- What it can access (connected permissions, file uploads allowed)
- What data types may have gone in (categories only: customer records, health information, contracts, source code, and financial data), based on interview or survey, not on reading prompts, unless the customer has made that decision with counsel
- Whether the vendor's terms allow training on inputs, retention periods, and data location, from current vendor documentation
- Business value: what task it helps with
- Risk rating and proposed status: approved, conditional, or blocked

## Fill-in template: findings register
Columns to put in a spreadsheet:
- Tool
- Plan or account type
- Users (count, department)
- Usage level
- Data types likely involved
- Access or permissions
- Vendor data terms (checked on date)
- Business value
- Risk (low, medium, or high) and why
- Proposed status (approved, conditional, or blocked)
- Owner (the person at the customer who decides)
- Next action and date

## Fill-in template: investigation scope letter outline
1. Purpose, in one sentence.
2. Systems and data sources in scope.
3. What the MSP will look at and what it will not (for example, prompt contents, personal devices).
4. Who at the customer authorizes it.
5. Who sees the results and how long records are kept.
6. How staff are informed.
7. Timeline and deliverable.
8. Signatures and date.
(The customer's attorney should review this before it is used.)

## Presenting findings without blame

### Rules
- Lead with the business pattern, not individuals. Show counts and categories, not names.
- Frame use as a signal: "People are reaching for tools because there is work they want help with."
- Show both risk and value.
- Give three findings, one recommendation, and a decision for each.
- Never show raw prompts or screenshots of one person's activity in a group setting.
- Share anything that touches an individual only with the person who has authority and a need to know, and only as the customer decided beforehand.

### Meeting structure (for comparison after their draft)
1. What we looked at and how (two minutes).
2. What we found: tools, rough counts, and where use is concentrated.
3. What it tells us: where people want help.
4. Where the risk is: data types, permissions, and account types.
5. Three decisions: which tools to approve, which to restrict, and what policy to write.
6. Next 30 days: who does what.

### Talk track (compare after they write theirs)
"We looked at which AI tools show up in your environment, using [the tools we already run for you / the tools we added for this review, with your approval]. We found [number] tools in use. Most are ordinary things people use to save time. A few connect to company accounts in ways you might not want. This isn't about anyone doing something wrong. [If there was no policy: There was no policy telling people what was fine.] [If there was one: The policy exists, but it wasn't clear enough, or not everyone knew about it.] Here are three decisions that would give your team a safe way to keep using what helps."

### Words to avoid
"Violations", "caught", "offenders", "leak" (unless there was an actual confirmed leak), "compliance failure" (unless a qualified professional says so).

### If the investigation finds an actual incident
Pause the report. Follow the MSP's incident process: preserve evidence, notify the customer's designated contact, and involve their attorney and cyber insurance contact according to their agreements. Do not speculate in writing about legal obligations.

## Criteria for the coach to check
Written authorization step; metadata first; clear data handling; findings presented by pattern; at least one decision for the customer per finding; a recurring review proposed.
