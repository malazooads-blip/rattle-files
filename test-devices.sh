#!/bin/bash
set -euo pipefail
# All device operations run on a private D-Bus service inside an isolated
# namespace with synthetic sysfs entries and no access to host devices.
binary=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp"/{home,run,Starting,USB-Test,block/testdisk/test1}
chmod 700 "$tmp/run"
ln -s testdisk/test1 "$tmp/block/test1"
echo 472 >"$tmp/block/testdisk/diskseq"
echo 1 >"$tmp/block/testdisk/test1/partition"
echo a >"$tmp/Starting/a.txt"; echo b >"$tmp/Starting/b.txt"; touch -d "1 hour ago" "$tmp/Starting/a.txt"
touch "$tmp/present" "$tmp/mounted" "$tmp/operations"
echo -e '#!/bin/sh\necho "$@" > /fixture/editor-args' > "$tmp/editor"
chmod +x "$tmp/editor"
cc -fPIC -shared tests/device-test-shim.c -o "$tmp/device-test-shim.so" $(pkg-config --cflags --libs gio-2.0)
cp tests/fake-udisks.py "$tmp/"
cat >"$tmp/device-input" <<'TEST'
set -eu
export DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"
python3 -I /fixture/fake-udisks.py &
service=$!
for i in {1..40}; do [[ -e ready ]] && break; sleep .1; done
test -e ready
LD_PRELOAD=/fixture/device-test-shim.so /RattleFiles /fixture/Starting &
app=$!
trap 'kill "$app" "$service" 2>/dev/null || true' EXIT
win=$(xdotool search --all --onlyvisible --sync --pid "$app" --name 'Rattle Files' |head -1)
xdotool windowfocus "$win"
xdotool mousemove 0 0
sleep .8
menu(){
 xdotool windowfocus "$win" mousemove --window "$win" 87 412 click 3
 sleep .14
 xdotool key --delay 35 "$@"
 sleep .42
}
dialog(){
 d=$(timeout 3 xdotool search --all --onlyvisible --sync --pid "$app" --name "^$1$"|head -1)
 if [[ -z "$d" ]]; then xdotool search --onlyvisible --pid "$app" --name . getwindowname %@; exit 1;fi
 xdotool windowfocus "$d"
}
close_dialog(){
 xdotool key Escape
 sleep .22
}
format_dialog() { menu End Up Up Return; dialog 'Format volume'; }
rename_dialog() { menu End Up Up Up Return; dialog 'Rename volume'; }
submit_format() {
 xdotool key Tab
 xdotool type /dev/test1
 eval "$(xdotool getwindowgeometry --shell "$d")"
 xdotool mousemove --window "$d" "$((WIDTH-75))" "$((HEIGHT-26))" click 1
 sleep .65
}
menu End Return
dialog 'Device properties'
close_dialog
menu End Up Return
test "$(cat editor-args)" = '--device /dev/testdisk'
echo 'Properties and physical disk selector passed'
format_dialog
xdotool key Tab
xdotool type /dev/test2
eval "$(xdotool getwindowgeometry --shell "$d")"
 xdotool mousemove --window "$d" "$((WIDTH-75))" "$((HEIGHT-26))" click 1
sleep .2
if xdotool search --onlyvisible --name '^Format volume$' >/dev/null; then close_dialog; fi
test ! -s operations
format_dialog
xdotool key Tab
xdotool type /dev/test1
close_dialog
test ! -s operations
echo 'Wrong target and cancel passed'
format_dialog
xdotool type 'HELLO'
submit_format
grep -q 'test1 Format .*vfat.*HELLO' operations
test "$(wc -l < operations)" = 2
test ! -f mounted
echo 'Format selected volume passed'
: > operations
rename_dialog
xdotool type 'NEW NAME'
xdotool key Return
sleep .55
grep -Fq "test1 SetLabel ('NEW NAME', {})" operations
: > operations
echo 'Rename unmounted volume passed'
format_dialog
touch changed
submit_format
dialog 'Device operation failed'
close_dialog
test ! -s operations
rm changed
format_dialog
echo 473 > block/testdisk/diskseq
submit_format
dialog 'Device operation failed'
close_dialog
test ! -s operations
echo 472 > block/testdisk/diskseq
echo 'Replacement media blocked'
for flag in readonly system internal; do
 touch "$flag"
 menu End Up Up Return
 dialog 'Device operation failed'
 close_dialog
 test ! -s operations
 rm "$flag"
