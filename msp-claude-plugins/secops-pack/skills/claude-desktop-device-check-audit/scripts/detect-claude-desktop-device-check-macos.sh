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
SAW_INVALID=0
TRACES=""
ASAR_BYTE_CAP=67108864
ASAR_TIME_SEC=15
BIN_MAXDEPTH=4

case "$RMM" in
  stdout|datto|ninjaone|syncro|superops|cwautomate|atera|kaseyavsa) ;;
  *) echo "unsupported RMM=$RMM" >&2; exit 2 ;;
esac

if ! printf '%s' "$FIELD" | grep -Eq '^[A-Za-z][A-Za-z0-9_]{0,63}$'; then
  echo "invalid FIELD=$FIELD" >&2
  exit 2
fi
case "$MAX_LEN" in
  ''|*[!0-9]*) echo "invalid MAX_LEN=$MAX_LEN" >&2; exit 2 ;;
esac
if [ "$MAX_LEN" -lt 120 ] || [ "$MAX_LEN" -gt 65535 ]; then
  echo "invalid MAX_LEN=$MAX_LEN" >&2
  exit 2
fi

partial() { STATUS=partial; }

add_trace() {
  case ",$TRACES," in
    *",$1,"*) ;;
    *) if [ -n "$TRACES" ]; then TRACES="$TRACES,$1"; else TRACES="$1"; fi ;;
  esac
}

valid_version() {
  printf '%s' "$1" | grep -Eq '^[0-9A-Za-z.\-+]{1,32}$'
}

add_version() {
  [ -n "$1" ] || return 0
  if ! valid_version "$1"; then
    SAW_INVALID=1
    partial
    return 0
  fi
  case "
$VERSIONS
" in
    *"
$1
"*) ;;
    *) if [ -n "$VERSIONS" ]; then VERSIONS="$VERSIONS
$1"; else VERSIONS="$1"; fi ;;
  esac
}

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
  local oldifs=$IFS
  IFS='
'
  for v in $VERSIONS; do
    [ -n "$v" ] || continue
    if [ -z "$best" ]; then best=$v; continue; fi
    if ver_ge "$v" "$best"; then best=$v; fi
  done
  IFS=$oldifs
  printf '%s' "$best"
}

