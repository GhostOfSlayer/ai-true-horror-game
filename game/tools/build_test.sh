#!/bin/bash
# Δοκιμαστικό APK και exe με τα κεφάλαια 1-5, δίπλα στο κανονικό παιχνίδι: άλλο πακέτο και άλλος φάκελος αποθήκευσης.
# tools/build_test.sh <φάκελος εξόδου> <keystore> <αρχείο κωδικού> <έκδοση, π.χ. "4.0 δοκιμή 1"> [όνομα πακέτου, π.χ. film: μπαίνει δίπλα και στην προηγούμενη δοκιμή]
# 6ο όρισμα: chapters για ολόκληρο το παιχνίδι με όλα τα κεφάλαια ανοιχτά (αλλιώς part5).
# Αρχείο κωδικού: γραμμή «password: …». Θέλει godot με templates, 7z, apksigner, zipalign. Δεν αλλάζει τίποτα στο repo.
set -e; here=$(cd "$(dirname "$0")/.." && pwd); out=$(realpath -m "$1"); key=$(realpath "$2"); pass=$(realpath "$3"); ver=$4; pk=${5:-test}; ft=${6:-part5}
w=$(mktemp -d); mkdir -p "$out"; cp -r "$here" "$w/game"; cd "$w/game"; mkdir -p build
python3 - "$ver" "$pk" "$ft" <<'P'
import sys,re
v=sys.argv[1]; pk=sys.argv[2]; ft=sys.argv[3]
def sub(f,L):
    s=open(f,encoding='utf-8').read()
    for a,b in L: s,n=re.subn(a,b,s,flags=re.M); assert n,(f,a)
    open(f,'w',encoding='utf-8').write(s)
sub('scripts/app.gd',[(r'^const VERSION := .*',f'const VERSION := "{v}"'),(r'^const CODE := (\d+)',lambda m:f'const CODE := {int(m[1])+1}')])
sub('project.godot',[(r'^config/icon=',lambda m:'config/use_custom_user_dir=true\nconfig/custom_user_dir_name="Syndromitis'+pk.capitalize()+'"\nconfig/icon=')])
sub('export_presets.cfg',[(r'^runnable=true','runnable=true\ncustom_features="'+ft+'"'),(r'^package/unique_name=.*',f'package/unique_name="com.ghostofslayer.syndromitis.{pk}"'),
 (r'^package/name=.*','package/name="Συνδρομητής δοκιμή"'),(r'^version/name=.*',f'version/name="{v}"'),(r'^package/signed=true','package/signed=false')])
P
godot --headless --path . --export-release Windows build/Syndromitis.exe > "$w/win.log" 2>&1 & a=$!
wait $a || { tail -20 "$w/win.log"; exit 1; }
godot --headless --path . --export-release Android build/u.apk > "$w/and.log" 2>&1 || { tail -20 "$w/and.log"; exit 1; }
(cd build && 7z a -tzip -mx=5 "$out/Syndromitis-test-windows.zip" Syndromitis.exe > /dev/null) & z=$!
python3 tools/pack_apk.py build/u.apk build/p.apk build/tmp; python3 tools/align_apk.py build/p.apk build/a.apk
zipalign -c 4 build/a.apk; apksigner sign --ks "$key" --ks-pass "file:"<(sed -n 's/^password: *//p' "$pass") --out "$out/Syndromitis-test.apk" build/a.apk; wait $z
apksigner verify "$out/Syndromitis-test.apk" && echo "υπογραφή εντάξει"; rm -f "$out"/*.idsig; ls -la "$out"; echo "$w"
