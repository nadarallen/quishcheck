#!/usr/bin/env bash
set -euo pipefail

# Capture screenshots and a demo GIF from a running Android emulator or phone
# with quishcheck installed. Requires adb and ffmpeg.
# Uses synthetic links only via the Android SEND share intent.

OUT_DIR="docs/media"
PKG="io.github.nadarallen.quishcheck"
TMP_MP4="/tmp/quishcheck_demo.mp4"
TMP_PALETTE="/tmp/quishcheck_palette.png"

mkdir -p "$OUT_DIR"

echo "Checking connected device..."
adb get-state >/dev/null

# 1. Home screen
adb shell am force-stop "$PKG"
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 2
adb exec-out screencap -p > "$OUT_DIR/home.png"

# 2. Dangerous URL verdict via SEND intent (synthetic host)
adb shell am start -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "https://pay-verify@login-verify.example/claim" >/dev/null
sleep 2
adb exec-out screencap -p > "$OUT_DIR/verdict-url.png"

# 3. UPI amount-prefill verdict via SEND intent (synthetic VPA)
adb shell am start -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "upi://pay?pa=refund-desk@ybl&pn=Refund&am=1999" >/dev/null
sleep 2
adb exec-out screencap -p > "$OUT_DIR/verdict-upi.png"

# 4. Record a short 20-second demo clip on the device
echo "Recording 20s demo video on device..."
adb shell screenrecord --time-limit 20 /sdcard/quishcheck_demo.mp4 &
REC_PID=$!
sleep 2
adb shell am start -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "https://pay-verify@login-verify.example/claim" >/dev/null
sleep 4
adb shell am start -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "upi://pay?pa=refund-desk@ybl&pn=Refund&am=1999" >/dev/null
wait "$REC_PID"

adb pull /sdcard/quishcheck_demo.mp4 "$TMP_MP4" >/dev/null
adb shell rm -f /sdcard/quishcheck_demo.mp4

# Convert to GIF: 360 px wide, 12 fps, palette-optimized to stay <= 5 MB
ffmpeg -y -i "$TMP_MP4" -vf "fps=12,scale=360:-1:flags=lanczos,palettegen" "$TMP_PALETTE" >/dev/null 2>&1
ffmpeg -y -i "$TMP_MP4" -i "$TMP_PALETTE" \
  -lavfi "fps=12,scale=360:-1:flags=lanczos[x];[x][1:v]paletteuse" \
  "$OUT_DIR/demo.gif" >/dev/null 2>&1

rm -f "$TMP_MP4" "$TMP_PALETTE"
echo "Done. Media saved to $OUT_DIR/"
