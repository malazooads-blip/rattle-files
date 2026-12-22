# Stand-ins for the package tools, with their catalogs and a state folder.
# Nothing reaches the network or the real system. Source after tests/gui.sh.
mkdir -p "$temp"/{bin,state,data/applications,data/swcatalog/xml,system/appstream/flathub/x86_64/active}
for item in /usr/share/*; do
    case ${item##*/} in applications|swcatalog) ;; *) ln -s "$item" "$temp/data/" ;; esac
done
export XDG_DATA_DIRS="$temp/data" FLATPAK_SYSTEM_DIR="$temp/system" FLATPAK_USER_DIR="$temp/user-flatpak"
export PATH="$temp/bin:$PATH" STATE="$temp/state"

cat >"$temp/system/appstream/flathub/x86_64/active/appstream.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<components version="0.14">
  <component type="desktop-application">
    <id>org.example.Chess</id>
    <name>Chess Table</name>
    <name xml:lang="ar">شطرنج</name>
    <summary>Play chess &amp; analyse games</summary>
    <description><p>A board for two.</p></description>
    <categories><category>Game</category></categories>
    <releases><release version="4.2"/></releases>
  </component>
  <component type="desktop">
    <id>org.example.Paint</id>
    <name>Paint Box</name>
    <summary>Draw pictures</summary>
    <description><p>Brushes and layers.</p><ul><li>Layers</li></ul></description>
    <categories><category>Graphics</category></categories>
    <releases><release version="1.5"/></releases>
  </component>
  <component type="runtime"><id>org.example.Runtime</id><name>Runtime</name></component>
</components>
XML
cat >"$temp/data/swcatalog/xml/fedora.xml" <<'XML'
<components>
  <component type="desktop">
    <id>org.example.Player</id><pkgname>player</pkgname>
    <name>Media Player</name><summary>Plays music and films</summary>
    <categories><category>AudioVideo</category></categories>
  </component>
</components>
XML
printf '[Desktop Entry]\nType=Application\nName=Media Player\nIcon=multimedia-player\n' >"$temp/data/applications/player.desktop"
echo "player	3.0-1	$temp/data/applications/player.desktop" >"$temp/state/rpm"
: >"$temp/state/flatpak"

cat >"$temp/bin/flatpak" <<'SH'
#!/bin/bash
echo "flatpak $*" >>"$STATE/calls"
case "$1" in
    remotes) printf 'flathub\tuser\n' ;;
    list) cat "$STATE/flatpak" ;;
    remote-ls) if [[ $* == *--user* && -f $STATE/flatpak-updates ]]; then cat "$STATE/flatpak-updates"; fi ;;
    install) [[ -f $STATE/fail ]] && { echo 'error: no network' >&2; exit 1; }
             sleep "${SLOW:-0}"; printf '%s\t%s\t1.5\tuser\tflathub\n' "${@: -1}" "${@: -1}" >>"$STATE/flatpak" ;;
    update) rm -f "$STATE/flatpak-updates" ;;
    uninstall) sed -i "/^${@: -1}\t/d" "$STATE/flatpak" ;;
esac
SH
cat >"$temp/bin/rpm" <<'SH'
#!/bin/bash
echo "rpm $1" >>"$STATE/calls"
cat "$STATE/rpm"
SH
cat >"$temp/bin/dnf5" <<'SH'
#!/bin/bash
echo "dnf5 $*" | tr '\t\n' '  ' >>"$STATE/calls"; echo >>"$STATE/calls"
case "$*" in
    *--upgrades*) [[ -f $STATE/rpm-updated ]] || printf 'player\t3.1-1\tupdates\n' ;;
    *--whatrequires*) printf 'player-plugins\n' ;;
    download*) : ;;
    *) printf 'footool\t0.9\tfedora\tOld tool\nfootool\t1.0\tupdates\tTools for foo\n' ;;
esac
SH
cat >"$temp/bin/pkcon" <<'SH'
#!/bin/bash
echo "pkcon $*" >>"$STATE/calls"
case "$2" in
    remove) : >"$STATE/rpm" ;;
    update) : >"$STATE/rpm-updated" ;;
    install) printf '%s\t1.0\t/nowhere/applications/x.desktop\n' "$3" >>"$STATE/rpm" ;;
esac
SH
cat >"$temp/bin/snap" <<'SH'
#!/bin/bash
echo "snap $*" >>"$STATE/calls"
case "$1" in
    list) printf 'Name  Version  Rev  Tracking  Publisher  Notes\ncore22  1  2  latest  canonical  base\n'
          [[ -f $STATE/snap ]] && cat "$STATE/snap" ;;
    find) printf 'Name  Version  Publisher  Notes  Summary\nfoobox  2.0  someone*  classic  A box of foo\n' ;;
    refresh) [[ $2 == --list ]] && echo 'All snaps up to date.' >&2 ;;
    install) echo "foobox  2.0  1  latest  someone  classic" >>"$STATE/snap" ;;
    remove) rm -f "$STATE/snap" ;;
esac
exit 0
SH
# A release with one usable file among others.
printf '\x7fELF\x02\x01\x01\x00AI\x02 pretend application\n' >"$temp/state/image"
sha=$(sha256sum "$temp/state/image" | cut -d' ' -f1); size=$(stat -c %s "$temp/state/image")
cat >"$temp/state/release" <<JSON
{"tag_name":"v2.0","assets":[
 {"name":"Sketch-aarch64.AppImage","size":1,"browser_download_url":"https://example.invalid/arm"},
 {"name":"Sketch-x86_64.AppImage","size":$size,"digest":"sha256:$sha","browser_download_url":"https://example.invalid/sketch"}]}
JSON
cat >"$temp/state/feed" <<'JSON'
{"items":[{"name":"Sketch","description":"<p>Sketching pad</p>","categories":["Graphics"],"links":[{"type":"GitHub","url":"someone/sketch"}]},
 {"name":"NoSource","links":null}]}
JSON
cat >"$temp/bin/curl" <<'SH'
#!/bin/bash
echo "curl $*" >>"$STATE/calls"
out=; url="${@: -1}"
while [[ $# -gt 0 ]]; do [[ $1 == -o ]] && out=$2; shift; done
case "$url" in
    https://appimage.github.io/*) cp "$STATE/feed" "$out" ;;
    https://api.github.com/*) cat "$STATE/release" ;;
    https://example.invalid/sketch) cp "$STATE/image" "$out" ;;
    *) exit 22 ;;
esac
SH
chmod +x "$temp"/bin/*
