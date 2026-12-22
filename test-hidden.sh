#!/bin/bash
set -eu
b=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
export HOME="$t" XDG_CONFIG_HOME="$t/config" XDG_DATA_HOME="$t/data" XDG_CACHE_HOME="$t/cache" XDG_RUNTIME_DIR="$t/run" GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 G_DEBUG=fatal-criticals GSETTINGS_BACKEND=memory GIO_USE_VFS=local NO_AT_BRIDGE=1 LANG=C.UTF-8
mkdir -p "$XDG_CONFIG_HOME/rattle-files"; printf 'sort=0\ndescending=0\n' >"$XDG_CONFIG_HOME/rattle-files/appearance.conf"  # rows are clicked by position
mkdir -m 700 "$t/run" "$t/Sample" "$t/Sample/.hidden" "$t/Sample/Normal"
magick -size 60x60 xc:red "$t/Sample/.photo.png"
cp "$t/Sample/.photo.png" "$t/Sample/photo.png"
timeout 30 xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' bash -se -- "$b" <<'RUN'
set -eu
"$1" "$HOME/Sample" &
app=$!
win=$(xdotool search --sync --onlyvisible --pid "$app" --name "Rattle Files"|head -1)
xdotool windowfocus "$win" mousemove 0 0
sleep .7
setxkbmap -layout ara
xmodmap -pke |grep ' 43 = Arabic'
for mode in off on grid again; do
 case $mode in
 on) xdotool key ctrl+43 ;;
 grid) xdotool key ctrl+11 ;;
 again) xdotool key ctrl+10 ctrl+43 ;;
 esac
 sleep .7
 import -window "$win" "$HOME/$mode.png"
done
xdotool key ctrl+24
wait "$app"
RUN
# Compare green channel of synthetic red thumbnails on a white background.
green() { magick "$t/$1.png" -format "%[fx:round(255*p{$2,$3}.g)]" info:; }
test "$(green off 249 236)" -lt 10
test "$(green on 249 284)" -gt 90
test "$(green on 249 284)" -lt 140
test "$(green on 249 332)" -lt 10
test "$(green grid 600 198)" -gt 90
test "$(green grid 600 198)" -lt 140
test "$(green grid 754 198)" -lt 10
test "$(green again 249 236)" -lt 10
echo 'Arabic shortcuts and translucent previews passed'
