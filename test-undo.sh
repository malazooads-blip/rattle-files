#!/usr/bin/env bash
# Conflict dialogs, the transfer queue, pause, and undo from the keyboard.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp"/{Work,Other}
echo incoming >"$temp/Work/أ.txt"; echo present >"$temp/Other/أ.txt"; echo two >"$temp/Work/two.txt"
mkdir -p "$temp"/{Work,Other}/Zdir; echo in >"$temp/Work/Zdir/f"; echo old >"$temp/Other/Zdir/f"
mkdir -p "$temp/Src/Many"; (cd "$temp/Src/Many"; for i in {1..300}; do mkdir "$i"; touch "$i"/{1..900}; done)
mkdir "$temp/Slow"
LIMIT=180 session <<'TEST'
has() { [[ $(cat "$1" 2>/dev/null) == "$2" ]]; }
# Press a labelled button of a dialog through its mnemonic-free tab order:
# count is the number of Tab presses from the default button.
respond() {
    local d; d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .2
    for ((i = 0; i < ${2#-}; i++)); do xdotool key "$([[ $2 == -* ]] && echo shift+Tab || echo Tab)"; done
    sleep .1; xdotool key Return; sleep .5; xdotool windowfocus "$win"; sleep .15
}
start "$HOME/Work"
# Rows: Zdir, two.txt, أ.txt. Create, rename, Trash and undo each.
key ctrl+shift+n; d=$(dialog 'New folder'); xdotool windowfocus --sync "$d"; sleep .15; xdotool type --delay 10 Fresh; xdotool key Return; sleep .4
xdotool windowfocus "$win"; [[ -d Work/Fresh ]]
key ctrl+z; until_true missing Work/Fresh
key ctrl+shift+z; until_true test -d Work/Fresh
key ctrl+z; until_true missing Work/Fresh; sleep .3
click 400 236; rename_to renamed.txt; [[ -f Work/renamed.txt ]]
key ctrl+z; until_true test -f Work/two.txt; missing Work/renamed.txt
key ctrl+y; until_true test -f Work/renamed.txt
key ctrl+z; until_true test -f Work/two.txt; sleep .4
click 400 236; key Delete; answer 'Move to Trash'; until_true missing Work/two.txt
key ctrl+z; until_true test -f Work/two.txt; sleep .4
passed 'Undo and redo of create, rename and Trash'
# With an Arabic layout the same physical keys work.
click 400 236; rename_to arabic.txt; setxkbmap -layout ara; sleep .2
xdotool key ctrl+52; until_true test -f Work/two.txt; sleep .3
xdotool key ctrl+29; until_true test -f Work/arabic.txt; sleep .3
xdotool key ctrl+52; until_true test -f Work/two.txt; setxkbmap -layout us; sleep .4
passed 'Arabic layout shortcuts'
# Copy the Arabic file over an existing one: keep both by default.
key ctrl+a ctrl+c; go "$HOME/Other"; in_folder Other
xdotool key ctrl+v
respond 'Folder already exists' 0
respond 'File already exists' 0
until_true test -f Other/Zdir/"f (copy)"
respond 'File already exists' 0
until_true test -f "Other/أ (copy).txt"; until_true test -f Other/two.txt; sleep .4
has Other/أ.txt present; has "Other/أ (copy).txt" incoming; has Other/Zdir/f old
key ctrl+z
until_true missing "Other/أ (copy).txt"; until_true missing Other/two.txt; until_true missing "Other/Zdir/f (copy)"
has Other/Zdir/f old
passed 'Merge, keep both and one undo for the whole action'
# An edited copy survives undo.
sleep .4; key ctrl+y; until_true test -f Other/two.txt; sleep .6
echo edited >>Other/two.txt
xdotool key ctrl+z; answer 'Could not undo .*' Return
has Other/two.txt $'two\nedited'
passed 'Undo keeps files edited elsewhere'
# A text field keeps its own editing keys and the file history stays.
key ctrl+f; typed abc; key ctrl+z; has Other/two.txt $'two\nedited'; key Escape
passed 'Text fields keep their own undo'
# A long copy and a queued one. Trash does not wait for them.
go "$HOME/Src"; in_folder Src
key ctrl+a ctrl+c
go "$HOME/Slow"; key ctrl+v
count() { find "$HOME/Slow" -type f 2>/dev/null | wc -l || true; }
begun() { (( $(count) > 0 )); }
until_true begun; sleep .8
[[ -n ${SHOT:-} ]] && import -window "$win" "$SHOT"
# The row sits above the information bar: pause is beside its bar.
click 1045 598; sleep .3; a=$(count); sleep .5; b=$(count)
[[ -n ${SHOT:-} ]] && import -window "$win" "$SHOT"
[[ $a == "$b" && $a -gt 0 && $a -lt 270000 && ! -e Slow/Many ]] || { echo "Counted $a then $b" >&2; false; }
key ctrl+v; sleep .3
go "$HOME/Work"; click 400 236; key Delete; answer 'Move to Trash'; until_true missing Work/two.txt
[[ $(count) == "$b" ]]
[[ -n ${SHOT:-} ]] && import -window "$win" "$SHOT"
passed 'Pausing a transfer while other work continues'
TEST
