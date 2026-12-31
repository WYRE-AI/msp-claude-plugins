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
VERSIONED_INSTALLS=0
VERSIONS=""
SAW_INVALID=0
TRACES=""
SCANNED_ASAR=""
ASAR_BYTE_CAP=67108864
ASAR_TIME_SEC=15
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

# Sorted canonical trace token list for the output contract.
trace_token() {
  out=""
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
  v=$1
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
  noglob_on
  a1=$(printf '%s' "$1" | cut -d. -f1); b1=$(printf '%s' "$1" | cut -d. -f2); c1=$(printf '%s' "$1" | cut -d. -f3)
  a2=$(printf '%s' "$2" | cut -d. -f1); b2=$(printf '%s' "$2" | cut -d. -f2); c2=$(printf '%s' "$2" | cut -d. -f3)
  noglob_off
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
  path=$1
  cur=""
  [ -n "$path" ] || return 1
  case "$path" in
    /*) ;;
    *) return 1 ;;
  esac
  oldifs=$IFS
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
  tmp=""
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
  # Anchor at start; optional Debian epoch. Avoid greedy .* eating leading digits.
  printf '%s' "$1" | sed -n 's/^\([0-9][0-9]*:\)\{0,1\}\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\2/p'
}

scan_test_root() {
  root=$1
  verfile=$root/VERSION
  INSTALL_COUNT=$((INSTALL_COUNT + 1))
  if [ -f "$verfile" ] && [ ! -L "$verfile" ]; then
    ver=$(cat "$verfile")
    add_version "$ver"
  else
    partial
  fi
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    consider_owned_file "$f"
  done <<EOF
$(find -P "$root" \( -type f -o -type l \) \( -name 'umber-finch.bin' -o -name 'app.asar' \) 2>/dev/null || true)
EOF
}

# Test overrides require CDDC_TEST_MODE=1 so deployed jobs cannot retarget roots.
# Linux has no /home/* Claude discovery loop; package metadata remains the source.
if [ "${CDDC_TEST_MODE:-}" = 1 ] && [ -n "${UFA_TEST_ROOT:-}" ]; then
  scan_test_root "$UFA_TEST_ROOT"
elif command -v dpkg-query >/dev/null 2>&1; then
  if ! dpkg-query -W -f='${Package}\n' >/dev/null 2>&1; then
    partial
  fi
  pkgs=$(dpkg-query -W -f='${Package}\t${Status}\t${Version}\n' 2>/dev/null | awk -F '\t' '$1 == "claude-desktop" && $2 ~ /installed/ {print $1 "\t" $3}')
  if [ -n "$pkgs" ]; then
    oldifs=$IFS
    noglob_on
    IFS="$NL"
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
    noglob_off
  fi
elif command -v rpm >/dev/null 2>&1; then
  # Exact Desktop package name only. Anthropic docs do not publish an RPM name;
  # do not match claude* (that would count Claude Code).
  pkg=claude-desktop
  if command -v timeout >/dev/null 2>&1; then
    if timeout 5 rpm -q "$pkg" >/dev/null 2>&1; then
      INSTALL_COUNT=$((INSTALL_COUNT + 1))
      ver=$(timeout 5 rpm -q --qf '%{VERSION}' "$pkg" 2>/dev/null) || partial
      file_list=$(timeout 5 rpm -ql "$pkg" 2>/dev/null) || partial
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
    fi
  else
    if rpm -q "$pkg" >/dev/null 2>&1; then
      partial
      INSTALL_COUNT=$((INSTALL_COUNT + 1))
      ver=$(rpm -q --qf '%{VERSION}' "$pkg" 2>/dev/null) || true
      file_list=$(rpm -ql "$pkg" 2>/dev/null) || true
      dotted=$(extract_dotted "$ver")
      if [ -n "$dotted" ]; then
        add_version "$dotted"
      elif [ -n "$ver" ]; then
        add_version "$ver"
      fi
      while IFS= read -r f; do
        consider_owned_file "$f"
      done <<EOF
$(printf '%s\n' "$file_list" | grep -E 'umber-finch\.bin$|app\.asar$' || true)
EOF
    fi
  fi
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
  TRACE_TOKEN=$(trace_token)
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
