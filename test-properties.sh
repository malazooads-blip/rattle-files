#!/usr/bin/env bash
# Folder sizes against du, permission rules, and disks on a private bus.
source "$(dirname "$0")/tests/gui.sh"
cd "$(dirname "$0")"
ENTRY=check_props OUTPUT="$temp/check" ./build.sh >/dev/null
trap 'chmod -R u+rwX "$temp" 2>/dev/null; rm -rf -- "$temp"' EXIT
trap 'echo "Failed: $BASH_COMMAND (line $LINENO)" >&2' ERR
t="$temp/tree"; mkdir -p "$t"/{a/b,.hidden,"مجلد"}
head -c 70000 /dev/urandom >"$t/a/data"; ln "$t/a/data" "$t/a/b/twin"; ln "$t/a/data" "$t/twin2"
truncate -s 5M "$t/sparse"; echo x >"$t/.hidden/x"; ln -s ../.. "$t/a/loop"; ln -s /etc "$t/etc"; mkfifo "$t/pipe"
for i in {1..700}; do echo "$i" >"$t/مجلد/$i"; done
read -r files folders links logical allocated skipped < <("$temp/check" size "$t")
[[ $files == $(find "$t" -type f | wc -l) && $folders == $(find "$t" -type d | wc -l) && $links == 2 && $skipped == 0 ]]
[[ $allocated == $(du -s -B1 "$t" | cut -f1) && $logical == $(find "$t" -type f -printf '%i %s\n' | sort -u | awk '{n+=$2} END {print n}') ]]
# Overlapping selections and files count once.
[[ $("$temp/check" size "$t" "$t/a" "$t/twin2") == $("$temp/check" size "$t") ]]
mkdir "$t/sealed"; chmod 000 "$t/sealed"; [[ $("$temp/check" size "$t") == *' 1' ]]; rmdir "$t/sealed"
echo 'Sizes match du passed'
m() { stat -c %a "$1"; }
p="$temp/perm"; mkdir -p "$p/sub"; echo >"$p/plain"; echo >"$p/run"; echo >"$temp/outside"; ln -s "$temp/outside" "$p/link"; echo >"$p/sub/deep"
chmod 640 "$p/plain"; chmod 4750 "$p/run"; chmod 600 "$temp/outside"; chmod 2770 "$p/sub"; chmod 600 "$p/sub/deep"; chmod 700 "$p"
"$temp/check" mode "$p/run" 4 20 0 >/dev/null; [[ $(m "$p/run") == 4754 ]]; chmod 4750 "$p/run"
[[ $("$temp/check" mode "$p" 55 0 0) == 1 && $(m "$p") == 755 && $(m "$p/plain") == 640 ]]; chmod 700 "$p"
"$temp/check" mode "$p" 55 0 1 >/dev/null
[[ $(m "$p") == 755 && $(m "$p/sub") == 2775 && $(m "$p/plain") == 644 && $(m "$p/run") == 4755 && $(m "$p/sub/deep") == 644 && $(m "$temp/outside") == 600 ]]
"$temp/check" mode "$p" 0 777 1 >/dev/null; [[ $(m "$p") == 0 ]]; chmod 700 "$p"; [[ "$(m "$p/plain") $(m "$p/run") $(m "$p/sub")" == "0 4000 2111" ]] || { stat -c "%a %n" "$p"/*; exit 1; }
chmod 700 "$p/sub"
"$temp/check" mode "$p/link" 77 0 0 && exit 1; [[ $(m "$temp/outside") == 600 ]]
"$temp/check" mode /etc/hostname 2 0 0 && exit 1; true
echo 'Permission rules passed'

mkdir -p "$temp/fx"/{home,run}; chmod 700 "$temp/fx/run"; cp tests/fake-udisks.py "$temp/check" "$temp/fx/"; cp "$binary" "$temp/fx/RattleFiles"; cp "$LIB" "$temp/fx/gui.sh"
touch "$temp/fx"/{inside,mounted,operations}
cat >"$temp/fx/run.sh" <<'TEST'
set -euo pipefail
export DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"
python3 -I /fixture/fake-udisks.py & service=$!
trap 'kill $service' EXIT
for i in {1..40}; do [[ -e ready ]] && break; sleep .1; done
./check disks >list; cat >want <<'LIST'
removable|true|/dev/testdisk|Test Drive||34359738368|Disk
removable|false|/dev/test1|DEMO|vfat|17179869184|Mounted at /fixture/USB-Test
removable|false|/dev/test2|BACKUP|vfat|17179869184|Not mounted
internal|true|/dev/nvme0n1|Inner SSD||549755813888|Disk
internal|false|/dev/nvme0n1p1||swap|1073741824|Swap
internal|false|/dev/nvme0n1p2|system|btrfs|322122547200|Mounted at /
internal|false|/dev/nvme0n1p10||crypto_LUKS|107374182400|Encrypted
LIST
diff want list; touch inner_readonly; ./check disks | grep -q 'nvme0n1p2.*Read-only'; rm inner_readonly
[[ ! -s operations ]]
echo 'Disk overview passed'
if true; then
    ./RattleFiles /fixture/home & app=$!
    win=$(xdotool search --onlyvisible --sync --pid "$app" --name 'Rattle Files' | head -1); xdotool windowfocus "$win"; sleep .6
    xdotool mousemove --window "$win" 1087 28 click 1; sleep .4; xdotool key --delay 30 Up Up Up Up Up Up Up Up Up Up Up Return; sleep 1.2;
    xdotool search --onlyvisible --pid "$app" --name '^Disks and partitions$' | grep -q .; import -window root disks.png
    rm mounted; sleep 2; import -window root disks2.png; kill "$app"
    [[ ! -s operations ]]; echo 'Disk dialog passed'
fi
TEST
timeout 60 bwrap --unshare-all --die-with-parent --new-session --ro-bind /usr /usr --symlink usr/lib64 /lib64 --symlink usr/lib /lib --symlink usr/bin /bin \
    --ro-bind /etc /etc --dev /dev --proc /proc --tmpfs /tmp --bind "$temp/fx" /fixture --chdir /fixture --clearenv --setenv PATH /usr/bin \
    --setenv HOME /fixture/home --setenv LANG C.UTF-8 --setenv XDG_RUNTIME_DIR /fixture/run --setenv GIO_USE_VFS local --setenv GTK_THEME Adwaita --setenv SHOTS "${SHOTS:-}" \
    --setenv GDK_BACKEND x11 --setenv GSETTINGS_BACKEND memory --setenv NO_AT_BRIDGE 1 \
    dbus-run-session -- xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' bash run.sh
[[ -n ${SHOTS:-} ]] && cp "$temp/fx"/*.png "$SHOTS/"
mkdir "$temp/Work"; echo one >"$temp/Work/one"; mkdir "$temp/Work/dir"; echo two >"$temp/Work/dir/two"; chmod 640 "$temp/Work/one"; chmod 600 "$temp/Work/dir/two"
LIMIT=60 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$1.png"; }
focus() { d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .3; }
start "$HOME/Work"
key ctrl+a space; focus Properties; sleep .3; shot properties
# Permissions, Copy details, Close: Close holds the focus.
xdotool key shift+Tab shift+Tab Return; focus Permissions
xdotool key Tab Tab Tab Tab Tab Tab space; sleep .3; shot permissions; xdotool key Return; xdotool windowfocus "$win"
mode() { [[ $(stat -c %a "$1") == "$2" ]]; }
until_true mode Work/one 644; mode Work/dir 755; mode Work/dir/two 600
# The window refuses to close until it has seen the end of an operation.
sleep .8
stop
passed 'Permission dialog'

TEST
