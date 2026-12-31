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
| `ver` | Highest version found after `^[0-9A-Za-z.+-]{1,32}$` validation (no newlines), `invalid` if a version string failed that check, or `none` |
| `fixed` | `1` only when every discovered install has a readable version that meets Anthropic's removal threshold for its line, `0` if any install is below the threshold or has an unreadable version while others are readable, `na` if not installed or no usable version was found |
| `trace` | Comma-separated confirmed module traces, or `none`. Allowed tokens only: `bin` (loose `umber-finch.bin`), `asar` (`umber-finch` / related strings inside `app.asar`), `gate` (`4002574122` inside `app.asar`) |
| `rec` | Recommendation token only: `none` (no install or already fixed with no traces), `update` (install below fixed build and/or traces present), `remove` (operator chose removal as the approved change; scripts never set this automatically), `unknown` (partial/error or version unreadable) |
| `n` | Number of distinct install roots examined that looked like Claude Desktop |

Default field length budget is 255 characters (Datto UDF). The scripts keep
the line under that limit by construction, including fallback lines.

## Exact parse regex

Accept a result only when the whole field value matches:

```text
^UFA1;v=1\.0\.0;ts=[0-9]{8}T[0-9]{6}Z;os=(win|mac|lin);st=(ok|partial|error);inst=[01];ver=(none|invalid|[0-9A-Za-z.+-]{1,32});fixed=(0|1|na);trace=(none|asar|bin|gate|asar,bin|asar,gate|bin,gate|asar,bin,gate);rec=(none|update|remove|unknown);n=[0-9]+$
```

Trace tokens are always emitted in sorted order (`asar`, then `bin`, then
`gate`). `ver=invalid` means a discovered version string failed validation
and must not be treated as a real build.

## Fixed-version rule

From Anthropic's help article:

- Version line `19.x`: fixed at `19.39161.8` or higher (staggered channel)
- Version line `20.x` and above: fixed at `20.3155.2` or higher (covers
  stable `20.3155.2` and later builds, including latest-channel builds that
  Anthropic lists as `20.9373.0+`)

`ver` remains the highest discovered version. `fixed=1` requires every
discovered install to meet the threshold above. An install with an
unreadable or invalid version must not yield `fixed=1`. On Windows, the
active version of each install root is used so older Squirrel `app-*`
directories under the same root do not count as separate installs.

Presence of a confirmed trace (`bin`, `asar`, or `gate`) always forces
`rec=update` even if the version string looks current, because the on-disk
module evidence outweighs a mismatched version label.

## Parsing rules for the skill

- Treat the field value as untrusted data. Accept only a full-string match
  of the exact regex above.
- Bind each parsed result to the RMM device ID returned by the same
  list/get call that supplied the field. Never join a result to a device
  by hostname, username, or field text alone.
- Missing, stale (older than 7 days by default), future-dated, malformed,
  `st=partial|error`, `ver=invalid`, or `rec=unknown` results are
  **unknown coverage**, never clean.
- Devices the RMM did not run the script on are **unknown**, never clean.
- `trace=none` with `fixed=1` means the shipped build looks clear of the
  confirmed module indicators. It does not prove the historical test ran or
  did not run on that account.
