# Performance Checks

Defaults for each domain. These are starting points, not tuned policy. Say
so in the report, and use the client's documented targets where they exist.
Each check is assessed only when it has the minimum evidence in the table
below. How a check's status follows from that evidence, and how a domain
status follows from its checks, is defined once in SKILL.md step 2.

**Busy hour** is the site's busiest hour of the business day.
**Sustained** means the condition is seen at busy hour on at least 3
separate days in the review window. A single spike is never sustained.

## Minimum evidence per check

Use these check ids in the report and in JSON cells. "Snapshot" means one
current read of config or state.

| Domain id | Check id | Minimum evidence to assess |
|---|---|---|
| `internet_links` | `peak_use` | Busy-hour utilization per link on at least 3 days in the window |
| | `contracted_vs_actual` | Documented circuit speed plus a snapshot of the negotiated or provisioned speed |
| | `asymmetric_saturation` | Upload and download counters, separately, at busy hour on at least 3 days |
| | `failover_exists` | Snapshot of the uplink inventory on the site's edge device |
| | `failover_health` | Snapshot of backup uplink status plus uplink or failover event history covering the window |
| | `failover_speed` | At least one failover event in the window with timestamps for the switch and recovery |
| `quality` | `loss`, `latency`, `jitter` | Probe or uplink samples on at least 3 days in the window, including busy hour |
| | `bufferbloat` | Latency samples paired with utilization, at busy and quiet hours, on at least 3 days |
| | `prioritization` | Snapshot of WAN shaping and QoS config on the edge device, plus switch QoS trust settings where voice or video is in use |
| `wifi` | `channel_plan`, `channel_width` | Snapshot of channel and width for every AP at the site |
| | `channel_utilization`, `client_density` | Per-AP samples at busy hour on at least 3 days |
| | `roaming` | Per-client signal or failed-connection history on at least 3 days |
| | `band_steering` | Busy-hour snapshot of band per dual-band client, plus the band-steering setting |
| | `legacy_rates` | Snapshot of the minimum bitrate setting per SSID or RF profile |
| | `coverage` | AP neighbour or signal data for the site; placement alone is not enough |
| `wired` | `duplex_speed` | Snapshot of negotiated duplex and speed per port, plus far-end capability for the speed half |
| | `interface_errors` | Two or more counter readings at least 24 hours apart, or an error-rate statistic covering the window |
| | `flapping` | Port up/down event history covering the window |
| | `loop_signs` | Broadcast or multicast rate statistics, or MAC-move events, covering the window |
| | `spanning_tree` | Snapshot of spanning-tree config and root bridge, plus topology-change counts at two readings at least 24 hours apart or event history |
| | `uplink_oversubscription` | Uplink and access-port utilization at busy hour on at least 3 days |
| `firmware` | `version_age` | Device version plus the vendor's current recommended build for that model |
| | `end_of_life` | Model or release plus vendor end-of-life data |
| | `pending_upgrade` | Upgrade schedule or status record |
| `dns` | `resolver_choice`, `single_point` | Snapshot of the resolvers handed to clients (DHCP or edge config) |
| | `response_time` | Lookup timing samples on at least 3 days |
| | `split_dns` | Documented internal domain plus resolver order or internal-name lookup results |
| `vpn_sdwan` | `tunnel_stability` | Tunnel status history covering the window |
| | `path_choice` | Snapshot of path policy plus per-path quality samples on at least 3 days |
| | `throughput_cap` | Tunnel throughput at busy hour on at least 3 days plus the appliance's VPN throughput rating |
| | `mtu_mss` | Snapshot of tunnel MTU and MSS settings, or fragmentation counters covering the window |
| | `remote_user_vpn` | Snapshot of the remote-access VPN policy plus connected-user counts |
| `capacity` | `utilization_trend` | At least 60 days of busy-hour utilization per link, AP, and switch uplink |
| | `firewall_cpu`, `session_table` | Busy-hour readings on at least 3 days, plus the model's rated maximum for the session table |
| | `vpn_tunnel_count` | Snapshot of tunnel count plus the model or license maximum |

A check that does not apply at a site (no Wi-Fi, no VPN, a single-uplink site
with no voice, cloud app, or VPN dependence) is listed as not applicable in
the Note and is left out of the domain status.

## 1. Internet links, saturation, and failover

