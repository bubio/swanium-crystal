#!/bin/sh
set -eu

binary=${1:?usage: package_linux_deb.sh BINARY OUTPUT_DEB}
output=${2:?usage: package_linux_deb.sh BINARY OUTPUT_DEB}
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
version=$(sed -n 's/^version: *//p' "$root/shard.yml" | head -n 1)
architecture=$(dpkg --print-architecture)
stage=$(mktemp -d)
metadata=$(mktemp -d)
trap 'rm -rf "$stage" "$metadata"' EXIT
binary=$(CDPATH= cd -- "$(dirname -- "$binary")" && pwd)/$(basename -- "$binary")
mkdir -p "$metadata/debian"
printf 'Source: swanium-crystal\n' > "$metadata/debian/control"
depends=$(cd "$metadata" && dpkg-shlibdeps -O -e"$binary" | sed -n 's/^shlibs:Depends=//p')
test -n "$depends" || { echo "failed to determine shared-library dependencies" >&2; exit 1; }
install -D -m 755 "$binary" "$stage/usr/bin/swanium-crystal"
install -D -m 644 "$root/assets/macos/AppIcon.png" "$stage/usr/share/icons/hicolor/1024x1024/apps/swanium-crystal.png"
install -D -m 644 "$root/tools/linux/swanium-crystal.desktop" "$stage/usr/share/applications/swanium-crystal.desktop"
install -D -m 644 "$root/LICENSE" "$stage/usr/share/doc/swanium-crystal/copyright"
mkdir -p "$stage/DEBIAN" "$(dirname "$output")"
cat > "$stage/DEBIAN/control" <<EOF
Package: swanium-crystal
Version: $version
Section: games
Priority: optional
Architecture: $architecture
Depends: $depends
Maintainer: Swanium Crystal contributors
Description: WonderSwan emulator
EOF
dpkg-deb --build --root-owner-group "$stage" "$output"
