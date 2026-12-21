#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
output_root=${1:-"$project_root/build/release"}
version=$(tr -d '[:space:]' < "$project_root/VERSION")
if ! printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-beta\.[1-9][0-9]*)?$'; then
    echo "Expected VERSION in X.Y.Z or X.Y.Z-beta.N format" >&2
    exit 1
fi
short_version=${version%-beta.*}
build_number=$short_version
if [ "$short_version" != "$version" ]; then
    build_number="${short_version}b${version##*.}"
fi
architectures=${BOOX_SEND_ARCHS:-$(uname -m)}
sdk_path=$(xcrun --sdk macosx --show-sdk-path)
app_name="BOOX Send"
bundle_id="com.aliumutaltas.BooxSend"
if [ "${BOOX_SEND_DEVICE_TEST:-0}" = 1 ] && [ "${BOOX_SEND_DEV:-0}" != 1 ]; then
    echo "Device tests require BOOX_SEND_DEV=1" >&2
    exit 1
fi
if [ "${BOOX_SEND_DEV:-0}" = 1 ]; then
    app_name="BOOX Send Dev"
    bundle_id="$bundle_id.Dev"
fi
temporary_root=$(mktemp -d "${TMPDIR:-/tmp}/boox-send-macos.XXXXXX")
stage_app="$temporary_root/$app_name.app"
plugin="$stage_app/Contents/PlugIns/BooxSendShare.appex"

cleanup() {
    rm -rf "$temporary_root"
}
trap cleanup EXIT HUP INT TERM

command -v xcrun >/dev/null 2>&1 || {
    echo "Error: Xcode Command Line Tools are required. Run 'xcode-select --install'." >&2
    exit 1
}

mkdir -p "$plugin/Contents/MacOS" "$plugin/Contents/Resources" "$stage_app/Contents/MacOS" "$stage_app/Contents/Helpers" "$stage_app/Contents/Resources"
cp "$project_root/macos/BooxSend/Info.plist" "$stage_app/Contents/Info.plist"
plutil -replace CFBundleExecutable -string BooxSend "$stage_app/Contents/Info.plist"
cp "$project_root/macos/BooxSendShare/Info.plist" "$plugin/Contents/Info.plist"
plutil -replace CFBundleExecutable -string BooxSendShare "$plugin/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string "$bundle_id.Share" "$plugin/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string "$bundle_id" "$stage_app/Contents/Info.plist"
plutil -replace LSMinimumSystemVersion -string "14.0" "$stage_app/Contents/Info.plist"
for bundle in "$stage_app" "$plugin"; do
    plist="$bundle/Contents/Info.plist"
    plutil -replace CFBundleName -string "$app_name" "$plist"
    plutil -replace CFBundleDisplayName -string "$app_name" "$plist"
    plutil -replace CFBundleShortVersionString -string "$short_version" "$plist"
    plutil -replace CFBundleVersion -string "${BOOX_SEND_BUILD_NUMBER:-$build_number}" "$plist"
    if [ "$short_version" != "$version" ]; then
        plutil -insert BooxSendBeta -string "${version##*.}" "$plist"
    fi
    cp "$project_root/macos/Shared/BooxSend.icns" "$bundle/Contents/Resources/"
done
if [ "${BOOX_SEND_DEV:-0}" = 1 ]; then
    plutil -remove CFBundleURLTypes "$stage_app/Contents/Info.plist"
    if [ "${BOOX_SEND_DEVICE_TEST:-0}" != 1 ]; then
        plutil -remove NSBluetoothAlwaysUsageDescription "$stage_app/Contents/Info.plist"
    fi
    plutil -insert CFBundleDocumentTypes.0.LSHandlerRank -string None "$stage_app/Contents/Info.plist"
fi

