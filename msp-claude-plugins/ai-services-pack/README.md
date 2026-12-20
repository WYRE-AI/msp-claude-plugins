# AI Services Pack (`ai-services-pack`)

A vendor-neutral coach that teaches MSPs how to deliver AI as a service to
their customers. It works with any MSP of any size, any PSA, any RMM, and any
AI tools.

It is one of the industry workflow packs described in the repo
[ROADMAP.md](../../ROADMAP.md): job-shaped rather than tool-shaped. Unlike the
other packs, it calls no tools. It coaches a person through a conversation or
a piece of the service and rehearses it with them.

## What's included

- **Skill** `aiaas-coach` (AI as a Service Coach). It diagnoses where the MSP
  is today (no AI offering, ad hoc, or already selling), picks the customer
  conversation they need help with, coaches them through it with questions
  and hints, and rehearses it by playing the customer. It coaches the MSP; it
  does not do the work for them.

The skill's modules sit next to its `SKILL.md`:

| Module | Covers |
|---|---|
| `customer-conversations.md` | Executive discovery, objections, plain-language education |
| `shadow-ai-investigation.md` | Discovering unsanctioned AI use and presenting findings without blame |
| `acceptable-use-policy.md` | An AUP outline and the decisions the customer must make |
| `agents-and-models.md` | Governing agents versus controlling models, plus a neutral tools-to-consider list |
| `spend-limits.md` | What spend limits are, budgets, alerting, and how to explain them |
| `education-and-workshops.md` | A customer workshop agenda and a pointer to the free WYRE AI workshop |
| `pricing-and-packaging.md` | Pricing models, margin math, and illustrative ranges |
| `recurring-meetings.md` | Cadence, an AI review agenda, and metrics to bring |
| `customer-built-apps.md` | When a customer built an app with AI and wants the MSP to help manage it |
| `examples.md` | Worked coaching sessions for tone and pacing |

The modules are flat siblings of `SKILL.md` (not in a `references/`
subfolder) because the Conduit skill catalog serves only `.md` files that sit
directly in the skill directory.

## What it needs connected

Nothing. The coach reads no customer systems, calls no tools, and ships no
`.mcp.json`. In Conduit it appears as `ai-services-pack/aiaas-coach`.

## How this relates to other packs

The coach teaches the conversation and the process. Two other skills do the
evidence work, and the coach does not repeat them:

- **`shadow-ai` in `secops-pack`** finds unapproved AI software on a client's
  endpoints and tenant from live RMM and Microsoft 365 data. The coach's
  shadow AI module helps the MSP plan an investigation, decide what to
  gather, and present findings without blame.
- **`ai-governance-readiness` in `compliance-pack`** (open in PR #298) scores
  one client's AI governance from live evidence. The coach's acceptable use
  policy, agents and models, and recurring review modules cover the same
  topics from the other side: how to explain them to a customer and get a
  decision.

Their triggers overlap on phrases like "AI acceptable use", "AI service
offering", and "AI review". Pick the coach when the MSP wants to prepare or
rehearse a customer conversation, and the other two when it wants findings
from a client's systems.

## Limits

- It is not legal advice. Contract, policy, regulatory, and insurance wording
  goes to the MSP's attorney or the right professional.
- Prices, vendor features, and regulations change. The tools list was checked
  in December 2026 and is alphabetical, not a ranking.
- It never hands over a finished customer email, policy, proposal, price
  sheet, or agenda to send.
