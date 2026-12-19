#!/usr/bin/env bash
# Re-apply the zen-browser wiring after resetting this branch onto nixos-unstable.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

python3 - <<'PY'
from pathlib import Path

all_packages = Path("pkgs/top-level/all-packages.nix")
body = all_packages.read_text()
marker = "zen-browser = wrapFirefox zen-browser-unwrapped"
if marker not in body:
    needle = """  inherit
    ({
      freeoffice = callPackage ../applications/office/softmaker/freeoffice.nix { };
"""
    insert = """  zen-browser = wrapFirefox zen-browser-unwrapped {
    pname = "zen-browser";
  };

"""
    if needle not in body:
        raise SystemExit("could not find the freeoffice anchor in pkgs/top-level/all-packages.nix")
    all_packages.write_text(body.replace(needle, insert + needle, 1))
PY
