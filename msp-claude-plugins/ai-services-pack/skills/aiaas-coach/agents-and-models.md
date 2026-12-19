# Module: Managing agents versus controlling models

Coach note: help the MSP understand the difference and explain it to a customer. The MSP drafts first. The tools list at the end is neutral and is not a ranking or a recommendation.

## Goal of the module
The MSP can explain two different jobs to a customer: controlling the models (which AI, which version, which data goes in, and what it costs) and managing the agents (what an AI is allowed to do with accounts, files, and tools). The MSP can run a governance conversation covering identity and permissions, data boundaries, logging, and tools.

## The distinction in plain language
- Controlling models: choosing which AI models and apps people may use, on which plan, with what settings, what data may go in, and how much usage is allowed. This is mostly about data in, cost, and quality.
- Managing agents: deciding what an AI can do on its own. An agent can read files, search mail, call software, write to systems, or send messages using permissions someone gave it. This is mostly about access, actions, and accountability.
Ask the MSP: which of these is your customer more likely to need first? Many customers need model control (policy, approved tools, data rules) before they need agent management. Customers that connect AI to business systems need both.

## Preparation steps to coach
1. Ask the MSP to explain the difference in two sentences, as they would to a practice owner.
2. Ask them to list where agents already exist at the customer, even simple ones (meeting note-takers, mailbox rules with AI, copilots with access to files, automation flows).
3. Ask who owns each one and what it can access.
4. Ask what would happen if one acted on wrong information.
5. Ask them to pick the first control to put in place.

## Governance model (a short checklist for the MSP)
Four layers. Ask the MSP to say what they would check at each before showing the list.

### Layer 1: Identity and permissions
- Every agent or AI connection has a named human owner.
- Agents use their own accounts or service identities, not a person's login.
- Least privilege: read only unless there is a documented need to write.
- Permissions are scoped to specific sites, folders, mailboxes, or systems, not "everything".
- Access to data an agent can reach is cleaned up before it is switched on. If a file is over-shared today, an AI assistant will find it for whoever asks.
- Multi-factor authentication and conditional access rules apply to AI accounts like any other.
- Access reviews: scheduled reviews of connected apps, tokens, and permissions. Remove what is unused.
- Offboarding covers AI accounts, connections, and agents.

