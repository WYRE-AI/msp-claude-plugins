# Performance Checks

Defaults for each check. These are starting points, not tuned policy. Say so
in the report, and use the client's documented targets where they exist.
How a check's status follows from its evidence, and how a domain status
follows from its checks, is defined once in SKILL.md step 2. This file
supplies, for every check: its id, what it applies to, its finding test, and
its minimum evidence.

## Terms

- **Busy hour:** the site's busiest hour of the business day.
- **Sustained:** seen at busy hour on at least 3 separate days in the review
  window. A single spike is never sustained.
- **Snapshot:** one current read of config or state.
- **Applies to:** the device or link type the check reads. A check is Not
  applicable at a site only when there is positive evidence that the site has
  none of that type (see SKILL.md step 2). If the inventory cannot show that,
  the check is Not assessed, never Not applicable.

Every finding test below uses "sustained" or a snapshot as stated in its
minimum evidence. Evidence below the minimum can still be a Finding only
under the single-reading exception in SKILL.md step 2.

Where a finding test has more than one part (joined by "or" or a
semicolon), each part that applies needs its own evidence, as listed in the
minimum evidence column. A check is No issue found only when every
applicable part has that evidence for every covered device and none is met.
Evidence for one part never stands in for missing evidence for another: if
any applicable part lacks its evidence and no part is a Finding, the check
is Not assessed, and the reason names the part without evidence.

The minimum evidence for a Finding and for a clean result differ:

- **Finding minimum:** the evidence listed for the one part the Finding
  meets. Missing evidence for another part never blocks or hides that
  Finding.
- **No issue found minimum:** the evidence listed for every applicable
  part, for every covered device.

A sustained part still needs its full sustained evidence for a Finding; the
single-reading exception never applies to it.

## 1. Internet links and failover (`internet_links`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `peak_use` | Each internet link on the edge firewall or appliance | Sustained busy-hour use above 85% of link speed; sustained 70% to 85% is a Low-tier Finding titled "watch" | Busy-hour utilization per link on at least 3 days |
| `contracted_vs_actual` | Each internet link | Negotiated or provisioned speed below the documented circuit speed (for example 100 Mbps on a gigabit circuit) | Documented circuit speed plus a snapshot of negotiated or provisioned speed |
| `asymmetric_saturation` | Each internet link | Sustained busy-hour upload above 85% while download stays below 70% | Upload and download counters, separately, at busy hour on at least 3 days |
| `failover_exists` | The site's edge device | Only one internet link at a site that depends on voice, cloud apps, or site-to-site VPN | Snapshot of the uplink inventory plus the site's dependence on voice, cloud apps, or VPN from site context |
| `failover_health` | Each backup link | Backup link reported failed or not ready; event history for the window shows it never carried traffic ("failover not verified"); cellular backup with no signal or no data plan | Snapshot of backup link status plus link or failover event history covering the window |
| `failover_speed` | Each backup link | A failover in the window that took more than 60 seconds to pass traffic, or VPN tunnels not re-formed within 5 minutes | At least one failover event in the window with switch and recovery timestamps |

Sources: interface or uplink statistics (for example
`auvik_statistics_interface`, admin tier in Conduit: without the grant,
request it or the check is Not assessed), Meraki uplink statuses and usage,
firewall WAN counters, and the PSA or documentation record for the circuit.

A backup link reported ready with no event history is below the minimum, so
`failover_health` is Not assessed. A site with one link and no voice, cloud
app, or VPN dependence in its site context has `failover_exists` No issue
found; `failover_health` and `failover_speed` are Not applicable there only
because the uplink inventory snapshot shows no backup link. The skill does
not trigger a failover test. If the tech wants one, list it as a manual step
in a change window.

