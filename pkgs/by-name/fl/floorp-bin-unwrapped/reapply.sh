#!/usr/bin/env bash
# Re-apply the floorp-bin wiring after resetting this branch onto nixos-unstable.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

python3 - <<'PY'
from pathlib import Path

aliases = Path("pkgs/top-level/aliases.nix")
kept = []
for line in aliases.read_text().splitlines(keepends=True):
    if line.startswith("  floorp-bin = ") or line.startswith("  floorp-bin-unwrapped = "):
        continue
    kept.append(line)
aliases.write_text("".join(kept))

all_packages = Path("pkgs/top-level/all-packages.nix")
body = all_packages.read_text()
marker = "floorp-bin = wrapFirefox floorp-bin-unwrapped"
if marker not in body:
    needle = """  inherit
    ({
      freeoffice = callPackage ../applications/office/softmaker/freeoffice.nix { };
"""
    insert = """  floorp-bin = wrapFirefox floorp-bin-unwrapped {
    pname = "floorp-bin";
  };

"""
    if needle not in body:
        raise SystemExit("could not find the freeoffice anchor in pkgs/top-level/all-packages.nix")
    all_packages.write_text(body.replace(needle, insert + needle, 1))
PY
