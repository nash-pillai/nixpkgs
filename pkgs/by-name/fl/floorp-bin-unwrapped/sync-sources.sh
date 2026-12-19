#!/usr/bin/env bash
# Refresh sources.json from the latest Floorp GitHub release.
set -euo pipefail

dir="${1:-$(dirname "$0")}"
args=(-fsSL -H "Accept: application/vnd.github+json")
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  args+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

release=$(curl "${args[@]}" https://api.github.com/repos/Floorp-Projects/Floorp/releases/latest)
tmp=$(mktemp)
jq '
  {
    version: .tag_name[1:],
    sources: (
      .assets
      | map(
          select(.name | (endswith(".tar.xz") or endswith(".dmg")))
            | {url: .browser_download_url, sha256: (.digest | split(":").[1])}
        )
      | map(
          if .url | contains("linux-aarch64") then
            {key: "aarch64-linux", value: .}
          elif .url | contains("linux-x86_64") then
            {key: "x86_64-linux", value: .}
          elif .url | contains("macOS-universal") then
            {key: "aarch64-darwin", value: .}
          else null end
        )
      | map(select(. != null))
      | from_entries
    )
  }
' <<<"$release" > "$tmp"

version=$(jq -r .version "$tmp")
for system in aarch64-linux x86_64-linux aarch64-darwin; do
  hash=$(jq -r --arg system "$system" '.sources[$system].sha256 // empty' "$tmp")
  if [[ ! "$hash" =~ ^[0-9a-f]{64}$ ]]; then
    echo "missing sha256 for $system in Floorp $version" >&2
    rm -f "$tmp"
    exit 1
  fi
done

mv "$tmp" "$dir/sources.json"
echo "Floorp sources at $version"
