#!/usr/bin/env bash
#
# Self-check for scripts/check-privacy-info.py, the guard that keeps the App
# Privacy (nutrition label) declaration consistent across iOS uploads (AUT-330).
# Faults surface at App Store Connect upload time after a signed archive, so a
# clean tree must exit 0 and each expected fault must be caught.
#
# Cases:
#   pass  untouched copy of the repo PrivacyInfo.xcprivacy
#   pass  repo checkout itself (clean main must exit 0)
#   fail  NSPrivacyTracking flipped to true
#   fail  a collected data type deleted
#   fail  a collected data type unlinked (Linked=false)
#   fail  an accessed API type deleted
#   fail  a required reason code deleted
#
# Run: bash scripts/check-privacy-info.test.sh
# Requires: bash, python3.
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$DIR/.." && pwd)"
CHECK="$DIR/check-privacy-info.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

check() {
  local expect="$1" label="$2" want="$3" mutation="${4:-}"
  local root="$TMP/$(echo "$label" | tr -c 'a-zA-Z0-9' '_')"
  mkdir -p "$root/ios/Runner"
  cp "$REPO/ios/Runner/PrivacyInfo.xcprivacy" "$root/ios/Runner/PrivacyInfo.xcprivacy"
  if [[ -n "$mutation" ]]; then
    (cd "$root" && python3 -c "$mutation") || {
      fail=$((fail + 1)); echo "FAIL [$label]: the mutation itself failed"; return; }
  fi
  local out got
  if out="$(cd "$root" && python3 "$CHECK" 2>&1)"; then got=pass; else got=fail; fi
  if [[ "$got" != "$expect" ]]; then
    fail=$((fail + 1)); echo "FAIL [$label]: expected $expect, got $got"; echo "$out" | sed 's/^/    /'
    return
  fi
  if [[ "$want" != "-" && "$out" != *"$want"* ]]; then
    fail=$((fail + 1)); echo "FAIL [$label]: exit status right, but the report never mentioned '$want'"; echo "$out" | sed 's/^/    /'
    return
  fi
  pass=$((pass + 1))
}

mutate() {
  cat <<PY
import plistlib
p = "ios/Runner/PrivacyInfo.xcprivacy"
d = plistlib.load(open(p, "rb"))
$3
plistlib.dump(d, open(p, "wb"))
PY
}

check pass "untouched copy of the repo PrivacyInfo.xcprivacy" -

check fail "tracking flipped to true" "NSPrivacyTracking must be false" \
  "$(mutate x x 'd["NSPrivacyTracking"] = True')"

check fail "tracking domains non-empty" "NSPrivacyTrackingDomains must be empty" \
  "$(mutate x x 'd["NSPrivacyTrackingDomains"] = ["example.com"]')"

check fail "user content deleted" "missing collected data type: NSPrivacyCollectedDataTypeUserContent" \
  "$(mutate x x 'd["NSPrivacyCollectedDataTypes"] = [t for t in d.get("NSPrivacyCollectedDataTypes", []) if t.get("NSPrivacyCollectedDataType") != "NSPrivacyCollectedDataTypeUserContent"]')"

check fail "user content unlinked" "NSPrivacyCollectedDataTypeUserContent must be linked" \
  "$(mutate x x '[t.update({"NSPrivacyCollectedDataTypeLinked": False}) for t in d.get("NSPrivacyCollectedDataTypes", []) if t.get("NSPrivacyCollectedDataType") == "NSPrivacyCollectedDataTypeUserContent"]')"

check fail "file timestamp API type deleted" "missing accessed API type: NSPrivacyAccessedAPICategoryFileTimestamp" \
  "$(mutate x x 'd["NSPrivacyAccessedAPITypes"] = [t for t in d.get("NSPrivacyAccessedAPITypes", []) if t.get("NSPrivacyAccessedAPIType") != "NSPrivacyAccessedAPICategoryFileTimestamp"]')"

check fail "system boot reason deleted" "NSPrivacyAccessedAPICategorySystemBootTime missing reason codes" \
  "$(mutate x x '[t.update({"NSPrivacyAccessedAPITypeReasons": []}) for t in d.get("NSPrivacyAccessedAPITypes", []) if t.get("NSPrivacyAccessedAPIType") == "NSPrivacyAccessedAPICategorySystemBootTime"]')"

# The repo checkout itself: "still exits 0 on a clean main."
if (cd "$REPO" && python3 scripts/check-privacy-info.py >/dev/null 2>&1); then
  pass=$((pass + 1))
else
  fail=$((fail + 1))
  echo "FAIL [repo checkout]: the guard did not pass on the tree as checked out"
fi

echo "check-privacy-info: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]