#!/usr/bin/env bash
# Progress, pausing, lost connections, interrupted tasks and release notes of
# the Software page, against stand-in package tools.
source "$(dirname "$0")/tests/gui.sh"
source "$(dirname "$0")/tests/fake-software.sh"
export OUT="${OUT:-}"
LIMIT=170 session <<'TEST'
calls="$STATE/calls"
called() { grep -qF -- "$1" "$calls"; }
shot() { [[ -z $OUT ]] || import -window "$win" "$OUT/$1.png"; }
open_software() { start; click 90 583; sleep 2; }
journal="$XDG_DATA_HOME/rattle-files/software-tasks.tsv"
tasks() { grep -c . "$journal" 2>/dev/null || true; }
image="$XDG_DATA_HOME/rattle-files/AppImages/Sketch.AppImage"

open_software
# Flathub: live progress, pause, continue.
: >"$STATE/slow"
click 1060 323; sleep 1.5; shot progress
grep -q org.example.Chess "$journal"
click 956 263; sleep 1.5; shot paused
[[ $(tasks) == 1 ]]
! grep -q org.example.Chess "$STATE/flatpak"
rm "$STATE/slow"
click 985 299
until_true grep -q org.example.Chess "$STATE/flatpak"
sleep 1
[[ $(tasks) == 0 ]]

# The program dies mid way, as in a power cut. The task is offered again.
: >"$STATE/slow"
click 1060 439; sleep 1.5
grep -q org.example.Paint "$journal"
kill -9 "$app"; app=; win=
pkill -9 -f "${STATE%/state}/bin/flatpak" || true
rm "$STATE/slow"
open_software; shot interrupted
grep -q org.example.Paint "$journal"
! grep -q org.example.Paint "$STATE/flatpak"
click 985 299
until_true grep -q org.example.Paint "$STATE/flatpak"
sleep 1
[[ $(tasks) == 0 ]]

# AppImage: the connection drops and the download continues by itself.
: >"$STATE/drop"
click 1060 497; answer 'Install application'; sleep 1.5; shot dropped
[[ $(tasks) == 1 ]]
until_true test -x "$image"
cmp -s "$image" "$STATE/image"
[[ $(grep -c 'curl .*-C - .*example.invalid/sketch' "$calls") == 2 ]]
sleep 1

# A paused download keeps what it has.
sed -i 's/v2.0/v3.0/' "$STATE/release"
key F5; sleep 2; click 1053 142; sleep .5
: >"$STATE/stall"
click 1060 341; sleep 2; shot update
click 956 222; sleep 1.5; shot image-paused
part=$(compgen -G "$XDG_DATA_HOME/rattle-files/AppImages/.rattle-part*")
[[ $(stat -c %s "$part") == $(( $(stat -c %s "$STATE/image") / 2 )) ]]
rm "$STATE/stall"
click 985 258
until_true grep -q $'\tv3.0\t' "$XDG_DATA_HOME/rattle-files/appimages.tsv"
cmp -s "$image" "$STATE/image"
[[ ! -e $part ]]
sleep 1

# What's new, then an RPM update that PackageKit reports on.
click 815 283; sleep 1.5; shot news
called 'dnf5 -C advisory info --contains-pkgs=player --available --json'
: >"$STATE/pk-slow"
click 1060 283; sleep 2.5; shot rpm
called 'busctl' || true
click 956 222; sleep 1.5; shot rpm-paused
called 'pkcon interrupted'
[[ $(tasks) == 1 ]]
rm "$STATE/pk-slow"
click 985 258
until_true test -e "$STATE/rpm-updated"
sleep 1
# While packages are written there is nothing to stop.
rm "$STATE/rpm-updated"; key F5; sleep 2
: >"$STATE/pk-slow"; echo 9 >"$STATE/pk-status"
click 1060 283; sleep 2.5; shot installing
click 956 222; sleep 1; click 1062 222; sleep 1
[[ -e $STATE/pk-busy ]]
rm "$STATE/pk-slow"
until_true test -e "$STATE/rpm-updated"
sleep 1

# Snap: progress comes from snapd and pausing aborts the change.
click 883 142; click 500 142; typed foo; sleep 1.8
: >"$STATE/snap-slow"
click 1060 283; answer 'Install application'; sleep 2.5; shot snap
called 'http://localhost/v2/changes/7'
click 956 222; sleep 1.5; shot snap-paused
called 'snap abort 7'
click 1059 258; sleep .5
[[ $(tasks) == 0 ]]
click 500 142; key ctrl+a BackSpace; sleep .5

# Release notes of the Flathub catalog.
click 400 323; sleep .8; shot chess-news
TEST
echo 'Software tasks passed'
