#!/bin/sh
# Read-only Claude Desktop / Umber Finch device-check audit for Linux.
# Anthropic documents Linux Claude Desktop and apt updates. Exact desktop
# install layout is not listed in the primary sources, so discovery uses
# package metadata and package-owned file lists only.
# See ../references/sources.md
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
SCANNED_ASAR=""
ASAR_BYTE_CAP=67108864
ASAR_TIME_SEC=15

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
  a1=$(printf '%s' "$1" | cut -d. -f1); b1=$(printf '%s' "$1" | cut -d. -f2); c1=$(printf '%s' "$1" | cut -d. -f3)
  a2=$(printf '%s' "$2" | cut -d. -f1); b2=$(printf '%s' "$2" | cut -d. -f2); c2=$(printf '%s' "$2" | cut -d. -f3)
  a1=${a1:-0}; b1=${b1:-0}; c1=${c1:-0}
  a2=${a2:-0}; b2=${b2:-0}; c2=${c2:-0}
  if [ "$a1" -ne "$a2" ]; then [ "$a1" -gt "$a2" ]; return $?; fi
  if [ "$b1" -ne "$b2" ]; then [ "$b1" -gt "$b2" ]; return $?; fi
  [ "$c1" -ge "$c2" ]
}

is_fixed() {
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
  best=""
  oldifs=$IFS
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
  path=$1
  cur=""
  [ -n "$path" ] || return 1
  case "$path" in
    /*) ;;
    *) return 1 ;;
  esac
  oldifs=$IFS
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

run_deadline() {
  secs=$1
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$secs" "$@"
    return $?
  fi
  partial
  return 124
}

scan_asar() {
  asar=$1
  size=0
  case "
$SCANNED_ASAR
" in
    *"
$asar
"*) return 0 ;;
  esac
  SCANNED_ASAR="$SCANNED_ASAR
$asar"
  regular_file "$asar" || return 0
  size=$(stat -c %s "$asar" 2>/dev/null) || { partial; return 0; }
  if [ "$size" -gt "$ASAR_BYTE_CAP" ]; then
    partial
  fi
  run_deadline "$ASAR_TIME_SEC" sh -c 'head -c "$1" "$2" | LC_ALL=C grep -a -E -q "umber-finch|umberFinch|sendUmberFinch|umberFinchAsk"' sh "$ASAR_BYTE_CAP" "$asar"
  rc=$?
  if [ "$rc" -eq 124 ]; then
    partial
  elif [ "$rc" -eq 0 ]; then
    add_trace asar
  elif [ "$rc" -ne 1 ]; then
    partial
  fi
  run_deadline "$ASAR_TIME_SEC" sh -c 'head -c "$1" "$2" | LC_ALL=C grep -a -F -q "4002574122"' sh "$ASAR_BYTE_CAP" "$asar"
  rc=$?
  if [ "$rc" -eq 124 ]; then
    partial
  elif [ "$rc" -eq 0 ]; then
    add_trace gate
  elif [ "$rc" -ne 1 ]; then
    partial
  fi
}

consider_owned_file() {
  f=$1
  [ -n "$f" ] || return 0
  case "$f" in
    /*) ;;
    *) partial; return 0 ;;
  esac
  path_components_safe "$f" || return 0
  base=${f##*/}
  case "$base" in
    umber-finch.bin)
      if regular_file "$f"; then
        add_trace bin
      else
        partial
      fi
      ;;
    app.asar)
      scan_asar "$f"
      ;;
  esac
}

extract_dotted() {
  printf '%s' "$1" | sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p'
}

# Package manager discovery only (Anthropic: apt update && apt upgrade on Linux).
if command -v dpkg-query >/dev/null 2>&1; then
  if ! dpkg-query -W -f='${Package}\n' >/dev/null 2>&1; then
    partial
  fi
  pkgs=$(dpkg-query -W -f='${Package}\t${Status}\t${Version}\n' 2>/dev/null | awk -F '\t' '/^claude/ && $2 ~ /installed/ {print $1 "\t" $3}')
  if [ -n "$pkgs" ]; then
    oldifs=$IFS
    IFS='
