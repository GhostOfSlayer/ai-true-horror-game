#!/bin/sh
# crop.sh <χ> <υ> <π> <υψ> <έξοδος.jpg> καρέ...: μεγεθυμένα κομμάτια δίπλα δίπλα
c="$3:$4:$1:$2"; o=$5; shift 5; i=""; f=""; k=0; for x in "$@"; do i="$i -i $x"; f="$f[$k]crop=$c,scale=iw*1.5:-1:flags=lanczos[a$k];"; k=$((k+1)); done
l=$(seq 0 $((k-1)) | sed 's/.*/[a&]/' | tr -d '\n'); [ $k -gt 1 ] && f="$f${l}hstack=$k" || f=$(echo "$f" | sed 's/\[a0\];//'); ffmpeg -loglevel error -y $i -filter_complex "$f" -q:v 2 $o
