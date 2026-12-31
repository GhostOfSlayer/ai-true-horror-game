#!/bin/bash
# Η έκδοση ολόκληρη: APK, zip για Windows και φάκελος web. Δεν δημοσιεύει τίποτα και δεν αγγίζει το docs/play ούτε το download.
# tools/build_release.sh <φάκελος εξόδου> <keystore> <αρχείο κωδικού, γραμμή «password: …»>
# Θέλει godot με templates, 7z, apksigner, zipalign.
set -e; here=$(cd "$(dirname "$0")/.." && pwd); out=$(realpath -m "$1"); key=$(realpath "$2"); pass=$(realpath "$3")
w=$(mktemp -d); mkdir -p "$out"; cp -r "$here" "$w/game"; cd "$w/game"; rm -rf build; mkdir -p build/web
sed -i 's/^package\/signed=true/package\/signed=false/' export_presets.cfg
ex() { godot --headless --path . "$@" > "$w/log" 2>&1 || { tail -20 "$w/log"; exit 1; }; }
ex --export-release Web build/web/index.html; ex --export-pack WebMobile build/mobile.pck; python3 tools/pack_web.py build/web build/mobile.pck; rm -f build/version.json
ex --export-release Windows build/Syndromitis.exe; ex --export-release Android build/u.apk
rm -rf "$out/web"; rm -f build/web/*.import; cp -r build/web "$out/web"; (cd build && rm -f "$out/syndromitis-windows.zip" && 7z a -tzip -mx=5 "$out/syndromitis-windows.zip" Syndromitis.exe > /dev/null)
python3 tools/pack_apk.py build/u.apk build/p.apk build/tmp; python3 tools/align_apk.py build/p.apk build/a.apk; zipalign -c 4 build/a.apk
apksigner sign --ks "$key" --ks-pass "file:"<(sed -n 's/^password: *//p' "$pass") --out "$out/syndromitis.apk" build/a.apk; apksigner verify "$out/syndromitis.apk" && echo "υπογραφή εντάξει"
rm -f "$out"/*.idsig; ls -la "$out" "$out/web"; echo "$w"
