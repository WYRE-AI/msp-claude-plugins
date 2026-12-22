# Action1 Plugin

Claude Code plugin for [Action1](https://www.action1.com/) through [Conduit](https://conduit.wyre.ai). Backed by [`WYRE-AI/action1-mcp`](https://github.com/WYRE-AI/action1-mcp): read-only endpoint inventory, missing OS/application patches, and policy visibility for MSP patch operations.

**Read-only in v1.** Nothing here deploys patches, changes policies, or remediates endpoints. Patching still happens in the Action1 console.

## What It Does

- **Organization and endpoint inventory** across Action1 tenants the credential can see
- **Missing-patch and reboot-pending review** per organization or named client org
- **Policy/automation inventory** for what Action1 is configured to enforce

## Installation

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install action1
```

This plugin ships no `.mcp.json`. Install the `wyre-gateway` plugin (or any workflow pack), which connects Claude Code to Conduit at `https://conduit.wyre.ai/v1/mcp`, then connect Action1 in the Conduit web UI (`https://conduit.wyre.ai/connect/action1`). Conduit stores the credentials and injects them on every request.

## Connect Action1 in Conduit

Create API credentials in Action1 → Settings → API Credentials (copy the secret immediately; it is not recoverable). Conduit maps them to:

| Conduit field | Header |
|---|---|
| API Key (Client ID) | `X-Action1-API-Key` |
| Secret | `X-Action1-Secret` |
| Region (`NorthAmerica`, `NorthAmerica-2`, `Europe`, `Australia`) | `X-Action1-Region` |
| Default organization id (optional) | `X-Action1-Default-Org-Id` |

## Skills

- [api-patterns](skills/api-patterns/SKILL.md): auth through Conduit, regions, org scoping, tool surface, errors
- [patch-compliance](skills/patch-compliance/SKILL.md): missing/failed patches per client org and reboot-pending endpoints

## Tools

| Tool | Purpose |
|---|---|
| `action1_list_organizations` | List Action1 tenants visible to this credential |
| `action1_list_endpoints` | List managed devices in an organization |
| `action1_get_endpoint` | Full detail for one endpoint (includes `reboot_required` and missing-update counters) |
| `action1_list_missing_updates` | Missing OS/application patches across endpoints in an org |
| `action1_list_policies` | Automation / policy / remediation instances for an org |

Conduit refuses vendor `*_navigate` tools. Do not call `action1_navigate`; use `conduit__my_access` to see which Action1 tools this connection grants.

## Governance

See [GOVERNANCE.md](GOVERNANCE.md).
