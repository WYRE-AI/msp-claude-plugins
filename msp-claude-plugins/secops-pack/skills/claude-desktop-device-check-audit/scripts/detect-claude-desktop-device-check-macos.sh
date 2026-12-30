#!/bin/bash
# Read-only Claude Desktop / Umber Finch device-check audit for macOS.
# Indicators and fixed versions: see ../references/sources.md
# No network calls, no installs, no uninstalls, no deletions.
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH

RMM=${RMM:-stdout}
FIELD=${FIELD:-ClaudeDesktopDeviceCheck}
MAX_LEN=${MAX_LEN:-255}
STATUS=ok
INSTALL_COUNT=0
VERSIONS=""
TRACES=""

case "$RMM" in
  stdout|datto|ninjaone|syncro|superops|cwautomate|atera|kaseyavsa) ;;
  *) echo "unsupported RMM=$RMM" >&2; exit 2 ;;
esac

partial() { STATUS=partial; }

add_trace() {
  case ",$TRACES," in
    *",$1,"*) ;;
    *) if [ -n "$TRACES" ]; then TRACES="$TRACES,$1"; else TRACES="$1"; fi ;;
  esac
}

add_version() {
  [ -n "$1" ] || return 0
  case " $VERSIONS " in
    *" $1 "*) ;;
    *) VERSIONS="$VERSIONS $1" ;;
  esac
}

# Return 0 if $1 (a.b.c) >= $2 (a.b.c)
ver_ge() {
  local IFS=.
  # shellcheck disable=SC2086
  set -- $1
  local a1=${1:-0} b1=${2:-0} c1=${3:-0}
  # shellcheck disable=SC2086
  set -- $2
  local a2=${1:-0} b2=${2:-0} c2=${3:-0}
  if [ "$a1" -ne "$a2" ]; then [ "$a1" -gt "$a2" ]; return $?; fi
  if [ "$b1" -ne "$b2" ]; then [ "$b1" -gt "$b2" ]; return $?; fi
  [ "$c1" -ge "$c2" ]
}

is_fixed() {
  local major
  major=$(printf '%s' "$1" | cut -d. -f1)
  if [ "$major" = "19" ]; then
    ver_ge "$1" "19.39161.8"
  elif [ "$major" -ge 20 ] 2>/dev/null; then
    ver_ge "$1" "20.3155.2"
  else
    return 1
  fi
}

best_version() {
  local best="" v
  for v in $VERSIONS; do
    if [ -z "$best" ]; then best=$v; continue; fi
    if ver_ge "$v" "$best"; then best=$v; fi
  done
  printf '%s' "$best"
}

regular_file() {
  [ -f "$1" ] && [ ! -L "$1" ]
}

scan_asar() {
  local asar=$1
  regular_file "$asar" || return 0
  # Fixed-string scan; Wardle used grep -aoF 'umber-finch.bin' on app.asar.
  if LC_ALL=C grep -F 'umber-finch' "$asar" >/dev/null 2>&1 \
    || LC_ALL=C grep -F 'umberFinch' "$asar" >/dev/null 2>&1 \
    || LC_ALL=C grep -F 'sendUmberFinch' "$asar" >/dev/null 2>&1 \
    || LC_ALL=C grep -F 'umberFinchAsk' "$asar" >/dev/null 2>&1; then
    add_trace asar
  fi
  if LC_ALL=C grep -F '4002574122' "$asar" >/dev/null 2>&1; then
    add_trace gate
  fi
}

inspect_app() {
  local app=$1
  local plist asar bin ver f
  [ -d "$app" ] || return 0
  INSTALL_COUNT=$((INSTALL_COUNT + 1))
  plist="$app/Contents/Info.plist"
  if regular_file "$plist"; then
    ver=$(plutil -extract CFBundleShortVersionString raw "$plist" 2>/dev/null) || partial
    add_version "$ver"
  else
    partial
  fi
  bin="$app/Contents/Resources/umber-finch.bin"
  if regular_file "$bin"; then
    add_trace bin
  fi
  if [ -d "$app/Contents/Resources" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      regular_file "$f" && add_trace bin
    done <<EOF
$(find "$app/Contents/Resources" -type f ! -type l -name 'umber-finch.bin' 2>/dev/null)
EOF
  fi
  asar="$app/Contents/Resources/app.asar"
  if regular_file "$asar"; then
    scan_asar "$asar"
  fi
}

# System and per-user Applications (Wardle: /Applications/Claude.app).
inspect_app "/Applications/Claude.app"
for home in /Users/*; do
  [ -d "$home" ] || continue
  inspect_app "$home/Applications/Claude.app"
done

BEST=$(best_version)
INST=0
[ "$INSTALL_COUNT" -gt 0 ] && INST=1
VER_TOKEN=none
[ -n "$BEST" ] && VER_TOKEN=$BEST
TRACE_TOKEN=none
[ -n "$TRACES" ] && TRACE_TOKEN=$TRACES

if [ "$INST" -eq 0 ]; then
  FIXED=na
  REC=none
elif [ -z "$BEST" ]; then
  FIXED=na
  REC=unknown
  [ -n "$TRACES" ] && REC=update
else
  if is_fixed "$BEST"; then FIXED=1; else FIXED=0; fi
  if [ "$FIXED" = "0" ] || [ -n "$TRACES" ]; then REC=update; else REC=none; fi
fi
if [ "$STATUS" != ok ] && [ "$REC" = none ] && [ "$INST" -eq 1 ]; then REC=unknown; fi

TS=$(date -u '+%Y%m%dT%H%M%SZ')
RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=$REC;n=$INSTALL_COUNT"
if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=partial;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=none;rec=unknown;n=$INSTALL_COUNT"
fi

trusted_cli() {
  [ -f "$1" ] && [ ! -L "$1" ] && [ -x "$1" ] || return 1
  for node in "$1" "${1%/*}"; do
    meta=$(ls -ldn "$node" 2>/dev/null) || return 1
    mode=${meta%% *}
    uid=$(printf '%s\n' "$meta" | awk '{print $3}')
    [ "$uid" = 0 ] || return 1
    case "$mode" in ?????w????*|????????w?*) return 1 ;; esac
  done
  return 0
}

case "$RMM" in
  ninjaone)
    cli=/Applications/NinjaRMMAgent/programdata/ninjarmm-cli
    if trusted_cli "$cli"; then
      "$cli" set "$FIELD" "$RESULT" >/dev/null || exit 3
    else
      echo 'NinjaOne CLI missing or not root-owned/protected; not writing field (stdout only)' >&2
    fi
    ;;
  superops)
    if [ -z "${BASH_VERSION:-}" ] || [ -z "${SuperOpsModule:-}" ]; then
      echo 'SuperOps adapter requires Bash and the RMM-provided module' >&2
      exit 3
    fi
    # shellcheck disable=SC1090
    . "$SuperOpsModule" 2>/dev/null
    Send-CustomField "$FIELD" "$RESULT" >/dev/null || exit 3
    ;;
  syncro)
    if trusted_cli /usr/local/bin/syncro; then
      /usr/local/bin/syncro set-asset-field --name="$FIELD" --value="$RESULT" >/dev/null || exit 3
    else
      echo 'Syncro CLI missing or not root-owned/protected; not writing field (stdout only)' >&2
    fi
    ;;
  *) ;;
esac

printf '%s\n' "$RESULT"
