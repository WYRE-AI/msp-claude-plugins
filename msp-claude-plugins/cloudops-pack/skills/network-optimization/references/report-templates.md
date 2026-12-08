# Report Templates

## Per-site report

**Network Optimization Report: [Client / Site]**
**Reviewed:** [date and time ET] | **Window:** [N days] | **Sources:** [families used] | **Not available:** [families with no connector]

**Summary:** [N] Critical, [N] High, [N] Medium, [N] Low. [N] also security findings. [N] cells partially assessed, [N] not assessed.

### Ranked findings

For each finding, in order of impact:

1. **[Tier] [Short title]** (Also a security finding, when true)
   - **Where:** [device / interface / SSID / link]
   - **Evidence:** [reading, window, source, date]
   - **Impact:** [reach and what users notice] | **Confidence:** [multi-day / single reading / inferred]
   - **Recommended change:** [plain words]
   - **Setting and location:** [exact setting, console path]
   - **Expected result:** [what improves]
   - **Security effect:** Improves | Neutral. [one line why]
   - **Risk and rollback:** [what could go wrong, how to undo, window]
   - **Cost note:** [only for hardware or circuit upgrades]

### Tradeoffs for a human

Only items that cannot be shown to keep security equal or better. Each has:
what would change, the performance gain, the risk added, who signs off, a
compensating control. The report does not endorse these.

### Coverage matrix

| Domain | Status | Note |
|---|---|---|
| Internet links and failover | Finding / No issue found / Partially assessed / Not assessed | [reason, missing checks, or source] |
| Latency, jitter, loss, prioritization | | |
| Wi-Fi | | |
| Wired errors, duplex, loops, spanning tree | | |
| Firmware | | |
| DNS | | |
| VPN and SD-WAN | | |
| Capacity (trend, busy-hour use, firewall load) | | |

Each cell takes the first status that applies, the same order as SKILL.md
step 2: Finding if any check is a finding (list missing checks in the Note);
Not assessed if no check has a reading; Partially assessed if some checks
have readings, none is a finding, and others are missing (list them); No
issue found only if every check has a reading and none is a finding. A
missing reading affects only its own check: in capacity, fewer than 60 days
of history makes only the trend check Not assessed, and in DNS missing
timing makes only the response time check Not assessed.

### Handoffs

Named exploited products go to `exposure-sweep`. If it is not installed,
list each as **Pending** with site, device, model, and firmware version read,
and ask a tech to check it by hand against the vendor's advisory and the CISA
Known Exploited Vulnerabilities catalog. The report does not call the device
safe or exploited.

## Portfolio run

Open with a table, one row per site: site, top finding, tier, security
finding yes or no, not-assessed count. Then the top ten findings across all
sites, then the per-site reports. Group repeated findings (the same firmware
gap on twelve sites) into one entry with a site list and one shared
recommendation.

## Draft ticket

Drafts only. Create in the PSA after the tech approves that ticket, one
create-ticket tool, and a duplicate search first.

```
Title: [Site]: [Finding] ([Tier])
Summary: [one or two plain sentences]
Evidence: [readings with window, source, date; no secrets or config dumps]
Proposed change: [exact setting, console path]
Security effect: Improves | Neutral
Risk and rollback: [text]
Suggested window: [text]
Needs approval from: [role]
```

## Config suggestion

```
Device: [name, model, site]
Current: [setting and value read; secrets become [redacted: <kind> present]]
Proposed: [setting and value]
Why: [one sentence tied to the evidence]
Security effect: Improves | Neutral
Rollback: [how]
Made by: tech in [vendor console]; nothing was changed by this review
```
