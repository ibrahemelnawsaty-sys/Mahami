#!/usr/bin/env python3
"""Print the UDID of an available iPhone simulator running iOS 17 or later.

Reads `xcrun simctl list devices available --json` on standard input.
Prefers the newest iOS runtime, then a plain "Pro" model.
"""
import json
import re
import sys

MINIMUM_IOS = (17, 0)

devices = json.load(sys.stdin)["devices"]
best = None
for runtime, entries in devices.items():
    match = re.search(r"SimRuntime\.iOS-(\d+)-(\d+)", runtime)
    if match is None:
        continue
    version = (int(match.group(1)), int(match.group(2)))
    if version < MINIMUM_IOS:
        continue
    for entry in entries:
        name = entry.get("name", "")
        if not name.startswith("iPhone") or entry.get("isAvailable") is False:
            continue
        is_plain_pro = name.endswith("Pro")
        rank = (version, is_plain_pro, name)
        if best is None or rank > best[0]:
            best = (rank, entry["udid"])

if best is None:
    sys.exit("error: no available iPhone simulator with iOS 17 or later")

print(best[1])