path_components_safe() {
  local path=$1
  local cur="" part
  local oldifs=$IFS
  [ -n "$path" ] || return 1
  case "$path" in
    /*) ;;
    *) return 1 ;;
  esac
  IFS=/
  # shellcheck disable=SC2086
  set -- $path
  IFS=$oldifs
  for part in "$@"; do
    [ -n "$part" ] || continue
    cur="$cur/$part"
    if [ -L "$cur" ]; then
      partial
      return 1
    fi
  done
  return 0
}

regular_file() {
  path_components_safe "$1" || return 1
  [ -f "$1" ] && [ ! -L "$1" ]
}

dir_safe() {
  path_components_safe "$1" || return 1
  [ -d "$1" ] && [ ! -L "$1" ]
}

run_deadline() {
  local secs=$1
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$secs" "$@"
    return $?
  fi
  if [ -x /usr/bin/perl ]; then
    /usr/bin/perl -e 'alarm shift; exec @ARGV' "$secs" "$@"
    return $?
  fi
  partial
  return 124
}

scan_asar() {
  local asar=$1
  local size rc
  regular_file "$asar" || return 0
  size=$(/usr/bin/stat -f %z "$asar" 2>/dev/null) || { partial; return 0; }
  if [ "$size" -gt "$ASAR_BYTE_CAP" ]; then
    partial
  fi
  run_deadline "$ASAR_TIME_SEC" /bin/sh -c '/usr/bin/head -c "$1" "$2" | LC_ALL=C /usr/bin/grep -a -E -q "umber-finch|umberFinch|sendUmberFinch|umberFinchAsk"' sh "$ASAR_BYTE_CAP" "$asar"
  rc=$?
  if [ "$rc" -eq 124 ] || [ "$rc" -eq 142 ]; then
    partial
  elif [ "$rc" -eq 0 ]; then
    add_trace asar
  elif [ "$rc" -ne 1 ]; then
    partial
  fi
  run_deadline "$ASAR_TIME_SEC" /bin/sh -c '/usr/bin/head -c "$1" "$2" | LC_ALL=C /usr/bin/grep -a -F -q "4002574122"' sh "$ASAR_BYTE_CAP" "$asar"
  rc=$?
  if [ "$rc" -eq 124 ] || [ "$rc" -eq 142 ]; then
    partial
  elif [ "$rc" -eq 0 ]; then
    add_trace gate
  elif [ "$rc" -ne 1 ]; then
    partial
  fi
}

inspect_app() {
  local app=$1
  local plist asar ver f find_rc
  dir_safe "$app" || return 0
  INSTALL_COUNT=$((INSTALL_COUNT + 1))
  plist="$app/Contents/Info.plist"
  if regular_file "$plist"; then
    ver=$(plutil -extract CFBundleShortVersionString raw "$plist" 2>/dev/null) || partial
    add_version "$ver"
  else
    partial
  fi
  if dir_safe "$app/Contents/Resources"; then
    find_out=$(find -P "$app/Contents/Resources" -maxdepth "$BIN_MAXDEPTH" \( -type l -o -type f \) -name 'umber-finch.bin' 2>&1) || partial
    case "$find_out" in
      *'Permission denied'*|*'Operation not permitted'*|*'No such file'*) partial ;;
    esac
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      case "$f" in
        *'Permission denied'*|*'Operation not permitted'*) continue ;;
      esac
      if [ -L "$f" ]; then
        partial
        continue
      fi
      regular_file "$f" && add_trace bin
    done <<EOF
$find_out
EOF
    deep=$(find -P "$app/Contents/Resources" -mindepth "$BIN_MAXDEPTH" -type d 2>/dev/null | head -n 1)
    [ -n "$deep" ] && partial
  fi
  asar="$app/Contents/Resources/app.asar"
  if regular_file "$asar"; then
    scan_asar "$asar"
  elif [ -e "$asar" ]; then
    partial
  fi
}

# System and per-user Applications only (Wardle: /Applications/Claude.app).
if [ -e "/Applications/Claude.app" ]; then
  inspect_app "/Applications/Claude.app"
fi
for home in /Users/*; do
  [ -e "$home" ] || continue
  if [ -L "$home" ]; then
    partial
    continue
  fi
  [ -d "$home" ] || continue
  if [ -e "$home/Applications/Claude.app" ]; then
    inspect_app "$home/Applications/Claude.app"
  fi
done

BEST=$(best_version)
INST=0
[ "$INSTALL_COUNT" -gt 0 ] && INST=1
VER_TOKEN=none
if [ -n "$BEST" ]; then
  VER_TOKEN=$BEST
elif [ "$SAW_INVALID" -eq 1 ]; then
  VER_TOKEN=invalid
fi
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
if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=partial;inst=$INST;ver=invalid;fixed=na;trace=none;rec=unknown;n=$INSTALL_COUNT"
fi
if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
  RESULT=$(printf '%s' "$RESULT" | cut -c1-"$MAX_LEN")
fi

trusted_cli() {
  path_components_safe "$1" || return 1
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
      "$cli" set "$FIELD" "$RESULT" >/dev/null || partial
    else
      echo 'NinjaOne CLI missing or not root-owned/protected; not writing field (stdout only)' >&2
    fi
    ;;
  superops)
    if [ -z "${BASH_VERSION:-}" ] || [ -z "${SuperOpsModule:-}" ]; then
      echo 'SuperOps adapter requires Bash and the RMM-provided module' >&2
      exit 3
    fi
    if ! trusted_cli "$SuperOpsModule" && ! { path_components_safe "$SuperOpsModule" && [ -f "$SuperOpsModule" ] && [ ! -L "$SuperOpsModule" ]; }; then
      echo 'SuperOps module missing or path not safe; not writing field (stdout only)' >&2
      partial
    else
      # shellcheck disable=SC1090
      . "$SuperOpsModule" 2>/dev/null
      Send-CustomField "$FIELD" "$RESULT" >/dev/null || partial
    fi
    ;;
  syncro)
    if trusted_cli /usr/local/bin/syncro; then
      /usr/local/bin/syncro set-asset-field --name="$FIELD" --value="$RESULT" >/dev/null || partial
    else
      echo 'Syncro CLI missing or not root-owned/protected; not writing field (stdout only)' >&2
    fi
    ;;
  *) ;;
esac

if [ "$STATUS" != ok ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=$REC;n=$INSTALL_COUNT"
  if [ "$REC" = none ] && [ "$INST" -eq 1 ]; then
    RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=unknown;n=$INSTALL_COUNT"
  fi
  if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
    RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=partial;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=none;rec=unknown;n=$INSTALL_COUNT"
  fi
  if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
    RESULT="UFA1;v=1.0.0;ts=$TS;os=mac;st=partial;inst=$INST;ver=invalid;fixed=na;trace=none;rec=unknown;n=$INSTALL_COUNT"
  fi
  if [ "${#RESULT}" -gt "$MAX_LEN" ]; then
    RESULT=$(printf '%s' "$RESULT" | cut -c1-"$MAX_LEN")
  fi
fi

printf '%s\n' "$RESULT"
