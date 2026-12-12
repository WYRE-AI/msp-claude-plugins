---
contract_version: 1
illustrative_numbers: false
---

# Generation contract

Machine-readable input and output shapes for `ai-prospect-brief`. Consumers pin
this file by digest with `SKILL.md`, `claims-policy.md`, `voice.md`, and
`prospect-fit.md`.

Changing a field name, removing a field, or relaxing a length limit is a
**Contract change**: bump `contract_version`, add a CHANGELOG line marked
"Contract change", and notify Conduit Fixer before undrafting.

## Placeholders

| Placeholder | Meaning |
|---|---|
| `{{client}}` | Client display name. Never invent a real name. Keep the placeholder until the MSP substitutes an approved string. |
| `{{msp}}` | MSP brand name only. No product, platform, or marketplace names. |

## Input: ClientRollup

Closed schema. Numbers, booleans, bands, and enums only. No free-text string
fields except enum members. Counts above one hundred that appear in copy are
rounded to two significant figures and spoken as bands (for example "roughly
120 requests a month").

### Eligibility

| Field | Type | Notes |
|---|---|---|
| `eligible` | boolean | True only when the client has at least ten seats and at least thirty tickets in the window. Ineligible clients are excluded from ranking and must not be stored as generation candidates. |

### Size

| Field | Type | Allowed bands |
|---|---|---|
| `seat_band` | enum | `1-9`, `10-24`, `25-49`, `50-99`, `100+` |
| `device_band` | enum | `1-9`, `10-24`, `25-49`, `50-99`, `100+` |
| `site_band` | enum | `1-9`, `10-24`, `25-49`, `50-99`, `100+` |

### Volume

| Field | Type | Allowed bands |
|---|---|---|
| `tickets_per_month_band` | enum | MSP-defined ticket-volume bands used by the rollup producer |
| `trend_pct_band` | enum | `down_more_than_10`, `flat`, `up_10_to_25`, `up_more_than_25` |
| `after_hours_share_band` | enum | Share band from the rollup producer |
| `reopen_rate_band` | enum | Share band from the rollup producer |

### Mix

| Field | Type | Notes |
|---|---|---|
| `category_share` | array of `{ category: CanonicalCategory, share_band }` | Top four categories only. Any underlying count below five is suppressed (small-number suppression) and folded into `other`. |

Canonical categories used for repeatability tagging include password reset,
onboarding or offboarding, how-to, access request, software install, printer,
and mailbox. Other categories may appear in the top four but do not count toward
repeatable share.

### Repeatability

| Field | Type | Notes |
|---|---|---|
| `repeatable_share_band` | enum | Share of tickets in categories tagged automatable by the rubric |

### Time

| Field | Type | Notes |
|---|---|---|
| `median_first_response_band` | enum | Band from the rollup producer |
| `median_resolution_band` | enum | Band from the rollup producer |
| `hours_per_month_band` | enum | Band from the rollup producer |

### Commercial

| Field | Type | Notes |
|---|---|---|
| `has_recurring_agreement` | boolean | |
| `agreement_age_band` | enum | Band from the rollup producer |
| `services_count_band` | enum | Band from the rollup producer |
| `contract_end_within_180d` | boolean | |

### Generation context (not ClientRollup fields)

| Input | Type | Notes |
|---|---|---|
| Fit signals | from `prospect-fit.md` | Top signals and template ids chosen before generation |
| Style guide | merged defaults plus MSP overrides | Formality, banned phrases, CTA, pilot length |
| Brand | `{{msp}}` name and contact only | No URL fetch |

## Output: reason line

| Field | Type | Limit |
|---|---|---|
| `reason` | string | One sentence, max 160 characters. Prefer a Marketing-approved template from `prospect-fit.md`, optionally polished under `claims-policy.md` and `voice.md`. |

## Output: DeckContent

Six to eight slides.

| Field | Type | Limit |
|---|---|---|
| `slides` | array | Length 6 to 8 |
| `slides[].title` | string | Headline case. Max 70 characters |
| `slides[].bullets` | string[] | One to four bullets. Each bullet max 120 characters. Sentence case |
| `slides[].stat` | object or null | Optional. `{ label: string(max 40), value: string(max 24), rollup_field: string }` where `value` traces to `rollup_field` |
| `slides[].speaker_note` | string or null | Optional. Max 280 characters. Not client-facing |

## Output: PlanContent

Ninety days in three phases: pilot, evaluate, expand.

| Field | Type | Limit |
|---|---|---|
| `phases` | array | Exactly three, in order `pilot`, `evaluate`, `expand` |
| `phases[].id` | enum | `pilot` \| `evaluate` \| `expand` |
| `phases[].title` | string | Headline case. Max 60 characters |
| `phases[].goals` | string[] | One to three. Each max 120 characters |
| `phases[].activities` | string[] | Two to five. Each max 140 characters |
| `phases[].owner_role` | enum | `msp` \| `client` \| `shared` |
| `phases[].success_measure` | string | Max 160 characters. Must use the client's own rollup metrics or structural day counts (30, 60, 90), never invented KPIs |

## Output: SiteContent

| Field | Type | Limit |
|---|---|---|
| `hero.headline` | string | Headline case. Max 80 characters |
| `hero.subhead` | string | Sentence case. Max 160 characters |
| `value_points` | array | Exactly three. Each `{ title: string(max 40), body: string(max 160) }` |
| `plan_overview` | string | Sentence case. Max 280 characters. Summarizes the three phases |
| `how_we_work` | string[] | Two to four bullets. Each max 140 characters |
| `cta.label` | string | Max 40 characters. Prefer style-guide CTA |
| `cta.contact_method` | string | Max 80 characters. MSP contact only |

## Draft ownership

Every output is a draft. The MSP reviews, edits, approves, and owns the final
assets. Generators must label drafts as such and must not publish or share
without MSP approval.
