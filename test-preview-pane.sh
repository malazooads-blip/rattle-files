#!/usr/bin/env bash
# Sidebar previews: images, video frames, PDF pages, text and broken files.
source "$(dirname "$0")/tests/gui.sh"
for tool in ffmpeg pdftoppm; do command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }; done
mkdir "$temp/Files"; cd "$temp/Files"
magick -size 300x200 xc:'#e01010' 01.png
magick -size 9000x7000 xc:'#1010e0' 02-large.png
printf 'this is not a JPEG' >03-corrupt.jpg
magick -size 300x400 xc:'#e01010' xc:'#10c010' xc:'#1010e0' 04-pages.pdf
{ printf 'مرحبا بالعالم\nالسطر الثاني\nplain text\n'; for i in {1..90000}; do echo "line $i"; done; } >05-arabic.txt
head -c 90000 /dev/urandom >06-binary.dat
printf '%%PDF-1.4\nbroken' >07-broken.pdf
ffmpeg -v error -f lavfi -i color=0x10c010:s=320x180:d=2 -pix_fmt yuv420p 08-video.mp4
printf '#!/bin/sh\ntouch "$HOME/executed"\n' >09-script.sh; chmod +x 09-script.sh
printf 'not a movie' >10-broken.mp4
mkfifo 11-pipe
printf 'x%.0s' {1..300000} >12-one-line.txt
# Encrypted with a user password, made without extra tools.
python3 - 13-locked.pdf <<'PY'
import hashlib, sys
def rc4(key, data):
    s = list(range(256)); j = 0
    for i in range(256): j = (j + s[i] + key[i % len(key)]) & 255; s[i], s[j] = s[j], s[i]
    i = j = 0; out = bytearray()
    for b in data: i = (i + 1) & 255; j = (j + s[i]) & 255; s[i], s[j] = s[j], s[i]; out.append(b ^ s[(s[i] + s[j]) & 255])
    return bytes(out)
pad = bytes.fromhex('28BF4E5E4E758A4164004E56FFFA01082E2E00B6D0683E802F0CA9FE6453697A')
pw = (b'secret' + pad)[:32]; ident = b'0123456789abcdef'
o = rc4(hashlib.md5(pw).digest()[:5], pw)
key = hashlib.md5(pw + o + b'\xfc\xff\xff\xff' + ident).digest()[:5]
u = rc4(key, pad)
objs = ['<</Type/Catalog/Pages 2 0 R>>', '<</Type/Pages/Kids[3 0 R]/Count 1>>', '<</Type/Page/Parent 2 0 R/MediaBox[0 0 100 100]>>',
        '<</Filter/Standard/V 1/R 2/P -4/O<%s>/U<%s>>>' % (o.hex(), u.hex())]
data = b'%PDF-1.4\n'; at = []
for n, x in enumerate(objs, 1): at.append(len(data)); data += f'{n} 0 obj\n{x}\nendobj\n'.encode()
start = len(data)
data += b'xref\n0 5\n0000000000 65535 f \n' + b''.join(b'%010d 00000 n \n' % a for a in at)
data += b'trailer<</Size 5/Root 1 0 R/Encrypt 4 0 R/ID[<%s><%s>]>>\nstartxref\n%d\n%%%%EOF' % (ident.hex().encode(), ident.hex().encode(), start)
open(sys.argv[1], 'wb').write(data)
PY
LIMIT=120 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window "$win" "$SHOTS/$1.png"; }
# The preview fills the top of the sidebar.
colour() { local c; c=$(pixel 975 170); [[ $c == $1* ]]; }
start "$HOME/Files"; in_folder Files
click 1051 30; sleep .3
click 400 188; until_true colour E010; shot image
key Down; until_true colour 1010; shot large
key Down; sleep .5; shot corrupt
key Down; until_true colour E010; shot pdf
# Pages turn, zoom keeps the page, and the ends do nothing more.
page() { local x=$1 h; h=$(convert_y); click "$x" "$h"; }
convert_y() { echo "${PDF_Y:-402}"; }
page 862; sleep .4; until_true colour E010
page 926; until_true colour 10C0
page 926; until_true colour 1010
page 926; sleep .4; until_true colour 1010
page 1090; sleep .8; until_true colour 1010; shot zoomed
key Up; sleep .3; key Down; until_true colour E010
key Down; sleep .5; shot text
key Down; sleep .5; shot binary
key Down; sleep .5; shot broken-pdf
key Down; until_true colour 0; shot video
key Down; sleep .5; shot script; missing "$HOME/executed"
key Down; sleep 1; shot broken-video
key Down; sleep .5; shot pipe
key Down; sleep .6; shot one-line
key Down; sleep .5; shot locked
# Holding an arrow key ends on the preview of the last file.
xdotool key Home; sleep .2; for i in {1..6}; do xdotool key --delay 5 Down Down Down Up Up Up; done
until_true colour E010; key Down; until_true colour 1010
stop
missing "$HOME/executed"
passed 'Sidebar previews'
TEST
