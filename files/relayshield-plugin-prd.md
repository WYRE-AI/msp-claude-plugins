# Plugin PRD: RelayShield/Threat Screening

## Summary

RelayShield screens MCP servers, links, wallets, and email addresses before a technician agent acts, returning a tri-state verdict with evidence. Disclosure: RelayShield is operated by the PRD author.

## Problem

MSPs connect Claude Code and other agents to PSA, RMM, documentation, and security tools. Those agents encounter untrusted inputs: a new MCP server, a link in a ticket, a wallet in a payment request, or an email tied to an account change. Existing WYRE plugins operate vendor tools; none screens the counterparty or artifact against live threat intelligence before action.

RelayShield operates a threat-intelligence corpus from 166 monitored Telegram marketplaces, 975K+ indicators, 14.7M citations, and 5,235 ransomware victim records.

## User Stories

- As an MSP technician, I want to screen an MCP server before adding it to a client environment, so a typosquatted or known-malicious server is flagged before tool access.
- As an MSP security lead, I want to screen a link or domain from a ticket before opening it, so known phishing infrastructure is identified with evidence.
- As an MSP operations manager, I want to screen a wallet or email tied to a payment or account-change request, so a known scam counterparty triggers review.
- As an MSP owner, I want free screening with no API key for first use, before buying the hosted MCP Proxy Firewall.

## Scope

### In Scope

- One skill covering verdict interpretation: BLOCKED, FLAGGED, UNKNOWN or no flags found.
- Commands to screen an MCP server, link/domain, wallet, and email.
- Evidence-first output: verdict, signals, recommended next step.
- Free-tier screening, no API key.
- Upgrade path documentation to hosted MCP Proxy Firewall, priced per client org.

### Out of Scope

- No PSA/RMM write actions, ticket creation, device changes, or money movement.
- No claim clean means safe. Verdict ceiling is UNKNOWN or no flags found.
- No npm/PyPI dependency scanning.
- No client data collection beyond the submitted artifact.
- No new MCP server in v1; skills and commands only.

## Technical Approach

### API Endpoints Used

- Free screening MCP server (keyless, streamable HTTP): https://relayshieldadmin-relayshield-free-mcp.hf.space/mcp
- RelayShield developers: https://api.relayshield.net/developers
- RelayShield: https://relayshield.net
- The free endpoint above is the durable public screening surface for v1. It is the same endpoint the open-source `relayshield-screen` CLI defaults to, independent of any demo instance. Verified live Dec 17, 2026.

### Authentication Requirements

- No API key for free screening.
- Optional paid/hosted token supplied through user connector configuration, never committed.

### Data Flow

Technician submits one artifact. Command calls the free RelayShield screening MCP server above. Response returns verdict, signals, and next step for ticket paste. No ticket contents or client records sent.

## Security Considerations

- Credential handling: no free-tier key; optional tokens stay in user configuration; no new credential store.
- Scope narrowing: read-only screening, no write actions.
- Per-tenant isolation: stateless artifact screening in v1; hosted firewall tenant isolation documented separately.
- Data sensitivity: only submitted artifact leaves technician environment to RelayShield API.
- Audit logging: verdict and signals returned for ticket record; no WYRE intermediary.

## Testing Plan

- Live smoke test against RelayShield screening surface.
- Benign controls: major legitimate domains return UNKNOWN or no flags found, verified Dec 15, 2026 for Google and BBC.
- Scope test: plugin cannot perform write actions.
- Tool-anchoring and doc-reference checks per repo scripts.
- Rate-limit behavior: surface free-tier limits clearly, no hammering.
- Standard plugin validation passes.

## Success Criteria

- [ ] Maintainer approval of this PRD
- [ ] Merged v1 plugin installable from WYRE marketplace
- [ ] Technician can screen MCP server, link, wallet, email with evidence
- [ ] Qualified MSP conversations or trials within 30 days of merge

## Open Questions

- Preferred plugin directory naming convention for a screening-only vendor.
