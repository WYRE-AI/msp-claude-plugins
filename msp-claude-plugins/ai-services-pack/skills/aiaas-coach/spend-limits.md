---
illustrative_numbers: true
---

# Module: Spend limits and AI costs

Coach note: the MSP drafts their own explanation first. Use the sections below to compare. Never quote prices from this file. Always check current vendor price pages.

## Goal of the module
The MSP can explain what spend limits are, where AI costs come from, how to set budgets and alerts, and how to explain all of it to an owner or CFO in plain language.

## What a spend limit is
A spend limit is a cap, set in advance, on how much AI usage a person, team, app, or agent can consume in a period. When usage approaches the cap, someone is alerted. When it reaches the cap, usage slows, stops, or needs approval, depending on what was agreed and what the vendor's controls can enforce. Not every control stops usage: some take effect after a delay, so spend can pass the cap, and some, such as Azure budgets, only send alerts, so usage continues until someone acts. It exists so a surprise, such as a runaway loop or a very heavy user, doesn't become a surprise invoice.

## Where AI costs come from
Ask the MSP to list the cost types they know before showing this list.
- Seat licenses: a fixed price per user per month for an assistant or suite add-on. Predictable, but unused seats are waste.
- Plan tiers: personal, team, and business plans with different usage allowances and data terms.
- Usage-based costs (often called tokens): when software calls an AI model through an API, the vendor charges by the amount of text processed, usually priced per unit of input and output, and different models have different unit prices. Longer prompts, more files, and more steps all use more.
- Agent and automation runs: an agent that takes many steps, retries, or runs on a schedule can use far more than one person chatting.
- Add-on features: search, image or video generation, voice, large file analysis, and extra storage.
- Hidden costs: staff time to review output, training, clean-up of permissions, security tooling, and support time.
Check each vendor's current pricing page for the unit prices. Do not rely on memory.

## Seats versus usage
- Seats: easy to budget, easy to explain, and good for steady daily users. Risk: paying for people who rarely use it.
- Usage: pays for what is used, good for automations and occasional work. Risk: unpredictable spikes.
- Many customers end up with both. Ask the MSP: which part of this customer's use is steady, and which is spiky?

## Preparation steps to coach
1. Ask the MSP to list every AI cost this customer already has, including personal cards and expense reports. (The shadow AI findings register is a good source.)
2. Ask which are seat-based and which are usage-based.
3. Ask who at the customer should own the AI budget.
4. Ask what the customer would consider a "surprise" and at what amount.
5. Ask what should happen when a limit is hit: stop, slow, or ask for approval. Offer two options with tradeoffs, and check which of them the vendor's controls can actually enforce.

## Budget method (fill-in)
1. Inventory: every AI tool, plan, owner, monthly cost, and billing method.
2. Baseline: three months of actual spend, or a first-month estimate labeled as an estimate.
3. Allocation: assign cost to a department, project, or app where possible. Without attribution, nobody feels responsible.
4. Monthly budget per category: seats, usage, pilots, and training.
5. Thresholds: alert at a percentage of the budget (the customer picks, for example early warning, serious warning, and hard stop where the vendor's controls can enforce one).
6. Response plan: who is told, who can raise the limit, and how fast.
7. Review: every month at first, then quarterly in the AI review meeting.

## Limits to consider setting (the customer decides)
- Per-user or per-team monthly caps on usage-based tools
- Per-agent or per-automation daily and monthly caps
- Rate limits (maximum requests in a time window) to slow runaway loops; they throttle a loop but do not stop it, so pair them with caps and step limits
- Maximum steps or time an agent can run without a person
- Model defaults: use a cheaper model for simple tasks, require approval for the most costly models
- Pilot budgets with an end date
- Approval for new tools that bill by usage
- Separate billing accounts per customer, so one customer's usage is never mixed with another's

## Alerting
- Who receives alerts (budget owner and MSP contact)
- What triggers them (percentage of budget, day-over-day spike, new tool or unknown spender)
- Where they go (email, ticket in the PSA, or chat channel)
- What the response time is, and who has the authority to pause something
- A monthly summary even when nothing went wrong

## Margin and billing caution for the MSP
- Decide whether the MSP passes costs through, adds a fee, or bundles them. Be transparent with the customer either way.
- If the MSP holds the account that pays the AI vendor, the MSP carries the risk of overages. Set limits on that account and review them.
- Put limits in the agreement: what happens when the customer wants more than the budget.

## Talk track: explaining spend limits to a CFO (compare after their draft)
"There are two kinds of AI costs. One is a fixed monthly license per person, like any software. The other is usage-based, where the bill depends on how much AI work gets done. The first is easy to budget. The second needs guardrails. A spend limit is a cap that's set in advance. You decide the monthly amount, we alert you when usage reaches set levels, and at the cap usage is paused or needs approval, where the vendor supports it. Some vendor limits take effect after a delay or only send alerts, so we also monitor spend between alerts. You also get a monthly report showing cost by team, so you can see what you're paying for and whether it's paying off."

### Plain-language analogy options (MSP picks one or writes their own)
- A company card with a monthly limit and a text alert.
- A phone plan with a data cap and an alert before overage.

## Common CFO questions to rehearse
- "What's the worst case?" (Answer: do not promise a hard ceiling. Check how each vendor enforces its limits before answering: some stop usage only after a delay, so recorded spend can pass the limit, and some, such as Azure budgets, only send alerts. Explain that limits and alerts reduce the risk but do not guarantee a ceiling: an alert-only control does not stop usage, so an overage continues until someone acts, and a delayed limit can let spend pass it. Name the overage that could still happen, say who acts on an alert and how fast, and recommend monitoring spend. Without limits, the worst case is unknown. Say so.)
- "How do I know it's worth it?" (Pair cost with a measured outcome: hours saved, tickets handled, and errors avoided. Use the customer's own baseline.)
- "Can we just cap it at zero until we know?" (Yes, as a pilot choice, if the vendor can block usage. If its controls only alert, turn the usage-based feature off instead. Offer a small pilot with a budget and an end date.)
- "Who is accountable if we go over?" (A named budget owner at the customer, with the MSP alerting.)
- "Will prices change?" (They might. Review vendor pricing at each quarterly meeting.)

## Metrics to bring to the monthly or quarterly review
- Spend by tool, by team, and by use case against budget
- Seats purchased versus seats active
- Usage-based spend trend and the biggest drivers
- Alerts triggered and how they were resolved
- Cost per outcome where measurable (for example, cost per drafted summary)
- Pilot results versus budget

## Fill-in template: AI budget one-pager
- Budget owner at customer:
- MSP contact:
- Tools and monthly cost (seat or usage):
- Monthly budget total and by category:
- Alert levels and recipients:
- Limit behavior (stop, slow, approval, or alert only) and any enforcement delay:
- Review date:

## Criteria for the coach to check
Seat versus usage distinguished; an owner named; thresholds and responses defined; the CFO explanation is plain; no invented numbers.
