# Sources for Claude Desktop device-check audit

Every version number, path, file name, and string the scripts check is
tied to a source below. Secondary news articles are listed only as
context. They do not introduce indicators.

## Primary sources (read for this skill)

1. **Anthropic Help Center** - [Removing a fraud prevention test from Claude](https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude)
   (read 2026-12-30). Confirms:
   - The component was a fraud-prevention test against account farms and
     resellers.
   - It ran 2026-12-15 through 2026-12-27 on fewer than 10% of Free, Pro,
     Max, and Ultra Claude Desktop accounts.
   - Excluded: Team, Enterprise, API, and Claude Code in the terminal.
   - The test is disabled for everyone; collected data is being deleted.
   - Collected categories (device-dependent): hashed machine IDs / hardware
     serials / TPM public keys, hardware model details, OS / disk-encryption /
     antivirus status, VPN or proxy use, region settings, remote-access or
     employer-managed indicators, and certain disguise tools.
   - Did not read chats, documents, or typed content.
   - Fixed builds that remove the inactive code:
     - stable (default): `20.3155.2`
     - latest channel: `20.9373.0` or higher
     - staggered channel: `19.39161.8` or higher
   - Linux Claude Desktop exists and is updated via apt (or IT-managed
     updates). Presence of a file named Umber Finch does not mean the
     check ran or that data was collected.

2. **LiteLoaderCC** - [claude-risk-control-report](https://github.com/LiteLoaderCC/claude-risk-control-report)
   (`README.en.md` and
   [`evidence/umber-finch/20.3155.2/verification.json`](https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/evidence/umber-finch/20.3155.2/verification.json),
   read 2026-12-30). Confirms:
   - Encrypted payload file name: `resources/umber-finch.bin`
   - Present in Windows packages `19.39161.4` (191,337 bytes) and
     `20.3155.1` (255,597 bytes); offline Windows test reported 153 native
     queries and a 136-field report (capability of the component, not a
     measure of any one live upload).
   - Stable `20.3155.2` official macOS arm64 DMG and Windows x64 Squirrel
     installer (nupkg `AnthropicClaude-20.3155.2-full.nupkg`) no longer
     contain `umber-finch.bin`.
   - Byte search of `app.asar` in `20.3155.2` found **0** hits for
     `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk`, and
     remote gate `4002574122` (those strings were present in `20.3155.1`).
   - Windows nupkg resources directory for the payload (when present) was
     under `lib/net45/resources/`.
   - Do **not** treat a lone `device_check_token` hit inside `ion-dist.asar`
     as Umber Finch. LiteLoaderCC records that string still appearing in
     `20.3155.2` bundled web code after Umber Finch removal.

3. **Patrick Wardle / Objective-See** - [Umber Finch](https://objective-see.org/blog/blog_0x8B.html)
   (2026-12-28, read 2026-12-30). Confirms:
   - macOS install path used for analysis: `/Applications/Claude.app`
   - Version from `Contents/Info.plist` key `CFBundleShortVersionString`
   - Payload reference checked with
     `grep -aoF 'umber-finch.bin' …/Contents/Resources/app.asar`
   - Extracted archive member path: `resources/umber-finch.bin`
   - Native modules named in the analysis:
     `claude-native-binding.node`, `swift_addon.node`
   - 37 collectable fields identified in readable JavaScript on macOS
     `19.39161.1`
   - No Umber Finch payload or references found in stable `20.3155.2`
   - Finding `umber-finch.bin` means the shipped build included the
     module, not that the account was selected for the test

## Indicators the scripts check (with source)

| Indicator | Source |
|-----------|--------|
| Fixed stable version `20.3155.2` | Anthropic Help Center; LiteLoaderCC verification; Wardle |
| Fixed latest channel `20.9373.0+` | Anthropic Help Center |
| Fixed staggered channel `19.39161.8+` | Anthropic Help Center |
| File / archive member `umber-finch.bin` / `resources/umber-finch.bin` | LiteLoaderCC; Wardle; Anthropic FAQ (file name) |
| Strings `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk` in `app.asar` | LiteLoaderCC verification of `20.3155.1` vs `20.3155.2` |
| Remote gate string `4002574122` in `app.asar` | LiteLoaderCC (present in `20.3155.1`, absent in `20.3155.2` `app.asar`) |
| macOS app path `/Applications/Claude.app` and `Info.plist` version | Wardle |
| Windows Squirrel package name prefix `AnthropicClaude` (install root `%LOCALAPPDATA%\AnthropicClaude`) | LiteLoaderCC `AnthropicClaude-*-full.nupkg` |
| Linux Claude Desktop updated via apt | Anthropic Help Center |

## Explicitly not used as Umber Finch traces

| Candidate | Why omitted |
|-----------|-------------|
| `device_check_token` alone | Still present in `ion-dist.asar` on `20.3155.2` (LiteLoaderCC) |
| Generic `device_check` / `DeviceCheck` / bare `finch` substrings | Remain after removal; not Umber Finch-specific (LiteLoaderCC notes) |
| Chunk file names such as `index.chunk-nracrcbm.js` | Build-specific; not a stable indicator across versions (Wardle) |
| Claimed MSIX package family names | Not confirmed in Anthropic, LiteLoaderCC, or Wardle write-ups used here |
| Invented Linux filesystem paths | Anthropic confirms apt updates; exact desktop install layout is not listed in the primary sources above, so Linux discovery uses package metadata plus a search for the confirmed file/string indicators |

## Secondary context (not used for indicators)

- CellCog: https://cellcog.ai/blog/is-claude-desktop-spyware-umber-finch/
- Yahoo Tech, Indian Express, LavX summaries of the same events
