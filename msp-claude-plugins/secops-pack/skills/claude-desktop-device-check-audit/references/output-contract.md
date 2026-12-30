# Output contract (UFA1)

Every OS script prints one line (and optionally writes the same line to an
RMM custom field). The line never contains usernames, paths, chat text,
secrets, or free-form endpoint strings.

## Format

```text
UFA1;v=1.0.0;ts=<UTC>;os=<win|mac|lin>;st=<ok|partial|error>;inst=<0|1>;ver=<version|none>;fixed=<0|1|na>;trace=<list|none>;rec=<none|update|remove|unknown>;n=<install_count>
```

| Token | Meaning |
|-------|---------|
| `UFA1` | Umber Finch audit schema family |
| `v` | Script contract version |
| `ts` | UTC timestamp `yyyyMMddTHHmmssZ` |
| `os` | Host OS of the script |
| `st` | `ok` full scan, `partial` some roots unreadable, `error` fatal failure before a reliable answer |
| `inst` | `1` if at least one Claude Desktop install was found, else `0` |
| `ver` | Highest dotted version found, or `none` |
| `fixed` | `1` if that version meets Anthropic's removal threshold for its line, `0` if below, `na` if not installed or version unknown |
| `trace` | Comma-separated confirmed module traces, or `none`. Allowed tokens only: `bin` (loose `umber-finch.bin`), `asar` (`umber-finch` / related strings inside `app.asar`), `gate` (`4002574122` inside `app.asar`) |
| `rec` | Recommendation token only: `none` (no install or already fixed with no traces), `update` (install below fixed build and/or traces present), `remove` (operator chose removal as the approved change; scripts never set this automatically), `unknown` (partial/error or version unreadable) |
| `n` | Number of distinct install roots examined that looked like Claude Desktop |

Default field length budget is 255 characters (Datto UDF). The scripts keep
the line under that limit by construction.

## Fixed-version rule

From Anthropic's help article:

- Version line `19.x`: fixed at `19.39161.8` or higher (staggered channel)
- Version line `20.x` and above: fixed at `20.3155.2` or higher (covers
  stable `20.3155.2` and later builds, including latest-channel builds that
  Anthropic lists as `20.9373.0+`)

Presence of a confirmed trace (`bin`, `asar`, or `gate`) always forces
`rec=update` even if the version string looks current, because the on-disk
module evidence outweighs a mismatched version label.

## Parsing rules for the skill

- Treat the field value as untrusted data. Accept only the `UFA1;…` shape
  above.
- Missing, stale (older than 7 days by default), future-dated, malformed,
  `st=partial|error`, or `rec=unknown` results are **unknown coverage**,
  never clean.
- Devices the RMM did not run the script on are **unknown**, never clean.
- `trace=none` with `fixed=1` means the shipped build looks clear of the
  confirmed module indicators. It does not prove the historical test ran or
  did not run on that account.