| Check | Default finding | Where to read it |
|---|---|---|
| Sustained peak use (`peak_use`) | Sustained busy-hour use above 85% of the link is a finding; sustained use from 70% to 85% is a Low-tier finding titled "watch" | Interface or uplink statistics (for example `auvik_statistics_interface`, admin tier in Conduit: without the grant, request it or mark the check Not assessed), Meraki uplink statuses and usage, firewall WAN interface counters |
| Contracted vs. actual (`contracted_vs_actual`) | Provisioned speed well below the documented circuit speed, or negotiated at 100 Mbps on a gigabit circuit | PSA or documentation for the circuit, interface speed fields |
| Asymmetric saturation (`asymmetric_saturation`) | Upload saturated while download is fine (backups, cloud sync, video calls) | Directional counters, not just a combined figure |
| Failover exists (`failover_exists`) | Only one active uplink at a site that depends on voice, cloud apps, or VPN | Uplink inventory per appliance or firewall |
| Failover is healthy (`failover_health`) | Backup uplink shows failed, not ready, or has never carried traffic; cellular backup with no signal or data plan | Uplink status, failover event history in device or network events |
| Failover is fast enough (`failover_speed`) | Failover events longer than the voice session timeout, or tunnels that do not re-form after a switch | Event timestamps, VPN status after an event |

On `failover_health`: a backup uplink reported as failed or not ready is a
Finding from the status snapshot alone. A backup link with event history
for the window that shows it never carried traffic is a Finding titled
"failover not verified," never No issue found. A ready status with no event
history is below the minimum, so the check is Not assessed. The skill does
not trigger a failover test. If the tech wants one, list it as a manual step
in a change window.

## 2. Latency, jitter, loss, and prioritization

| Check | Default finding |
|---|---|
| Loss (`loss`) | Sustained loss above 1% to a stable internet target; any loss on the LAN side of a wired link |
| Latency (`latency`) | Sustained latency to a nearby target far above the site's own baseline, or above 100 ms round trip to a regional target |
| Jitter (`jitter`) | Above 30 ms sustained at hours when voice or video runs |
| Bufferbloat sign (`bufferbloat`) | Latency rises sharply only when the link is busy |
| Prioritization (`prioritization`) | Voice and video not marked and queued ahead of bulk traffic; WAN egress not shaped to the real link speed, so the provider drops packets instead of the firewall |

Meraki exposes uplink loss and latency per device and a probe history per
destination (see `meraki-api-patterns`). Auvik and Domotz expose what their
collectors measure. Where only up/down is available, loss and jitter are Not
assessed.

Prioritization review looks at: whether voice and video are classified
(by port, application, or marking), whether markings survive from phone to
switch to firewall, whether shaping on WAN egress is set to just under the
real circuit speed, and whether guest or untrusted devices are allowed to set
their own priority markings. They should not.

## 3. Wi-Fi

| Check | Default finding |
|---|---|
| Channel plan on 2.4 GHz (`channel_plan`) | Channels other than 1, 6, 11. Same-channel reuse between neighbouring APs is normal at dense sites; flag it only with evidence of contention (overlapping coverage plus measured high utilization or interference on that channel) |
| Channel width (`channel_width`) | 40 MHz or wider on 2.4 GHz; 80 MHz or wider where many APs are close together |
| Channel utilization (`channel_utilization`) | Above 50% sustained, with interference or neighbour networks as the main share |
| Client density (`client_density`) | More than about 30 active clients on one AP, or more than about 15 on a voice-heavy AP |
| Roaming (`roaming`) | Clients holding a weak signal (below about -75 dBm) while a stronger AP is in range; many failed connection or authentication attempts |
| Band steering (`band_steering`) | Dual-band clients stuck on 2.4 GHz |
| Legacy rates (`legacy_rates`) | Low minimum bitrates that let slow clients hold airtime |
| Coverage (`coverage`) | APs placed so close that they overlap heavily, or gaps where clients drop |

For roaming, fast-roam features (802.11r, k, and v) can be recommended where
the SSID uses strong authentication and the client mix supports them. Roaming
is never improved by dropping to a weaker security mode or sharing a key more
widely. Wi-Fi tools are read-only here; the tech makes radio changes in the
controller.

## 4. Wired: duplex, speed, errors, loops, spanning tree

