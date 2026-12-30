#!/data/data/com.termux/files/usr/bin/bash
set -eu
termux-x11-preference 'displayResolutionMode:native' 'displayScale:100' 'fullscreen:true' 'hideCutout:true' 'hideEKBarWithoutIme:true' 'extra_keys_config:[["ESC","CTRL","ALT","SHIFT",{"key":"META","display":"Super"},"TAB","KEYBOARD"],["HOME","END","LEFT","DOWN","UP","RIGHT","PGDN"]]'
