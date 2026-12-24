#!/usr/bin/env bash
# Create, list and extract archives, including hostile and damaged ones.
set -euo pipefail
cd "$(dirname "$0")"
for tool in 7z python3 unshare; do command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }; done
temp=$(mktemp -d "${TMPDIR:-/tmp}/rattle-archives.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
ENTRY=check_archive OUTPUT="$temp/check" ./build.sh >/dev/null
export HOME="$temp/home" XDG_DATA_HOME="$temp/home/share" GIO_USE_VFS=local LANG=C.UTF-8 TZ=UTC
mkdir -p "$temp"/{home/share,work}; cd "$temp/work"
trap 'echo "Failed: $BASH_COMMAND (line $LINENO)" >&2' ERR
run() { timeout 60 "$temp/check" "$@"; }
fails() { local want=$1 out; shift; if out=$(run "$@"); then echo "Expected failure: $*" >&2; return 1; fi; [[ $out == *"$want"* ]] || { echo "Unexpected message: $out" >&2; return 1; }; }
clean() { [[ -z $(find . -name '.rattle-work-*') ]]; }
same() { diff -r --no-dereference "$1" "$2"; [[ $(cd "$1" && find . -type f -printf '%P %m %Ts\n' | sort) == $(cd "$2" && find . -type f -printf '%P %m %Ts\n' | sort) ]]; }
mkdir -p src/"مجلد عربي/داخلي" src/empty; echo 'نص' >src/"مجلد عربي/داخلي/ملف نصي.txt"
head -c 3000000 /dev/urandom >src/random.bin; seq 200000 >src/numbers.txt; : >src/zero
echo quote >src/"a 'quoted\" name"; echo dash >src/-dash; chmod 750 src/-dash; touch -d '2024-02-29 12:00' src/zero
echo second >second.txt; echo 'مرحبا' >'ثان.txt'
for spec in ZIP:.zip 7z:.7z TAR:.tar TAR.GZ:.tar.gz TAR.XZ:.tar.xz; do
    kind=${spec%%:*} suffix=${spec#*:}
    for level in 0 6 9; do
        [[ $level == 0 || $level == 9 || $kind != TAR ]] || continue
        run create "out$suffix" "$kind" "$level" src second.txt 'ثان.txt' >/dev/null
        run extract "out$suffix" >/dev/null
        same src out/src; cmp second.txt out/second.txt; cmp 'ثان.txt' 'out/ثان.txt'
        [[ -d out/src/empty ]]; 7z t "out$suffix" >/dev/null
        fails 'already has' extract "out$suffix"
        fails 'already in use' create "out$suffix" "$kind" 6 second.txt
        rm -r out "out$suffix"
    done
done
clean; echo 'Round trips for every format and level passed'
# Links stay links in TAR. Selection takes one branch only.
mkdir linked; echo x >linked/file; ln -s file linked/soft; ln linked/file linked/hard
run create linked.tar.gz TAR.GZ 6 linked >/dev/null; run extract linked.tar.gz picked >/dev/null
[[ $(readlink picked/linked/soft) == file ]]; cmp linked/file picked/linked/hard
run create all.zip ZIP 6 src >/dev/null; run extract all.zip part "src/مجلد عربي" src/zero >/dev/null
[[ -f "part/src/مجلد عربي/داخلي/ملف نصي.txt" && -f part/src/zero && ! -e part/src/random.bin ]]
[[ $(run list all.zip) == *"src/مجلد عربي/داخلي/ملف نصي.txt"* ]]
echo 'Links, listing and selected entries passed'
# Passwords for the built-in and the 7z writer.
for spec in ZIP:.zip 7z:.7z; do
    kind=${spec%%:*} suffix=${spec#*:}
    ARCHIVE_PASSWORD='سر "$x' run create "lock$suffix" "$kind" 6 src second.txt >/dev/null
    fails 'protected by a password' extract "lock$suffix"
    ARCHIVE_PASSWORD=wrong fails 'password is not correct' extract "lock$suffix"
    clean; missing=1; [[ ! -e lock ]]
    ARCHIVE_PASSWORD='سر "$x' run extract "lock$suffix" >/dev/null; same src lock/src; rm -r lock
    ARCHIVE_PASSWORD='سر "$x' run extract "lock$suffix" one src/zero >/dev/null; [[ -f one/src/zero && ! -e one/second.txt ]]; rm -r one
    [[ $(ARCHIVE_PASSWORD='سر "$x' run list "lock$suffix") == *random.bin* ]]
done
fails 'protected' list lock.7z
ARCHIVE_PASSWORD=x fails 'does not support passwords' create no.tar TAR 6 src
echo 'Passwords passed'
# The original goes to the private Trash only after a complete extraction.
cp all.zip gone.zip; run discard gone.zip >/dev/null; [[ -d gone && ! -e gone.zip ]]
head -c 2000000 all.zip >cut.zip; fails 'damaged' discard cut.zip; [[ -e cut.zip && ! -e cut ]]
run create whole.tar.xz TAR.XZ 6 src >/dev/null; head -c 1500000 whole.tar.xz >cut.tar.xz; fails '' extract cut.tar.xz; [[ ! -e cut ]]
echo garbage >bad.7z; fails 'damaged' extract bad.7z; echo garbage >bad.rar; fails 'damaged' extract bad.rar
clean; echo 'Damaged archives passed'
# Large enough for several threads: the same result, and one bad entry stops all.
mkdir -p many/{a,b/c}; for i in {1..60}; do head -c 90000 /dev/urandom >"many/a/$i"; seq "$i" 9000 >"many/b/c/$i"; done; chmod 750 many/a/7
run create many.zip ZIP 6 many >/dev/null; run extract many.zip crew >/dev/null; same many crew/many; rm -r crew
run create many.7z 7z 6 many >/dev/null; run extract many.7z crew >/dev/null; same many crew/many; rm -r crew
python3 - <<'PY'
import zipfile
z = zipfile.ZipFile('many.zip'); i = z.getinfo('many/a/40')
data = bytearray(open('many.zip', 'rb').read()); at = i.header_offset + 45000; data[at:at + 200] = bytes(200)
open('hurt.zip', 'wb').write(data)
PY
fails 'damaged' extract hurt.zip; [[ ! -e hurt ]]; clean
ln -s /etc many/out; 7z a -snl links.7z many >/dev/null; fails 'link that leaves' extract links.7z; [[ ! -e links ]]; clean
# Both ways of extracting can wait and can be cancelled.
mkdir slow; for i in 1 2 3 4; do seq "$i" 9000000 >"slow/$i"; done
for name in slow.zip slow.7z; do
    7z a -mx=1 "$name" slow >/dev/null
    [[ $(ARCHIVE_PAUSE=1 run extract "$name" waited) == held* ]]; diff -r slow waited/slow; rm -r waited
    ARCHIVE_CANCEL=120 run extract "$name" x >/dev/null && exit 1 || [[ $? == 2 ]]
    [[ ! -e x ]]; clean
done
rm -r slow slow.*
echo 'Shared extraction passed'
python3 - <<'PY'
import io, tarfile, zipfile, warnings
warnings.simplefilter('ignore')
def tar(name, *items):
    with tarfile.open(name, 'w') as t:
        for n, kind, link in items:
            i = tarfile.TarInfo(n); i.type = kind; i.linkname = link; data = b'evil'
            if kind == tarfile.REGTYPE: i.size = 4; t.addfile(i, io.BytesIO(data))
            else: t.addfile(i)
R, S, L, F = tarfile.REGTYPE, tarfile.SYMTYPE, tarfile.LNKTYPE, tarfile.FIFOTYPE
tar('up.tar', ('../escaped', R, '')); tar('abs.tar', ('/tmp/escaped', R, '')); tar('deep.tar', ('a/../../escaped', R, ''))
tar('through.tar', ('l', S, '..'), ('l/escaped', R, '')); tar('out.tar', ('l', S, '../../secret'))
tar('absolute.tar', ('l', S, '/etc/passwd')); tar('hard.tar', ('h', L, '../second.txt'))
tar('chain.tar', ('a/b/c', R, ''), ('d', S, 'a/b'), ('e', S, 'd/../../..'))
tar('fifo.tar', ('pipe', F, '')); tar('twice.tar', ('same', R, ''), ('same', R, ''))
tar('legit.tar', ('./', tarfile.DIRTYPE, ''), ('./a/x', R, ''), ('./b', S, 'a/x'))
for name, entry in (('up.zip', '../escaped'), ('back.zip', '..\\escaped'), ('twice.zip', 'same')):
    with zipfile.ZipFile(name, 'w') as z:
        z.writestr(entry, 'evil')
        if name == 'twice.zip': z.writestr(entry, 'evil')
with zipfile.ZipFile('link.zip', 'w') as z:
    i = zipfile.ZipInfo('l'); i.create_system = 3; i.external_attr = 0o120777 << 16; z.writestr(i, '/etc/passwd')
with zipfile.ZipFile('bomb.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    with z.open('zeros', 'w', force_zip64=True) as f:
        for _ in range(1300): f.write(bytes(1 << 20))
with zipfile.ZipFile('old.zip', 'w') as z: z.writestr('x', 'y')
PY
for name in up.tar abs.tar deep.tar up.zip back.zip hard.tar; do fails 'unsafe path' extract "$name" x; done
for name in out.tar absolute.tar chain.tar; do fails 'link that leaves' extract "$name" x; done
fails '' extract through.tar x; fails 'special file' extract fifo.tar x; fails 'link' extract link.zip x
fails 'twice' extract twice.tar x; fails 'twice' extract twice.zip x
run extract legit.tar fine >/dev/null; [[ $(cat fine/b) == evil ]]
[[ ! -e x && ! -e escaped && ! -e ../escaped && ! -e /tmp/escaped ]]; clean
echo 'Unsafe paths, links, special files and duplicates passed'
fails 'expands' extract bomb.zip x; clean
ARCHIVE_CANCEL=60 run extract bomb.zip x >/dev/null && exit 1 || [[ $? == 2 ]]
head -c 60000000 /dev/urandom >large.bin
ARCHIVE_CANCEL=150 run create large.tar.xz TAR.XZ 9 large.bin >/dev/null && exit 1 || [[ $? == 2 ]]
ARCHIVE_PASSWORD=p ARCHIVE_CANCEL=150 run create large.7z 7z 9 large.bin >/dev/null && exit 1 || [[ $? == 2 ]]
[[ ! -e x && ! -e large.tar.xz && ! -e large.7z ]]; clean
echo 'Expansion limit and cancellation passed'
# A nearly full filesystem.
run create big.tar TAR 0 large.bin >/dev/null; mkdir small
unshare -Urm bash -euc 'mount -t tmpfs -o size=70m tmpfs small; cp big.tar small/; cd small
    out=$(timeout 60 "$0" extract big.tar) && exit 1; [[ $out == *space* && $(ls -A) == big.tar ]]
    out=$(timeout 60 "$0" create copy.tar TAR 0 big.tar) && exit 1; [[ $out == *space* && $(ls -A) == big.tar ]]' "$temp/check"
echo 'Insufficient space passed'
# A stand-in RAR writer shows the arguments the real one would get.
if [[ -e /usr/bin/rar ]]; then run create real.rar RAR 6 src >/dev/null; run extract real.rar >/dev/null; same src real/src; echo 'RAR creation passed'
else fails '' create none.rar RAR 6 src; echo 'RAR creation is unavailable without the rar tool'; fi
