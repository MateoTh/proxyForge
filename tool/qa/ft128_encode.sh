#!/bin/sh
# FT-128 : assemble les images filmées par tool/qa/ft128_l<n>_frames_test.dart
# en MP4 courts (60 i/s, H.264), un par dossier.
#   sh tool/qa/ft128_encode.sh <dossier des images> <dossier de sortie>
set -eu
frames="${1:-build/ft128-frames}"
out="${2:-refs/micro-animations/qa/l1}"
mkdir -p "$out"
for dir in "$frames"/*/; do
  name=$(basename "$dir")
  ffmpeg -loglevel error -y -framerate 60 -i "$dir/%04d.png" \
    -vf "pad=ceil(iw/2)*2:ceil(ih/2)*2" \
    -c:v libx264 -pix_fmt yuv420p -crf 26 -movflags +faststart \
    "$out/$name.mp4"
  echo "$out/$name.mp4"
done
