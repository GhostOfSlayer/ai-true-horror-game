#!/bin/sh
# Κατεβάζει τα αρχεία του MakeHuman (CC0) που θέλει το make_people.py. Χρήση: sh fetch.sh [φάκελος, αλλιώς /tmp/mh]
# Το Blender μπαίνει με: pip install bpy scikit-image fast-simplification pillow
set -e
D=${1:-/tmp/mh}; mkdir -p "$D/x" "$D/n_makehuman-data-0.0.2"; cd "$D"
npm pack makehuman-data@0.0.2 >/dev/null; tar xzf makehuman-data-0.0.2.tgz -C n_makehuman-data-0.0.2
pip download --no-deps makehuman==1.3.2 -d . >/dev/null; unzip -qo makehuman-1.3.2-*.whl -d x
echo "MH=$D"
