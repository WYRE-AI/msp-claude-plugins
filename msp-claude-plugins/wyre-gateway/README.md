# Wyre MSP Gateway Plugin

Unified Claude Code plugin that provides access to **all** connected MSP vendor tools through a single authenticated gateway.

## Overview

Instead of installing individual vendor plugins and managing separate API keys, the Wyre MSP Gateway aggregates all your connected tools into one MCP connector. Connect each vendor once through the gateway's web UI, and all tools appear under namespaced names like `itglue__search_organizations`, `autotask__create_ticket`, etc.

This plugin provides access to:

- **Asset & Documentation** - IT Glue, Hudu, Liongard
- **PSA / Ticketing** - Autotask, ConnectWise PSA, HaloPSA, SuperOps, Syncro
- **RMM** - Datto RMM, ConnectWise Automate, NinjaOne
- **Security** - SentinelOne, Huntress, Abnormal, Avanan, Blumira, Ironscales, Mimecast, Proofpoint, SpamTitan
- **Monitoring & Incident** - BetterStack, PagerDuty, Rootly
- **Business & Finance** - HubSpot, Salesbuildr, PandaDoc, QuickBooks, Xero, Pax8, KnowBe4
- **Collaboration** - Microsoft 365
- **Atera** - Atera all-in-one RMM + PSA

## Prerequisites

