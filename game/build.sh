#!/bin/sh
set -eu

out=$1
mkdir source install
tar -xzf /in/source.tar.gz -C source --strip-components=1
patch -d source -p1 < /in/handheld.patch

cmake -S source -B build \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DENABLE_DISCORD=OFF \
    -DENABLE_OPENGL=OFF \
    -DUSE_STATIC_SIMPLESQUIRREL=ON
cmake --build build --parallel 6
DESTDIR="$PWD/install" cmake --install build --strip > install.log || {
    tail -40 install.log
    exit 1
}

game="$PWD/install/usr"
binary="$game/games/supertux2"
assets="$game/share/games/supertux2"
test -f "$assets/credits.stxt"
test -d "$assets/levels"
test -f "$game/share/doc/supertux2/LICENSE.txt"
readelf -h "$binary" | grep -q 'Machine:.*AArch64'
state="$PWD/state"
mkdir "$state"
env HOME="$state" "$binary" --datadir "$assets" --userdir "$state" --version
env HOME="$state" "$binary" --datadir "$assets" --userdir "$state" --print-datadir > search-path
grep -Fx "$assets" search-path

tar --sort=name --owner=0 --group=0 --numeric-owner \
    --mtime="@$SOURCE_DATE_EPOCH" -I 'gzip -n' -cf "/out/$out" -C install usr
