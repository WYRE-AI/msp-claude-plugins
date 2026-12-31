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
VERSIONED_INSTALLS=0
VERSIONS=""
SAW_INVALID=0
TRACES=""
ASAR_BYTE_CAP=67108864
ASAR_TIME_SEC=15
BIN_MAXDEPTH=4
NL='
'
CR=$(printf '\r')
ASAR_TMP=""
NOGLOB_STACK=""

cleanup_asar_tmp() {
  if [ -n "$ASAR_TMP" ]; then
    rm -f "$ASAR_TMP"
    ASAR_TMP=""
  fi
}
trap 'cleanup_asar_tmp' EXIT
trap 'cleanup_asar_tmp; exit 130' INT
trap 'cleanup_asar_tmp; exit 143' TERM

# Nest-safe noglob: push/pop prior -f state. Never wrap path globs with this.
noglob_on() {
  case $- in
    *f*) NOGLOB_STACK="${NOGLOB_STACK}1" ;;
    *) set -f; NOGLOB_STACK="${NOGLOB_STACK}0" ;;
  esac
}
noglob_off() {
  case "$NOGLOB_STACK" in
    *0) set +f ;;
  esac
  NOGLOB_STACK=${NOGLOB_STACK%?}
}

case "$RMM" in
  stdout|datto|ninjaone|syncro|superops|cwautomate|atera|kaseyavsa) ;;
  *) echo "unsupported RMM=$RMM" >&2; exit 2 ;;
esac

case "$FIELD" in
  ''|*[!A-Za-z0-9_]*|[0-9_]*|*"$NL"*|*"$CR"*)
    echo "invalid FIELD=$FIELD" >&2
    exit 2
    ;;
esac
case "$FIELD" in
  [A-Za-z]*) ;;
  *) echo "invalid FIELD=$FIELD" >&2; exit 2 ;;
esac
len=$(printf '%s' "$FIELD" | wc -c | tr -d ' ')
if [ "$len" -lt 1 ] || [ "$len" -gt 64 ]; then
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

trace_token() {
  local out="" t
  for t in asar bin gate; do
    case ",$TRACES," in
      *",$t,"*)
        if [ -n "$out" ]; then out="$out,$t"; else out="$t"; fi
        ;;
    esac
  done
  if [ -n "$out" ]; then printf '%s' "$out"; else printf '%s' none; fi
}

# POSIX case + length check. Works on GNU, BSD, and busybox without grep -E.
valid_version() {
  local v=$1 len
  case "$v" in
    *"$NL"*|*"$CR"*|'') return 1 ;;
  esac
  case "$v" in
    *[!0-9A-Za-z.+-]*) return 1 ;;
  esac
  len=$(printf '%s' "$v" | wc -c | tr -d ' ')
  [ "$len" -ge 1 ] && [ "$len" -le 32 ]
}

add_version() {
  [ -n "$1" ] || return 1
  if ! valid_version "$1"; then
    SAW_INVALID=1
    partial
    return 1
  fi
  VERSIONED_INSTALLS=$((VERSIONED_INSTALLS + 1))
  case "
$VERSIONS
" in
    *"
$1
"*) ;;
    *) if [ -n "$VERSIONS" ]; then VERSIONS="$VERSIONS
$1"; else VERSIONS="$1"; fi ;;
  esac
  return 0
}

# fixed=1 only when every discovered install has a readable fixed version.
all_installs_fixed() {
  [ "$SAW_INVALID" -eq 0 ] || return 1
  [ "$INSTALL_COUNT" -gt 0 ] || return 1
  [ "$VERSIONED_INSTALLS" -ge "$INSTALL_COUNT" ] || return 1
  [ -n "$VERSIONS" ] || return 1
  oldifs=$IFS
  noglob_on
  IFS="$NL"
  for v in $VERSIONS; do
    [ -n "$v" ] || continue
    if ! is_fixed "$v"; then
      IFS=$oldifs
      noglob_off
      return 1
    fi
  done
  IFS=$oldifs
  noglob_off
  return 0
}