1. A Wyre Technology account at [conduit.wyre.ai](https://conduit.wyre.ai)
2. At least one vendor connected through the gateway

## Connecting Vendors

Each vendor must be connected individually through the gateway's connect page:

```
https://conduit.wyre.ai/connect/{vendor}
```

For example:
- `https://conduit.wyre.ai/connect/itglue` - Connect IT Glue
- `https://conduit.wyre.ai/connect/autotask` - Connect Autotask
- `https://conduit.wyre.ai/connect/datto-rmm` - Connect Datto RMM

Once connected, the vendor's tools are immediately available through the gateway.

## Environment Variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `WYRE_GATEWAY_URL` | No | `https://conduit.wyre.ai/v1/mcp` | Gateway MCP endpoint URL |

## Installation

### Claude Code (CLI)

```bash
claude mcp add --transport http msp-mcp-gateway https://conduit.wyre.ai/v1/mcp
```

Claude Code will open a browser for OAuth authentication on first use. No API keys or headers needed.

That command adds only the MCP connector. The wyre-guard mod (see below) loads only when this plugin is installed, so install the plugin as well:

```
/plugin marketplace add WYRE-AI/msp-claude-plugins
/plugin install wyre-gateway@msp-claude-plugins
```

The plugin ships the same connector as `msp-mcp-gateway`, so with the plugin installed the separate `claude mcp add` is not needed.

To add the connector alone for all projects instead of just the current one:

```bash
claude mcp add --transport http --scope user msp-mcp-gateway https://conduit.wyre.ai/v1/mcp
```

### Claude.ai (web)

Go to **Settings → Connectors** and add a custom connector pointing to:

```
https://conduit.wyre.ai/v1/mcp
```

### After installing

1. Complete OAuth authentication when prompted
2. Connect your vendors at `https://conduit.wyre.ai/connect/{vendor}`
3. All connected vendor tools appear automatically

No API keys or headers are needed — authentication is handled via OAuth Bearer token automatically.

## How It Works

The gateway acts as a single MCP endpoint that:

1. Authenticates your session via OAuth (Claude.ai handles this automatically)
2. Discovers which vendors you (or your team) have connected
3. Exposes all connected vendor tools under namespaced prefixes
4. Routes tool calls to the appropriate vendor MCP server

Tool names are prefixed with the vendor name to avoid collisions:
- `itglue__search_organizations`
- `autotask__create_ticket`
- `datto_rmm__list_devices`
- `sentinelone__get_threats`
- `huntress__list_agents`

## Supported Vendors

| Vendor | Namespace Prefix | Category |
|--------|-----------------|----------|
| Abnormal | `abnormal__` | Security |
| Atera | `atera__` | RMM + PSA |
| Autotask | `autotask__` | PSA |
| Avanan | `avanan__` | Security |
| BetterStack | `betterstack__` | Monitoring |
| Blumira | `blumira__` | Security |
| ConnectWise Automate | `cw_automate__` | RMM |
| ConnectWise PSA | `cw_psa__` | PSA |
| Datto RMM | `datto_rmm__` | RMM |
| HaloPSA | `halopsa__` | PSA |
| HubSpot | `hubspot__` | CRM |
| Hudu | `hudu__` | Documentation |
| Huntress | `huntress__` | Security |
| Ironscales | `ironscales__` | Security |
| IT Glue | `itglue__` | Documentation |
| KnowBe4 | `knowbe4__` | Security Awareness |
| Liongard | `liongard__` | Documentation |
| Microsoft 365 | `m365__` | Collaboration |
| Mimecast | `mimecast__` | Security |
| NinjaOne | `ninjaone__` | RMM |
| PagerDuty | `pagerduty__` | Incident Management |
| PandaDoc | `pandadoc__` | Documents |
| Pax8 | `pax8__` | Marketplace |
| Proofpoint | `proofpoint__` | Security |
| QuickBooks | `quickbooks__` | Finance |
| Rootly | `rootly__` | Incident Management |
| Salesbuildr | `salesbuildr__` | Quoting |
| SentinelOne | `sentinelone__` | Security |
| SpamTitan | `spamtitan__` | Security |
| SuperOps | `superops__` | PSA + RMM |
| Syncro | `syncro__` | PSA + RMM |
| Xero | `xero__` | Finance |

## Team / Organization Access

If your Wyre account belongs to a team or organization, vendor connections are shared across the team. Any team member who connects a vendor makes it available for all team members using the gateway.

## wyre-guard (Claude Code mod)

Claude Code runs the `hooks/` mod in this plugin. It adds client-safety controls on top of the skills and the Conduit connector. Cowork and chat installs do not load `hooks/` and keep working as skills plus the connector only.

| Control | What the tech sees |
|---|---|
| Active client | A line above the prompt: `Client: Acme`. With none selected it reads `Client: none selected. Conduit writes are blocked.` Set it with `/client Acme`; `/client` alone clears it. It starts empty every session and never defaults to the last client. |
| Write confirm | Every PSA/RMM write and destructive Conduit call asks: `autotask.update_ticket: Write in PSA, fields: id, status. Allow write on Acme?` with `Allow for Acme` or `Cancel`. Never a bare Allow. If the input names a different client (for example `companyName: Globex`) the question opens with a WARNING. |
| Fail closed | A write is blocked, never silently allowed. No active client: `wyre-guard: no active client, write blocked. Ask the tech to run /client <name> first.` Cancel: `wyre-guard: <tool> on Acme was cancelled.` A dismissed dialog or an error inside the guard: `wyre-guard: Guard unavailable: write blocked (Acme).` If redaction fails after a tool has already run, the model is told `<tool> ran; its result was withheld by wyre-guard. Do not retry the call.` so it does not repeat the write. If the dispatched call itself fails or returns nothing, the model is told `<tool> was sent; its result could not be read, so it may have run. Check before retrying.` |
| Redaction | Gateway tool results are scrubbed before the model reads them as a best-effort local defense-in-depth layer alongside Conduit's server-side policy (not an absolute credential-protection guarantee). Values under keys that end in password, secret, token, key, auth, session, JWT, cookie, credential, OTP or PIN (`clientSecret`, `access_key`, `accesstoken`, `refresh_token`, `Client Secret Value`; not `tokenExpiry`, `accessKeyId` or `passwordNeverExpires`), bearer tokens, JWTs, AWS keys, private key blocks (including an unterminated BEGIN with no END), SSNs and grouped card numbers (`4111 1111 1111 1111`, Luhn-checked) become `[redacted]`. Cookie and Set-Cookie values (JSON keys and plain header lines, scrubbed to the end of the line), and a name/value pair whose name is a secret label (`{"name":"Password","value":"..."}`, `{"label":"API Key","value":"..."}`, also after a prose prefix when the value comes right after the name or after one other field), are scrubbed too. A multi-word label in free text (`API Key: ...`, `Client Secret Value: ...`, `Token Value: ...`, `MFA Seed: ...`) is scrubbed in plain text and inside JSON string values, including when the label is split by a tab, line break or NBSP, written in Markdown bold (`**API Key**:`/`**API Key:**`), set in a table cell, uses a full-width colon or `=>`, is a quoted-key line (`"API Key": "..."`), or has its value on the next line. An unquoted value that contains spaces is scrubbed through end-of-line (or `,` / `;` / `\|`), and a flat array of scalars under a secret key is replaced whole, but a secret key inside a nested array or object in a text result is only found when it has its own key. A password stated in prose (`The new password is ...`) is scrubbed too, so the temporary password from `cipp_reset_password` is withheld from the model and the tech must read it in CIPP. This includes IT Glue and Hudu password values by design. Bare digit runs such as IDs and epoch timestamps are never touched. |

The cross-client warning also checks the Microsoft 365 tenant (`tenantFilter`, `tenantId`, `defaultDomainName`) and always warns on `allTenants`.

The warning is a best-effort check, not a guarantee. It reads only top-level string fields of the tool input whose names look like a client, company, organization, site or tenant, and it stays quiet when the canonical names match after stripping corporate and tenant-domain suffixes: with active client `Acme`, `companyName: "Acme Inc"` and `tenantFilter: "acmecorp.onmicrosoft.com"` get no warning, but `NotAcme Inc` does. It does not look inside nested objects, and numeric IDs are not compared. The confirm dialog always names the active client and the tool, so read it before approving a write.

The guard covers Conduit tools served by this plugin's `msp-mcp-gateway` server, the claude.ai-synced Conduit connector, and hand-added MCP servers whose name contains `conduit`, `wyre` or `msp-gateway` anywhere (`conduit-prod`, `wyre-conduit-staging`), for tools named `mcp__<server>__<vendor>__<tool>` as the gateway emits them. An unrelated server with no vendor segment (`conduit-blog`) is not guarded. A Conduit connection added under any other server name is not guarded.

A call counts as a write unless every action word is a known read verb (`get`, `list`, `search`, ...) or a resource noun (`ticket`, `device`, ...): a read word next to an unknown verb (`mitigate_threat`, `device_status_reboot`) is a write. Unknown actions such as `raw_request` or `custom_mutation` ask. The guard tags the active client and the tool on the status line for every gateway call, reads included.

The guard is a local safety net for the tech's own session. It does not replace Conduit's server-side policy, and a mod is not sandboxed.

### MSP Team and Enterprise admins

1. Register the marketplace in managed settings and pin it to a ref. In `extraKnownMarketplaces`, set `ref` to a release tag or a full 40-character commit SHA of `WYRE-AI/msp-claude-plugins` (a SHA needs Claude Code v2.1.324 or later), so a later push to the default branch does not reach your techs until you move the pin. Update it deliberately after you review a release:

   ```json
   {
     "extraKnownMarketplaces": {
       "msp-claude-plugins": {
         "source": { "source": "github", "repo": "WYRE-AI/msp-claude-plugins", "ref": "<release-tag-or-40-char-sha>" }
       }
     }
   }
   ```

   **Replace the placeholder before you deploy.** `<release-tag-or-40-char-sha>` is not a real ref; copied as-is, the marketplace fails to load and the guard does not install, while Conduit keeps working unguarded unless MCP servers are also restricted (step 3). The repository has no release tags yet, so use a full 40-character commit SHA until tags exist. If you leave `ref` out, the marketplace tracks the default branch and every push reaches your techs. A SHA ref needs Claude Code v2.1.324 or later: test the install on your oldest client before you roll it out.

2. If you use `strictKnownMarketplaces`, keep every marketplace you already allow and add this one. The list replaces the allowlist, and `[]` blocks every source including Anthropic's official marketplace, so a list with only `WYRE-AI/msp-claude-plugins` locks out the marketplace that ships Anthropic's `sec-default` mod. Entries match exactly: the `ref` in the allowlist entry must equal the `ref` in step 1. Add the second entry below to your existing list, shown here next to the official marketplace; keep whichever entry carries `sec-default` in your fleet:

   ```json
   {
     "strictKnownMarketplaces": [
       { "source": "github", "repo": "anthropics/claude-plugins-official" },
       { "source": "github", "repo": "WYRE-AI/msp-claude-plugins", "ref": "<release-tag-or-40-char-sha>" }
     ]
   }
   ```

3. Pin `wyre-gateway@msp-claude-plugins` in managed `enabledPlugins` next to Anthropic's `sec-default` mod:

   ```json
   { "enabledPlugins": { "wyre-gateway@msp-claude-plugins": true } }
   ```

   This keeps the guard installed, but it does not by itself mean techs cannot run Conduit without the guard. The guard recognises Conduit by server name (a name containing `conduit`, `wyre` or `msp-gateway`), and a tech can add the Conduit URL under another name. The guard is only a hard control when managed settings also restrict which MCP servers can be added:

   - Fixed set (strongest): deploy a `managed-mcp.json` that defines Conduit under a name the guard recognises, for example `conduit`. Servers techs add in Claude Code, and servers that come from plugins, stop loading, so list every MCP server your techs need in that file, Conduit included. Servers techs add to Claude Desktop still load in local Code tab sessions. To block them, set `allowedMcpServers` to `[]` and `allowManagedMcpServersOnly` to `true` in managed settings (Claude Desktop v6.6395.0 or later reads them there), and do not set `desktopMcpServersListScope` to `"off"`. Claude Desktop also delivers claude.ai connectors in its own process, and neither `managed-mcp.json` nor the allowlist filters them, so a connector named for another product could reach Conduit with none of the guard checks. Close that with one control: set `disableClaudeAiConnectors` to `true` in managed settings (Claude Desktop v6.6395.0 or later; it turns off every claude.ai connector for those sessions), or block the Conduit connector in your organization's claude.ai connector controls. See Claude Code's managed MCP docs for the file paths.
   - Approved catalog: set `allowedMcpServers` in managed settings with `allowManagedMcpServersOnly` so techs cannot widen it. Match by `serverUrl`, not `serverName`, because the name is whatever the tech types:

     ```json
     {
       "allowedMcpServers": [{ "serverUrl": "https://conduit.wyre.ai/v1/mcp" }],
       "allowManagedMcpServersOnly": true
     }
     ```

     With an allowlist set, any server not listed is blocked, so add a `serverUrl` entry for every other server your techs need. This stops unknown servers, but a tech can still add the allowed Conduit URL under a name the guard does not recognise, so tell techs to keep the name `conduit`. Use the fixed set when that gap matters.

   Without either setting in managed settings, nothing stops a tech from adding Conduit under an unguarded name.

4. Keep the Conduit connector's own per-tool policy on; the mod is a second layer, not the first.

Ticket/SLA side pane and a client picker fed from the PSA are not part of this pilot.

## Troubleshooting

### OAuth prompt doesn't appear

1. Ensure `WYRE_GATEWAY_URL` is set correctly (default: `https://conduit.wyre.ai/v1/mcp`)
2. Try disconnecting and reconnecting the plugin

### No tools available after connecting

1. Verify you've connected at least one vendor at `https://conduit.wyre.ai/connect/{vendor}`
2. Check your connection status at `https://conduit.wyre.ai`

### Tool call errors

1. Verify the vendor connection hasn't expired — reconnect if needed
2. Check vendor-specific API limits (each vendor has its own rate limits)

## vs. Individual Vendor Plugins

| Feature | Gateway Plugin | Individual Plugins |
|---------|---------------|-------------------|
| Setup | One plugin, OAuth login | One plugin per vendor, separate API keys |
| Auth | OAuth (automatic) | API keys per vendor |
| Tools | All vendors in one namespace | Per-vendor tools |
| Team sharing | Shared vendor connections | Each user manages own keys |
| Best for | Production use, teams | Development, single-vendor focus |

## Contributing

See the main [CONTRIBUTING.md](../../CONTRIBUTING.md) for guidelines.

## Changelog

### 1.0.0 (2026-03-06)

- Initial release
- Unified gateway plugin for aggregated MCP access
- OAuth-based authentication (no API keys needed)
- Support for 32+ MSP vendor integrations
