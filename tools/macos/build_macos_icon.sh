#!/bin/sh
# Build the macOS .icns bundle resource from the committed 1024px source PNG.
set -eu

source=${1:?usage: build_macos_icon.sh SOURCE_PNG OUTPUT_ICNS}
output=${2:?usage: build_macos_icon.sh SOURCE_PNG OUTPUT_ICNS}
iconset_base=$(mktemp -d "${TMPDIR:-/tmp}/swanium-crystal-icon.XXXXXX")
iconset="${iconset_base}.iconset"
mv "$iconset_base" "$iconset"

cleanup() {
  rm -rf "$iconset"
}
trap cleanup EXIT HUP INT TERM

test -f "$source"
mkdir -p "$(dirname "$output")"

resize() {
  pixels=$1
  name=$2
  sips --resampleHeightWidth "$pixels" "$pixels" "$source" --out "$iconset/$name" >/dev/null
}

resize 16 icon_16x16.png
resize 32 icon_16x16@2x.png
resize 32 icon_32x32.png
resize 64 icon_32x32@2x.png
resize 128 icon_128x128.png
resize 256 icon_128x128@2x.png
resize 256 icon_256x256.png
resize 512 icon_256x256@2x.png
resize 512 icon_512x512.png
resize 1024 icon_512x512@2x.png

rm -f "$output"
if ! iconutil --convert icns --output "$output" "$iconset" 2>/dev/null; then
  # Some macOS releases reject valid .iconset directories. An ICNS file can
  # also contain the PNG representations directly, so assemble that standard
  # container when iconutil is unavailable or broken.
  write_u32() {
    value=$1
    printf "\\$(printf '%03o' $((value / 16777216 % 256)))\\$(printf '%03o' $((value / 65536 % 256)))\\$(printf '%03o' $((value / 256 % 256)))\\$(printf '%03o' $((value % 256)))"
  }

  total=8
  for image in icon_16x16.png icon_16x16@2x.png icon_32x32@2x.png \
    icon_128x128.png icon_128x128@2x.png icon_256x256@2x.png \
    icon_512x512@2x.png; do
    size=$(wc -c < "$iconset/$image" | tr -d ' ')
    total=$((total + 8 + size))
  done

  {
    printf 'icns'
    write_u32 "$total"
    for entry in \
      'icp4 icon_16x16.png' \
      'icp5 icon_16x16@2x.png' \
      'icp6 icon_32x32@2x.png' \
      'ic07 icon_128x128.png' \
      'ic08 icon_128x128@2x.png' \
      'ic09 icon_256x256@2x.png' \
      'ic10 icon_512x512@2x.png'; do
      set -- $entry
      size=$(wc -c < "$iconset/$2" | tr -d ' ')
      printf '%s' "$1"
      write_u32 "$((8 + size))"
      cat "$iconset/$2"
    done
  } > "$output"
fi
