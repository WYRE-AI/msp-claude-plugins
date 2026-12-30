#!/bin/sh
# Fixture tests for the Linux and macOS Umber Finch detector scripts.
# Builds fake Claude installs in a temp dir and asserts UFA1 contract output.
# Run: sh scripts/tests/run-shell-detector-tests.sh
# (from this skill's scripts/ directory, or via the absolute path below)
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

WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

# --- Linux fixtures ---
make_linux_root() {
  name=$1
  ver=$2
  asar_body=$3
  root="$WORKDIR/linux-$name"
  mkdir -p "$root"
  # Intentionally allow the version file to contain whatever the case needs,
  # including invalid and multiline values.
  printf '%s' "$ver" >"$root/VERSION"
  printf '%s' "$asar_body" >"$root/app.asar"
  printf '%s' "$root"
}

run_linux() {
  root=$1
  UFA_TEST_ROOT="$root" sh "$LINUX"
}

# Valid version, asar with traces
root=$(make_linux_root valid '20.3155.2' 'prefix umberFinch 4002574122 suffix')
line=$(run_linux "$root")
assert_line 'linux-valid-with-traces' "$line" '20.3155.2' 'ok' 'asar,gate'

# Valid version, clean asar
root=$(make_linux_root clean '20.3155.2' 'no device check markers here')
line=$(run_linux "$root")
assert_line 'linux-valid-clean' "$line" '20.3155.2' 'ok' 'none'

# Invalid version characters
root=$(make_linux_root invalid '20.3155.2;rm -rf /' 'umberFinch')
line=$(run_linux "$root")
assert_line 'linux-invalid-version' "$line" 'invalid' 'partial'

# Multiline version must not pass as valid
root=$(make_linux_root multiline "$(printf '20.3155.2\nbad')" 'umberFinch')
line=$(run_linux "$root")
assert_line 'linux-multiline-version' "$line" 'invalid' 'partial'

# Bin + asar + gate sorted
root=$(make_linux_root alltraces '19.39161.4' 'sendUmberFinch 4002574122')
printf 'x' >"$root/umber-finch.bin"
line=$(run_linux "$root")
assert_line 'linux-sorted-traces' "$line" '19.39161.4' 'ok' 'asar,bin,gate'

# Failed asar read marks partial (unreadable file)
root=$(make_linux_root unread '20.3155.2' 'umberFinch')
chmod 000 "$root/app.asar" 2>/dev/null || true
if [ ! -r "$root/app.asar" ]; then
  line=$(run_linux "$root")
  assert_line 'linux-unread-asar-partial' "$line" '20.3155.2' 'partial'
else
  echo "SKIP linux-unread-asar-partial (cannot make file unreadable as current user)"
fi
chmod 644 "$root/app.asar" 2>/dev/null || true

# --- macOS-compatible fixtures (same shell script; UFA_TEST_APP + UFA_TEST_VERSION) ---
make_mac_app() {
  name=$1
  ver=$2
  asar_body=$3
  app="$WORKDIR/mac-$name/Claude.app"
  mkdir -p "$app/Contents/Resources"
  # plutil is optional; tests inject the version via UFA_TEST_VERSION.
  printf '%s' "$asar_body" >"$app/Contents/Resources/app.asar"
  printf '%s' "$app"
}

run_mac() {
  app=$1
  ver=$2
  UFA_TEST_APP="$app" UFA_TEST_VERSION="$ver" bash "$MACOS"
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

echo
echo "Shell detector tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
