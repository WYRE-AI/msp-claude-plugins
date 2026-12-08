# Security Guardrails

Performance advice is easy to get wrong by weakening a control. This file is
the line the skill does not cross, and what to do instead.

## Never recommend

Do not suggest any of these for speed, even as a temporary step:

- Turning off or bypassing threat inspection, intrusion prevention,
  antivirus on the gateway, application control, or SSL/TLS inspection
- Turning off DNS filtering or sending clients around it
- Merging VLANs, widening firewall rules, or removing segmentation between
  users, servers, guests, cameras, phones, and IoT
- Removing or weakening MFA, certificate checks, or 802.1X on Wi-Fi or VPN
- Weaker Wi-Fi security (open, WEP, WPA or TKIP, shared keys instead of
  per-user), lower cipher strength, shorter keys, or no VPN encryption
- Reducing log retention, turning off flow, syslog, or event logging, or
  excluding systems from monitoring
- Disabling spanning tree, BPDU guard, loop protection, or storm control
- Opening a management page, SSH, or remote access to the internet, or
  skipping a firmware update to avoid a reboot window

## Never copy secrets

Reads can return secrets alongside settings. Never put any of these into the
report, a config suggestion (including its "Current:" value), a draft
ticket, or a PSA ticket:

- Wi-Fi pre-shared keys (PSKs) and RADIUS shared secrets
- SNMP community strings and SNMPv3 credentials
- VPN pre-shared keys and certificates' private keys
- API keys, tokens, and passwords of any kind
- Full configuration dumps or backups

Write `[redacted: <kind> present]` instead, for example
`[redacted: VPN pre-shared key present]`. A finding about a secret (a
default SNMP community, a short PSK) states the problem without the value:
"SNMP community is a vendor default" not the string itself.

## Meraki reads are GET only

Call Meraki `execute_api` only for HTTP GET capabilities whose
`capability_id` starts with `get`. Never call a POST, PUT, or DELETE
capability, any `actionBatches` capability, or any `liveTools` capability,
even when its description says list, get, or statistics.

## When a security feature is the bottleneck

Signs: the firewall runs hot or throughput collapses once inspection or the
IPS profile is on, the VPN tunnel is capped by crypto, or DNS filtering adds
delay.

Offer these, in order:

1. **Right-size.** Compare the appliance's threat-protection or inspection
   throughput rating (not the headline firewall rating) with busy-hour
   traffic and the circuit speed. Recommend a model or license tier that has
   headroom, with a rough cost.
2. **Tune safely.** Update signature and engine versions, use hardware
   offload where the model supports it, fix an overly broad profile that
   inspects traffic the policy never needed to, move the slow lookup closer,
   and spread load across a pair.
3. **Reduce the load, not the control.** Fix retransmitting or looping
   traffic that burns the CPU, shape bulk traffic, and move backups out of
   busy hours.

If the only remaining option narrows protection (for example, exempting a
category from SSL inspection), do not list it as a recommendation. Put it in
the "Tradeoffs for a human" section with: what would be exempted, what risk
that adds, what the performance gain would be, who must sign off, and a
compensating control. The report does not endorse it.

## Performance findings that are security findings

Report these in their own right and rank them one tier higher than their
performance impact alone would earn:

| Finding | What to look for | What to recommend |
|---|---|---|
| Outdated firmware | Version well behind current, or past end of support | Schedule the upgrade in a window, or replacement if no updates exist; hand any named exploited product to `exposure-sweep` |
| Management reachable from the internet | Admin page, SSH, cloud-management or remote-access ports open on a WAN address, or a firewall rule allowing management from any source | Restrict to a management network or VPN, with MFA on admin accounts |
| Flat network | Users, servers, printers, cameras, phones, and IoT in one VLAN or one large broadcast domain | Segment by role. This also cuts broadcast load, so it helps both goals |
| Open or shared guest Wi-Fi | Guest SSID without isolation from the business network, with no client isolation, or sharing a VLAN with business devices; business SSID on weak security | Separate guest VLAN, client isolation, bandwidth cap for guests, strong authentication on business SSIDs |
| Unmonitored or unlogged device | A network device with no logging or no monitoring coverage | Add it to monitoring and logging |
| Default or shared admin accounts | Seen in config or documentation | Named accounts with MFA |

## Checking a recommendation before it goes in the report

Before listing a recommendation, answer all four:

1. Does it disable, bypass, narrow, or reduce any control in the "Never
   recommend" list? If yes, move it to "Tradeoffs for a human."
2. What is the security effect: Improves, or Neutral? If you cannot say,
   it does not go in the recommended list.
3. Does it widen what any device or user can reach? If yes, it is not
   Neutral.
4. Can it be rolled back, and is the rollback written down?

## Wording rules for the report

- Plain words. Say what to change and what the user will notice.
- Name the exact setting and where it lives so the tech does not have to
  guess, and name the vendor console when the connected tool is read-only.
- Never write "disable X to improve speed." If a control is slowing things,
  write what to size, tune, or move instead.
