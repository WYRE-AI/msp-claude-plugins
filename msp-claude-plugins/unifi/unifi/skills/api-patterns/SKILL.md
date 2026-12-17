---
name: "UniFi API Patterns"
description: >
  UniFi Cloud Site Manager MCP fundamentals through Conduit: X-UniFi-Api-Key
  auth against api.ui.com, sites/hosts/devices hierarchy, pageSize/nextToken
  paging, admin gating for device PII and SD-WAN tools, and ISP metrics query
  shapes.
when_to_use: >-
  When connecting UniFi, calling unifi_* tools, paging sites or devices, or
  diagnosing UniFi auth or admin-tier failures. Use when: unifi api, unifi mcp,
  unifi site manager, unifi api key, or unifi connection.
---

# UniFi API Patterns

## Overview

This connector uses UniFi's **Cloud Site Manager** API (`https://api.ui.com`),
not a local controller session. One UI.com API key can see every site adopted
to that account, with a narrow read surface: sites, hosts, devices, ISP
metrics, and SD-WAN.

## Anti-triggers

- **Meraki, Auvik, Domotz, or local UniFi controller admin APIs** — different
  surfaces. This skill only documents the nine `unifi_*` tools above.
- **Changing WLAN, firewall, or adopting devices** — not available; console
  only.

## Connection

| Header | Required |
|---|---|
| `X-UniFi-Api-Key` | Yes |

## Paging

List tools accept `pageSize` and `nextToken` (see each tool schema). Continue
while a next token is returned before concluding a site or device is absent.

## Tool surface and tiers

| Tier (typical) | Tools |
|---|---|
| read | `unifi_list_sites`, `unifi_list_hosts`, `unifi_get_host`, `unifi_get_isp_metrics`, `unifi_query_isp_metrics` |
| admin | `unifi_list_devices`, `unifi_list_sdwan_configs`, `unifi_get_sdwan_config`, `unifi_get_sdwan_config_status` |

Confirm live grants in Conduit. If `unifi_list_devices` is missing, say Admin
access is required for device-level sweeps.

## Device fields that matter

Device rows commonly include status, model, firmware / `firmwareStatus`,
adoption/uptime info, MAC, and IP. Use the fields actually returned; do not
invent controller-only properties from memory of the local UniFi UI.

## Related Skills

- [site-health-sweep](../site-health-sweep/SKILL.md)
