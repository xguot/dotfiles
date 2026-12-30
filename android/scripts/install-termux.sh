#!/usr/bin/env bash
set -eu
pkg install -y x11-repo
pkg install -y termux-x11-nightly emacs-x vim git stow tmux fzf ripgrep fd bat jq curl rsync st ttf-dejavu fontconfig-utils xorg-xsetroot xorg-xrandr xorg-xprop xorg-xwininfo xorg-xrdb xdotool clang make cmake libvterm pkg-config python gitleaks chromium
repo_dir="$(cd "$(dirname "$0")/../.." && pwd)"
"$repo_dir/install" android
"$repo_dir/android/scripts/build-dwm.sh"
"$repo_dir/android/scripts/configure-x11.sh"
printf 'Install the matching Termux:X11 Android app separately.\n'
