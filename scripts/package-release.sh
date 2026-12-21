#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
version=$(tr -d '[:space:]' < "$project_root/VERSION")
if [ "${BOOX_SEND_DEV:-0}" = 1 ]; then
    echo "Cannot package a test app as a release." >&2
    exit 1
fi
release_root="${BOOX_SEND_RELEASE_ROOT:-$project_root/build/release}"
package_root="$release_root/BOOX-Send-$version-macOS"

BOOX_SEND_ARCHS="${BOOX_SEND_ARCHS:-arm64 x86_64}" \
    "$project_root/scripts/build-macos.sh" "$release_root"

rm -rf "$package_root"
mkdir -p "$package_root"
ditto "$release_root/BOOX Send.app" "$package_root/BOOX Send.app"
ditto "$project_root/macos/QuickAction/Send to BOOX.workflow" "$package_root/Send to BOOX.workflow"
cp "$project_root/packaging/Install.command" "$package_root/Install.command"
cp "$project_root/packaging/Uninstall.command" "$package_root/Uninstall.command"
cp "$project_root/LICENSE" "$package_root/LICENSE"
chmod 755 "$package_root/Install.command" "$package_root/Uninstall.command"

archive="$release_root/BOOX-Send-$version-macOS-universal.zip"
rm -f "$archive"
ditto -c -k --sequesterRsrc --keepParent "$package_root" "$archive"
echo "Release package ready: $archive"

# Atoll users only need the app with its embedded macOS Share extension.
# Keep the existing universal installer archive for Finder and in-app updates.
standalone="$release_root/BOOX-Send-$version-macOS-Atoll.zip"
rm -f "$standalone"
ditto -c -k --norsrc --keepParent "$release_root/BOOX Send.app" "$standalone"
echo "App-only package ready: $standalone"
