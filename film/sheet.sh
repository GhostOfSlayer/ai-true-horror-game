#!/bin/sh
# sheet.sh <φάκελος> <έξοδος.jpg> [στήλες]: όλα τα καρέ σε μία εικόνα
n=$(ls $1/*.png | wc -l); c=${3:-2}; ffmpeg -loglevel error -y -pattern_type glob -i "$1/*.png" -vf "tile=${c}x$(( (n+c-1)/c )):padding=6" -frames:v 1 -q:v 3 $2