## 2. Latency, jitter, loss, and prioritization (`quality`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `loss` | Each internet link; each wired LAN link with a probe | Sustained loss above 1% to a stable internet target; sustained loss above 0% on a wired LAN link | Probe or uplink samples on at least 3 days, including busy hour |
| `latency` | Each internet link | Sustained round trip above 100 ms to a regional target, or sustained busy-hour latency above twice the link's own median for the window | Probe or uplink samples on at least 3 days, including busy hour |
| `jitter` | Each internet link carrying voice or video | Sustained jitter above 30 ms at busy hour | Probe or uplink samples on at least 3 days, including busy hour |
| `bufferbloat` | Each internet link | Busy-hour latency more than twice quiet-hour latency on at least 3 days | Latency samples paired with utilization at busy and quiet hours on at least 3 days |
| `prioritization` | The edge device, plus switches where voice or video is in use | Voice and video not classified and queued ahead of bulk traffic; WAN egress not shaped to just under the real link speed; guest or untrusted devices allowed to set their own priority markings | Snapshot of WAN shaping and QoS config on the edge device, plus switch QoS trust settings where voice or video is in use |

Meraki exposes uplink loss and latency per device and a probe history per
destination (see `meraki-api-patterns`). Auvik and Domotz expose what their
collectors measure. Where only up/down is available, `loss`, `latency`,
`jitter`, and `bufferbloat` are Not assessed. `jitter` is Not applicable only
when site context shows no voice or video platform in use.

## 3. Wi-Fi (`wifi`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `channel_plan` | Each AP | 2.4 GHz radio on a channel other than 1, 6, or 11; same-channel neighbours only with evidence of contention (overlapping coverage plus `channel_utilization` above 50% on that channel) | Snapshot of channel for every AP at the site, plus AP neighbour data showing which APs overlap; where overlapping APs share a channel, `channel_utilization` samples for those radios on at least 3 days. No issue found needs all of it |
| `channel_width` | Each AP radio | 40 MHz or wider on 2.4 GHz; 80 MHz or wider on 5 GHz where 4 or more APs hear each other | Snapshot of width for every AP at the site, plus neighbour data for the 5 GHz test |
| `channel_utilization` | Each AP radio | Sustained busy-hour utilization above 50% | Per-AP samples at busy hour on at least 3 days |
| `client_density` | Each AP | Sustained busy-hour count above 30 active clients, or above 15 on an AP serving voice | Per-AP client counts at busy hour on at least 3 days |
| `roaming` | Each SSID | Sustained: more than 10% of client samples below -75 dBm while a stronger AP is in range, or failed connection or authentication rate above 5% | Finding minimum: the evidence for the part it meets, on at least 3 days: per-client signal history with neighbouring AP signal (to show whether a stronger AP was in range) for the signal part, or failed-connection or authentication history for the failure-rate part. No issue found minimum: both of those histories, each on at least 3 days; one never substitutes for the other |
| `band_steering` | Each dual-band SSID | More than 30% of dual-band clients on 2.4 GHz at busy hour | Busy-hour snapshot of band per dual-band client, plus the band-steering setting |
| `legacy_rates` | Each SSID or RF profile | Minimum bitrate below 12 Mbps, or 802.11b rates enabled | Snapshot of the minimum bitrate setting per SSID or RF profile |
| `coverage` | Each AP | An AP heard above -65 dBm by 3 or more other APs (heavy overlap), or sustained client drops with no other AP in range | AP neighbour data for the overlap test, plus client drop history on at least 3 days with neighbour data for the drop test; placement alone is not enough. No issue found needs both |

The `wifi` domain is Not applicable only with positive evidence of no APs:
for example, no wireless controller or Meraki wireless network for the site
and the network monitor or RMM inventory shows no access points. No Wi-Fi
connector alone means Not assessed.

For roaming, fast-roam features (802.11r, k, and v) can be recommended where
the SSID uses strong authentication and the client mix supports them. Roaming
is never improved by dropping to a weaker security mode or sharing a key more
widely. Wi-Fi tools are read-only here; the tech makes radio changes in the
controller.

