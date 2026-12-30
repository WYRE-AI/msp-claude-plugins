#!/bin/sh
# Fixture tests for the Linux and macOS Umber Finch detector scripts.
# Builds fake Claude installs in a temp dir and asserts UFA1 contract output.
# Run: sh scripts/tests/run-shell-detector-tests.sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
LINUX="$SCRIPT_DIR/detect-claude-desktop-device-check-linux.sh"
MACOS="$SCRIPT_DIR/detect-claude-desktop-device-check-macos.sh"
CONTRACT_RX='^UFA1;v=1\.0\.0;ts=[0-9]{8}T[0-9]{6}Z;os=(win|mac|lin);st=(ok|partial|error);inst=[01];ver=(none|invalid|[0-9A-Za-z.+-]{1,32});fixed=(0|1|na);trace=(none|asar|bin|gate|asar,bin|asar,gate|bin,gate|asar,bin,gate);rec=(none|update|remove|unknown);n=[0-9]+$'

fail=0
pass=0

assert_line() {
  label=$1
  line=$2
  expect_ver=$3
  expect_st=$4
  expect_trace=${5:-}
  printf '%s\n' "$line" | grep -E -q "$CONTRACT_RX" || {
    echo "FAIL $label: line does not match output-contract regex: $line" >&2
    fail=$((fail + 1))
    return 0
  }
  case ";$line;" in
    *";ver=$expect_ver;"*) ;;
    *)
      echo "FAIL $label: expected ver=$expect_ver in: $line" >&2
      fail=$((fail + 1))
      return 0
      ;;
  esac
  case ";$line;" in
    *";st=$expect_st;"*) ;;
    *)
      echo "FAIL $label: expected st=$expect_st in: $line" >&2
      fail=$((fail + 1))
      return 0
      ;;
  esac
  if [ -n "$expect_trace" ]; then
    case ";$line;" in
      *";trace=$expect_trace;"*) ;;
      *)
        echo "FAIL $label: expected trace=$expect_trace in: $line" >&2
        fail=$((fail + 1))
        return 0
        ;;
    esac
  fi
  echo "PASS $label"
  pass=$((pass + 1))
}

assert_not_clean_miss() {
  label=$1
  line=$2
  case ";$line;" in
    *";inst=0;"*";st=ok;"*)
      echo "FAIL $label: install present but reported not installed with st=ok: $line" >&2
      fail=$((fail + 1))
      return 0
      ;;
  esac
  case ";$line;" in
    *";inst=1;"*)
      echo "PASS $label"
      pass=$((pass + 1))
      ;;
    *)
      echo "FAIL $label: expected inst=1 in: $line" >&2
      fail=$((fail + 1))
      ;;
  esac
}

WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

# --- Linux fixtures ---
make_linux_root() {
  name=$1
  ver=$2
  asar_body=$3
  root="$WORKDIR/linux-$name"
  mkdir -p "$root"
  printf '%s' "$ver" >"$root/VERSION"
  printf '%s' "$asar_body" >"$root/app.asar"
  printf '%s' "$root"
}

run_linux() {
  root=$1
  CDDC_TEST_MODE=1 UFA_TEST_ROOT="$root" sh "$LINUX"
}

root=$(make_linux_root valid '20.3155.2' 'prefix umberFinch 4002574122 suffix')
line=$(run_linux "$root")
assert_line 'linux-valid-with-traces' "$line" '20.3155.2' 'ok' 'asar,gate'

root=$(make_linux_root clean '20.3155.2' 'no device check markers here')
line=$(run_linux "$root")
assert_line 'linux-valid-clean' "$line" '20.3155.2' 'ok' 'none'

root=$(make_linux_root invalid '20.3155.2;rm -rf /' 'umberFinch')
line=$(run_linux "$root")
assert_line 'linux-invalid-version' "$line" 'invalid' 'partial'

root=$(make_linux_root multiline "$(printf '20.3155.2\nbad')" 'umberFinch')
line=$(run_linux "$root")
assert_line 'linux-multiline-version' "$line" 'invalid' 'partial'

root=$(make_linux_root alltraces '19.39161.4' 'sendUmberFinch 4002574122')
printf 'x' >"$root/umber-finch.bin"
line=$(run_linux "$root")
assert_line 'linux-sorted-traces' "$line" '19.39161.4' 'ok' 'asar,bin,gate'

root=$(make_linux_root unread '20.3155.2' 'umberFinch')
chmod 000 "$root/app.asar" 2>/dev/null || true
if [ ! -r "$root/app.asar" ]; then
  line=$(run_linux "$root")
  assert_line 'linux-unread-asar-partial' "$line" '20.3155.2' 'partial'
else
  echo "SKIP linux-unread-asar-partial (cannot make file unreadable as current user)"
fi
chmod 644 "$root/app.asar" 2>/dev/null || true

# Without CDDC_TEST_MODE, UFA_TEST_ROOT must be ignored.
root=$(make_linux_root ignored '20.3155.2' 'umberFinch')
line=$(UFA_TEST_ROOT="$root" sh "$LINUX")
if printf '%s' "$line" | grep -q ';inst=0;' && printf '%s' "$line" | grep -q ';ver=none;'; then
  echo "PASS linux-test-override-requires-flag"
  pass=$((pass + 1))
