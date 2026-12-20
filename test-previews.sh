#!/usr/bin/env bash
# End-to-end test in a disposable X display. Only synthetic files are used.
set -euo pipefail
binary=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
[[ -x $binary ]] || { echo 'Build the program or specify an executable.' >&2; exit 1; }
for tool in xvfb-run xdotool ffmpeg import magick timeout; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp" XDG_CONFIG_HOME="$temp/config" XDG_DATA_HOME="$temp/share"
export XDG_CACHE_HOME="$temp/cache" XDG_RUNTIME_DIR="$temp/run"
export GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 G_DEBUG=fatal-criticals
export GSETTINGS_BACKEND=memory GIO_USE_VFS=local NO_AT_BRIDGE=1
mkdir -p "$temp/Media" "$temp/run"
chmod 700 "$temp/run"
ffmpeg -v error -f lavfi -i color=red:s=320x180:r=8 -t 1 -c:v libvpx-vp9 -threads 1 "$temp/Media/فيديو & 1.webm"
ffmpeg -v error -f lavfi -i color=blue:s=180x320 -frames:v 1 -threads 1 "$temp/Media/portrait.png"
printf 'not a video' >"$temp/Media/broken.webm"

timeout 55s xvfb-run -a -s '-screen 0 1400x900x24 -nolisten tcp' bash -se -- "$binary" <<'TEST'
set -eu -o pipefail
"$1" "$HOME/Media" &
app=$!
trap 'kill "$app" 2>/dev/null || true' EXIT
win=$(xdotool search --onlyvisible --sync --pid "$app" --name 'Rattle Files' | head -1)
xdotool windowfocus --sync "$win"
xdotool mousemove --window "$win" 590 21
# Count red video and blue portrait pixels, allowing codec rounding.
measure() {
    import -window "$win" png:- | magick - -depth 8 -format %c histogram:info:- |
    awk -F '[,:( )]+' '/^[ ]*[0-9]+:/ {
        if ($3 > 230 && $4 < 25 && $5 < 25) red += $2
        if ($3 < 25 && $4 < 25 && $5 > 230) blue += $2
    } END {print red + 0, blue + 0}'
}
wheel() {
    xdotool mousemove --window "$win" 455 270 keydown ctrl click --repeat 2 --delay 100 "$1" keyup ctrl
    xdotool mousemove --window "$win" 590 21
    sleep .35
}
for mode in 1 2; do
    xdotool key "ctrl+$mode"
    sleep .35
    for _ in {1..44}; do
        read -r red blue < <(measure)
        if ((red > 500 && blue > 250)); then break; fi
        sleep .2
    done
    ((red > 500 && blue > 250)) || { echo "Preview missing (red=$red, blue=$blue)" >&2; exit 1; }
    wheel 4
    read -r larger_red larger_blue < <(measure)
    ((larger_red > red * 3 / 2 && larger_blue > blue * 3 / 2))
    wheel 5
    read -r restored_red restored_blue < <(measure)
    ((restored_red == red && restored_blue == blue))
    echo "View $mode passed for WebM, portrait, zoom and restore"
done
xdotool key ctrl+q
wait "$app"
trap - EXIT
TEST
