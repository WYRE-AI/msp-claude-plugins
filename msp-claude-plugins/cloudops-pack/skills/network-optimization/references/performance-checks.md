# Performance Checks

Defaults for each domain. These are starting points, not tuned policy. Say
so in the report, and use the client's documented targets where they exist.
Every check needs a reading inside the window; no reading means that check
is Not assessed. Other checks in the domain keep their own status, and the
domain status follows the order in SKILL.md step 2.

## 1. Internet links, saturation, and failover

| Check | Default finding | Where to read it |
|---|---|---|
| Sustained peak use | Busy-hour use above 70% of the link for several days is a watch item; above 85% is a finding | Interface or uplink statistics (for example `auvik_statistics_interface`, admin tier in Conduit: without the grant, request it or mark the check Not assessed), Meraki uplink statuses and usage, firewall WAN interface counters |
| Contracted vs. actual | Provisioned speed well below the documented circuit speed, or negotiated at 100 Mbps on a gigabit circuit | PSA or documentation for the circuit, interface speed fields |
| Asymmetric saturation | Upload saturated while download is fine (backups, cloud sync, video calls) | Directional counters, not just a combined figure |
| Failover exists | Only one active uplink at a site that depends on voice, cloud apps, or VPN | Uplink inventory per appliance or firewall |
| Failover is healthy | Backup uplink shows failed, not ready, or has never carried traffic; cellular backup with no signal or data plan | Uplink status, failover event history in device or network events |
| Failover is fast enough | Failover events longer than the voice session timeout, or tunnels that do not re-form after a switch | Event timestamps, VPN status after an event |

A backup link that has never been seen carrying traffic is a Finding on the
"failover is healthy" check, titled "failover not verified," never No issue
found. If the tool returns no uplink or failover data at all, that check is
Not assessed instead. The skill does not trigger a failover test. If the tech wants one, list it as a manual step in a change window.

## 2. Latency, jitter, loss, and prioritization

| Check | Default finding |
|---|---|
| Loss | Sustained loss above 1% to a stable internet target; any loss on the LAN side of a wired link |
| Latency | Sustained latency to a nearby target far above the site's own baseline, or above 100 ms round trip to a regional target |
| Jitter | Above 30 ms sustained at hours when voice or video runs |
| Bufferbloat sign | Latency rises sharply only when the link is busy |
| Prioritization | Voice and video not marked and queued ahead of bulk traffic; WAN egress not shaped to the real link speed, so the provider drops packets instead of the firewall |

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
| Channel plan on 2.4 GHz | Channels other than 1, 6, 11. Same-channel reuse between neighbouring APs is normal at dense sites; flag it only with evidence of contention (overlapping coverage plus measured high utilization or interference on that channel) |
| Channel width | 40 MHz or wider on 2.4 GHz; 80 MHz or wider where many APs are close together |
| Channel utilization | Above 50% sustained, with interference or neighbour networks as the main share |
| Client density | More than about 30 active clients on one AP, or more than about 15 on a voice-heavy AP |
| Roaming | Clients holding a weak signal (below about -75 dBm) while a stronger AP is in range; many failed connection or authentication attempts |
| Band steering | Dual-band clients stuck on 2.4 GHz |
| Legacy rates | Low minimum bitrates that let slow clients hold airtime |
| Coverage | APs placed so close that they overlap heavily, or gaps where clients drop |

For roaming, fast-roam features (802.11r, k, and v) can be recommended where
the SSID uses strong authentication and the client mix supports them. Roaming
is never improved by dropping to a weaker security mode or sharing a key more
widely. Wi-Fi tools are read-only here; the tech makes radio changes in the
controller.

## 4. Wired: duplex, speed, errors, loops, spanning tree

| Check | Default finding |
|---|---|
| Duplex or speed mismatch | A port at half duplex, or at 100 Mbps where both ends are gigabit capable |
| Interface errors | CRC, FCS, or alignment errors that keep rising across two or more readings; discards on a non-saturated link |
| Flapping | A port that cycles up and down repeatedly |
| Loop signs | Broadcast or multicast surge, the same MAC address moving between ports, switch CPU spikes, topology-change counters climbing |
| Spanning tree | Frequent topology changes, root bridge not on the intended core switch, or spanning tree not enabled on a switch with redundant links |
| Uplink oversubscription | Access switch uplink busy while the ports below are mostly idle |

Fix order for a climbing error counter: replace the patch cable or optic,
move the port, then look at the far end. Never suggest disabling spanning
tree, BPDU guard, loop protection, or storm control to clear symptoms; find
the loop or the bad link.

## 5. Firmware

| Check | Default finding |
|---|---|
| Version age | More than one maintenance release behind the vendor's current recommended build |
| End of life | Model or release past end of sale or end of support |
| Pending | Upgrade scheduled and not applied, or repeatedly failing |

Firmware is both a performance and a security matter. Outdated firmware is
always marked Also a security finding. Meraki exposes end-of-life and
firmware upgrade state; Auvik exposes lifecycle and warranty. Where a tool
does not return versions, the version check is Not assessed for those
devices; end-of-life and pending-upgrade checks keep their own status. Do not call a device
"current" without a version and a vendor reference to compare it to.

## 6. DNS

| Check | Default finding |
|---|---|
| Resolver choice | Clients using a distant or overloaded resolver, or a resolver the business did not choose |
| Response time | Median lookup time above about 50 ms from the site, or timeouts above 1% |
| Single point | One resolver configured with no secondary |
| Split DNS | Internal names failing or slow because of resolver order |

Recommendations keep DNS filtering and logging in place. Move to a closer
filtered resolver, add a secondary, add local caching on the firewall or a
small server, and keep encrypted DNS where it is already in use. Where lookup
timing is not collected, only the response time check is Not assessed.
Resolver choice, single point, and split DNS keep their own status, so a
site with one resolver and no timing data is still a single-point Finding.

## 7. VPN and SD-WAN paths

| Check | Default finding |
|---|---|
| Tunnel stability | Tunnels that drop or re-key repeatedly, or sit down for hours |
| Path choice | Voice or video riding the worse path while a better one is up; all traffic hairpinning through a hub that is far away or saturated |
| Throughput cap | Tunnel throughput limited by the firewall's VPN or encryption rating, not by the circuit |
| MTU and MSS | Fragmentation, slow large transfers, and stalls on tunnels with a mismatched MTU |
| Remote-user VPN | Many users on a full tunnel with no split policy for approved cloud apps |

Allowed fixes: path or performance policy per traffic class, MTU and MSS
correction, a larger appliance when the crypto rating is the limit, and
approved split policy where the security team has signed off for named cloud
apps. Not allowed: weaker ciphers, shorter keys, or turning off encryption.

## 8. Capacity trends

Use at least 60 days, preferably 90, of busy-hour utilization per link, AP,
and switch uplink. Compare the last 30 days to the 30 before. Project the
date a link reaches 80% busy-hour use at the observed growth rate and report
it as a range, not a date. Fewer than 60 days of history means Not assessed
for trend, with the current reading still reported.

Capacity is also firewall CPU, session table, and VPN tunnel counts when the
firewall tool exposes them. A firewall with inspection enabled that sits
above 80% CPU at busy hour is a sizing finding. See
[security-guardrails.md](security-guardrails.md) for how to word the fix.
