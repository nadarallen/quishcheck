#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <apk> <sha256file>" >&2
  exit 2
fi

APK_FILE="$1"
SHA_FILE="$2"

EXPECTED_HASH=$(awk 'NR==1 {print $1}' "$SHA_FILE")
ACTUAL_HASH=$(sha256sum "$APK_FILE" | awk '{print $1}')

if [ "$EXPECTED_HASH" != "$ACTUAL_HASH" ]; then
  echo "SHA-256 mismatch: expected $EXPECTED_HASH, got $ACTUAL_HASH" >&2
  exit 1
fi

echo "SHA-256 OK: $ACTUAL_HASH"

APKSIGNER=$(command -v apksigner || true)
if [ -z "$APKSIGNER" ] && [ -n "${ANDROID_HOME:-}" ]; then
  APKSIGNER=$(find "$ANDROID_HOME/build-tools" -maxdepth 2 -name apksigner 2>/dev/null | sort -V | tail -n1 || true)
fi

if [ -z "$APKSIGNER" ]; then
  echo "apksigner not found in PATH or \$ANDROID_HOME/build-tools" >&2
  exit 3
fi

"$APKSIGNER" verify --print-certs "$APK_FILE"
