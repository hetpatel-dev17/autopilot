#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cache="${AUTOPILOT_CACHE:-$HOME/.cache/oceanlabz-autopilot}"
upstream_revision=caa5f0d2725b1f1ccffce2c209bc8199f9502a62
idf_revision=1b459d9c4950395dec12ce19256c73f9a41e306f
board=esp32s3oceanlabzcam
hwdef="libraries/AP_HAL_ESP32/hwdef/$board/hwdef.dat"
local_sources="$(dirname "$repo")"
mkdir -p "$cache"
exec 9>"$cache/build.lock"
flock 9

if [[ ! -d "$cache/esp-idf/.git" ]]; then
    if [[ -d "$local_sources/esp-idf/.git" ]]; then
        git clone "$local_sources/esp-idf" "$cache/esp-idf"
        git -C "$cache/esp-idf" remote set-url origin https://github.com/espressif/esp-idf.git
    else
        git clone --depth 1 --branch v5.3.4 https://github.com/espressif/esp-idf.git "$cache/esp-idf"
    fi
fi
export IDF_PATH="$cache/esp-idf"
test "$(git -C "$IDF_PATH" rev-parse HEAD)" = "$idf_revision"

if [[ ! -d "$cache/ardupilot/.git" ]]; then
    if [[ -d "$local_sources/ardupilot/.git" ]]; then
        git clone "$local_sources/ardupilot" "$cache/ardupilot"
        git -C "$cache/ardupilot" remote set-url origin https://github.com/ArduPilot/ardupilot.git
    else
        git init "$cache/ardupilot"
        git -C "$cache/ardupilot" remote add origin https://github.com/ArduPilot/ardupilot.git
        git -C "$cache/ardupilot" fetch --depth 1 origin "$upstream_revision"
        git -C "$cache/ardupilot" checkout --detach FETCH_HEAD
    fi
fi
cd "$cache/ardupilot"
test "$(git rev-parse HEAD)" = "$upstream_revision"
git submodule update --init --depth 1 --jobs 8 modules/waf modules/mavlink modules/littlefs

# Bluetooth mesh is unused by this firmware. The remaining ESP-IDF components
# need their source trees for CMake dependency discovery.
git -C "$IDF_PATH" submodule init
git -C "$IDF_PATH" submodule status |
    awk '$1 ~ /^[-+]/ && $2 !~ /esp_ble_mesh/ { print $2 }' |
    xargs -r -P 4 -n 1 git -C "$IDF_PATH" submodule update --depth 1

compiler="${AUTOPILOT_COMPILER_BIN:-/opt/xtensa-esp-elf/bin}"
if [[ ! -x "$compiler/xtensa-esp32s3-elf-g++" ]]; then
    printf 'Set AUTOPILOT_COMPILER_BIN to the Linux ESP-IDF 5.3 Xtensa toolchain bin directory.\n' >&2
    exit 1
fi
"$compiler/xtensa-esp32s3-elf-g++" --version | grep -F 'esp-13.2.0_20240530' >/dev/null
export IDF_TOOLS_PATH="$cache/idf-tools"
export ESP_ROM_ELF_DIR="$IDF_TOOLS_PATH/tools/esp-rom-elfs/20240305/"
if [[ ! -f "$ESP_ROM_ELF_DIR/esp32s3_rev0_rom.elf" ]]; then
    /usr/bin/python3 "$IDF_PATH/tools/idf_tools.py" install esp-rom-elfs
fi
export IDF_PYTHON_ENV_PATH="$IDF_TOOLS_PATH/python_env/idf5.3_py3.12_env"
if [[ ! -f "$IDF_PYTHON_ENV_PATH/.autopilot-ready" ]]; then
    env -u VIRTUAL_ENV /usr/bin/python3 "$IDF_PATH/tools/idf_tools.py" install-python-env
    "$IDF_PYTHON_ENV_PATH/bin/python" -m pip install empy==3.3.4 pexpect future lxml pymavlink
    touch "$IDF_PYTHON_ENV_PATH/.autopilot-ready"
fi
export PATH="$compiler:$IDF_PYTHON_ENV_PATH/bin:$PATH"
hash -r

patch="$repo/patches/esp32-startup-and-leds.patch"
previous_patch="$cache/applied.patch"
if ! git apply --reverse --check "$patch" 2>/dev/null; then
    if [[ -f "$previous_patch" ]] && git apply --reverse --check "$previous_patch"; then
        git apply --reverse "$previous_patch"
    fi
    git apply "$patch"
fi
cp "$patch" "$previous_patch"
mkdir -p "$(dirname "$hwdef")"
configure_needed=false
if ! cmp -s "$repo/$hwdef" "$hwdef"; then
    cp "$repo/$hwdef" "$hwdef"
    configure_needed=true
fi
if $configure_needed || [[ ! -f "build/c4che/${board}_cache.py" ]] || ! cmp -s "$hwdef" "$cache/configured-hwdef.dat"; then
    python ./waf configure --board "$board"
    cp "$hwdef" "$cache/configured-hwdef.dat"
fi
python ./waf copter -j "${AUTOPILOT_JOBS:-8}"

images="build/$board/esp-idf_build"
mkdir -p "$repo/build/esp32s3"
cp "$images/flasher_args.json" "$images/ardupilot.bin" "$images/bootloader/bootloader.bin" \
   "$images/partition_table/partition-table.bin" "$repo/build/esp32s3/"