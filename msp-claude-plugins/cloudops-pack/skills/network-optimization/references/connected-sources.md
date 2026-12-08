# Connected Sources

What each source family can supply for this skill, based on the documented
plugins in this repo. This is a map for planning, not a promise about any
tenant. Discovery decides what is live; a tool that does not appear in
`conduit__search_tools` results is not called.

| Family | Typical supply | Gaps to mark Not assessed |
|---|---|---|
| Auvik | Device and interface lists, interface statistics (utilization, errors, discards), alerts, lifecycle and warranty, configuration and audit history, networks and topology. The statistics, lifecycle, warranty, device-detail, and audit tools are admin tier in Conduit; without an admin-tier Auvik grant, ask the Conduit org admin for one or mark those checks Not assessed | Wi-Fi radio detail, DNS timing, per-application QoS, firmware version for some vendors |
| Meraki (Cisco dashboard) | Uplink statuses, loss and latency per uplink and per destination, appliance VPN statuses, switch port status and packet counters, wireless failed connections and RF profiles, firmware upgrade state, end-of-life overview, configuration changes | Capability names must be found through `semantic_search` before `execute_api`, and only HTTP GET capabilities whose `capability_id` starts with `get` may be called (never POST, PUT, DELETE, `actionBatches`, or `liveTools`). `semantic_search` is read tier and returns no customer data; `execute_api` is admin tier in Conduit, so if it is missing from discovery, ask the Conduit org admin for an admin-tier Meraki grant and mark the checks that need Meraki data Not assessed until then; DNS timing; real-time channel utilization history may be limited |
| Domotz | Device reachability per collector, agent status | Interface counters and loss detail are thinner than Auvik. An offline agent leaves the checks that rely only on it Not assessed |
| Firewall and gateway connectors (Fortinet, SonicWall, WatchGuard, or others) | Only if a connector is live in Conduit. When live, look for interface counters, CPU and session load, VPN status, firmware version, and management-access settings | No Fortinet, SonicWall, or WatchGuard plugin exists in this repo. If discovery returns nothing, the checks that need firewall data are Not assessed for those sites and the report says which vendor is missing |
| Wi-Fi controller connectors (UniFi or others) | Only if live. Look for channel, width, client counts, signal, and roaming data | Same: no UniFi plugin here. The checks that need controller data are Not assessed when absent |
| RMM network and device data | Device inventory, OS and agent data, sometimes network adapter speed and duplex on endpoints, installed network software | Rarely has link quality; use to spot endpoints negotiating at low speed, not to judge the network |
| PSA and documentation | Site and circuit records, contracted speeds, contacts, prior network tickets, change history | Often stale; cite the record's date |
| Stored speed and latency results | Use results the monitoring tool already keeps, with the test date | The skill runs no speed tests or probes itself. A result older than the review window, or none, does not count toward minimum evidence |

## Source precedence

When two sources disagree, prefer the one closest to the device (the
firewall's own counters over a cloud rollup), prefer newer readings, and
report the disagreement in the finding.

## Manual evidence

Where a tool cannot supply a reading, the report may list a manual step for
a tech to run during a visit (for example a speed test from a wired client
at busy hour). Evidence from a manual step enters the report only when the
tech pastes it in, with date and time.
