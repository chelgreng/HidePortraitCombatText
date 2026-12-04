#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
addon=HidePortraitCombatText
version=$(sed -n 's/^## Version: //p' "$addon.toc")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || {
    printf 'Invalid or missing TOC version: %s\n' "$version" >&2
    exit 1
}
if [[ ${GITHUB_REF_TYPE:-} == tag && ${GITHUB_REF_NAME:-} != "v$version" ]]; then
    printf 'Release tag must match TOC version: v%s\n' "$version" >&2
    exit 1
fi

archive="$PWD/dist/$addon-$version.zip"
staging=$(mktemp -d)
trap 'rm -rf -- "$staging"' EXIT
mkdir -p dist "$staging/$addon"
cp -- "$addon.toc" "$addon.lua" LICENSE "$staging/$addon/"
(
    cd -- "$staging"
    entries=("$addon/$addon.toc" "$addon/$addon.lua" "$addon/LICENSE")
    TZ=UTC touch -t 198001010000 "${entries[@]}"
    TZ=UTC zip -X -q "$staging/release.zip" "${entries[@]}"
    unzip -tq "$staging/release.zip"
)
mv -- "$staging/release.zip" "$archive"
printf '%s\n' "$archive"
