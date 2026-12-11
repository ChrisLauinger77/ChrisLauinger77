#!/usr/bin/env bash

set -euo pipefail

SHIELD_IP="192.168.22.47"
SHIELD_PORT="5555"
DEVICE="${SHIELD_IP}:${SHIELD_PORT}"
REPO="MoazSalem/litefin"
ARCH="arm"

# Check required commands
for cmd in adb curl jq dpkg sha256sum; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 1
    fi
done

# Connect to NVIDIA Shield
echo "Connecting to NVIDIA Shield ..."
adb connect "$DEVICE"

ADB=(adb -s "$DEVICE")

if [[ $("${ADB[@]}" get-state 2>/dev/null) != "device" ]]; then
    echo "Error: Unable to connect to NVIDIA Shield." >&2
    exit 1
fi

# Verify device manufacturer
MANUFACTURER=$("${ADB[@]}" shell getprop ro.product.manufacturer |
    tr -d '\r')

if [[ "${MANUFACTURER,,}" != "nvidia" ]]; then
    echo "Error: Connected device is not an NVIDIA Shield." >&2
    exit 1
fi

# Verify device architecture
ABI=$("${ADB[@]}" shell getprop ro.product.cpu.abi |
    tr -d '\r')

if [[ "$ABI" != "armeabi-v7a" ]]; then
    echo "Error: Unexpected device architecture: $ABI" >&2
    exit 1
fi

# Detect installed Litefin package
PACKAGES=$("${ADB[@]}" shell pm list packages | tr -d '\r')

PACKAGE=$(sed -n 's/^package://p' <<< "$PACKAGES" |
    grep -i litefin || true)

if [[ -z "$PACKAGE" ]]; then
    echo "Error: Litefin is not installed." >&2
    exit 1
fi

if [[ "$PACKAGE" == *$'\n'* ]]; then
    echo "Error: Multiple Litefin packages found." >&2
    exit 1
fi

# Detect installed version
PACKAGE_INFO=$("${ADB[@]}" shell dumpsys package "$PACKAGE" |
    tr -d '\r')

INSTALLED=$(sed -n \
    's/^[[:space:]]*versionName=//p' <<< "$PACKAGE_INFO" |
    sed -n '1p')

if [[ -z "$INSTALLED" ]]; then
    echo "Error: Unable to detect installed version." >&2
    exit 1
fi

# Fetch latest stable release from GitHub
echo "Checking for updates ..."

RELEASE=$(curl -fsSL \
    --connect-timeout 10 \
    --retry 3 \
    "https://api.github.com/repos/${REPO}/releases/latest")

LATEST=$(jq -er '.tag_name' <<< "$RELEASE")

INSTALLED="${INSTALLED#v}"
LATEST="${LATEST#v}"

echo "Installed version: $INSTALLED"
echo "Latest version:    $LATEST"

# Compare installed and available versions
if dpkg --compare-versions "$INSTALLED" ge "$LATEST"; then
    echo "Litefin is already up to date."
    exit 0
fi

# Find the matching Android APK
ASSET=$(jq -er --arg suffix "-Android-${ARCH}.apk" \
    '.assets[] | select(.name | endswith($suffix))' \
    <<< "$RELEASE")

URL=$(jq -er '.browser_download_url' <<< "$ASSET")
FILENAME=$(jq -er '.name' <<< "$ASSET")
DIGEST=$(jq -r '.digest // empty' <<< "$ASSET")

# Create temporary directory
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

APK="$WORK_DIR/$FILENAME"

# Download APK
echo "Downloading $FILENAME ..."

curl -fL \
    --connect-timeout 10 \
    --retry 3 \
    --progress-bar \
    "$URL" \
    -o "$APK"

# Verify SHA256 checksum
if [[ "$DIGEST" == sha256:* ]]; then
    echo "Verifying SHA256 checksum ..."

    printf '%s  %s\n' "${DIGEST#sha256:}" "$APK" |
        sha256sum --check
else
    echo "Warning: No SHA256 checksum available."
fi

# Install update while preserving application data
echo "Installing Litefin $LATEST ..."

"${ADB[@]}" install -r "$APK"

# Verify installed version after update
PACKAGE_INFO=$("${ADB[@]}" shell dumpsys package "$PACKAGE" |
    tr -d '\r')

UPDATED=$(sed -n \
    's/^[[:space:]]*versionName=//p' <<< "$PACKAGE_INFO" |
    sed -n '1p')

UPDATED="${UPDATED#v}"

if [[ "$UPDATED" != "$LATEST" ]]; then
    echo "Error: Version verification failed." >&2
    exit 1
fi

echo "Litefin successfully updated to $UPDATED."
