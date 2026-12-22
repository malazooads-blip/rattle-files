#!/usr/bin/env bash
# Bulk rename rules, recovery after a crash, and the live dialog.
source "$(dirname "$0")/tests/gui.sh"
ENTRY=check_bulk OUTPUT="$temp/check" "$(dirname "$0")/build.sh" >/dev/null
export RATTLE_TEST_DIR="$temp/names" TZ=UTC
"$temp/check"
(RATTLE_BULK=crash "$temp/check") 2>/dev/null && exit 1
[[ $(ls "$temp/names") == c && $(ls "$XDG_DATA_HOME/rattle-files/renames" | wc -l) == 1 ]]
[[ $(RATTLE_BULK=recover "$temp/check") == 2 && $(cat "$temp"/names/{a,b,c}) == abc ]]
[[ -z $(ls -A "$XDG_DATA_HOME/rattle-files/renames") ]]
echo 'Recovery after a crash passed'
mkdir "$temp/Work"; for i in 1 2 3; do echo $i >"$temp/Work/IMG_$i.JPG"; done
(RATTLE_BULK=crash "$temp/check") 2>/dev/null || true
LIMIT=90 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$1.png"; }
start "$HOME/Work"
until_true test -f names/a; passed 'Recovery at startup'
key ctrl+a F2; d=$(dialog 'Rename items'); xdotool windowfocus --sync "$d"; sleep .2; shot empty
xdotool type --delay 10 IMG_; xdotool key Tab; xdotool type --delay 10 'رحلة '; sleep .4; shot typed
xdotool key Return; sleep .6; xdotool windowfocus "$win"
until_true test -f 'Work/رحلة 3.JPG'; [[ $(ls Work | wc -l) == 3 ]]; sleep .4; shot done
key ctrl+z; until_true test -f Work/IMG_3.JPG; [[ $(ls Work | wc -l) == 3 && $(cat Work/IMG_2.JPG) == 2 ]]; sleep .3
key ctrl+y; until_true test -f 'Work/رحلة 1.JPG'
stop
passed 'Rename dialog with one undo for all names'
TEST
