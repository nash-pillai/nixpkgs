#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq

set -euo pipefail

dirname="$(dirname "$0")"
currentVersion=$(nix eval --raw -f . zen-browser-unwrapped.version)

release=$(curl -fsSL "https://api.github.com/repos/zen-browser/desktop/releases/latest")
latestTag=$(jq -r ".tag_name" <<<"$release")
latestVersion="${latestTag#v}"

if [[ "$currentVersion" == "$latestVersion" ]]; then
  echo "Zen Browser is up-to-date: ${currentVersion}"
  exit 0
fi

exec "$(dirname "$0")/sync-sources.sh" "$dirname"
