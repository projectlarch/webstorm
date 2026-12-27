#!/bin/sh
# Print the newest stable WebStorm version (no EAP or RC builds), e.g. 2026.3.2.
set -eu
curl -fsSL --retry 3 'https://data.services.jetbrains.com/products/releases?code=WS&latest=true&type=release' |
  python3 -c '
import json, re, sys
version = json.load(sys.stdin)["WS"][0]["version"]
if not re.fullmatch(r"\d+(\.\d+)+", version):
    sys.exit(f"unexpected WebStorm version: {version!r}")
print(version)'
