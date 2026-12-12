# Module: Customer-built and AI-built apps ("My customer built an app and now wants us to manage it")

Coach note: the MSP drafts their own position first. Use this file to compare afterward. This is not legal advice. Contract and liability language belongs to the MSP's attorney. Do not use "vibe coding" as a label for the customer's work. Customers are building real tools with AI assistance, often because it solves a real problem. Treat it respectfully and be clear about boundaries.

## Goal of the module
The MSP can have an honest, friendly "are we on the hook for this?" conversation, then coach the customer toward making the app safe to run, and offer a defined, paid service with clear support boundaries.

## The scenario
A customer used an AI tool to build an app (an internal dashboard, a client portal, an intake form with a database, a scheduling tool, or an automation that touches company data). It works. Now they want the MSP to keep it running, or at least to make sure it won't cause a problem. The MSP didn't write the code, doesn't know how it works, and may not know where it runs.

## Position to coach (the MSP decides their own, but these are the common points)
- The MSP is not automatically responsible for supporting code it did not build. Saying so clearly and kindly is fine and protects both sides.
- The MSP can still help the customer run the app safely: the surrounding controls are an infrastructure and security job the MSP already does.
- There is a middle path: a paid, defined service with written boundaries: what the MSP covers (the environment, access, backups, and monitoring) and what it doesn't (application code, features, bug fixes, and data correctness) unless separately agreed.
- Someone at the customer owns the app. If nobody owns it, it shouldn't be in production.

## Preparation steps to coach
1. Ask: what does the app do, who uses it, and what data does it touch? (Categories only. No real data.)
2. Ask: where does it run today and who built it? Do you know?
3. Ask: how long has it been in use, and what happens to the business if it breaks, is wrong, or is exposed?
4. Ask: what are you willing to support, and what are you not?
5. Ask: what would you need to see before you would take it on?
6. Ask: what does your contract say about unsupported or third-party software today?

## The "are we on the hook?" conversation

### Principles
- Start with appreciation: building it shows initiative and a real need.
- Be plain about limits. Don't over-promise, and don't punish.
- Separate three questions: who built it, who is accountable for it, and who supports it.
- Offer a path forward, not only a refusal.
- Put it in writing.

### Talk track (compare after their draft)
"I'm glad you built this, and it's clearly solving a real problem. I want to be straightforward about how we handle it. We didn't build the app, so we can't be responsible for how its code behaves, for fixing bugs, or for adding features. That's the same way we treat any software we didn't create. What we can do is help make sure it runs safely: who can get into it, where it's hosted, how it's backed up, what it can see, and who owns it. Here's how that could work: a short assessment, a hardening project if needed, and, if you want, an ongoing hosting and monitoring tier with clear boundaries. Before we put anything in the agreement, can I ask a few questions about what it does and what data it touches?"

### If they push: "So you won't support it?"
"We'll support the environment it runs in and the controls around it, and we'll write down exactly what that includes. We won't be the ones responsible for the code itself unless we agree to that separately, scoped and priced. That protects you, because you'll know who to call for what."

### If they say: "Our other IT person said you'd handle everything"
Ask what exactly was said and when. Check the existing agreement. Don't argue. Offer to clarify scope in writing.

### If they say: "It's just a small tool, nobody will care"
Ask what happens if the data leaks, the tool is down for a week, or the person who built it leaves. Keep it factual, not alarmist.

## Light risk review: intake questions
Ask the MSP to write their own intake list first. Compare with this one.

Ownership and purpose
- Who is the business owner, and who is the technical contact?
- What business process depends on it?
- Who built it, with what tool, and is the source available?

Data
- What data does it collect, store, or display? Any customer, health, financial, or employee data?
- Does it connect to company systems, accounts, or APIs? Which ones, with what permissions?
- Does it send data to an AI service or other third party?

Access
- Who can use it? How do they sign in?
- Is it open to the internet, to the company network only, or to anyone with a link?
- Are there admin accounts, and who holds them?

Hosting and secrets
- Where does it run (an AI builder platform, a hosting provider, a cloud account, or a laptop)? In whose account?
- Where are passwords, keys, and tokens kept? Are any written into the code or shared in chat?

Resilience
- Is there a backup? Has anyone tested a restore?
- What happens if the builder leaves or the hosting account lapses?

Visibility
- Are there logs? Who looks at them?
- Would anyone notice if it stopped or was misused?

Dependencies and change
- What libraries and services does it rely on? Who updates them?
- How are changes made and tested? Can the AI tool still edit it, and does anyone review changes before they go live?

