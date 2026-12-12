---
illustrative_numbers: false
---

# Claims policy

Rules for every client-facing string produced from this skill (deck, plan, site,
and reason line). Marketing's style checker may cite these ids. They align with
the prospect-pack tone and numbers-trace rules (S6 and S7).

Severity: **block** means the draft must not ship until fixed. **warn** means
show the finding and prefer a fix.

## Allowed claim patterns

- Describe what the MSP **could** offer, **aims to** improve, or **plans to**
  pilot, using only numbers that trace to a ClientRollup field, a style-guide
  field, or an allowed structural number (slide count; 30, 60, or 90 days).
- Restate a rollup band in plain language ("roughly 120 requests a month") when
  the band supports it.
- Name MSP-owned offer names and CTA labels from the style guide.
- Keep third-party AI product names (for example Copilot or ChatGPT) neutral if
  the MSP's style guide allows them. Prefer vendor-neutral wording when unsure.

## Forbidden claims

- Guarantees of outcome, savings, compliance, safety, or privacy.
- Invented statistics, survey results, benchmarks, or example prices presented
  as fact.
- Competitor disparagement or ranking claims about other MSPs or vendors.
- Fear framing: breach or ransomware scare language, "falling behind",
  "left behind", "before it is too late", urgency or scarcity pressure,
  "your competitors are", disaster language, ALL CAPS words, or exclamation
  points.
- Second-person accusation ("you failed", "you ignored").
- Third-party AI governance framework names, their vendors, their control
  titles, their control IDs, or any claim of conformance or alignment to those
  frameworks in generated copy.
- Platform, marketplace, or engineering product names in rendered client-facing
  bytes (brand-only: `{{msp}}` and approved contact only).

## Hedging rules

Prefer hedges when stating a forward-looking effect:

| Prefer | Avoid |
|---|---|
| could, aim to, plan to, tend to, may | will save, guarantee, always, never fails, 100% |
| "a pilot can show" | "this will cut tickets in half" |
| "based on your request mix" | "industry studies show" (unless the MSP supplies a citable source outside this skill) |

Unhedged superlatives and guarantees are block findings unless the phrase is
literally a style-guide offer name.

## Number trace

Every numeral or quantitative phrase in client-facing text must map to one of:

1. A ClientRollup field listed in `generation-contract.md`.
2. A style-guide field (for example default pilot length).
3. An allowed structural number: slide count; 30, 60, or 90 days; phase count.

If no source exists, remove the number. Do not invent a substitute.

## Checkable rules (C1 to C14)

| Id | Severity | Style peer | Rule |
|---|---|---|---|
| C1 | block | S7 | No guarantee language ("guarantee", "will save", "100%", "always", "never fail") unless hedged with could or aim to, or quoted as an MSP style-guide offer name. |
| C2 | block | S7 | No invented statistics, benchmarks, survey results, or prices. |
| C3 | block | S7 | Every number traces to a rollup field, style-guide field, or allowed structural number. |
| C4 | block | S6 | No fear-mongering patterns listed under Forbidden claims. |
| C5 | block | S6 | No exclamation points in generated copy. |
| C6 | block | S6 | No ALL CAPS words used for emphasis. |
| C7 | block | S6 | No second-person accusation. |
| C8 | block | S6 | No competitor disparagement. |
| C9 | block | S7 / brand | No third-party AI governance framework names, control titles, control IDs, or conformance claims. |
| C10 | block | brand | No platform or marketplace self-names in client-facing output. Brand is `{{msp}}` only. |
| C11 | block | S7 | Reason line must come from a `prospect-fit.md` template (or a polish that preserves its facts). |
| C12 | block | ownership | Outputs are labeled as drafts for MSP review. Do not imply client delivery without approval. |
| C13 | warn | S7 | Prefer "percent" spelled out in prose; numerals are fine in stat callouts that cite a rollup field. |
| C14 | warn | S6 | Third-party AI product names are warn-level; keep them neutral or drop them per the MSP style guide. |

## Coach safety lines (restated)

These match the interactive coach's standing safety lines and are binding here:

- C1 and C2 already cover promises that AI use is "safe", "compliant", or
  "private". Promise specific controls and a review rhythm only when the MSP
  supplies those facts outside the rollup.
- System-changing actions are never claimed as silent or automatic outcomes in
  prospect copy.
- Findings language stays about process and opportunity, not blame.

## Illustrative sources excluded

Do not pull numbers from sibling coach files that mark illustrative pricing or
examples. Generation allowlists exclude those filenames. This policy treats any
such figure as an invented statistic (C2) if it appears in prospect output.
