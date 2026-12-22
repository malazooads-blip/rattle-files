#!/usr/bin/env bash
# Compare filtered recursive searches with independent file manifests.
set -euo pipefail
cd "$(dirname "$0")"
temp=$(mktemp -d "${TMPDIR:-/tmp}/rattle-search.XXXXXXXX")
trap 'chmod -R u+rwX "$temp"; rm -rf -- "$temp"' EXIT
ENTRY=check_search OUTPUT="$temp/check" ./build.sh >/dev/null
export HOME="$temp/home" XDG_DATA_HOME="$temp/home/share" GIO_USE_VFS=local LANG=C.UTF-8 TZ=Asia/Riyadh
t="$temp/tree"; mkdir -p "$HOME" "$t"/{.hidden/.deep,node_modules/x,Sub/.git,many,sealed,"مجلد"}; cd "$t"
echo node_modules >.gitignore
touch movie.mp4 Sub/movie.mp4 Sub/movie.mp4.bak Sub/MOVIE.MP4 .hidden/.deep/clip.mp4 node_modules/x/y.mp4 Sub/.git/z.MKV .hidden/.mp4 Sub/a.tar.gz Sub/b.gz
mkdir Sub/folder.mp4; touch "Sub/[x]*.txt" "مجلد/ملف قديم.txt" Sub/Report-2024.txt Sub/report-24.txt sealed/secret.mp4
ln -s .. Sub/loop; ln -s loop2 Sub/loop1; ln -s loop1 Sub/loop2; ln -s /etc Sub/outside
head -c 1000 /dev/zero >Sub/kb.bin; head -c 1024 /dev/zero >Sub/kib.bin; head -c 1500000 /dev/zero >Sub/mb.bin
touch -d '2024-02-28 23:59:59' Sub/before; touch -d '2024-02-29 00:00:00' Sub/first; touch -d '2024-02-29 12:00:00' Sub/noon
touch -d '2024-02-29 23:59:59.9' Sub/last; touch -d '2024-03-01 00:00:00' Sub/next
(cd many; seq -f 'hit-%05.0f.log' 12000 | xargs touch); chmod 000 sealed
trap 'echo "Failed: $BASH_COMMAND (line $LINENO)" >&2' ERR
same() { diff <(sort) <("$temp/check" "$t" 2>"$temp/skipped" | sort); }
bad() { local out; if out=$("$temp/check" "$t"); then return 1; fi; [[ $out == *"$1"* ]]; }
f() { find "$t" -mindepth 1 -not -path "$t/sealed/*" "$@" 2>/dev/null || true; }
f -type f -iname '?*.mp4' | EXT=mp4 same; [[ $(EXT=mp4 "$temp/check" "$t" 2>/dev/null) != *.bak* ]]
f -type f \( -iname '?*.mp4' -o -iname '?*.mkv' \) | EXT='.mp4, *.MKV' same
f -type f -name '?*.mp4' | EXT=mp4 CASE=1 same; f -type f -name '*.tar.gz' | EXT=tar.gz same
grep -q 'sealed — ' "$temp/skipped"
f -iname '*report*' | Q=REPORT same; f -name '*Report*' | Q=Report CASE=1 same; f -name '*ملف*' | Q=ملف same
f -iname 'report-??.txt' | Q='report-??.txt' HOW=glob same; f -iname '[m-r]*' | Q='[m-r]*' HOW=glob same
f -name '\[x\]\**' | Q='[[]x]*.txt' HOW=glob same; f -name '\[x\]\*.txt' | Q='[x]*' same
f -printf '%p\t%f\n' | grep -iP '\treport-\d{4}[^\t]*$' | cut -f1 | Q='^report-\d{4}' HOW=regex same
f \( -type d -o -lname .. -o -lname /etc \) | KIND=2 same; f -not -type d -not -lname .. -not -lname /etc | KIND=1 same
f -type f -size -1001c -size +999c | LEAST='1 KB' MOST='1000' same; f -type f -size +1023c | LEAST='1 KiB' same
f -type f -size +1499999c -not -name 'x' | LEAST='1.5MB' KIND=1 same
f -newermt '2024-02-29 00:00:00' -not -newermt '2024-03-01 00:00:00' -not -name next | cat - <(echo "$t/Sub/first") | sort -u | AFTER=2024/02/29 BEFORE='٢٠٢٤/٠٢/٢٩' same
f -type f -name 'hit-*.log' | EXT=log same; [[ $(EXT=log "$temp/check" "$t" 2>/dev/null | wc -l) == 12000 ]]
f -type f -iname '*movie*.mp4' -size -1c | Q=movie EXT=mp4 MOST=0 AFTER=2025-01-01 same
Q='(' HOW=regex bad ''; AFTER=2023/02/29 bad 'not a date'; LEAST='5 apples' bad 'not a size'; LEAST=5M MOST=1M bad smallest
echo 'Filtered searches match the independent manifests.'
