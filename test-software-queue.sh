#!/usr/bin/env bash
# The task queue of the Software page: sources side by side, downloads that stop
# moving, and the Tasks tab, against stand-in package tools.
source "$(dirname "$0")/tests/gui.sh"
source "$(dirname "$0")/tests/fake-software.sh"
export OUT="${OUT:-}"
LIMIT=170 session <<'TEST'
calls="$STATE/calls"
shot() { [[ -z $OUT ]] || import -window "$win" "$OUT/$1.png"; }
journal="$XDG_DATA_HOME/rattle-files/software-tasks.tsv"
times() { grep -c -- "$1" "$calls" || true; }
soon() { for i in {1..300}; do "$@" && return 0; sleep .1; done; echo "Timed out: $*"; return 1; }
open_software() { start; click 90 583; sleep 2; }

# A download that stops moving is started again by itself.
export RATTLE_STALL_SECONDS=4
open_software
: >"$STATE/hang"
click 1060 323
soon grep -q org.example.Chess "$STATE/flatpak"
[[ $(times 'flatpak install --user -y flathub org.example.Chess') == 2 ]]
sleep 1

# A slow package update does not hold up another source.
: >"$STATE/pk-slow"
click 1060 381; sleep 1
click 1060 462
soon grep -q org.example.Paint "$STATE/flatpak"
[[ -e $STATE/pk-busy ]]
# Stuck three times, it is set aside instead of being tried for ever.
for i in {1..300}; do [[ $(times 'pkcon interrupted') == 3 ]] && break; sleep .1; done
sleep 2; click 1068 142; sleep 1; shot stalled
[[ $(times 'pkcon --noninteractive update player') == 3 ]]
[[ $(grep -c . "$journal") == 1 ]]
[[ ! -e $STATE/pk-busy ]]
rm "$STATE/pk-slow"; stop; unset RATTLE_STALL_SECONDS
rm -f "$journal"; : >"$STATE/flatpak"

# The Tasks tab: let another task go first, remove one, cancel and try again.
open_software
: >"$STATE/slow"
click 1060 323; sleep 1; click 1060 462; sleep .5
click 1068 142; sleep 1; shot queued
click 977 262; sleep 1.5; shot swapped
[[ $(tail -n 1 <(grep 'flatpak install' "$calls")) == *org.example.Paint ]]
grep -q org.example.Chess "$journal"
# Remove the one now waiting.
click 1073 338; sleep 1
! grep -q org.example.Chess "$journal"
click 1077 262; sleep 1.5; shot cancelled
[[ ! -s $journal ]]
! grep -q org.example "$STATE/flatpak"
rm "$STATE/slow"
click 1054 279; sleep .5; shot again
soon grep -q org.example.Paint "$STATE/flatpak"
sleep 1; shot finished
TEST
echo 'Software queue passed'
