# Charybdis ZMK

How to build ZMK keyboard firmware locally without Docker on Apple silicon Mac
and Arch Linux.

Build time performance comparison:

| Build Method         | Time            | Speedup        |
| -------------------- | --------------- | -------------- |
| GitHub Actions       | ~2 minutes      | 1x             |
| Local (Apple M1 Pro) | **~12 seconds** | **10x faster** |

**GitHub Action** is significantly slower because every step runs on a fresh VM.

> [!NOTE]
> This `README.md` is only for instructions - you do not need to clone this
> repository.

## Table of contents

- [1. Installing dependencies](#1-install-dependencies)
- [2. Installing Zephyr SDK](#2-install-zephyr-sdk)
- [3. Creating python venv](#3-creat-python-virtual-environment)
- [4. Install west](#4-install-west)
  - [Stup west](#setup-west)
- [5. Build script](#5-build-script)
  - [What build script does](#what-build-script-does)
  - [Building with a display](#building-with-a-display)
  - [Generated firmware files](#generated-firmware-files)
- [Troubleshooting](#troubleshooting)
  - [Configuring incomplete](#configuring-incomplete-errors-occurred)
  - [Invalid SHIELD](#invalid-shield)

---

## 1. Install dependencies

**macOS**:

```sh
brew install cmake ninja gperf python3 ccache qemu dtc wget openocd llvm
```

**Arch Linux**:

```sh
sudo pacman -Syu cmake ninja gperf python ccache qemu dtc wget openocd llvm base-devel
```

---

## 2. Install Zephyr SDK

- [GitHub - zephyrproject](https://github.com/zephyrproject-rtos/sdk-ng/releases/tag/v1.0.1)

**macOS**:

```sh
cd ~

wget https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v0.17.0/zephyr-sdk-0.17.0_macos-aarch64.tar.xz
tar xvf zephyr-sdk-0.17.0_macos-aarch64.tar.xz

rm ~/zephyr-sdk-0.17.0_macos-aarch64.tar.xz

cd zephyr-sdk-0.17.0
./setup.sh
```

**Arch Linux (x86)**:

```sh
cd ~

wget https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v0.17.0/zephyr-sdk-0.17.0_linux-x86_64.tar.xz
tar xvf zephyr-sdk-0.17.0_linux-x86_64.tar.xz

rm ~/zephyr-sdk-0.17.0_linux-x86_64.tar.xz

cd zephyr-sdk-0.17.0
./setup.sh
```

---

## 3. Creat python virtual environment

```sh
# Create a directory for venvs
mkdir -p ~/venv

# Create the zmk venv under ~/venv
python3 -m venv ~/venv/zmk

source ~/venv/zmk/bin/activate
```

---

## 4. Install west

> [!IMPORTANT]
> With the python virtual environment active.

```sh
# Update pip itself
pip3 install -U pip

pip3 install west pyelftools
```

### Setup west

This initializes the project and downloads the required Zephyr/ZMK dependencies.

```sh
west init -l config

# This will take some time
west update

# Export environment variables
west zephyr-export
```

> [!TIP]
> These commands will create `.west`, `build`, `modules`, `output`,
> `zephyr` and `zmk` directories, which you should add to `.gitignore`.

---

## 5. Build script

Inside your ZMK keyboard repository download my build script:

```sh
curl -fLO https://raw.githubusercontent.com/unemotioned/charybdis-zmk/main/build.sh

# Make the script executable
chmod +x build.sh
```

Execute the build script:

```sh
./build.sh
```

> [!TIP]
> Add `output` directory to `.gitignore`.

### What build script does

1. Activate python venv
2. Source Zephyr SDK env var
3. Build left, right and reset (if enabled) files
4. Backup previously built files to `output/bak`
5. Copy `uf2` files to `output`
6. Prompt to open the `output` directory (default: _Yes_)

What each options do:

- `west build`: Runs the Zephyr/ZMK build system.

- `-d build/left`: Stores build output in the build/left directory.

- `-p always`: Forces a pristine build by removing the existing
  build directory before configuring the project.

- `-b nice_nano_v2`: Targets the nice!nano v2 microcontroller board.

- `-s zmk/app`: Specifies the ZMK application source directory.

- `--`: Separates west build arguments from CMake arguments passed to Zephyr.

- `-DSHIELD="charybdis_left"`: Selects the keyboard shield to build. In this
  case, the left half of the Charybdis keyboard.

- `-DZMK_CONFIG="$PWD/config"`: Uses your custom ZMK configuration directory
  from the current project.

- `-DCMAKE_POLICY_VERSION_MINIMUM=3.5`: Helps maintain compatibility with older
  CMake projects when using newer CMake versions.

### Building with a display

- If you're using [nice view](https://nicekeyboards.com/nice-view/) display change
  the keyboard name to `charybdis_left nice_view` or to
  `charybdis_left nice_view_adapter nice_view`

### Generated firmware files

The resulting firmware files will be located at:

- `build/left/zephyr/zmk.uf2`
- `build/right/zephyr/zmk.uf2`
- `build/settings_reset/zephyr/zmk.uf2`

---

## Troubleshooting

### `Configuring incomplete, errors occurred!`

Remove `build` directory and then try running `build.sh` again.

---

### `Invalid SHIELD;`

If you have the `board/` outside `config/` then west will not find it and fail
at build time.

- Move `board/` under `config/` or ...

- Add following option at the `$ west build` to make it look at `board/` under
  project root.

```sh
west build -- -DBOARD_ROOT="$PWD"
```

In `build.sh` change it to:

```sh
west build \
    -d "$build_dir" \
    -p always \
    -b "$controller" \
    -s zmk/app \
    -- \
    -DSHIELD="$shield" \
    -DZMK_CONFIG="$ROOT_DIR/config" \
    -DBOARD_ROOT="$ROOT_DIR" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5
```
