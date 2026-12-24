#!/usr/bin/env bash
# Tabs, two panes, transfers between them, table columns and the saved session.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp"/{One/Sub,Two,Three,Gone/Inner}
for f in a b c; do echo "$f" >"$temp/One/$f.txt"; done
echo x >"$temp/Two/x.txt"; echo '٣' >"$temp/Three/ملف.txt"; touch "$temp/Three/.dim"
mkdir -p "$temp/Deep"
(cd "$temp/Deep"; for i in {1..40}; do mkdir -p "$i"/{a,b,c}/{d,e,f}; done; for i in {1..40}; do touch "$i"/{a,b,c}/{d,e,f}/needle-{1..40}.txt; done)
printf 'session=1\n' >>"$temp/config/rattle-files/appearance.conf"
LIMIT=150 session <<'TEST'
settings="$XDG_CONFIG_HOME/rattle-files/appearance.conf"
start
in_folder Home
go "$HOME/One"; in_folder One
key ctrl+t; go "$HOME/Two"; in_folder Two
key ctrl+t; go "$HOME/Three"; in_folder Three
key ctrl+Tab; in_folder One
key ctrl+Tab; in_folder Two
key ctrl+shift+Tab; in_folder One
# Each tab keeps its own history.
key alt+Left; in_folder Home
key ctrl+Tab; in_folder Two
key ctrl+shift+Tab; in_folder Home
key alt+Right; in_folder One
# Middle click on a folder opens it without leaving the present tab.
click 400 224 2; in_folder One
key ctrl+Tab; in_folder Sub
key ctrl+w; key ctrl+shift+t; in_folder Sub
key ctrl+w
click 243 144; in_folder One
# Drag the first tab past the last one.
drag 243 144 640 144
key ctrl+Tab; in_folder Two
key ctrl+Tab; in_folder Three
key ctrl+Tab; in_folder One
# Middle click on a tab closes it.
at 243 144; xdotool click 2; sleep .3
key ctrl+Tab; in_folder Three
key ctrl+shift+t; in_folder Two
passed 'Opening, closing, reopening, cycling and moving tabs'

click 522 144; in_folder One
key F3
key ctrl+Tab; key ctrl+shift+Tab
sleep .3; in_folder One
go "$HOME/Two"; in_folder Two
click 400 420; in_folder One
key shift+F3; in_folder Two
# The left pane holds One. Drag a.txt to the right pane.
drag 320 304 800 420; sleep .3; key Return
until_true test -f Two/a.txt
missing One/a.txt
drag 320 304 800 420 ctrl
until_true test -f Two/b.txt
[[ -f One/b.txt ]]; cmp One/b.txt Two/b.txt
# Copy and move the selection to the other pane from the keyboard.
click 330 352; key shift+F7
until_true test -f Two/c.txt; [[ -f One/c.txt ]]
sleep 1.4
click 860 256; in_folder Two
key shift+F6
until_true test -f One/a.txt
missing Two/a.txt
passed 'Dragging, copying and moving between panes'

# View, sorting and hidden files belong to a pane.
key ctrl+2; key ctrl+h; sleep .3
click 400 480; in_folder One
[[ $(pixel 520 213) != "$(pixel 900 213)" ]]
key shift+F3
passed 'Independent view settings'

# Leave a tab in the middle of a search and close a pane that is busy.
go "$HOME/Deep"; in_folder Deep
xdotool key ctrl+shift+f; xdotool type --delay 1 needle; xdotool key ctrl+Tab
sleep .4
key ctrl+shift+Tab
sleep 1
key Escape; key Escape
xdotool key ctrl+shift+f; sleep .1; xdotool type --delay 1 needle-7
click 1111 180
in_folder One
sleep .5; in_folder One
passed 'Searching across tabs and closing a busy pane'
key ctrl+t; go "$HOME/Gone/Inner"; in_folder Inner
sleep 3.2
stop
grep -aq Gone "$XDG_CONFIG_HOME/rattle-files/session"
if grep -aq needle "$XDG_CONFIG_HOME/rattle-files/session"; then echo 'The session keeps a search'; exit 1; fi
rm -r Gone/Inner
start
in_folder Gone
seen=; for _ in 1 2 3; do key ctrl+Tab; seen+="$(title | cut -d' ' -f1) "; done
[[ $seen == *One* && $seen == *Two* || $seen == *Three* ]]
passed 'Restoring the session'
stop
# An explicit folder ignores the session and must not replace it.
cp "$XDG_CONFIG_HOME/rattle-files/session" before
start "$HOME/Three"; in_folder Three; stop
cmp before "$XDG_CONFIG_HOME/rattle-files/session"
passed 'Opening one folder beside a saved session'

start "$HOME/Three"
drag 985 146 680 146
sleep .6
columns() { grep '^columns' "$settings"; }
[[ $(columns) == columns=0:0:1,3:0:1,1:0:1,2:0:1 ]] || { columns; false; }
drag 990 146 960 146
sleep .6
[[ $(columns) =~ ^columns=0:[0-9]+:1,3:[0-9]+:1,1:[1-9][0-9]*:1,2:[0-9]+:1$ ]] || { columns; false; }
click 300 146 3; key Down Down Return
sleep .4
[[ $(columns) =~ ,2:[0-9]+:0$ ]] || { columns; false; }
stop; start "$HOME/Three"
[[ $(columns) =~ ,2:[0-9]+:0$ ]]
click 300 146 3; key End Return
sleep .4
[[ $(columns) == columns=0:0:1,1:0:1,2:0:1,3:0:1 ]] || { columns; false; }
passed 'Moving, resizing, hiding and resetting columns'
stop
TEST
