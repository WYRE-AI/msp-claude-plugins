# Compliance Pack

Cross-vendor compliance evidence collection and control drift detection for MSPs. This pack maps live tenant configuration and documentation to the controls MSP clients actually get asked about — CIS, SOC 2, HIPAA, and cyber-insurance renewal questionnaires — instead of relying on institutional memory or unverified policy documents.

It is grounded in **CIPP** (Microsoft 365 / Entra ID configuration), **Liongard** (infrastructure inspection and change history), and **IT Glue** (documented policies, procedures, and configuration records) — the three systems that between them can answer most of a standard compliance control set. **Hudu** works as a drop-in alternative to IT Glue for documentation evidence. None of these are hard requirements: every skill, agent, and command in this pack degrades explicitly when a connector is missing — you get an "unable to verify" finding naming the gap, never a silent guess or an inflated answer.

## What it does

- **Evidence packages** — map a named framework (CIS, SOC 2, HIPAA) or a general control set to concrete, source-cited evidence, and clearly separate evidence that *proves a control is met* from evidence that only *proves a policy is written down*.
- **Control drift reports** — detect when a client's live configuration has moved away from a previously accepted baseline, distinguish intentional/authorized change from unauthorized drift, and prioritize findings by how much they actually matter.
- **Cyber-insurance questionnaire drafting** — answer the standard recurring underwriter question set (MFA, EDR, backups, incident response, security training) with live evidence, and flag any question this pack's connected tools can't actually answer.
- **AI governance readiness**: review how a client governs AI (what AI can reach, AI in use, accounts and devices, watch and respond, decisions and people) from live evidence, with Met, Partly met, Gap, and Not assessed results, area scores shown next to coverage, and draft fixes for a tech to approve. Read-only.

## What it needs connected

| Connector | Role | Required? |
|---|---|---|
| CIPP | M365/Entra ID configuration evidence (MFA, conditional access, standards checks, domain health, audit logs) | Recommended — strongest single connector for the widest range of controls |
| Liongard | Infrastructure inspection state and change-detection timeline | Optional — adds infrastructure-layer evidence and drift detection |
| IT Glue or Hudu | Documented policies, procedures, and configuration records | Optional — adds documentation evidence and baseline comparison |
| Huntress / SentinelOne / RocketCyber | Endpoint/EDR deployment evidence | Optional — used opportunistically for EDR-related questions and controls |
| HaloPSA / Autotask | Change-ticket correlation for drift authorization and incident-response evidence | Optional — strengthens drift classification and IR-plan evidence |

This pack connects through the [Conduit](https://conduit.wyre.ai) gateway — one authenticated connection surfaces every vendor tool your organization has connected. It works with partial coverage: every agent starts by discovering what's actually connected (`conduit__search_tools`) and flags gaps instead of fabricating evidence for a system that isn't there.

## Install

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install compliance-pack@msp-claude-plugins
```

## Commands

- `/compliance-pack:evidence-pack <client> [framework]` — build a source-cited evidence package
- `/compliance-pack:drift-report [client]` — report control drift for one client or the whole portfolio
- `/compliance-pack:questionnaire <client>` — draft cyber-insurance questionnaire answers
- `/compliance-pack:ai-readiness <client> [stage]` - read-only AI governance readiness review (stage: `foundation`, `established`, `advanced`)

## Agents

- `evidence-packager` — assembles framework-mapped evidence packages
- `control-drift-reporter` — detects and prioritizes drift against the last known-good baseline
- `questionnaire-autofiller` — drafts evidence-backed cyber-insurance questionnaire answers

## Skills

- `evidence-mapping` — how to trace a control to concrete evidence, and the configured-vs-documented distinction
- `standards-drift` — what counts as drift, intentional vs. unauthorized change, and prioritization
- `insurance-questionnaires` — how to answer the standard cyber-insurance question set from live evidence
- `ai-governance-readiness` - a 41-check AI governance review per client, how to weigh Configured, Documented, and Stated evidence, how to score with coverage, and the report and draft templates

## Credit

The `ai-governance-readiness` skill was inspired by the MAGIC framework from LemhiCo ([source](https://github.com/LemhiCo/MSP-AI-Framework/), [browse](https://framework.lemhi.ai)). That repository has no license, so this skill's checklist, area names, stages, labels, and scoring are original wording and nothing is copied from it. For the full, maintained control set, use their framework.

Not affiliated with or endorsed by LemhiCo.

Background references: NIST AI RMF 1.0 (NIST AI 100-1) and ISO/IEC 42001:2023, cited in the skill's NOTICE. Details are in [the skill's NOTICE](skills/ai-governance-readiness/NOTICE.md).
