#!/bin/sh
# Read-only Claude Desktop / Umber Finch device-check audit for Linux.
# Anthropic documents Linux Claude Desktop and apt updates. Exact desktop
# install layout is not listed in the primary sources, so discovery uses
# package metadata plus searches for confirmed file/string indicators only.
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
TRACES=""
SCANNED_ASAR=""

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
  asar=$1
  case " $SCANNED_ASAR " in
    *" $asar "*) return 0 ;;
  esac
  SCANNED_ASAR="$SCANNED_ASAR $asar"
  regular_file "$asar" || return 0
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

# Package manager discovery (Anthropic: apt update && apt upgrade on Linux).
if command -v dpkg-query >/dev/null 2>&1; then
  pkgs=$(dpkg-query -W -f='${Package}\t${Status}\t${Version}\n' 2>/dev/null | awk -F '\t' '/^claude/ && $2 ~ /installed/ {print $1 "\t" $3}')
  if [ -n "$pkgs" ]; then
    oldifs=$IFS
    IFS='
'
    for line in $pkgs; do
      pkg=$(printf '%s' "$line" | cut -f1)
      ver=$(printf '%s' "$line" | cut -f2)
      INSTALL_COUNT=$((INSTALL_COUNT + 1))
      dotted=$(printf '%s' "$ver" | sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')
      [ -n "$dotted" ] && add_version "$dotted"
      if command -v dpkg >/dev/null 2>&1; then
        while IFS= read -r f; do
          [ -n "$f" ] || continue
          case "$f" in
            *umber-finch.bin) regular_file "$f" && add_trace bin ;;
            *app.asar) scan_asar "$f" ;;
          esac
        done <<EOF
$(dpkg -L "$pkg" 2>/dev/null | grep -E 'umber-finch\.bin$|app\.asar$' || true)
EOF
      fi
    done
    IFS=$oldifs
  fi
elif command -v rpm >/dev/null 2>&1; then
  if command -v timeout >/dev/null 2>&1; then
    rpms=$(timeout 5 rpm -qa 'claude*' 2>/dev/null || true)
  else
    partial
    rpms=""
  fi
  for pkg in $rpms; do
    INSTALL_COUNT=$((INSTALL_COUNT + 1))
    ver=$(rpm -q --qf '%{VERSION}' "$pkg" 2>/dev/null || true)
    dotted=$(printf '%s' "$ver" | sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')
    [ -n "$dotted" ] && add_version "$dotted"
  done
else
  partial
fi

# Bounded search for confirmed file/string indicators under common prefixes.
# Do not invent product-specific paths beyond the confirmed names.
for root in /opt /usr/share /usr/lib /usr/lib64; do
  [ -d "$root" ] || continue
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    regular_file "$f" || continue
    add_trace bin
    if [ "$INSTALL_COUNT" -eq 0 ]; then INSTALL_COUNT=1; fi
  done <<EOF
$(find "$root" -xdev -type f ! -type l -name 'umber-finch.bin' 2>/dev/null | head -n 20)
EOF
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "$f" in
      *Claude*|*claude*)
        if [ "$INSTALL_COUNT" -eq 0 ]; then INSTALL_COUNT=1; fi
        scan_asar "$f"
        ;;
    esac
  done <<EOF
$(find "$root" -xdev -type f ! -type l -name 'app.asar' 2>/dev/null | head -n 20)
EOF
done

BEST=$(best_version)
INST=0
[ "$INSTALL_COUNT" -gt 0 ] && INST=1
# If traces exist without a counted install root, still mark installed.
if [ -n "$TRACES" ] && [ "$INST" -eq 0 ]; then INST=1; INSTALL_COUNT=1; fi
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
RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=$STATUS;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=$TRACE_TOKEN;rec=$REC;n=$INSTALL_COUNT"
len=$(printf '%s' "$RESULT" | wc -c)
if [ "$len" -gt "$MAX_LEN" ]; then
  RESULT="UFA1;v=1.0.0;ts=$TS;os=lin;st=partial;inst=$INST;ver=$VER_TOKEN;fixed=$FIXED;trace=none;rec=unknown;n=$INSTALL_COUNT"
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
    cli=/opt/NinjaRMMAgent/programdata/ninjarmm-cli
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
    if [ -z "${BASH_VERSION:-}" ]; then
      echo 'Syncro Linux adapter requires Bash with its Script module loaded' >&2
      exit 3
    fi
    Set-Asset-Field -Name "$FIELD" -Value "$RESULT" >/dev/null || exit 3
    ;;
  *) ;;
esac

printf '%s\n' "$RESULT"