done
echo 'Read-only, system and fixed drives protected'
touch mounted busy
sleep 1.4
format_dialog
submit_format
dialog 'Device operation failed'
close_dialog
test "$(wc -l < operations)" = 1
grep -q 'test1 Unmount' operations
test -e mounted
rm busy
: > operations
echo 'Busy unmount prevented format'
touch replace_after_unmount
format_dialog
submit_format
dialog 'Device operation failed'
close_dialog
test "$(wc -l < operations)" = 1
grep -q 'test1 Unmount' operations
rm replace_after_unmount changed
: > operations
echo 'Replacement during unmount prevented format'
touch mounted other
sleep 1.4
menu Home Down Down Down Down Return
dialog 'Device operation failed'
close_dialog
test ! -s operations
rm other
# A mounted volume opens in a second window and in a tab of this one.
other_window(){ for i in {1..40}; do xdotool search --onlyvisible --name '^USB-Test — Rattle Files$' | grep -vqx "$win" && return 0; sleep .1; done; return 1; }
menu Home Down Down Return
other_window
pkill -P "$app"
sleep .4
xdotool windowfocus "$win"
test "$(xdotool getwindowname "$win")" = 'Starting — Rattle Files'
menu Home Down Return
xdotool key ctrl+Tab
sleep .4
test "$(xdotool getwindowname "$win")" = 'USB-Test — Rattle Files'
xdotool key ctrl+w
sleep .4
test ! -s operations
echo 'Open in new window and tab passed'
# Send a file with the menu, then drop another one on the drive.
xdotool mousemove --window "$win" 400 188 click 3
sleep .3
xdotool key --delay 35 Home Down Down Down Down Down Return
sleep .6
test -f USB-Test/b.txt
test ! -e Starting/b.txt
xdotool mousemove --window "$win" 400 188 mousedown 1
for i in {1..12}; do xdotool mousemove --window "$win" "$((400-313*i/12))" "$((188+224*i/12))"; sleep .04; done
sleep .2
xdotool mouseup 1
sleep .4
xdotool key Return
sleep .8
test -f USB-Test/a.txt
test ! -e Starting/a.txt
xdotool mousemove 0 0
test ! -s operations
echo 'Send and drop onto a drive passed'
menu Home Down Down Down Return
test "$(wc -l < operations)" = 1
grep -q 'test1 Unmount' operations
test ! -e mounted
menu Home Down Down Down Return
grep -q 'drives/fixture PowerOff' operations
echo 'Unmount, sibling protection and safe removal passed'
xdotool windowfocus "$win" key ctrl+q
wait "$app"
TEST
timeout 75s bwrap --unshare-all --die-with-parent --new-session \
    --ro-bind /usr /usr --symlink usr/lib64 /lib64 --symlink usr/lib /lib --symlink usr/bin /bin \
    --ro-bind /etc /etc --dev /dev --proc /proc --tmpfs /tmp \
    --bind "$tmp" /fixture --ro-bind "$tmp/block" /sys/class/block \
    --ro-bind "$tmp/editor" /usr/bin/partitionmanager \
    --ro-bind "$binary" /RattleFiles --chdir /fixture --clearenv \
    --setenv PATH /usr/bin --setenv HOME /fixture/home --setenv LANG C.UTF-8 \
    --setenv XDG_RUNTIME_DIR /fixture/run --setenv GIO_USE_VFS local --setenv GTK_THEME Adwaita \
    --setenv GDK_BACKEND x11 --setenv G_DEBUG fatal-criticals --setenv GSETTINGS_BACKEND memory \
    --setenv NO_AT_BRIDGE 1 --setenv RATTLE_DEVICE_PRESENT /fixture/present \
    --setenv RATTLE_DEVICE_MOUNTED /fixture/mounted --setenv RATTLE_DEVICE_ROOT /fixture/USB-Test \
    dbus-run-session -- xvfb-run -a -s '-screen 0 1600x1000x24 -nolisten tcp' bash /fixture/device-input
