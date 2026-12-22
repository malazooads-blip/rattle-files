#!/usr/bin/env bash
# The Software page against stand-in package tools: search, install, update,
# remove, download, AppImage releases, failures and cancelling.
source "$(dirname "$0")/tests/gui.sh"
source "$(dirname "$0")/tests/fake-software.sh"
export OUT="${OUT:-}"
LIMIT=170 session <<'TEST'
calls="$STATE/calls"
called() { grep -qF -- "$1" "$calls"; }
never() { ! grep -qF -- "$1" "$calls"; }
shot() { [[ -z $OUT ]] || import -window "$win" "$OUT/$1.png"; }
discover() { click 883 142; }
installed_tab() { click 963 142; }
updates_tab() { click 1053 142; }
search() { click 500 142; key ctrl+a; typed "$1"; sleep 1.6; }
cleared() { click 500 142; key ctrl+a BackSpace; sleep .5; }

start
click 90 583; sleep 2; shot discover
called 'flatpak list --app'
called 'rpm -qa'

# Flathub: install, then remove while keeping the data.
click 1060 323
until_true called 'flatpak install --user --noninteractive -y flathub org.example.Chess'
sleep 1; shot chess
click 1060 323; answer 'Remove application'
until_true called 'flatpak uninstall --user --noninteractive -y org.example.Chess'
never '--delete-data'
sleep 1

# RPM: update, download the file, then remove after seeing what depends on it.
updates_tab; shot updates
click 1060 283
until_true called 'pkcon --noninteractive update player'
sleep 1; discover
click 990 381
until_true called "dnf5 download --arch x86_64,noarch --destdir $HOME/Downloads player"
sleep .8
click 1060 381; sleep .6
called 'dnf5 -C repoquery --installed --recursive --whatrequires player'
d=$(dialog 'Remove application'); shot removal; answer 'Remove application' Escape
never 'pkcon --noninteractive remove'
click 1060 381; sleep .6; answer 'Remove application'
until_true called 'pkcon --noninteractive remove player'
sleep 1

# AppImage: the x86-64 file is chosen, checked and added to the menu.
click 1060 497; answer 'Install application'
image="$XDG_DATA_HOME/rattle-files/AppImages/Sketch.AppImage"
until_true test -x "$image"
cmp -s "$image" "$STATE/image"
grep -q '^Name=Sketch$' "$XDG_DATA_HOME/applications/rattle-image-Sketch.desktop"
grep -q $'^Sketch\tsomeone/sketch\tv2.0\t' "$XDG_DATA_HOME/rattle-files/appimages.tsv"
never 'example.invalid/arm'
sleep 1; shot sketch
# A file whose checksum differs is thrown away and the old one stays.
sed -i 's/v2.0/v3.0/' "$STATE/release"
cp "$STATE/image" "$STATE/good"; printf '\x7fELF\x02\x01\x01\x00AI\x02 tampered application\n' >"$STATE/image"
key F5; sleep 2; updates_tab; shot image-update
click 1060 283; sleep 2
cmp -s "$image" "$STATE/good"
grep -q $'\tv2.0\t' "$XDG_DATA_HOME/rattle-files/appimages.tsv"
! compgen -G "$XDG_DATA_HOME/rattle-files/AppImages/.rattle-download*" >/dev/null
shot mismatch
cp "$STATE/good" "$STATE/image"
click 1060 283
until_true grep -q $'\tv3.0\t' "$XDG_DATA_HOME/rattle-files/appimages.tsv"
sleep 1; installed_tab; shot installed

# Snap and repository search, a classic confirmation and a removal with data.
discover; search foo; shot search
called 'snap find -- foo'
click 1060 283; answer 'Install application'
until_true called 'snap install --classic foobox'
sleep 1.5
click 1060 341
until_true called 'pkcon --noninteractive install footool'
sleep 1

# A pasted project address offers that project.
search 'https://github.com/other/tool'; shot github
click 1060 283; answer 'Install application'
until_true called 'https://api.github.com/repos/other/tool/releases/latest'
sleep 1.5
until_true test -x "$XDG_DATA_HOME/rattle-files/AppImages/tool.AppImage"

# A failure is shown and nothing is marked installed.
cleared; : >"$STATE/fail"
search Paint; click 1060 283; sleep 1.5; shot failure
never 'org.example.Paint	'
grep -q org.example.Paint "$STATE/flatpak" && exit 1
rm "$STATE/fail"

# A slow installation blocks closing and can be cancelled.
cleared; stop
export SLOW=30
start; click 90 583; sleep 2
click 1060 323; sleep 1
key ctrl+q; sleep .5; kill -0 "$app"; shot busy
click 1067 255; sleep 1.5
shot cancelled
stop
grep -q org.example.Chess "$STATE/flatpak" && exit 1
true
TEST
echo 'Software passed'
