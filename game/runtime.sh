#!/bin/sh
set -eu
out=$1
root="$PWD/root"
mkdir -p "$root"
for deb in /in/debs/*.deb; do
    dpkg-deb -x "$deb" "$root"
done
tar -xzf /in/game.tar.gz -C "$root"
mkdir -p "$root/dev" "$root/proc" "$root/run" "$root/save" "$root/sys" "$root/tmp" "$root/etc"
touch "$root/etc/asound.conf" "$root/etc/resolv.conf"
epoch=$SOURCE_DATE_EPOCH
unset SOURCE_DATE_EPOCH
mksquashfs "$root" "/out/$out" -comp zstd -noappend -no-xattrs -all-root \
    -all-time "$epoch" -mkfs-time "$epoch" -no-progress -quiet