## 4. Wired (`wired`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `duplex_speed` | Each switch, firewall, and server-facing port | A port at half duplex; a port at 100 Mbps where both ends are gigabit capable | Snapshot of negotiated duplex and speed per port, plus far-end capability for the speed half |
| `interface_errors` | Each switch and firewall port | CRC, FCS, or alignment errors that rise between readings; discards that rise on a port below 70% busy-hour use | Two or more readings of the error and discard counters at least 24 hours apart, or an error-rate statistic covering the window, plus busy-hour utilization for any port whose discards rise |
| `flapping` | Each switch and firewall port | More than 3 down/up transitions in 24 hours on any day in the window | Port up/down event history covering the window |
| `loop_signs` | Each switch | Any MAC-flap event; sustained broadcast or multicast above 5% of a port's traffic | Both of: MAC-move or MAC-flap events covering the window, and broadcast or multicast rate statistics covering the window. No issue found needs both |
| `spanning_tree` | Each switch with redundant links | More than 10 topology changes per day on 3 or more days; root bridge not on the documented core switch; spanning tree off on a switch with redundant links | Snapshot of spanning-tree config and root bridge, plus topology-change counts at two readings at least 24 hours apart or event history |
| `uplink_oversubscription` | Each access switch uplink | Sustained busy-hour uplink use above 80% | Uplink utilization at busy hour on at least 3 days |

`spanning_tree` is Not applicable only where the topology snapshot shows no
redundant links between switches. If there is no topology data, it is Not
assessed.

Fix order for a rising error counter: replace the patch cable or optic, move
the port, then look at the far end. Never suggest disabling spanning tree,
BPDU guard, loop protection, or storm control to clear symptoms; find the
loop or the bad link.

## 5. Firmware (`firmware`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `version_age` | Each firewall, switch, AP, and VPN or SD-WAN appliance | More than one maintenance release behind the vendor's current recommended build for that model | Device version plus the vendor's current recommended build for that model |
| `end_of_life` | Each of the same devices | Model or release past end of sale or end of support | Model or release plus vendor end-of-life data |
| `pending_upgrade` | Each of the same devices | Upgrade scheduled and still not applied after its scheduled date, or 2 or more failed attempts | Upgrade schedule or status record |

Firmware is both a performance and a security matter. Outdated firmware is
always marked Also a security finding. Meraki exposes end-of-life and
firmware upgrade state; Auvik exposes lifecycle and warranty. Where a tool
does not return versions, or there is no vendor reference build to compare
against, `version_age` is Not assessed for those devices; `end_of_life` and
`pending_upgrade` keep their own status.

## 6. DNS (`dns`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `resolver_choice` | Resolvers handed to clients at the site | A resolver not on the client's documented resolver list, or an unfiltered public resolver where DNS filtering is documented | Snapshot of the resolvers handed to clients (DHCP or edge config) plus the documented resolver list |
| `single_point` | Resolvers handed to clients at the site | Only one resolver handed to clients | Snapshot of the resolvers handed to clients (DHCP or edge config) |
| `response_time` | Resolvers used by the site | Sustained median lookup above 50 ms, or timeouts above 1% | Lookup timing samples on at least 3 days |
| `split_dns` | Sites with a documented internal domain | Any internal-name lookup failure, or internal names sent to a public resolver first | Documented internal domain plus both the resolver order and internal-name lookup results. No issue found needs both |

Recommendations keep DNS filtering and logging in place. Move to a closer
filtered resolver, add a secondary, add local caching on the firewall or a
small server, and keep encrypted DNS where it is already in use. Where lookup
timing is not collected, only `response_time` is Not assessed; the other DNS
checks keep their own status, so a site with one resolver and no timing data
is still a `single_point` Finding. `split_dns` is Not applicable only when
the documentation tool's site record states there is no internal domain; no
record at all means Not assessed.

## 7. VPN and SD-WAN (`vpn_sdwan`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `tunnel_stability` | Each site-to-site tunnel or SD-WAN path | More than 3 drops in 24 hours on any day in the window, or down for more than 1 hour while the site was up | Tunnel status history covering the window |
| `path_choice` | Each SD-WAN policy carrying voice or video | Sustained: voice or video on a path whose loss, latency, or jitter fails the `quality` tests while another path passes | Snapshot of path policy plus per-path quality samples on at least 3 days |
| `throughput_cap` | Each VPN or SD-WAN appliance | Sustained busy-hour tunnel throughput at or above 85% of the appliance's VPN throughput rating | Tunnel throughput at busy hour on at least 3 days plus the appliance's rating |
| `mtu_mss` | Each tunnel | Fragmentation counters that rise between readings, or tunnel MTU below 1500 with no MSS clamp | Both of: a snapshot of tunnel MTU and MSS settings, and fragmentation counters at two readings at least 24 hours apart. No issue found needs both |
| `remote_user_vpn` | Each remote-access VPN gateway | Full tunnel with no split policy for approved cloud apps while the gateway sits at sustained busy-hour throughput or CPU above 80% | Snapshot of the remote-access VPN policy plus throughput or CPU at busy hour on at least 3 days |

