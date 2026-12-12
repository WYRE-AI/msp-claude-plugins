# Report Templates

## Per-site report

**Network Optimization Report: [Client / Site]**
**Reviewed:** [date and time ET] | **Window:** [N days] | **Sources:** [families used] | **Not available:** [families with no connector]

**Summary:** [N] Critical, [N] High, [N] Medium, [N] Low. [N] also security findings. Domains: [N] finding, [N] no issue found, [N] partially assessed, [N] not assessed, [N] not applicable.

### Ranked findings

For each finding, in order of impact:

1. **[Tier] [Short title]** (Also a security finding, when true)
   - **Where:** [device / interface / SSID / link]
   - **Evidence:** [reading, window, source, date; check id]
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
| Internet links and failover (`internet_links`) | Finding / No issue found / Partially assessed / Not assessed / Not applicable | [Not assessed checks with reasons; Not applicable checks with reason, evidence, and source; devices without the minimum evidence, per check, including Finding checks] |
| Latency, jitter, loss, prioritization (`quality`) | | |
| Wi-Fi (`wifi`) | | |
| Wired (`wired`) | | |
| Firmware (`firmware`) | | |
| DNS (`dns`) | | |
| VPN and SD-WAN (`vpn_sdwan`) | | |
| Capacity (`capacity`) | | |
| Security exposure (`security_exposure`) | | |

Check and domain status follow SKILL.md step 2 exactly, including its
order of precedence. A check is No issue found only when every covered
device has the minimum evidence in performance-checks.md. Single-reading
exception: evidence below the minimum is still a Finding when it shows the
problem on its own (a port at half duplex, a backup link reported failed);
mark it Confidence: single reading. The exception never applies to a test
that needs a sustained condition, a trend, or a rising counter. Not applicable needs a reason and
positive evidence from a named source, and is never inferred from missing
data, a missing connector, or a failed call; without that evidence the
check or domain is Not assessed. The Note lists every Not assessed check
with its reason, every Not applicable check with its reason and
evidence, and, for every check including a Finding, each covered device
that lacks the minimum evidence, whatever the cell status.

### JSON cell examples

Field rules are in SKILL.md step 2.

Missing timing does not hide other DNS checks (fake values):

```json
{
  "site": "Contoso - Main Office",
  "domain": "dns",
  "status": "finding",
  "missing_checks": ["response_time"],
  "not_applicable_checks": ["split_dns"],
  "checks": [
    {"check": "single_point", "status": "finding", "evidence": "snapshot: firewall DHCP hands out one resolver, no secondary", "source": "firewall connector", "missing_devices": []},
    {"check": "resolver_choice", "status": "no_issue_found", "evidence": "snapshot: clients get the filtered resolver on the client's documented list", "source": "firewall connector"},
    {"check": "response_time", "status": "not_assessed", "reason": "no connected tool returns lookup timing", "missing_devices": ["firewall DHCP resolver"]},
    {"check": "split_dns", "status": "not_applicable", "reason": "no internal domain", "evidence": "site record states the office has no internal domain or local DNS server", "source": "documentation tool"}
  ]
}
```

A domain where every check is Not assessed (fake values). No Wi-Fi
connector is not evidence that there are no APs:

```json
{
  "site": "Contoso - Warehouse",
  "domain": "wifi",
  "status": "not_assessed",
  "reason": "no Wi-Fi controller or Meraki wireless data for this site, and no inventory showing whether APs exist",
  "missing_checks": ["channel_plan", "channel_width", "channel_utilization", "client_density", "roaming", "band_steering", "legacy_rates", "coverage"],
  "not_applicable_checks": [],
  "checks": []
}
```

A domain that is Not applicable, with its evidence (fake values):

```json
{
  "site": "Contoso - Warehouse",
  "domain": "vpn_sdwan",
  "status": "not_applicable",
  "reason": "no site-to-site tunnels, SD-WAN policy, or remote-access VPN",
  "evidence": "firewall config snapshot lists no VPN tunnels, no SD-WAN rules, and remote-access VPN disabled",
  "source": "firewall connector",
  "missing_checks": [],
  "not_applicable_checks": ["tunnel_stability", "path_choice", "throughput_cap", "mtu_mss", "remote_user_vpn"],
  "checks": []
}
```

### Handoffs

Named exploited products go to `exposure-sweep`. If it is not installed,
list each as **Pending** with site, device, model, and firmware version read,
and ask a tech to check it by hand against the vendor's advisory and the CISA
Known Exploited Vulnerabilities catalog. The report does not call the device
safe or exploited.

## Portfolio run

Open with a table, one row per site: site, top finding, tier, security
finding yes or no, and the count of domains that are finding, no issue
found, partially assessed, not assessed, and not applicable. Then the top
ten findings across all sites, then the per-site reports. Group repeated findings (the same firmware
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