| Check | Default finding |
|---|---|
| Duplex or speed mismatch (`duplex_speed`) | A port at half duplex, or at 100 Mbps where both ends are gigabit capable |
| Interface errors (`interface_errors`) | CRC, FCS, or alignment errors that keep rising across two or more readings; discards on a non-saturated link |
| Flapping (`flapping`) | A port that cycles up and down repeatedly |
| Loop signs (`loop_signs`) | Broadcast or multicast surge, the same MAC address moving between ports, switch CPU spikes, topology-change counters climbing |
| Spanning tree (`spanning_tree`) | Frequent topology changes, root bridge not on the intended core switch, or spanning tree not enabled on a switch with redundant links |
| Uplink oversubscription (`uplink_oversubscription`) | Access switch uplink busy while the ports below are mostly idle |

Fix order for a climbing error counter: replace the patch cable or optic,
move the port, then look at the far end. Never suggest disabling spanning
tree, BPDU guard, loop protection, or storm control to clear symptoms; find
the loop or the bad link.

## 5. Firmware

| Check | Default finding |
|---|---|
| Version age (`version_age`) | More than one maintenance release behind the vendor's current recommended build |
| End of life (`end_of_life`) | Model or release past end of sale or end of support |
| Pending (`pending_upgrade`) | Upgrade scheduled and not applied, or repeatedly failing |

Firmware is both a performance and a security matter. Outdated firmware is
always marked Also a security finding. Meraki exposes end-of-life and
firmware upgrade state; Auvik exposes lifecycle and warranty. Where a tool
does not return versions, or there is no vendor reference build to compare
against, `version_age` is Not assessed for those devices; `end_of_life` and
`pending_upgrade` keep their own status.

## 6. DNS

| Check | Default finding |
|---|---|
| Resolver choice (`resolver_choice`) | Clients using a distant or overloaded resolver, or a resolver the business did not choose |
| Response time (`response_time`) | Median lookup time above about 50 ms from the site, or timeouts above 1% |
| Single point (`single_point`) | One resolver configured with no secondary |
| Split DNS (`split_dns`) | Internal names failing or slow because of resolver order |

Recommendations keep DNS filtering and logging in place. Move to a closer
filtered resolver, add a secondary, add local caching on the firewall or a
small server, and keep encrypted DNS where it is already in use. Where lookup
timing is not collected, only `response_time` is Not assessed.
`resolver_choice`, `single_point`, and `split_dns` keep their own status, so
a site with one resolver and no timing data is still a `single_point`
Finding.

## 7. VPN and SD-WAN paths

| Check | Default finding |
|---|---|
| Tunnel stability (`tunnel_stability`) | Tunnels that drop or re-key repeatedly, or sit down for hours |
| Path choice (`path_choice`) | Voice or video riding the worse path while a better one is up; all traffic hairpinning through a hub that is far away or saturated |
| Throughput cap (`throughput_cap`) | Tunnel throughput limited by the firewall's VPN or encryption rating, not by the circuit |
| MTU and MSS (`mtu_mss`) | Fragmentation, slow large transfers, and stalls on tunnels with a mismatched MTU |
| Remote-user VPN (`remote_user_vpn`) | Many users on a full tunnel with no split policy for approved cloud apps |

Allowed fixes: path or performance policy per traffic class, MTU and MSS
correction, a larger appliance when the crypto rating is the limit, and
approved split policy where the security team has signed off for named cloud
apps. Not allowed: weaker ciphers, shorter keys, or turning off encryption.

## 8. Capacity trends

`utilization_trend` uses at least 60 days, preferably 90, of busy-hour
utilization per link, AP, and switch uplink. Compare the last 30 days to the
30 before. It is a Finding when the projected date a link reaches 80%
busy-hour use falls within 6 months at the observed growth rate; report it
as a range, not a date. Fewer than 60 days makes `utilization_trend` Not
assessed; the days available are stated in its reason.

| Check | Default finding |
|---|---|
| `firewall_cpu` | Sustained busy-hour CPU above 80% with inspection enabled is a sizing finding |
| `session_table` | Sustained busy-hour sessions above 80% of the model's rated maximum |
| `vpn_tunnel_count` | Tunnels above 80% of the model or license maximum |
 See
[security-guardrails.md](security-guardrails.md) for how to word the fix.