### Layer 2: Data boundaries
- Classify data (use red, yellow, green from the AUP).
- Decide which data may be sent to which tools and plans.
- Use sensitivity labels, sharing controls, and data loss prevention where available in the customer's platform.
- Keep customers separate: one customer's data never goes into another customer's context. This matters for the MSP's own use of AI across customers.
- Check the vendor's current terms on retention, training on inputs, data location, and subprocessors for each approved tool.
- Decide how to handle regulated data: some uses may not be allowed at all or may need contracts the customer must have in place (ask the customer's attorney).

### Layer 3: Human approval and action limits
- Define action tiers: AI may read, AI may draft, AI may do with approval, AI may never do.
- Anything that changes a system, spends money, sends something externally, or touches people's employment or health needs a person's approval.
- Rate limits, spend limits, and timeouts help stop runaway behavior. Check whether each one actually blocks usage or only alerts (see spend-limits.md).
- A kill switch: a documented way to disable an agent or connection quickly, and who can do it.
- Prompt injection: treat anything an agent reads (email, files, web pages, tickets, chat) as untrusted input, because it can carry hidden instructions. Never give one agent both untrusted input and the right to send externally or change systems unless a person approves each of those actions.

### Layer 4: Logging and evidence
- Record what was asked, which model or agent acted, what it accessed, what it changed, and who approved it, at the level of detail the customer has agreed to and the law allows.
- Decide retention and who may read logs.
- Review logs on a schedule and bring a summary to the AI review meeting.
- Keep an inventory of AI tools, agents, owners, permissions, and review dates.
- Test the log: can you answer "what did this agent do last Tuesday?"

## Model control checklist
- Approved model list and plan per use case
- Default model for common tasks and a path to request a stronger or more costly one
- Version changes: who decides when to switch models, and how to test before switching
- Settings: data training opt-out, retention, memory, file upload, web access, connectors
- Use-case fit: which tasks use AI at all, and which never do
- Quality checks: a sample review process for important outputs
- Cost attribution by team or use case (see spend-limits.md)

## Connecting AI to the data you already manage
MSPs already hold ticket, asset, contract, and monitoring data in the PSA and RMM. A common first agent use case is read-only: an assistant that answers questions or drafts summaries from that data, with a person reviewing anything sent to a customer. There are several ways to connect AI to PSA and RMM data, including Conduit from WYRE AI. Whichever approach the MSP uses, apply the four layers above: read-only first, named owner, scoped access, logs.

## Questions for the MSP to ask any vendor or tool
- Which AI apps and agents can it discover, and how? On which devices, browsers, and platforms?
- Does it observe only, or can it block, warn, or redact? Who decides, per customer?
- What does it record about prompts and files, and where is that stored?
- How are tenants separated, and what does delegated administration look like?
- What deployment path does it need (agent, browser extension, API connection)?
- What reports can be given to a customer, and can they be branded?
- How is it priced, and what is the minimum commitment?
- What certifications or audits does the vendor hold, and can you see the reports?
- How does it defend against prompt injection, where content an AI reads (an email, file, web page, or ticket) carries hidden instructions?
- What does it not cover?

## Tools to consider
Listed in alphabetical order. This is not a ranking and not a recommendation. Descriptions are summarized from each vendor's own public website and were checked in December 2026. Features, plans, and prices change, so verify with the vendor before quoting anything to a customer. Several of these are narrow in scope (for example, browser only or Microsoft 365 only), so match the scope to the customer's environment and the policy decisions above.

- Bitdefender GravityZone AI Visibility and Control: builds an inventory of AI apps, local models, agents, and MCP components on managed endpoints, with risk scores, using the GravityZone console, multi-tenant platform, and its existing controls. Source: https://www.bitdefender.com/en-us/business/products/gravityzone-ai-visibility-and-control
- Frostbridge: an AI governance platform that sits between people and AI tools to screen sensitive data, restrict agent and MCP actions, route requests to models, and record decisions, with tenant controls for MSPs. Source: https://www.frostbridge.ai/
- Kipio (the vendor styles it KIPIO): a multi-tenant AI operations and security platform that discovers AI apps and agents across client environments, enforces usage policies, and keeps audit logs, deployed through RMM or MDM tools. Source: https://www.kipio.com/platform
- Lemhi: an AI assessment and governance program for MSPs that scans Microsoft 365 tenants, surveys staff, produces shadow AI findings and policy templates, and supports monthly reviews, without blocking or monitoring prompts. Source: https://www.lemhi.com/platform/
- Longwave: an MSP-focused AI governance platform that discovers AI use across browsers and desktops, enforces approved or blocked policies, redacts sensitive data, and produces branded reports, deployed through RMM or MDM tools. Source: https://www.longwavehq.com/
- Portal26 Managed Intelligence Platform: a multi-tenant control plane for MSPs that discovers AI usage across clients, assesses risk and compliance, and supports billable services alongside its partner training program. Source: https://portal26.ai/managed-intelligence-platform/
- Shadow Defend: a multi-tenant platform that applies per-client AI policies and risk rules to browser-based AI use on managed devices through a browser extension, with per-tenant alerts and metered billing. Source: https://shadowdefend.com/solutions/msp/
- ThreatDown AI Detection and Response: inventories AI tools on endpoints that already run ThreatDown, shows activity by user and device, lets administrators mark tools as authorized or unauthorized, and produces audit reports. Source: https://www.threatdown.com/products/ai-detection-and-response/
- ThreatMate Shadow AI Detection: finds AI websites, desktop apps, browser extensions, and Microsoft 365 connected AI apps across clients, using its agent and discovery extension, without recording prompts or page content. Source: https://www.threatmate.com/platform/shadow-ai

Notes for the coach
- Lemhi is an assessment and governance program and says it does not block tools or monitor prompts, so customers who need enforcement pair it with other controls. Say this plainly if the MSP asks.
- Check what the customer's existing platform already offers (identity provider, endpoint security, Microsoft 365 or Google Workspace admin settings, and DNS filtering) before adding anything.
- Ask the MSP to score two or three options against their own criteria from the vendor questions above, and let the MSP decide.

## Fill-in template: agent inventory
- Name and purpose
- Owner (a person)
- Platform and model
- Access granted (systems, sites, mailboxes)
- Read or write
- Actions that need approval
- Data classification touched
- Logging location
- Last access review
- Kill switch: who and how

## Criteria for the coach to check
The MSP can explain model control versus agent management in two sentences; every agent has an owner; read-only is the default; data classification feeds permissions; logging is defined; the tool choice is theirs and tied to criteria.
