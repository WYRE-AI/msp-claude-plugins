# RMM setup for Claude Desktop device-check scripts

The skill never uploads, schedules, or runs these scripts. The MSP loads
them into the connected RMM, targets the approved clients and devices, and
maps stdout (or the platform field adapter) to a device custom field. The
skill then reads that field back through verified read-only tools.

Conventions match the Shadow AI endpoint-script pattern in open PR #279
(`aaron/wyreai-739-shadow-ai-bundle-rmm-deployable-ai-tool`): compact
field output, operator-owned deployment, read-back only.

## Scripts

| OS | File | Runner |
|----|------|--------|
| Windows | `scripts/Detect-ClaudeDesktopDeviceCheck.ps1` | PowerShell 5.1+ |
| macOS | `scripts/detect-claude-desktop-device-check-macos.sh` | bash 3.2+ |
| Linux | `scripts/detect-claude-desktop-device-check-linux.sh` | POSIX sh / bash |

Suggested device field name: `ClaudeDesktopDeviceCheck` (Datto: a free
UDF slot such as `udf30`).

## Adapters

| Platform | Script parameter | Field write | Read-back tool |
|----------|------------------|-------------|----------------|
| Datto RMM | `-Rmm datto -Udf N` (Windows). macOS/Linux print stdout only unless the operator maps job output. | Windows: `HKLM\SOFTWARE\CentraStage\CustomN` | `datto_get_device` → `udf.udfN` |
| NinjaOne | `-Rmm ninjaone -Field ClaudeDesktopDeviceCheck` / `RMM=ninjaone` | Windows: `Ninja-Property-Set` only when the resolved command path is inside the NinjaOne install directory and not user-writable; otherwise stdout only. macOS/Linux: `ninjarmm-cli set` when the CLI is trusted | `ninjaone_devices_get_custom_fields` |
| SuperOps | `-Rmm superops` / `RMM=superops` | `Send-CustomField` | `superops_assets_get` → `customFields` |
| Syncro | `-Rmm syncro` / `RMM=syncro` | `Set-Asset-Field` / `syncro set-asset-field` | `syncro_assets_get` → `properties` |
| stdout (default) | omit or `-Rmm stdout` | none | operator pastes or maps job output |

Other RMM products can capture stdout from a script job into their own
custom field. If no read tool exposes that field through Conduit, the
skill reports endpoint script results not readable through connected MCP
tools.

## Guardrails for deployment

- Run read-only. The scripts perform no network calls, installs, updates,
  uninstalls, or deletions.
- Do not launch Claude Desktop while scanning.
- Confirm client authorization before scanning employee endpoints.
- Pilot on a small device set before portfolio rollout.
- Keep the field value as the single `UFA1;…` line. Do not append ticket
  notes or usernames.

## Shell fixture tests

From the repository root:

```sh
sh msp-claude-plugins/secops-pack/skills/claude-desktop-device-check-audit/scripts/tests/run-shell-detector-tests.sh
```

The harness sets `CDDC_TEST_MODE=1` and builds fake Claude installs in a temp
directory, including a fake per-user home root for macOS discovery. It runs
the Linux and macOS detector scripts and checks that every result line matches
the exact regex in `output-contract.md` with the expected `ver=` and `st=`
values. Test-only path overrides are ignored unless `CDDC_TEST_MODE=1`. CI
runs the same command from `.github/workflows/validate.yml`. PowerShell
Pester tests are not required in CI.