for architecture in $architectures; do
    case "$architecture" in
        arm64|x86_64) ;;
        *) echo "Error: unsupported architecture: $architecture" >&2; exit 1 ;;
    esac

    app_slice="$temporary_root/BooxSend-$architecture"
    helper_slice="$temporary_root/BooxSendQueue-$architecture"

    share_slice="$temporary_root/BooxSendShare-$architecture"
    xcrun swiftc -O -swift-version 5 -application-extension -parse-as-library \
        -target "$architecture-apple-macos14.0" -sdk "$sdk_path" -framework AppKit \
        -Xlinker -e -Xlinker _NSExtensionMain \
        "$project_root"/macos/BooxSendShare/*.swift -o "$share_slice"

    if [ "${BOOX_SEND_DEV:-0}" = 1 ]; then
        set -- "$project_root"/macos/Dev/*.swift
        if [ "${BOOX_SEND_DEVICE_TEST:-0}" = 1 ]; then
            set -- -D BOOX_DEVICE_TEST "$@"
        fi
    else
        set -- "$project_root"/macos/BooxSend/ConfigurationStore.swift \
            "$project_root"/macos/BooxSend/AppUpdater.swift \
            "$project_root"/macos/BooxSend/UpdateReceipt.swift \
            "$project_root"/macos/BooxSend/BooxSendApp.swift
    fi
    xcrun swiftc -O -swift-version 5 -D BOOX_LOCAL_ADHOC -parse-as-library \
        -target "$architecture-apple-macos14.0" -sdk "$sdk_path" \
        -framework AppKit -framework IOBluetooth -framework SwiftUI -framework UserNotifications \
        "$project_root"/macos/Shared/*.swift \
        "$project_root"/macos/BooxSend/RFCOMMConnection.swift \
        "$project_root"/macos/BooxSend/Transfer*.swift "$@" -o "$app_slice"
    if [ "${BOOX_SEND_DEV:-0}" != 1 ]; then
        xcrun swiftc -O -swift-version 5 -D BOOX_LOCAL_ADHOC \
            -target "$architecture-apple-macos14.0" -sdk "$sdk_path" -framework Foundation \
            "$project_root/macos/Shared/Constants.swift" \
            "$project_root/macos/Shared/SharedQueue.swift" \
            "$project_root/macos/BooxSendQueue/main.swift" -o "$helper_slice"
    fi
done

assemble() {
    target=$1
    shift
    if [ "$#" -eq 1 ]; then cp "$1" "$target"; else lipo -create "$@" -output "$target"; fi
    chmod 755 "$target"
}
assemble "$stage_app/Contents/MacOS/BooxSend" "$temporary_root"/BooxSend-*
assemble "$plugin/Contents/MacOS/BooxSendShare" "$temporary_root"/BooxSendShare-*

sign_identity=${MACOS_SIGN_IDENTITY:--}
sign() {
    if [ "$sign_identity" = "-" ]; then
        codesign --force --sign - "$@"
    else
        codesign --force --options runtime --timestamp --sign "$sign_identity" "$@"
    fi
}
if [ "${BOOX_SEND_DEV:-0}" != 1 ]; then
    assemble "$stage_app/Contents/Helpers/BooxSendQueue" "$temporary_root"/BooxSendQueue-*
    cp "$project_root/macos/Helpers/InstallUpdate.sh" "$stage_app/Contents/Resources/InstallUpdate.sh"
    sign "$stage_app/Contents/Helpers/BooxSendQueue"
fi
sign --entitlements "$project_root/macos/BooxSendShare/Share.entitlements" "$plugin"
sign "$stage_app"
codesign --verify --deep --strict "$stage_app"

mkdir -p "$output_root"
destination="$output_root/$app_name.app"
if [ -e "$destination" ]; then
    old_destination="$output_root/.$app_name.app.previous.$$"
    mv "$destination" "$old_destination"
    rm -rf "$old_destination"
fi
ditto "$stage_app" "$destination"

echo "Mac app ready: $destination"