The `vpn_sdwan` domain, or a single check in it, is Not applicable only when
the edge device config snapshot shows no site-to-site tunnels, no SD-WAN
policy, or no remote-access VPN, whichever the check needs.

Allowed fixes: path or performance policy per traffic class, MTU and MSS
correction, a larger appliance when the crypto rating is the limit, and
approved split policy where the security team has signed off for named cloud
apps. Not allowed: weaker ciphers, shorter keys, or turning off encryption.

## 8. Capacity (`capacity`)

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `utilization_trend` | Each internet link, access switch uplink, and AP radio | At the observed growth rate, a component is projected within 6 months to reach its planning line: 80% busy-hour use for an internet link or switch uplink, and 50% busy-hour channel utilization for an AP radio (the `channel_utilization` finding line, since airtime degrades well before 80%) | At least 60 days of busy-hour utilization for that component |
| `firewall_cpu` | Each firewall | Sustained busy-hour CPU above 80% | Busy-hour CPU on at least 3 days |
| `session_table` | Each firewall | Sustained busy-hour sessions above 80% of the model's rated maximum | Busy-hour session counts on at least 3 days plus the model's rated maximum |
| `vpn_tunnel_count` | Each VPN appliance | Tunnels above 80% of the model or license maximum | Snapshot of tunnel count plus the model or license maximum |

For `utilization_trend`, compare the last 30 days to the 30 before and
report the projected date as a range, not a date. It is assessed per
component: a component with fewer than 60 days of history is Not assessed
for the trend, with the days available stated in the reason, while other
components with enough history are still judged. The check is a Finding if
any assessed component meets the test.

A firewall above 80% CPU with inspection enabled is a sizing finding. See
[security-guardrails.md](security-guardrails.md) for how to word the fix.

## 9. Security exposure (`security_exposure`)

Performance problems that are also security problems. Every Finding here is
marked Also a security finding. Outdated firmware is covered by the
`firmware` domain and is marked the same way. Recommendations follow
[security-guardrails.md](security-guardrails.md).

| Check id | Applies to | Finding test | Minimum evidence |
|---|---|---|---|
| `management_exposure` | Each firewall, switch, AP controller, and VPN appliance | Admin page, SSH, or remote-management port reachable on a WAN address, or a rule allowing management from any source | Snapshot of management-access settings plus WAN inbound rules and port forwards on the edge device |
| `segmentation` | The site LAN | Users, servers, printers, cameras, phones, and IoT on one VLAN or subnet | Snapshot of VLANs or subnets plus the device inventory by role |
| `guest_wifi` | Each guest SSID | Open guest SSID with no client isolation, or a guest SSID on a business VLAN or with no rule blocking business subnets | Snapshot of the guest SSID's VLAN, client isolation, and firewall rules |
| `wireless_security` | Each business SSID | Open, WEP, or WPA with TKIP on a business SSID | Snapshot of each business SSID's security mode |
| `monitoring_coverage` | Each network device in the documentation or RMM inventory | A network device with no monitoring or no log forwarding | Device inventory from the documentation tool or RMM, plus both the monitored device list and each device's log-forwarding setting or the log platform's source list. No issue found needs both |
| `admin_accounts` | Each firewall, switch, and AP controller | A default or shared admin account in use | Snapshot of local admin accounts, or the documented account list |

Detect from config and inventory only; never connect to, scan, or port-test
a WAN address, and never try a login or default credentials.

`guest_wifi` is Not applicable only when the SSID list snapshot shows no
guest SSID. `guest_wifi` and `wireless_security` are Not applicable when the
`wifi` domain is Not applicable. Admin account reads list names only; never
copy a password or key (SKILL.md rule 6).
