# UniFi Plugin

Claude Code plugin for Ubiquiti **UniFi Cloud Site Manager** through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/unifi-mcp`](https://github.com/WYRE-AI/unifi-mcp): sites, hosts, devices, WAN/ISP metrics, and SD-WAN status via `https://api.ui.com`.

**Read-only.** Device inventory is PII-bearing (MAC/IP/hostname) and **admin-gated** by default. SD-WAN config/status tools are also admin-gated.

## What It Does

- Multi-site health sweep: offline/alerting devices, firmware drift, WAN metrics
- Host and site inventory for MSP portfolios on one UI.com account key

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install unifi
```

Connect at `https://conduit.wyre.ai/connect/unifi`.

## Connect UniFi in Conduit

| Conduit field | Header |
|---|---|
| Site Manager API key | `X-UniFi-Api-Key` |

## Skills

- [api-patterns](skills/api-patterns/SKILL.md)
- [site-health-sweep](skills/site-health-sweep/SKILL.md)

## Tools

| Tool | Notes |
|---|---|
| `unifi_list_sites` | Sites + aggregate stats |
| `unifi_list_hosts` / `unifi_get_host` | Controllers / hosts |
| `unifi_list_devices` | Devices (admin-gated; MAC/IP/hostname) |
| `unifi_get_isp_metrics` / `unifi_query_isp_metrics` | WAN/ISP health |
| `unifi_list_sdwan_configs` / `unifi_get_sdwan_config` / `unifi_get_sdwan_config_status` | SD-WAN (admin-gated) |

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
