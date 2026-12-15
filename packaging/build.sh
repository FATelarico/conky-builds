#!/usr/bin/env bash
# Configure and compile a downstream Conky variant without installing it.
set -euo pipefail

root_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
jobs=${JOBS:-6}

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf 'Usage: CONKY_DISPLAY=wayland CONKY_GPU=nvml JOBS=6 %s\nDisplay: x11, wayland, desktop; GPU: generic, nvml.\nBuilds in a variant-specific directory; does not install.\n' "$0"
    exit 0
fi
[[ $# -eq 0 ]] || fail 'Unexpected arguments; use --help.'
[[ $jobs =~ ^[1-9][0-9]*$ ]] || fail 'JOBS must be a positive integer.'
# shellcheck source=packaging/variant.sh
source "$root_dir/packaging/variant.sh"
select_variant
build_dir="$root_dir/$build_subdir"
[[ -f "$root_dir/CMakeLists.txt" && -d "$root_dir/src" ]] ||
    fail 'Place this script in packaging/ inside the Conky source tree.'
for tool in cmake ninja; do
    command -v "$tool" >/dev/null 2>&1 || fail "Required tool not found: $tool"
done

# Build the checked-out source as-is, including any committed local fixes.
# Install build dependencies and initialize Git submodules before running.
# /usr is the target prefix inside the eventual Debian package, not an
# instruction to install anything on the running system.
cmake -S "$root_dir" -B "$build_dir" -G Ninja \
    -DRELEASE="${RELEASE:-ON}" \
    -DCMAKE_BUILD_TYPE=MinSizeRel \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DLOCALE_DIR=/usr/share/locale \
    -DBUILD_WAYLAND="$build_wayland" \
    -DBUILD_X11="$build_x11" \
    -DBUILD_NVIDIA=OFF \
    -DBUILD_NVIDIA_NVML="$build_nvml" \
    -DBUILD_IOSTATS=ON \
    -DBUILD_IMLIB2=OFF \
    -DBUILD_LUA_CAIRO=OFF \
    -DBUILD_LUA_IMLIB2=OFF \
    -DBUILD_LUA_RSVG=OFF \
    -DBUILD_LUA_TEXT=OFF \
    -DBUILD_NCURSES=OFF \
    -DBUILD_AUDACIOUS=OFF \
    -DBUILD_MPD=OFF \
    -DBUILD_MOC=OFF \
    -DBUILD_CMUS=OFF \
    -DBUILD_XMMS2=OFF \
    -DBUILD_APCUPSD=OFF \
    -DBUILD_OPENSOUNDSYS=OFF \
    -DBUILD_PULSEAUDIO=OFF \
    -DBUILD_PORT_MONITORS=OFF \
    -DBUILD_HDDTEMP=OFF \
    -DBUILD_IBM=OFF \
    -DBUILD_CURL=OFF \
    -DBUILD_HTTP=OFF \
    -DBUILD_DOCS=OFF \
    -DBUILD_EXTRAS=OFF \
    -DBUILD_TESTING=OFF

cmake --build "$build_dir" --parallel "$jobs"

binary="$build_dir/src/conky"
[[ -x "$binary" ]] || fail "Expected executable not found: $binary"
printf '\nBuilt: %s\n' "$binary"
"$binary" --version
printf '\nTest the executable before packaging. No files have been installed.\n'
