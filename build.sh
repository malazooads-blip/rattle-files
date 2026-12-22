#!/usr/bin/env bash
# Build Rattle Files on x86-64 Linux. No Bazel or Rust toolchain required.
set -euo pipefail
cd "$(dirname "$0")"
: "${RATTLE_HOME:?Point RATTLE_HOME at the rattle/ subdirectory of anthropics/rattle}"
compiler=${RATTLE:-"$RATTLE_HOME/build/rattle"}
out=${BUILD_DIR:-"$PWD/.build"}
target=${OUTPUT:-"$PWD/RattleFiles"}
mkdir -p "$out"
libs=(core os access heap global alloc std)
common=(--library-crates core,os,access,heap,global,alloc,std)
flags=()
declare -a objects=() bodies=()
build() {
    local crate=$1 src=$2 dep task
    shift 2
    flags=("${common[@]}" --crate-name "$crate")
    for dep in "$@"; do
        flags+=(--interface "$out/$dep.interface" --codegen-interface "$out/$dep.codegen-interface")
    done
    if [[ $crate != rattle_files ]]; then
        for task in interface codegen-interface; do
            if [[ ! -s "$out/$crate.$task" ]]; then
                "$compiler" "$task" "${flags[@]}" --output "$out/$crate.$task" "$src"
            fi
        done
    fi
    if [[ ${OPTIMIZE:-1} == 1 ]]; then
        if [[ $crate == rattle_files || ! -s "$out/$crate.bodies" ]]; then
            echo "Compiling $crate"
            "$compiler" bodies "${flags[@]}" --output "$out/$crate.bodies" "$src"
        fi
        if [[ $crate == rattle_files ]]; then
            "$compiler" object -O3 --whole-program "${common[@]}" --crate-name "$crate" \
                --output "$out/app.o3" "$out/$crate.bodies" "${bodies[@]}"
            objects=("$out/app.o3")
        else
            bodies+=("$out/$crate.bodies")
        fi
        return
    fi
    if [[ $crate == rattle_files || ! -s "$out/$crate.object" ]]; then
        echo "Compiling $crate"
        "$compiler" object --baseline "${flags[@]}" --output "$out/$crate.object" "$src"
    fi
    objects+=("$out/$crate.object")
}
# The compiler and library must be from the same upstream revision.
for crate in "${libs[@]}"; do
    case "$crate" in
      core) deps=() ;;
      os|global) deps=(core) ;;
      access) deps=(core os) ;;
      heap) deps=(core access os) ;;
      alloc) deps=(core global) ;;
      std) deps=(core access alloc global heap os) ;;
    esac
    build "$crate" "$RATTLE_HOME/library/$crate/src/lib.rt" "${deps[@]}"
done
build rattle_files "$PWD/src/${ENTRY:-main}.rt" core std
common+=(--crate-name rattle_files)
"$compiler" imports "${common[@]}" --output "$out/imports.o" "${objects[@]}"
cc "$out/imports.o" -o "$out/image" -Wl,-z,noexecstack -l:libgstreamer-1.0.so.0 -l:libgstaudio-1.0.so.0 -l:libcairo.so.2 -l:libarchive.so.13 -l:libgtk-3.so.0 -l:libgdk-3.so.0 \
    -l:libgdk_pixbuf-2.0.so.0 -l:libgio-2.0.so.0 -l:libgobject-2.0.so.0 -l:libglib-2.0.so.0 -pthread
# Native UI callbacks use Rattle's unproved FFI mode.
"$compiler" link --unproved "${common[@]}" --foreign-stack 2097152 --image "$out/image" \
    --output "$out/RattleFiles" "${objects[@]}"
install -m 755 "$out/RattleFiles" "$target"
echo "Built $target"
