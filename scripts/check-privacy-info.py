#!/usr/bin/env python3
"""Verify ios/Runner/PrivacyInfo.xcprivacy declares every data type this app
collects (AUT-330) with the correct linked-to-user flag and the required
API-access reasons, so App Store Connect's App Privacy nutrition labels are
accurate instead of empty/stale when a build is uploaded.

The file is the machine-readable source Apple reads to pre-fill the App Store
Privacy section (AUT-301.6) and the 5.1.1 declarations in review. A missing or
mis-flagged data type shows up at upload time, after the signed archive exists,
so this guard runs before the build.

Run: python3 scripts/check-privacy-info.py
Exit: 0 if the declaration is complete and internally consistent, 1 otherwise.
"""
import plistlib, sys

PRIVACY = "ios/Runner/PrivacyInfo.xcprivacy"

# Data types this app collects, all bound to the user's account (linked = true).
REQUIRED_COLLECTED = {
    "NSPrivacyCollectedDataTypeContactInfo",
    "NSPrivacyCollectedDataTypePreciseLocation",
    "NSPrivacyCollectedDataTypeUserContent",
    "NSPrivacyCollectedDataTypeUserID",
    "NSPrivacyCollectedDataTypePurchaseHistory",
}

# Required-reason API categories the app (via Flutter plugins) accesses.
REQUIRED_API_TYPES = {
    "NSPrivacyAccessedAPICategoryFileTimestamp",
    "NSPrivacyAccessedAPICategorySystemBootTime",
}

REQUIRED_REASONS = {
    "NSPrivacyAccessedAPICategoryFileTimestamp": {"0A2A.1", "C617.1"},
    "NSPrivacyAccessedAPICategorySystemBootTime": {"35F9.1"},
}


def fail(msg):
    print(f"FAIL: {msg}")
    return 1


def main():
    try:
        with open(PRIVACY, "rb") as fh:
            data = plistlib.load(fh)
    except Exception as exc:
        return fail(f"cannot parse {PRIVACY}: {exc}")

    problems = 0

    if data.get("NSPrivacyTracking") is not False:
        problems += fail("NSPrivacyTracking must be false (no third-party tracking)")
    elif data.get("NSPrivacyTrackingDomains"):
        problems += fail("NSPrivacyTrackingDomains must be empty when not tracking")
    else:
        print("ok: NSPrivacyTracking=false, tracking domains empty")

    collected = {
        item.get("NSPrivacyCollectedDataType"): item
        for item in data.get("NSPrivacyCollectedDataTypes", [])
        if isinstance(item, dict)
    }
    missing = REQUIRED_COLLECTED - collected.keys()
    if missing:
        for key in sorted(missing):
            problems += fail(f"missing collected data type: {key}")
    else:
        print(f"ok: all {len(REQUIRED_COLLECTED)} collected data types present")

    for key, item in collected.items():
        if key not in REQUIRED_COLLECTED:
            continue
        if item.get("NSPrivacyCollectedDataTypeLinked") is not True:
            problems += fail(f"{key} must be linked to user (Linked=true)")
        purposes = item.get("NSPrivacyCollectedDataTypePurposes")
        if not purposes:
            problems += fail(f"{key} missing NSPrivacyCollectedDataTypePurposes")
        else:
            print(f"ok: {key} linked to user, purposes={list(purposes)}")

    api = {
        item.get("NSPrivacyAccessedAPIType"): item
        for item in data.get("NSPrivacyAccessedAPITypes", [])
        if isinstance(item, dict)
    }
    missing_api = REQUIRED_API_TYPES - api.keys()
    if missing_api:
        for key in sorted(missing_api):
            problems += fail(f"missing accessed API type: {key}")
    else:
        print(f"ok: all {len(REQUIRED_API_TYPES)} API-access types present")

    for key, reasons in REQUIRED_REASONS.items():
        present = set(api.get(key, {}).get("NSPrivacyAccessedAPITypeReasons", []))
        if not reasons <= present:
            problems += fail(f"{key} missing reason codes {sorted(reasons - present)}")
        else:
            print(f"ok: {key} has required reason codes")

    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())