#!/usr/bin/env bash
# Install only for the current desktop user. Leave default applications alone.
set -euo pipefail
cd "$(dirname "$0")"
binary=${1:-./RattleFiles}
if [[ ! -x "$binary" || ! -f "$binary" ]]; then
    echo 'Build the application first or run install.sh in the extracted release.' >&2
    exit 1
fi
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
bin="$HOME/.local/bin"
apps="$data/applications"
icons="$data/icons/hicolor/scalable/apps"
docs="$data/doc/rattle-files"
if [[ $data != /* || $HOME != /* || $HOME == *$'\n'* || $HOME == *$'\r'* ]]; then
    echo 'HOME and XDG_DATA_HOME must be absolute desktop paths.' >&2
    exit 1
fi
mkdir -p "$bin" "$apps" "$icons" "$docs"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
# Quote the Exec argument according to the desktop entry specification.
executable=$(printf '%s' "$bin/rattle-files" | sed -e 's/["$`\\]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g')
while IFS= read -r line; do
    if [[ $line == Exec=* ]]; then
        printf 'Exec="%s" %%f\n' "$executable"
    else
        printf '%s\n' "$line"
    fi
done <rattle-files.desktop >"$scratch/rattle-files.desktop"
if command -v desktop-file-validate >/dev/null; then
    desktop-file-validate "$scratch/rattle-files.desktop"
fi
install -m 755 "$binary" "$scratch/rattle-files"
install -m 644 rattle-files.svg "$icons/rattle-files.svg"
install -m 644 NOTICES.txt "$docs/NOTICES.txt"
# Replace the executable atomically even if a previous copy is open.
staged=$(mktemp "$bin/.rattle-files.XXXXXXXX")
trap 'rm -rf -- "$scratch"; rm -f -- "$staged"' EXIT
install -m 755 "$scratch/rattle-files" "$staged"
mv -fT -- "$staged" "$bin/rattle-files"
install -m 644 "$scratch/rattle-files.desktop" "$apps/rattle-files.desktop"
if command -v update-desktop-database >/dev/null; then
    update-desktop-database "$apps" || true
fi
printf 'Installed Rattle Files in %s\n' "$bin"
