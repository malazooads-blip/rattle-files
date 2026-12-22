#!/usr/bin/env bash
# New dialogs and shortcuts in both themes, a small window and an Arabic layout.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp/Work/مجلد"; for i in 1 2 3; do echo "text $i" >"$temp/Work/ملف $i.txt"; done
for theme in 1 2; do
echo "theme=$theme" >>"$temp/config/rattle-files/appearance.conf"
THEME=$theme LIMIT=120 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$THEME-$1.png"; }
# A dialog must fit on a small screen and close without side effects.
view() { d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .5; shot "$2"; eval "$(xdotool getwindowgeometry --shell "$d")"; (( HEIGHT <= ${3:-960} )) || { echo "$1 is $HEIGHT pixels high" >&2; return 1; }; xdotool key Escape; sleep .3; xdotool windowfocus "$win"; }
start "$HOME/Work"
[[ $(( $(pixel 700 600 | tr -dc 0-9A-F | head -c 2 | sed 's/^/0x/') > 128 )) == $((THEME == 1)) ]] || { echo "Theme: $(pixel 700 600)" >&2; false; }
setxkbmap ara
# Physical keys: T 28, A 38, F 41, Z 52, F2 68, F3 69, F4 70, W 25, space 65.
xdotool key ctrl+38; sleep .2; xdotool key 68; view 'Rename items' rename
xdotool key ctrl+alt+41; view 'Search filters' filters
xdotool key 65; view Properties properties
xdotool key 67; view 'Keyboard shortcuts' help 768
xdotool key ctrl+28; sleep .4; xdotool key 69; sleep .5; shot split; xdotool key 69; sleep .3; xdotool key ctrl+25; sleep .3
setxkbmap us
xdotool windowsize "$win" 640 480; sleep .5; shot small
key ctrl+a F2; view 'Rename items' small-rename
click 612 28; shot small-menu; xdotool key Escape; sleep .2
[[ $(ls Work | wc -l) == 4 ]]
stop
passed "Theme $THEME, Arabic layout and small window"
TEST
done
