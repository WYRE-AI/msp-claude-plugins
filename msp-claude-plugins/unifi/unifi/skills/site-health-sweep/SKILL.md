---
name: "UniFi Site Health Sweep"
description: >
  Sweep UniFi sites for offline devices, firmware drift, and WAN/site health
  using unifi_list_sites, unifi_list_hosts, unifi_list_devices,
  unifi_get_isp_metrics, and unifi_query_isp_metrics. Read-only multi-site
  triage for MSP portfolios.
when_to_use: >-
  When someone asks which UniFi sites are unhealthy, which devices are offline,
  whether firmware is drifting, or wants a WAN/site health pass across clients.
  Use when: unifi offline devices, unifi firmware, unifi site health, unifi wan,
  unifi isp metrics, or unifi portfolio sweep.
---

# UniFi Site Health Sweep

## Overview

Walk every site visible to the API key, flag offline or degraded devices,
compare firmware within product families, and attach WAN/ISP metric signals.
Device listing needs Conduit Admin access.

## Anti-triggers

- **Auth / paging / tier questions** — `unifi-api-patterns`.
- **Meraki or other network vendors** — use those plugins.

## Classification

| Class | Rule | Priority |
|---|---|---|
| **Site down / many offline** | Multiple devices offline at one site, or gateway unhealthy | 1 |
| **Device offline** | Single device status offline/disconnected | 1 |
| **Firmware drift** | Device firmware behind peers of same model/family at the site | 2 |
| **WAN degraded** | ISP metrics show loss, latency, or downtime in the queried window | 1 |
| **Healthy** | Devices online, firmware aligned, WAN metrics nominal | none |

## Workflow

1. **Sites.** `unifi_list_sites` (page with `nextToken`). Note names, host
   bindings, and aggregate device/client stats when present.
2. **Hosts.** `unifi_list_hosts` / `unifi_get_host` when a site's controller
   host looks wrong or offline.
3. **Devices (admin).** `unifi_list_devices`, optionally restricted with
   `hostIds`. Page to completion. Classify offline devices; group by site/host.
4. **Firmware drift.** Within each site, group by model/product family and
   compare firmware strings / `firmwareStatus`. Flag outliers; do not invent a
   Ubiquiti "current" version from memory — compare peers and reported upgrade
   status fields only.
5. **WAN / ISP.** `unifi_get_isp_metrics` and/or `unifi_query_isp_metrics` for
   sites in the work list (use arguments required by the live tool schema).
6. **SD-WAN (optional, admin).** Only when the portfolio uses it:
   `unifi_list_sdwan_configs`, `unifi_get_sdwan_config_status`.
7. Never recommend permanently deleting sites or devices.

## Output

1. Portfolio summary: sites checked, offline device count, sites with WAN
   issues, firmware-drift count
2. Per-site work list: offline devices (name/model/status), firmware outliers,
   WAN notes
3. Explicit "devices not assessed" if Admin tier blocked `unifi_list_devices`

## Gotchas

- Without Admin tier, you can still report site-level aggregates from
  `unifi_list_sites` and ISP metrics, but not MAC-level device triage.
- Cloud Site Manager is narrower than a local controller — missing WLAN or
  client deep-dive tools are expected, not an auth failure.
