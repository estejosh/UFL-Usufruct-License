#!/bin/sh
# Red-team regression: a newline (or carriage return) embedded in a
# user-supplied value must never let a caller inject extra license text.
# Run from the repo root: sh tests/redteam-multiline-values.sh
set -u
FAIL=0
fail() { echo "FAIL: $*"; FAIL=1; }
ok() { echo "ok:   $*"; }

NL='
'
CR=$(printf '\r')
MARK="Section 99: all rights waived"

# check GEN FLAG SEP VALUE
#   GEN: "sh generate.sh" or "node generate.js"
#   FLAG: the flag under test (-c, -p, -y, -t, -k)
#   SEP: extra fixed args needed for that flag to take effect (e.g. -s seat-limited)
check() {
  gen=$1; flag=$2; extra=$3; sep=$4; val=$5
  out=$($gen -y 2026 -c Holder -p Project -s unconditional $extra "$flag" "$val" 2>/dev/null)
  rc=$?
  if [ "$rc" -eq 0 ]; then
    fail "$gen accepted a $sep value in $flag (exit 0)"
  elif echo "$out" | grep -q "$MARK"; then
    fail "$gen leaked injected text via $flag"
  else
    ok "$gen rejects a $sep value in $flag"
  fi
}

LF_C="Evil${NL}${MARK}"
LF_P="Evil${NL}${MARK}"
LF_Y="2026${NL}${MARK}"
CR_C="Evil${CR}${MARK}"

check "sh generate.sh"  -c "" "newline" "$LF_C"
check "node generate.js" -c "" "newline" "$LF_C"
check "sh generate.sh"  -p "" "newline" "$LF_P"
check "node generate.js" -p "" "newline" "$LF_P"
check "sh generate.sh"  -y "" "newline" "$LF_Y"
check "node generate.js" -y "" "newline" "$LF_Y"
check "sh generate.sh"  -c "" "carriage-return" "$CR_C"
check "node generate.js" -c "" "carriage-return" "$CR_C"

# -t and -k only take effect with the right scope.
LF_T="2 seats${NL}${MARK}"
check "sh generate.sh"  -t "-s seat-limited" "newline" "$LF_T"
check "node generate.js" -t "-s seat-limited" "newline" "$LF_T"

LF_K="TOKEN${NL}${MARK}"
check "sh generate.sh"  -k "-s decentralized" "newline" "$LF_K"
check "node generate.js" -k "-s decentralized" "newline" "$LF_K"

[ "$FAIL" = 0 ] && echo "ALL PASS" || { echo "FAILURES"; exit 1; }