Compliance and obligations
- Do customer contracts, insurance, or regulations apply to the data it handles? (Customer's counsel decides.)

## Making the app safe to run: the hardening checklist
Coach the MSP to explain each item in plain language to the customer. These are the standard controls the MSP likely knows already. The key is applying them to an unfamiliar app.

1. Authentication and SSO: put the app behind the company's identity provider where possible, with multi-factor authentication. No shared logins. No open links for anything internal.
2. Access control and least privilege: define roles (who can view, who can edit, and who administers). Give each person and each connection only what they need. Remove default or demo accounts.
3. Secrets handling: no passwords or keys in the code, in documents, or in chat. Use a secrets manager or the hosting platform's secure settings. Rotate anything that has ever been exposed. Use separate credentials for testing and for live use.
4. Hosting decision: choose where it lives on purpose. Options for the customer to weigh: stay on the builder's platform, move to a managed hosting account owned by the customer, or move into the MSP's managed environment under an agreement. Account ownership should be the customer's, with the MSP as administrator.
5. Backups and recovery: back up data and configuration (and the source code in version control), set retention, and test a restore.
6. Logging and monitoring: record sign-ins, admin actions, errors, and key events. Decide who reviews them and how an outage or suspicious activity is alerted.
7. Data protection: encrypt in transit and at rest, limit what is stored, and set retention and deletion rules.
8. Dependency and update plan: keep a list of libraries and services, decide who updates them, and how often.
9. Change control: version control, a review step before changes go live, and a rule for when the AI tool may modify production.
10. Ownership and documentation: a named owner, a one-page runbook (what it does, where it runs, who to call, and how to restore), and an offboarding plan if the builder leaves.
11. Exit and end-of-life: when and how will the app be retired, and what happens to its data?
12. A light security review: check for obvious issues such as exposed endpoints, missing authentication, weak input handling, and secrets in code. For anything that handles sensitive data or faces the public, recommend an independent security review or penetration test. State plainly that a light review is not a guarantee. If the app uses AI, treat anything it reads (email, files, web pages, tickets, and chat) as untrusted input, and do not let the same app both read untrusted input and send externally or change systems without a person approving the action. Model output, such as generated code or SQL, is never executed or trusted without a person reviewing it.

## Packaging this as a paid, defined service (the MSP chooses)

### Option 1: Intake assessment (fixed fee)
Deliverables: completed intake, a short risk review, a findings list ranked by risk, a go or no-go view on running it as is, and a hardening estimate.
Outcome: the customer knows what they have, and the MSP knows what it would be taking on.

### Option 2: Hardening project (fixed scope or time and materials)
Deliverables: items from the checklist above that were agreed, with acceptance criteria (for example, "app is behind SSO," "restore test passed," and "owner and runbook documented").
Boundary: the MSP changes the environment and configuration. Application code changes are separate, or referred to a developer the customer engages, unless the agreement says otherwise.

### Option 3: Managed hosting and monitoring tier (monthly)
Deliverables: hosting or environment management, patching of the platform, backups and restore tests, monitoring and alerting, access reviews, and a line in the regular AI review.
Boundary: the MSP does not warrant the code, fix application bugs, or build features unless separately scoped.

### Optional add-ons
- Developer hours for fixes and features (billed separately)
- Periodic independent security review
- Migration to a different hosting platform
- Documentation and handover

## Support boundaries to write into the agreement (the MSP's attorney finalizes the wording)
- Definition of "customer-built application" and a schedule listing each covered app by name
- What the MSP supports (environment, access, backups, and monitoring) and what it doesn't (code, features, data accuracy, and outcomes)
- A statement that the customer owns the application, its code, and its data
- Named customer owner and technical contact
- Response times that apply to the environment, and the fact that they do not apply to application defects
- Pre-conditions: authentication enabled, secrets removed from code, backup in place, and owner named. If these aren't met, support doesn't start
- Change control: the customer informs the MSP before changes go live, and the MSP may refuse to support unreviewed changes
- Customer responsibility for third-party terms and data obligations
- A right to suspend or decline support if a serious security risk goes unaddressed
- Limitation of liability and indemnity terms reviewed by the MSP's attorney and insurer
- Review and termination terms

## Fill-in template: app intake one-pager
- App name and purpose:
- Business owner:
- Technical contact:
- Built with (tool or platform):
- Hosted where and in whose account:
- Users and how they sign in:
- Data categories touched:
- Connections to other systems:
- Where secrets are kept:
- Backup status and last restore test:
- Logging and alerts:
- Biggest risk in one sentence:
- Decision: run as is, harden first, or retire:

## Fill-in template: support boundary summary (plain language, for the customer)
- We support:
- We don't support:
- You are responsible for:
- To get fixes or features, you can:
- Before we start, we need:

## Criteria for the coach to check
The MSP states their limits clearly and kindly; they separate built-by, accountable-for, and supported-by; they name at least five hardening items in plain language; a paid scope exists with boundaries; the agreement points to an attorney; the label used for the customer's work is respectful.
