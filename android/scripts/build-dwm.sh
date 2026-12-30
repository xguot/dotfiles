#!/data/data/com.termux/files/usr/bin/bash
set -eu
repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
build_dir="$HOME/.cache/pixel-dwm-build"
mkdir -p "$build_dir"
curl -fL --retry 3 https://dl.suckless.org/dwm/dwm-6.8.tar.gz -o "$build_dir/dwm-6.8.tar.gz"
printf '%s  %s\n' bcf540589ad174d4073f4efa658828411e2f5ba63196cfaf6b71363700f590b7 "$build_dir/dwm-6.8.tar.gz" | sha256sum -c -
tar -xzf "$build_dir/dwm-6.8.tar.gz" -C "$build_dir"
cp "$HOME/.config/dwm/config.h" "$build_dir/dwm-6.8/config.h"
make -C "$build_dir/dwm-6.8" CC=clang PREFIX="$HOME/.local" X11INC="$PREFIX/include" X11LIB="$PREFIX/lib" FREETYPEINC="$PREFIX/include/freetype2" install
