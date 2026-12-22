# Building ZMK firmware locally

How to build ZMK keyboard firmware locally without using Docker on Apple silicon
macOS and Arch Linux.

## Overview

Build time comparison:

| Build Method         | Time            | Speedup        |
| -------------------- | --------------- | -------------- |
| GitHub Actions       | ~2 minutes      | 1x             |
| Local (Apple M1 Pro) | **~12 seconds** | **10x faster** |

**GitHub Actions** are significantly slower because it runs on fresh VM every time.

> [!NOTE]
> This `README.md` is for instructions only - you do **_NOT_** need to clone this
> repository.

## Table of contents

- [1. Install dependencies](#1-install-dependencies)
- [2. Setup Zephyr SDK](#2-setup-zephyr-sdk)
- [3. Create Python virtual environment](#3-create-python-virtual-environment)
- [4. Install West](#4-install-west)
  - [Initialize workspace](#initialize-workspace)
- [5. Build script](#5-build-script)
  - [Arguments](#arguments)
  - [Build options](#build-options)
  - [Building with display](#building-with-display)
  - [Generated firmware files](#generated-firmware-files)
- [Troubleshooting](#troubleshooting)
  - [Configuring incomplete, errors occurred!](#configuring-incomplete-errors-occurred)
  - [Invalid SHIELD](#invalid-shield)
- [See also](#see-also)

---

## 1. Install dependencies

**macOS (Apple Silicon)**:

```sh
brew install cmake ninja gperf python3 ccache qemu dtc wget openocd llvm
```

**Arch Linux**:

```sh
sudo pacman -Syu cmake ninja gperf python ccache qemu dtc wget openocd llvm base-devel
```

---

## 2. Setup Zephyr SDK

- [Zephyr SDK releases](https://github.com/zephyrproject-rtos/sdk-ng/releases)

**macOS (Apple Silicon)**:

```sh
cd ~

wget https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v0.17.0/zephyr-sdk-0.17.0_macos-aarch64.tar.xz

tar -xf zephyr-sdk-0.17.0_macos-aarch64.tar.xz

cd zephyr-sdk-0.17.0
./setup.sh

rm ~/zephyr-sdk-0.17.0_macos-aarch64.tar.xz
```

**Arch Linux (x86_64)**

```sh
cd ~

wget https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v0.17.0/zephyr-sdk-0.17.0_linux-x86_64.tar.xz

tar -xf zephyr-sdk-0.17.0_linux-x86_64.tar.xz

cd zephyr-sdk-0.17.0
./setup.sh

rm ~/zephyr-sdk-0.17.0_linux-x86_64.tar.xz
```

---

## 3. Create Python virtual environment

Create a Python virtual environment for ZMK development.

```sh
mkdir -p ~/venv

python3 -m venv "$HOME/venv/zmk"

# Activate the virtual environment
source ~/venv/zmk/bin/activate
```

---

## 4. Install West

```sh
# Update pip itself
pip3 install -U pip

pip3 install west pyelftools
```

### Initialize workspace

Run the following commands from the root of your ZMK keyboard repository.

Initialize the West workspace:

```sh
west init -l config
```

Fetch the project dependencies:

```sh
west update
```

Export the Zephyr CMake package:

```sh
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

> [!IMPORTANT]
> Open `build.sh` and change the values of `shield_left`, `shield_right` and
> `board` to fit your keyboard.

Execute the build script:

```sh
./build.sh
```

### Arguments

```sh
./build.sh -r -c

# or
./build.sh -rc
```

- `-r`: Build reset file
- `-c`: Perform clean build

The script performs the following operations:

1. Activates the Python virtual environment.
2. Sources the Zephyr SDK environment.
3. Builds the left and right keyboard halves.
4. Builds the settings-reset firmware when enabled.
5. Backs up previously generated firmware files to `output/bak/`.
6. Copies the generated UF2 files into `output/`.
7. Optionally opens the output directory.

> [!TIP]
> Add `output` directory to `.gitignore`.

### Build options

The build script uses the following West and CMake options:

| Option                           | Description                                          |
| -------------------------------- | ---------------------------------------------------- |
| `west build`                     | Invokes the Zephyr build system.                     |
| `-d`                             | Specifies the build directory.                       |
| `-p always`                      | Performs a pristine build.                           |
| `-b`                             | Specifies the target board.                          |
| `-s`                             | Specifies the application source directory.          |
| `--`                             | Separates West arguments from CMake arguments.       |
| `-DSHIELD`                       | Specifies the ZMK keyboard shield.                   |
| `-DZMK_CONFIG`                   | Specifies the ZMK configuration directory.           |
| `-DBOARD_ROOT`                   | Adds a custom board root directory.                  |
| `-DCMAKE_POLICY_VERSION_MINIMUM` | Sets the minimum CMake policy compatibility version. |

The default target board in this configuration is `nice_nano_v2`.

### Building with display

For keyboards using the [nice!view display](https://nicekeyboards.com/nice-view/),
modify the shield configuration in the build script.

For a standard nice!view configuration:

```sh
-D SHIELD="charybdis_left nice_view"
```

For a nice!view adapter configuration:

```sh
-D SHIELD="charybdis_left nice_view_adapter nice_view"
```

Apply the corresponding shield configuration to the right half.

### Generated firmware files

After a successful build, the generated UF2 files are available at:

| Firmware       | Output path                           |
| -------------- | ------------------------------------- |
| Left half      | `build/left/zephyr/zmk.uf2`           |
| Right half     | `build/right/zephyr/zmk.uf2`          |
| Settings reset | `build/settings_reset/zephyr/zmk.uf2` |

The build script copies these files into `output/`.

---

## Troubleshooting

### `Configuring incomplete, errors occurred!`

Remove `build` directory and then try running `build.sh` again.

### `Invalid SHIELD;`

If you have the `board/` outside `config/` then West will not find it and fail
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

---

## See also

- [ZMK Documentation](https://zmk.dev/docs)
- [ZMK Firmware Repository](https://github.com/zmkfirmware/zmk)
- [Zephyr Documentation](https://docs.zephyrproject.org/)
- [Zephyr SDK Releases](https://github.com/zephyrproject-rtos/sdk-ng/releases)
- [West Documentation](https://docs.zephyrproject.org/latest/develop/west/index.html)
