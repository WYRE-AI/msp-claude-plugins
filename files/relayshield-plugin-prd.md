# Plugin PRD: RelayShield/Threat Screening

## Summary

RelayShield screens MCP servers, links, wallets, and email addresses before a technician agent acts, returning a tri-state verdict with evidence. Disclosure: RelayShield is operated by the PRD author.

## Problem

MSPs connect Claude Code and other agents to PSA, RMM, documentation, and security tools. Those agents encounter untrusted inputs: a new MCP server, a link in a ticket, a wallet in a payment request, or an email tied to an account change. Existing WYRE plugins operate vendor tools; none screens the counterparty or artifact against live threat intelligence before action.

RelayShield operates a threat-intelligence corpus from 166 monitored Telegram marketplaces, 975K+ indicators, 14.7M citations, and 5,235 ransomware victim records.

## User Stories

- As an MSP technician, I want to screen an MCP server before adding it to a client environment, so a server already known to the RelayShield threat corpus is flagged before tool access. A typosquatted server that is not in the corpus returns UNKNOWN or no flags found in v1: the free screening path does not perform typosquat detection, and v1 does not promise it.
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
- No typosquat detection claim on the free v1 path.
- No new MCP server in v1; skills and commands only.

## Technical Approach

### API Endpoints Used

- Free screening MCP server (keyless, streamable HTTP): https://relayshieldadmin-relayshield-free-mcp.hf.space/mcp
- RelayShield developers: https://api.relayshield.net/developers
- RelayShield: https://relayshield.net
- The free endpoint above is the durable public RelayShield screening surface for v1, independent of any demo instance. Verified live Dec 17, 2026. In the WYRE plugin, calls reach it through a Conduit connector, not directly from the plugin, so per-tool tiers and auditing apply. If Conduit cannot onboard a keyless upstream vendor, that needs a documented maintainer-approved exception before plugin code is written.

### Authentication Requirements

- No API key for free screening.
- Optional paid/hosted token stored in the Conduit connector configuration, never committed and never placed in client environment variables.

### Data Flow

Technician submits one artifact. A bare domain such as example.com is normalized by prefixing https:// before screening, so a domain pasted from a ticket does not error. The command calls the RelayShield screening tools through the WYRE Conduit connector at the read tier. Conduit forwards the artifact to the RelayShield screening surface above and records the call for audit. Response returns verdict, signals, and next step for ticket paste. No other ticket contents or client records sent.

## Security Considerations

- Credential handling: no free-tier key; optional tokens stay in user configuration; no new credential store.
- Scope narrowing: read-only screening, no write actions.
- Per-tenant isolation: stateless artifact screening in v1; hosted firewall tenant isolation documented separately.
- Data sensitivity: the submitted artifact leaves the technician environment, passing through Conduit to the RelayShield API, and an MCP session identifier may reach RelayShield as well if the client supplies one. No other ticket contents or client records are sent.
- Audit logging: Conduit records each screening call under its per-tool tier controls, and the verdict and signals are returned for the ticket record.

## Testing Plan

- Live smoke test against RelayShield screening surface.
- Benign controls: major legitimate domains return UNKNOWN or no flags found, verified Dec 15, 2026 for Google and BBC.
- Scope test: plugin cannot perform write actions.
- Conduit test: screening tools are read tier, calls appear in Conduit audit, and a caller without the read grant cannot invoke them.
- Honesty test: a typosquatted MCP server name that is not in the corpus returns UNKNOWN or no flags found, never a typosquat flag.
- Tool-anchoring and doc-reference checks per repo scripts.
- Rate-limit behavior: surface free-tier limits clearly, no hammering.
- Standard plugin validation passes.

## Success Criteria

- [ ] Maintainer approval of this PRD, including the Conduit connector path or a documented exception
- [ ] Merged v1 plugin installable from WYRE marketplace
- [ ] Technician can screen MCP server, link, wallet, email with evidence
- [ ] Qualified MSP conversations or trials within 30 days of merge

## Open Questions

- Preferred plugin directory naming convention for a screening-only vendor.
- Conduit onboarding path for a keyless screening vendor, or whether a documented exception is preferred.