'
    for line in $pkgs; do
      pkg=$(printf '%s' "$line" | cut -f1)
      ver=$(printf '%s' "$line" | cut -f2)
      INSTALL_COUNT=$((INSTALL_COUNT + 1))
      dotted=$(extract_dotted "$ver")
      if [ -n "$dotted" ]; then
        add_version "$dotted"
      elif [ -n "$ver" ]; then
        add_version "$ver"
      else
        partial
      fi
      if command -v dpkg >/dev/null 2>&1; then
        file_list=$(dpkg -L "$pkg") || partial
        while IFS= read -r f; do
          consider_owned_file "$f"
        done <<EOF
$(printf '%s\n' "$file_list" | grep -E 'umber-finch\.bin$|app\.asar$' || true)
EOF
      else
        partial
      fi
    done
    IFS=$oldifs
  fi
elif command -v rpm >/dev/null 2>&1; then
  if command -v timeout >/dev/null 2>&1; then
    rpms=$(timeout 5 rpm -qa 'claude*' 2>/dev/null) || partial
  else
    partial
    rpms=""
  fi
  oldifs=$IFS
  IFS='
'
  for pkg in $rpms; do
    [ -n "$pkg" ] || continue
    INSTALL_COUNT=$((INSTALL_COUNT + 1))
    if command -v timeout >/dev/null 2>&1; then
      ver=$(timeout 5 rpm -q --qf '%{VERSION}' "$pkg" 2>/dev/null) || partial
      file_list=$(timeout 5 rpm -ql "$pkg" 2>/dev/null) || partial
    else
      partial
      ver=""
      file_list=""
    fi
    dotted=$(extract_dotted "$ver")
    if [ -n "$dotted" ]; then
      add_version "$dotted"
    elif [ -n "$ver" ]; then
      add_version "$ver"
    else
      partial
    fi
    while IFS= read -r f; do
      consider_owned_file "$f"
    done <<EOF
$(printf '%s\n' "$file_list" | grep -E 'umber-finch\.bin$|app\.asar$' || true)
EOF
  done
  IFS=$oldifs
else
  partial
fi

BEST=$(best_version)
INST=0
[ "$INSTALL_COUNT" -gt 0 ] && INST=1
if [ -n "$TRACES" ] && [ "$INST" -eq 0 ]; then INST=1; INSTALL_COUNT=1; fi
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
RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=$REC;n=$INSTALL_COUNT"
len=$(printf '%s' "$RESULT" | wc -c | tr -d ' ')
if [ "$len" -gt "$MAX_LEN" ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=partial;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=none;rec=unknown;n=$INSTALL_COUNT"
  len=$(printf '%s' "$RESULT" | wc -c | tr -d ' ')
fi
if [ "$len" -gt "$MAX_LEN" ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=partial;inst=$INST;ver=invalid;fixed=na;trace=none;rec=unknown;n=$INSTALL_COUNT"
  len=$(printf '%s' "$RESULT" | wc -c | tr -d ' ')
fi
if [ "$len" -gt "$MAX_LEN" ]; then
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
    cli=/opt/NinjaRMMAgent/programdata/ninjarmm-cli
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
    # shellcheck disable=SC1090
    . "$SuperOpsModule" 2>/dev/null
    Send-CustomField "$FIELD" "$RESULT" >/dev/null || partial
    ;;
  syncro)
    if [ -z "${BASH_VERSION:-}" ]; then
      echo 'Syncro Linux adapter requires Bash with its Script module loaded' >&2
      exit 3
    fi
    Set-Asset-Field -Name "$FIELD" -Value "$RESULT" >/dev/null || partial
    ;;
  *) ;;
esac

if [ "$STATUS" != ok ]; then
  rec_out=$REC
  if [ "$REC" = none ] && [ "$INST" -eq 1 ]; then rec_out=unknown; fi
  RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=$rec_out;n=$INSTALL_COUNT"
  len=$(printf '%s' "$RESULT" | wc -c | tr -d ' ')
  if [ "$len" -gt "$MAX_LEN" ]; then
    RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=partial;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=none;rec=unknown;n=$INSTALL_COUNT"
    len=$(printf '%s' "$RESULT" | wc -c | tr -d ' ')
  fi
  if [ "$len" -gt "$MAX_LEN" ]; then
    RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=partial;inst=$INST;ver=invalid;fixed=na;trace=none;rec=unknown;n=$INSTALL_COUNT"
  fi
fi

printf '%s\n' "$RESULT"
