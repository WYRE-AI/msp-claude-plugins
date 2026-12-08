---
description: Read-only network performance review for one client or site, or every client, ranked by impact, with draft tickets and config suggestions that keep or improve security
argument-hint: "[client_or_site]"
arguments: [client_or_site]
---

# Network Optimize

Finds what would make a client network faster and more dependable, ranked by
impact, without lowering security. Reads whatever network, firewall, Wi-Fi,
and RMM tools are connected through the gateway. Changes nothing.

## Prerequisites

- WYRE MCP Gateway connected (`conduit`) with at least one network-monitoring,
  cloud-managed networking, firewall, or Wi-Fi connector. Without one, there
  is no network data to review.
- A PSA or documentation connector is helpful for circuit speeds and contacts,
  and is needed only if the tech approves a ticket.

## Steps

1. **Discover available tools.** Call `conduit__search_tools` for network
   devices, uplink loss and latency, wireless, switch ports, firewall status,
   VPN status, and DNS. Never assume which vendors are connected. Name the
   families that have no connector.

2. **Resolve scope.** Parse `client_or_site` (optional; default: every client
   with network data). Look the client and site up by name first. If the name
   matches more than one site, ask which one.

3. **Run the `network-optimization` skill per site.** Cover internet links and
   failover; latency, jitter, loss, and prioritization; Wi-Fi; wired errors,
   duplex, loops, and spanning tree; firmware; DNS; VPN and SD-WAN; capacity
   trends; and security exposure. Use 7 to 30 days of history, and 60 to 90 days for the
   capacity trend. Set each check's status, then each domain's, exactly as
   the skill's step 2 defines. A check is Finding, No issue found (every
   covered device has the minimum evidence), Not assessed, or Not applicable
   (only with a reason and positive evidence that the site has none of what
   it checks, never from missing data). Below the minimum, a check is Not
   assessed unless the evidence already shows a problem (Confidence: single
   reading). A domain takes the first that applies: Finding, Not applicable
   (every check), Not assessed, Partially assessed, No issue found.

4. **Check the security side.** For every finding confirm the fix keeps or
   improves security. Move anything that would weaken a control to
   "Tradeoffs for a human." Flag outdated firmware, internet-reachable
   management, flat networks, and open or unisolated guest Wi-Fi as security
   findings, and hand any named exploited device to `exposure-sweep`. If
   `exposure-sweep` is not installed, list the handoff as Pending with the
   site, device, model, and firmware version for a tech to check by hand.

5. **Rank and report.** Rank by reach, severity, and confidence. Return the
   per-site report with a coverage matrix and draft tickets or config
   suggestions.

6. **Offer tickets.** Do not create anything automatically. If the tech
   approves a specific draft, search for an open duplicate and create that one
   ticket.

## Arguments

- `client_or_site` (optional): a client or site name. Omit it to review every
  client with network data and get a one-line summary per site first.

## Output

Per-site report ranked by impact (see the skill's report template), a
coverage matrix, tradeoffs for a human, and drafts. No device was changed.