ver_ge() {
  local left=$1 right=$2
  local IFS=.
  noglob_on
  # shellcheck disable=SC2086
  set -- $left
  local a1=${1:-0} b1=${2:-0} c1=${3:-0}
  # shellcheck disable=SC2086
  set -- $right
  local a2=${1:-0} b2=${2:-0} c2=${3:-0}
  noglob_off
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
  noglob_on
  IFS="$NL"
  for v in $VERSIONS; do
    [ -n "$v" ] || continue
    if [ -z "$best" ]; then best=$v; continue; fi
    if ver_ge "$v" "$best"; then best=$v; fi
  done
  IFS=$oldifs
  noglob_off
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
  noglob_on
  IFS=/
  # shellcheck disable=SC2086
  set -- $path
  IFS=$oldifs
  noglob_off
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
  local size rc tmp
  regular_file "$asar" || return 0
  if [ -x /usr/bin/stat ]; then
    size=$(/usr/bin/stat -f %z "$asar" 2>/dev/null) || size=$(stat -c %s "$asar" 2>/dev/null) || { partial; return 0; }
  else
    size=$(stat -c %s "$asar" 2>/dev/null) || { partial; return 0; }
  fi
  if [ "$size" -gt "$ASAR_BYTE_CAP" ]; then
    partial
  fi
  cleanup_asar_tmp
  ASAR_TMP=$(mktemp) || { partial; return 0; }
  if ! run_deadline "$ASAR_TIME_SEC" head -c "$ASAR_BYTE_CAP" "$asar" >"$ASAR_TMP" 2>/dev/null; then
    partial
    cleanup_asar_tmp
    return 0
  fi
  if LC_ALL=C grep -a -E -q 'umber-finch|umberFinch|sendUmberFinch|umberFinchAsk' "$ASAR_TMP"; then
    add_trace asar
  fi
  if LC_ALL=C grep -a -F -q '4002574122' "$ASAR_TMP"; then
    add_trace gate
  fi
  cleanup_asar_tmp
}

inspect_app() {
  local app=$1
  local plist asar ver f find_out
  dir_safe "$app" || return 0
  INSTALL_COUNT=$((INSTALL_COUNT + 1))
  plist="$app/Contents/Info.plist"
  if [ "${CDDC_TEST_MODE:-}" = 1 ] && [ -n "${UFA_TEST_VERSION+x}" ]; then
    # Fixture harness may set UFA_TEST_VERSION (including empty) to bypass plutil.
    add_version "$UFA_TEST_VERSION"
  elif regular_file "$plist"; then
    if command -v plutil >/dev/null 2>&1; then
      ver=$(plutil -extract CFBundleShortVersionString raw "$plist" 2>/dev/null) || partial
      add_version "$ver"
    else
      partial
    fi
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
    # Deep native-module trees under node_modules must not force st=partial.
    # Any other directory below BIN_MAXDEPTH was not searched for umber-finch.bin.
    deep_dir=$(find -P "$app/Contents/Resources" -mindepth $((BIN_MAXDEPTH + 1)) -type d -not -path '*/node_modules/*' -not -path '*/node_modules' 2>/dev/null | head -n 1)
    [ -z "$deep_dir" ] || partial
  fi
  asar="$app/Contents/Resources/app.asar"
  if regular_file "$asar"; then
    scan_asar "$asar"
  elif [ -e "$asar" ]; then
    partial
  fi
}

# System and per-user Applications only (Wardle: /Applications/Claude.app).
# Test overrides require CDDC_TEST_MODE=1 so deployed jobs cannot retarget roots.
APPS_ROOT=/Applications
USERS_ROOT=/Users
if [ "${CDDC_TEST_MODE:-}" = 1 ]; then
  if [ -n "${CDDC_APPS_ROOT:-}" ]; then APPS_ROOT=$CDDC_APPS_ROOT; fi
  if [ -n "${CDDC_USERS_ROOT:-}" ]; then USERS_ROOT=$CDDC_USERS_ROOT; fi
fi

if [ "${CDDC_TEST_MODE:-}" = 1 ] && [ -n "${UFA_TEST_APP:-}" ] && [ -z "${CDDC_USERS_ROOT:-}" ]; then
  inspect_app "$UFA_TEST_APP"
else
  if [ -e "$APPS_ROOT/Claude.app" ]; then
    inspect_app "$APPS_ROOT/Claude.app"
  fi
  # Globbing must stay enabled: do not call noglob_on around this loop.
  for home in "$USERS_ROOT"/*; do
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
fi

BEST=$(best_version)
INST=0
[ "$INSTALL_COUNT" -gt 0 ] && INST=1
VER_TOKEN=none
if [ -n "$BEST" ]; then
  VER_TOKEN=$BEST
elif [ "$SAW_INVALID" -eq 1 ]; then
  VER_TOKEN=invalid
fi
TRACE_TOKEN=$(trace_token)

if [ "$INST" -eq 0 ]; then
  FIXED=na
  REC=none
elif [ -z "$BEST" ]; then
  FIXED=na
  REC=unknown
  [ -n "$TRACES" ] && REC=update
else
  if all_installs_fixed; then FIXED=1; else FIXED=0; fi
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

# Same owner/write checks as trusted_cli, but no execute bit (module is sourced).
trusted_module() {
  path_components_safe "$1" || return 1
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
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
    if trusted_module "$SuperOpsModule"; then
      # shellcheck disable=SC1090
      . "$SuperOpsModule" 2>/dev/null
      Send-CustomField "$FIELD" "$RESULT" >/dev/null || partial
    else
      echo 'SuperOps module missing or not root-owned/protected; not writing field (stdout only)' >&2
      partial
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
  TRACE_TOKEN=$(trace_token)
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
