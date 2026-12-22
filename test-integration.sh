#!/usr/bin/env bash
# Terminals and chosen applications. Test programs record their folder and
# exact arguments; nothing from the real desktop is started or changed.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp/bin" "$temp/share/applications" "$temp/log" "$temp/empty"
for name in konsole kitty "my term" xdg-terminal-exec viewer other; do
    cat >"$temp/bin/$name" <<'APP'
#!/usr/bin/env bash
file=$(mktemp "$LOG/$(basename "$0").XXXXXX")
{ printf '%s\n' "$PWD"; printf '<%s>\n' "$@"; } >"$file.part"; rm "$file"; mv "$file.part" "$file.done"
APP
    chmod +x "$temp/bin/$name"
done
mv "$temp/bin/xdg-terminal-exec" "$temp/bin/off"
mkdir "$temp/system"; for d in /usr/share/*; do [[ $d == */applications ]] || ln -s "$d" "$temp/system/"; done
export LOG="$temp/log" PATH="$temp/bin:$PATH" XDG_DATA_DIRS="$temp/system" XDG_CONFIG_DIRS="$temp/none" XDG_CURRENT_DESKTOP=KDE
for name in viewer other; do
    printf '[Desktop Entry]\nType=Application\nName=Test %s\nExec="%s" --open %%F\nMimeType=text/plain;application/x-rattle;\n' "$name" "$temp/bin/$name" >"$temp/share/applications/$name.desktop"
done
printf '[Default Applications]\ntext/plain=other.desktop\n' >"$temp/config/mimeapps.list"
work="$temp/--work \"q\" 'مجلد' \$(id)"
mkdir "$work" "$work/-dash dir" "$work/ثاني;x"
printf 'plain text\n' | tee "$work/-first file.txt" "$work/قلم 'two'.txt" >"$work/z \"three\".txt"
LIMIT=110 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$1.png"; }
work=$(echo "$HOME"/--work*)
# Wait for N records of a program, print them, then forget them.
records() {
    for _ in {1..50}; do (( $(find log -name "$1.*.done" | wc -l) >= $2 )) && break; sleep .1; done
    [[ $(find log -name "*.done" | wc -l) == "$2" ]] || { ls log >&2; return 1; }
    cat log/"$1".*.done | sort; rm log/*
}
same() { [[ $1 == "$2" ]] || { diff <(echo "$1") <(echo "$2") >&2; return 1; }; }
start "$work"
key shift+F4
same "$(records konsole 1)" "$(printf '%s\n' "$work" '<--workdir>' "<$work>" | sort)"
passed 'Konsole fallback in the current folder'
printf '[General]\nTerminalApplication=kitty --single "a b"\n[Other]\nTerminalApplication=konsole\n' >config/kdeglobals
click 400 188; key shift+Down; key shift+F4
same "$(records kitty 2)" "$(for d in '-dash dir' 'ثاني;x'; do printf '%s\n' "$work/$d" '<--single>' '<a b>'; done | sort)"
passed 'Preferred terminal with arguments and several folders'
echo '[General]
TerminalApplication=missing-terminal' >config/kdeglobals
key Escape shift+F4; records konsole 1 >/dev/null
mv bin/off bin/xdg-terminal-exec; key shift+F4; same "$(records xdg-terminal-exec 1)" "$(printf '%s\n' "$work" '<>' | sort)"
mv bin/xdg-terminal-exec bin/off
passed 'Desktop launcher first, and a missing preference'

# Three files whose names hold quotes, spaces, Arabic and a leading dash.
openwith() { click 400 284 3; sleep .2; xdotool key Down Return; d=$(dialog 'Open with'); xdotool windowfocus --sync "$d"; sleep .5; }
click 400 284; key shift+Down shift+Down
before=$(md5sum <config/mimeapps.list)
openwith; shot chooser; xdotool key Escape; sleep .3; [[ -z $(ls log) ]]
xdotool windowfocus "$win"; openwith; xdotool key Return
same "$(records other 1 | tail -n +1 | grep -v "^$HOME$")" "$(printf '%s\n' '<--open>' "<$work/-first file.txt>" "<$work/قلم 'two'.txt>" "<$work/z \"three\".txt>" | sort)"
[[ $before == $(md5sum <config/mimeapps.list) ]]
passed 'Default handler with exact names and unchanged defaults'
xdotool windowfocus "$win"; openwith; xdotool key Down Down; sleep .2; shot second; xdotool key Return; records viewer 1 >/dev/null
[[ $before == $(md5sum <config/mimeapps.list) ]]
xdotool windowfocus "$win"; openwith; xdotool key Down Down; sleep .1; xdotool key Tab space; sleep .2; shot remember; xdotool key Return; records viewer 1 >/dev/null
until_true grep -q '^text/plain=viewer.desktop' config/mimeapps.list
passed 'Another application and an opt-in default'
xdotool windowfocus "$win"; go "$HOME/empty"; click 600 600 3; sleep .2; shot empty; xdotool key Escape; sleep .2
click 78 541; in_folder Trash; key shift+F4; answer 'Open terminal here' Return; [[ -z $(ls log) ]]
passed 'Unsupported locations explained'
stop
TEST
