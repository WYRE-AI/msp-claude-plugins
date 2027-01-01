# AI Services Pack (`ai-services-pack`)

A vendor-neutral pack that helps MSPs deliver AI as a service. It is written
for common MSP tooling mixes (PSA, RMM, and AI tools) and does not claim
compatibility with every product or every size of practice.

It is one of the industry workflow packs described in the repo
[ROADMAP.md](../../ROADMAP.md): job-shaped rather than tool-shaped. It calls no
tools. One skill coaches a person through a conversation; another is a headless
generation spec for draft prospect materials.

## What's included

- **Skill** `aiaas-coach` (AI as a Service Coach). It diagnoses where the MSP
  is today (no AI offering, ad hoc, or already selling), picks the customer
  conversation they need help with, coaches them through it with questions
  and hints, and rehearses it by playing the customer. It coaches the MSP; it
  does not do the work for them.
- **Skill** `ai-prospect-brief` (AI Prospect Brief). A headless generation
  spec that turns a sealed ClientRollup (bands and enums only) into draft
  DeckContent, PlanContent, SiteContent, and a one-line fit reason. Interactive
  use is restricted: if a person runs it, it asks only for a rolled-up profile
  and never for ticket text or names. Every output is a draft the MSP reviews,
  edits, approves, and owns.

### `aiaas-coach` modules

The coach modules sit next to its `SKILL.md`:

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

### `ai-prospect-brief` contract files

All five files sit flat next to its `SKILL.md` (Conduit sync ignores
subfolders):

| File | Role | Version key |
|---|---|---|
| `SKILL.md` | Entry point and interactive guardrails | (pack version) |
| `generation-contract.md` | Inputs, outputs, types, length limits | `contract_version` (5) |
| `claims-policy.md` | Allowed and forbidden claims (C1 to C22) | (cite rule ids) |
| `voice.md` | Tone and copy hygiene | (Angela style override) |
| `prospect-fit.md` | Ranking signals, weights, reason templates | `rubric_version` (2) |

**Contract:** renaming a file, removing a field, or changing a weight needs a
version bump, a CHANGELOG line marked "Contract change", and a note to Conduit
Fixer before the PR is undrafted. Consumers pin these files by digest and must
fail closed on a digest mismatch.

The skill modules are flat siblings of each `SKILL.md` (not in a `references/`
subfolder) because the Conduit skill catalog serves only `.md` files that sit
directly in the skill directory.

## What it needs connected

Nothing. Both skills read no customer systems, call no tools, and ship no
`.mcp.json`. In Conduit they appear as `ai-services-pack/aiaas-coach` and
`ai-services-pack/ai-prospect-brief`.

## How this relates to other packs

The coach teaches the conversation and the process. The prospect brief drafts
pre-sale materials from aggregates the platform already sealed. Two other
skills do live evidence work, and this pack does not repeat them:

- **`shadow-ai` in `secops-pack`** finds unapproved AI software on a client's
  endpoints and tenant from live RMM and Microsoft 365 data. The coach's
  shadow AI module helps the MSP plan an investigation, decide what to
  gather, and present findings without blame.
- **`ai-governance-readiness` in `compliance-pack`** scores one client's AI
  governance from live evidence. The coach's acceptable use policy, agents and
  models, and recurring review modules cover the same topics from the other
  side: how to explain them to a customer and get a decision. The prospect
  brief's fit rubric only *anticipates* Foundation readiness checks; it does
  not score a live tenant.

Their triggers overlap on phrases like "AI acceptable use", "AI service
offering", and "AI review". Pick the coach when the MSP wants to prepare or
rehearse a customer conversation, the prospect brief when automation or a
person needs draft prospect assets from a ClientRollup, and the other two when
the MSP wants findings from a client's systems.

## Limits

- It is not legal advice. Contract, policy, regulatory, and insurance wording
  goes to the MSP's attorney or the right professional.
- Prices, vendor features, and regulations change. The coach tools list was
  checked in December 2026 and is alphabetical, not a ranking.
- The coach never hands over a finished customer email, policy, proposal, price
  sheet, or agenda to send.
- Prospect brief outputs are drafts. The MSP owns approval and brand
  substitution (`{{msp}}`, `{{client}}`).
