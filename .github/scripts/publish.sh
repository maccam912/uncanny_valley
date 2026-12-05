#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob
failed=0
for directory in releases/*; do
    apk="$directory/UncannyValley.apk"
    if [[ ! -s "$apk" ]] || ! (cd "$directory" && sha256sum --strict --check SHA256SUMS.txt); then
        echo "::error::Missing APK or checksum mismatch in $directory"
        failed=1
        continue
    fi
    { read -r version; read -r code; read -r commit; } < "$directory/VERSION"
    tag="v$version"
    title="Uncanny Valley $version"
    notes="Android build $version (version code $code) of commit $commit.

Install UncannyValley.apk on an Android phone (allow installs from unknown sources). Each build upgrades the last one in place.

This game contains horror, disturbing imagery and psychological themes. It isn't meant for children."
    if gh release view "$tag" >/dev/null 2>&1; then
        echo "Release $tag already exists"
        continue
    fi
    gh release create "$tag" --target "$commit" --title "$title" --notes "$notes" --latest=false \
        "$apk" "$directory/SHA256SUMS.txt"
done
exit "$failed"
