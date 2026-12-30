#!/usr/bin/env bash
# Builds a small debug APK: exports with Godot, then zips the textures, which
# Godot stores uncompressed. Lossless: no game file or project setting changes.
#
# Usage:  tools/build_small_apk.sh [output.apk]    (default: build/hill-climb-small.apk)
# Needs:  godot + matching Android export templates, python3, Android build-tools,
#         and the "Android" preset in export_presets.cfg.
# Optional env: GODOT, ANDROID_HOME, DEBUG_KEYSTORE
set -euo pipefail

OUT="$(realpath -m "${1:-$(dirname "$0")/../build/hill-climb-small.apk}")"
cd "$(dirname "$0")/.."
die() { echo "ERROR: $*" >&2; exit 1; }

GODOT="${GODOT:-godot}"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
BT="$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1)" || true
[ -n "$BT" ] || die "Android build-tools not found in $SDK"
command -v "$GODOT" >/dev/null || die "Godot not found"

KEY="${DEBUG_KEYSTORE:-}"
if [ -z "$KEY" ]; then
  for k in "$HOME/.local/share/godot/keystores/debug.keystore" "$HOME/.android/debug.keystore"; do
    if [ -f "$k" ]; then KEY="$k"; break; fi
  done
fi
[ -f "$KEY" ] || die "debug keystore not found (set DEBUG_KEYSTORE)"

mkdir -p build "$(dirname "$OUT")"
TMP="$(mktemp -d "$PWD/build/.small-apk.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

echo "[1/4] Exporting from Godot..."
"$GODOT" --headless --path . --export-debug Android "$TMP/full.apk" >"$TMP/export.log" 2>&1 \
  || { tail -30 "$TMP/export.log" >&2; die "Godot export failed"; }
[ -s "$TMP/full.apk" ] || { tail -30 "$TMP/export.log" >&2; die "Godot made no APK"; }

echo "[2/4] Compressing textures..."
python3 -I - "$TMP/full.apk" "$TMP/packed.apk" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as src, zipfile.ZipFile(sys.argv[2], "w") as dst:
    for e in src.infolist():
        n = zipfile.ZipInfo(e.filename, e.date_time)
        n.external_attr = e.external_attr
        # Only textures/scenes: Android needs some other files left uncompressed.
        n.compress_type = zipfile.ZIP_DEFLATED if e.filename.endswith((".ctex", ".scn")) else e.compress_type
        dst.writestr(n, src.read(e), compresslevel=6)
PY

echo "[3/4] Aligning and signing..."
"$BT/zipalign" -f -P 16 4 "$TMP/packed.apk" "$TMP/aligned.apk"
"$BT/apksigner" sign --ks "$KEY" --ks-pass pass:android --ks-key-alias androiddebugkey \
  --v4-signing-enabled false --out "$TMP/final.apk" "$TMP/aligned.apk"

echo "[4/4] Checking..."
"$BT/apksigner" verify "$TMP/final.apk" >/dev/null || die "signature check failed"
python3 -I - "$TMP/full.apk" "$TMP/final.apk" <<'PY'
import sys, zipfile
def contents(path):
    with zipfile.ZipFile(path) as z:
        return {e.filename: (e.CRC, e.file_size) for e in z.infolist() if not e.filename.startswith("META-INF/")}
if contents(sys.argv[1]) != contents(sys.argv[2]):
    sys.exit("ERROR: files differ from the Godot export")
with zipfile.ZipFile(sys.argv[2]) as z:
    if z.testzip():
        sys.exit("ERROR: APK is corrupt")
PY

echo "Godot export: $(du -m "$TMP/full.apk" | cut -f1) MiB"
mv -f "$TMP/final.apk" "$OUT"
echo "Small APK:    $(du -m "$OUT" | cut -f1) MiB  ->  $OUT"
