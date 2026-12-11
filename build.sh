#!/usr/bin/env bash
set -euo pipefail

build_reset=false
build_clean=false

# NOTE: Change the keyboard names, controller type and etc from here.
shield_left='charybdis_left'
shield_right='charybdis_right'
board='nice_nano_v2'

venv_dir="$HOME/venv/zmk"

# absolute path to script's directory not where you ran it
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$SCRIPT_DIR"

# activate python venv
source "$venv_dir/bin/activate"

# export Zephyr SDK env var
export ZEPHYR_TOOLCHAIN_VARIANT=zephyr
export ZEPHYR_SDK_INSTALL_DIR=$HOME/zephyr-sdk-0.17.0

# make sure west to use repo dir
cd "$ROOT_DIR"

# start timer
SECONDS=0

build_target() {
    local build_dir="$1"
    local shield="$2"
    local board="$3"

    local clean_opt=()
    if [[ "$build_clean" == true ]]; then
        clean_opt=(-p always)
    fi

    west build \
        -d "$build_dir" \
        "${clean_opt[@]}" \
        -b "$board" \
        -s zmk/app \
        -- \
        -DSHIELD="$shield" \
        -DZephyr_DIR="$ROOT_DIR/zephyr/share/zephyr-package/cmake" \
        -DZMK_CONFIG="$ROOT_DIR/config" \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5
}

build_target build/left "$shield_left" "$board"
build_target build/right "$shield_right" "$board"

if [[ "$build_reset" == true ]]; then
    build_target build/settings_reset settings_reset "$board"
fi

mkdir -p output/bak

# backup previous builds to directory: bak
[[ -f "output/$shield_left.uf2" ]] &&
    mv "output/$shield_left.uf2" output/bak

[[ -f "output/$shield_right.uf2" ]] &&
    mv "output/$shield_right.uf2" output/bak

[[ -f output/settings_reset.uf2 ]] &&
    mv output/settings_reset.uf2 output/bak

# copy newly built uf2 files to directory: output
[[ -f build/left/zephyr/zmk.uf2 ]] &&
    cp build/left/zephyr/zmk.uf2 "output/$shield_left.uf2"

[[ -f build/right/zephyr/zmk.uf2 ]] &&
    cp build/right/zephyr/zmk.uf2 "output/$shield_right.uf2"

[[ "$build_reset" == true && -f build/settings_reset/zephyr/zmk.uf2 ]] &&
    cp build/settings_reset/zephyr/zmk.uf2 output/settings_reset.uf2

echo -e "\n----------------------------------------------"
echo -e "\n Build done. (took ${SECONDS}s)"
echo -e "\n uf2 files are copied to the output directory."
echo -e "\n----------------------------------------------\n"

read -rp 'Open output directory with finder? [Y/n]: ' answer
if [[ -z "${answer,,}" || "${answer,,}" == 'y' ]]; then
    if command -v dolphin &>/dev/null; then
        dolphin ./output &
    elif command -v nautilus &>/dev/null; then
        nautilus ./output &
    elif command -v nemo &>/dev/null; then
        nemo ./output &
    elif command -v thunar &>/dev/null; then
        thunar ./output &
    elif command -v xdg-open &>/dev/null; then
        xdg-open ./output &
    elif command -v open &>/dev/null; then
        # macOS
        open ./output
    else
        echo "No file manager found. Output is at: $(realpath ./output)"
    fi
fi
