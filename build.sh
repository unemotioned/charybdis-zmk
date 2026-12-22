#!/usr/bin/env bash
set -euo pipefail

# TODO: Move this script into separate repository and add it as submodule

# TODO: Activate reset and clean by arguments when running the script
build_reset=false
build_clean=false

# TODO: Get shield names and board name by parsing `build.yaml` with `yq`
readonly shield_left='charybdis_left'
readonly shield_right='charybdis_right'
readonly board='nice_nano_v2'

# TODO: Consider changing it to .venv/zmk
readonly venv_dir="$HOME/venv/zmk"

# absolute path to script's directory not where you ran it
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$SCRIPT_DIR"

# activate Python virtual environment
if [[ ! -f "$venv_dir/bin/activate" ]]; then
    printf 'Error: Python virtual environment not found: %s\n' "$venv_dir" >&2
    exit 1
fi

source "$venv_dir/bin/activate"

# export Zephyr SDK environment variables
export ZEPHYR_TOOLCHAIN_VARIANT=zephyr
export ZEPHYR_SDK_INSTALL_DIR="$HOME/zephyr-sdk-0.17.0"

# make sure West to use repository directory
cd "$ROOT_DIR"

# start timer
SECONDS=0

build_target() {
    local build_dir="$1"
    local shield="$2"
    local board="$3"

    local clean_opt=()
    if "$build_clean"; then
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

if "$build_reset"; then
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

clear -x || true
printf "\n%s\n" "-----------------------------------------------"
printf "%s\n" "Build complete! (Took ${SECONDS}s)"
printf "%s\n" "UF2 files are copied to the \"output\" directory."
printf "%s\n\n" "-----------------------------------------------"

read -rp 'Open output directory with file explorer? [Y/n]: ' answer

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
        printf 'No file explorer found. Output is at: %s\n' "$(realpath ./output)"
    fi
fi