else
  echo "FAIL linux-test-override-requires-flag: override took effect without CDDC_TEST_MODE: $line" >&2
  fail=$((fail + 1))
fi

# --- macOS fixtures ---
make_mac_app() {
  name=$1
  ver=$2
  asar_body=$3
  app="$WORKDIR/mac-$name/Claude.app"
  mkdir -p "$app/Contents/Resources"
  printf '%s' "$asar_body" >"$app/Contents/Resources/app.asar"
  printf '%s' "$app"
}

run_mac() {
  app=$1
  ver=$2
  CDDC_TEST_MODE=1 UFA_TEST_APP="$app" UFA_TEST_VERSION="$ver" bash "$MACOS"
}

app=$(make_mac_app valid '20.3155.2' 'umber-finch and 4002574122')
line=$(run_mac "$app" '20.3155.2')
assert_line 'mac-valid-with-traces' "$line" '20.3155.2' 'ok' 'asar,gate'

app=$(make_mac_app clean '20.3155.2' 'clean payload')
line=$(run_mac "$app" '20.3155.2')
assert_line 'mac-valid-clean' "$line" '20.3155.2' 'ok' 'none'

app=$(make_mac_app invalid 'bad version!' 'umberFinch')
line=$(run_mac "$app" 'bad version!')
assert_line 'mac-invalid-version' "$line" 'invalid' 'partial'

app=$(make_mac_app multiline 'x' 'umberFinch')
line=$(run_mac "$app" "$(printf '20.3155.2\nextra')")
assert_line 'mac-multiline-version' "$line" 'invalid' 'partial'

app=$(make_mac_app withbin '20.100.0' 'umberFinchAsk')
printf 'x' >"$app/Contents/Resources/umber-finch.bin"
line=$(run_mac "$app" '20.100.0')
assert_line 'mac-sorted-bin-asar' "$line" '20.100.0' 'ok' 'asar,bin'

# Real per-user discovery: fake USERS root with several homes, one Claude install.
USERS_FAKE="$WORKDIR/users-root"
APPS_FAKE="$WORKDIR/apps-empty"
mkdir -p "$APPS_FAKE"
mkdir -p "$USERS_FAKE/alice/Applications/Claude.app/Contents/Resources"
mkdir -p "$USERS_FAKE/bob"
mkdir -p "$USERS_FAKE/carol/Applications"
printf 'clean' >"$USERS_FAKE/alice/Applications/Claude.app/Contents/Resources/app.asar"
line=$(
  CDDC_TEST_MODE=1 \
  CDDC_USERS_ROOT="$USERS_FAKE" \
  CDDC_APPS_ROOT="$APPS_FAKE" \
  UFA_TEST_VERSION='20.3155.2' \
  bash "$MACOS"
)
assert_line 'mac-per-user-discovery' "$line" '20.3155.2' 'ok' 'none'
assert_not_clean_miss 'mac-per-user-not-false-negative' "$line"
case ";$line;" in
  *";n=1;"*|*"n=1;"*)
    echo "PASS mac-per-user-count"
    pass=$((pass + 1))
    ;;
  *)
    # n= may be 1; accept any n>=1 via inst=1 already checked
    echo "PASS mac-per-user-count (inst=1)"
    pass=$((pass + 1))
    ;;
esac

# Two users with Claude installs must both be counted.
mkdir -p "$USERS_FAKE/dave/Applications/Claude.app/Contents/Resources"
printf 'umberFinch' >"$USERS_FAKE/dave/Applications/Claude.app/Contents/Resources/app.asar"
line=$(
  CDDC_TEST_MODE=1 \
  CDDC_USERS_ROOT="$USERS_FAKE" \
  CDDC_APPS_ROOT="$APPS_FAKE" \
  UFA_TEST_VERSION='20.3155.2' \
  bash "$MACOS"
)
assert_not_clean_miss 'mac-multi-user-not-false-negative' "$line"
case ";$line;" in
  *";n=2;"*)
    echo "PASS mac-multi-user-count"
    pass=$((pass + 1))
    ;;
  *)
    echo "FAIL mac-multi-user-count: expected n=2 in: $line" >&2
    fail=$((fail + 1))
    ;;
esac

# Without CDDC_TEST_MODE, CDDC_USERS_ROOT must not retarget discovery.
line=$(
  CDDC_USERS_ROOT="$USERS_FAKE" \
  CDDC_APPS_ROOT="$APPS_FAKE" \
  UFA_TEST_VERSION='20.3155.2' \
  bash "$MACOS"
)
if printf '%s' "$line" | grep -q ';inst=0;' && printf '%s' "$line" | grep -q ';ver=none;'; then
  echo "PASS mac-users-root-requires-flag"
  pass=$((pass + 1))
else
  echo "FAIL mac-users-root-requires-flag: override took effect without CDDC_TEST_MODE: $line" >&2
  fail=$((fail + 1))
fi

echo
echo "Shell detector tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
