#!/usr/bin/env python3
"""Checks the update feed: every version is signed and in the right channel.
   scripts/check-appcast.py <appcast.xml>
X.Y.Z goes to everyone, X.Y.Z-suffix (1.16.0-beta1) only to the "beta" channel. Any other form
(1.16.0b1, "1.16.0 beta 1") is refused: it would be easy to take for a final version."""
import re, sys, xml.etree.ElementTree as ET

NS = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
FINAL, BETA = r"[0-9]+\.[0-9]+\.[0-9]+", r"[0-9]+\.[0-9]+\.[0-9]+-[0-9A-Za-z.]+"

errors = []
items = ET.parse(sys.argv[1]).getroot().findall("./channel/item")
for item in items:
    version, channel = item.findtext(NS + "shortVersionString") or "", item.findtext(NS + "channel")
    enclosure = item.find("enclosure")
    if enclosure is None or not enclosure.get(NS + "edSignature"):
        errors.append(f"{version}: not signed")
    if re.fullmatch(FINAL, version): expected = None
    elif re.fullmatch(BETA, version): expected = "beta"
    else:
        errors.append(f"{version!r}: not a version like 1.16.0 or 1.16.0-beta1")
        continue
    if channel != expected:
        errors.append(f"{version}: channel {channel or 'none (everyone)'}, expected {expected or 'none (everyone)'}")
print(f"{len(items)} update(s)")
if errors: sys.exit("\n".join(errors))
