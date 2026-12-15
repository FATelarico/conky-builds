#!/usr/bin/env bash
# Package the selected configured Conky build using local CPack metadata.
set -euo pipefail

root_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
package_dir="$root_dir/packages"
local_config="$root_dir/packaging/CPackLocal.cmake"
jobs=${JOBS:-6}

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf 'Usage: CONKY_DISPLAY=wayland CONKY_GPU=nvml JOBS=6 %s [--snapshot]\nDisplay: x11, wayland, desktop; GPU: generic, nvml.\nPackages an existing variant build; does not install.\nUse --snapshot for development binaries.\n' "$0"
    exit 0
fi
snapshot=0
if [[ ${1:-} == --snapshot ]]; then
    snapshot=1
    shift
fi
[[ $# -eq 0 ]] || fail 'Unexpected arguments; use --help.'
[[ $jobs =~ ^[1-9][0-9]*$ ]] || fail 'JOBS must be a positive integer.'
# shellcheck source=packaging/variant.sh
source "$root_dir/packaging/variant.sh"
select_variant
build_dir="$root_dir/$build_subdir"
cache="$build_dir/CMakeCache.txt"
for tool in cmake cpack dpkg dpkg-deb dpkg-shlibdeps ar tar sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || fail "Required tool not found: $tool"
done
[[ -f "$local_config" ]] || fail "Missing $local_config"
[[ -f "$cache" && -f "$build_dir/CPackConfig.cmake" ]] ||
    fail 'No configured build found. Run packaging/build.sh first.'

# Reject a cache belonging to a different source tree or build profile.
cache_value() {
    sed -n "s/^$1:[^=]*=//p" "$cache"
}
require_setting() {
    [[ $(cache_value "$1") == "$2" ]] ||
        fail "Expected $1=$2. Run packaging/build.sh to configure the correct build."
}
# CMake may store dependent options as false/true instead of OFF/ON.
# Reject missing or unrecognized values rather than treating them as false.
require_bool() {
    local actual normalized
    actual=$(cache_value "$1")
    case "${actual^^}" in
        ON|TRUE|YES|Y|1) normalized=ON ;;
        OFF|FALSE|NO|N|0) normalized=OFF ;;
        *) fail "Expected $1=$2; missing or invalid Boolean value: '${actual}'. Run packaging/build.sh." ;;
    esac
    [[ $normalized == "$2" ]] ||
        fail "Expected $1=$2; found $actual. Run packaging/build.sh to configure the correct build."
}
require_setting CMAKE_HOME_DIRECTORY "$root_dir"
require_setting CMAKE_INSTALL_PREFIX /usr
require_setting CMAKE_BUILD_TYPE MinSizeRel
require_bool BUILD_WAYLAND "$build_wayland"
require_bool BUILD_X11 "$build_x11"
require_bool BUILD_NVIDIA OFF
require_bool BUILD_NVIDIA_NVML "$build_nvml"
require_bool BUILD_IOSTATS ON

# Zstd is available in CPack 3.22+, but the DEB-specific compression
# level in CPackLocal.cmake is only supported from CMake 4.3 onward.
cpack_version=$(cpack --version | awk 'NR == 1 {print $3}')
if dpkg --compare-versions "$cpack_version" lt 3.22; then
    fail 'CPack 3.22 or newer is required for Zstandard compression.'
fi
if dpkg --compare-versions "$cpack_version" lt 4.3; then
    printf 'Warning: CPack < 4.3; the requested Zstd level may be ignored.\n' >&2
fi

# Refresh changed build targets before packaging; unchanged builds are reused.
cmake --build "$build_dir" --parallel "$jobs"
binary="$build_dir/src/conky"
[[ -x "$binary" ]] || fail "Expected executable not found: $binary"
version_output=$(LC_ALL=C "$binary" --version)
require_feature() {
    local label=$1 expected=$2 actual=OFF
    if grep -Fxq -- "$label" <<< "$version_output"; then
        actual=ON
    fi
    [[ $actual == "$expected" ]] || fail "Unexpected compiled feature '$label': $actual (expected $expected)."
}
require_feature ' X11:' "$build_x11"
require_feature ' Wayland:' "$build_wayland"
require_feature '  * nvidia (NVML)' "$build_nvml"
require_feature '  * nvidia' OFF
binary_version=$(awk '$1 == "conky" {print $2; exit}' <<< "$version_output")
[[ -n "$binary_version" ]] || fail 'Could not determine the built Conky version.'

# Keep release metadata strict; explicitly opt into snapshot packaging.
# Debian's tilde sorts prereleases before the corresponding final release.
package_upstream_version=$binary_version
extra_cpack_args=()
if [[ $binary_version =~ ^([0-9]+\.[0-9]+\.[0-9]+)-pre-([0-9a-fA-F]+)$ ]]; then
    [[ $snapshot == 1 ]] || fail "Development binary $binary_version: use --snapshot, or rebuild from the intended release source with RELEASE=ON."
    package_upstream_version="${BASH_REMATCH[1]}~pre+git.${BASH_REMATCH[2]}"
    extra_cpack_args+=(-D "CPACK_LOCAL_SNAPSHOT_VERSION=$package_upstream_version")
elif [[ ! $binary_version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    fail "Invalid Conky binary version: $binary_version"
elif [[ $snapshot == 1 ]]; then
    fail "--snapshot requires a Conky development version with a Git hash; found $binary_version."
fi

# Stage separately so old releases are not mistaken for new output.
mkdir -p "$package_dir"
stage=$(mktemp -d "$package_dir/.cpack.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cpack --config "$build_dir/CPackConfig.cmake" \
    -G DEB \
    -B "$stage" \
    -D "CPACK_PROJECT_CONFIG_FILE=$local_config" \
    -D "CPACK_LOCAL_DISPLAY=$CONKY_DISPLAY" \
    -D "CPACK_LOCAL_GPU=$CONKY_GPU" \
    "${extra_cpack_args[@]}"

shopt -s nullglob
packages=("$stage"/*.deb)
[[ ${#packages[@]} -eq 1 ]] || fail 'Expected exactly one generated Debian package.'
deb=${packages[0]}
name=$(dpkg-deb -f "$deb" Package)
version=$(dpkg-deb -f "$deb" Version)
architecture=$(dpkg-deb -f "$deb" Architecture)
[[ $name == "$package_name" ]] || fail "Unexpected package name: $name"
[[ $architecture == amd64 ]] || fail "Unexpected architecture: $architecture (expected amd64)."
[[ $version =~ ^"$package_upstream_version"-1\+"$CONKY_DISPLAY.$CONKY_GPU"[1-9][0-9]*$ ]] ||
    fail "Package version $version does not match binary $binary_version; review CPackLocal.cmake."
depends=$(dpkg-deb -f "$deb" Depends)
recommends=$(dpkg-deb -f "$deb" Recommends)
nvml_dep_pattern='(^|[[:space:],])libnvidia-ml1([[:space:],(]|$)'
if [[ $build_nvml == ON ]]; then
    [[ $depends =~ $nvml_dep_pattern ]] ||
        fail 'NVML package lacks its NVIDIA runtime dependency.'
    [[ $recommends == nvidia-smi ]] || fail 'NVML package lacks the diagnostic recommendation.'
else
    [[ ! $depends =~ $nvml_dep_pattern && $recommends != *nvidia-smi* ]] ||
        fail 'Generic package unexpectedly requires or recommends NVIDIA runtime components.'
fi
filename="${name}_${version#*:}_${architecture}.deb"
[[ ${deb##*/} == "$filename" ]] || fail "Unexpected package filename: ${deb##*/}"

# Check that the package targets /usr/bin, not a local installation or a
# duplicated prefix. Inspect the complete file list before publishing.
dpkg-deb --fsys-tarfile "$deb" | tar -tf - | sed 's,^\./,,' > "$stage/files.txt"
grep -Fxq 'usr/bin/conky' "$stage/files.txt" || fail 'Package lacks /usr/bin/conky.'
if grep -Eq '^(usr/usr|usr/local|home|root)(/|$)' "$stage/files.txt"; then
    fail 'Package contains an unexpected installation prefix or home-directory path.'
fi
ar t "$deb" > "$stage/archive.txt"
grep -Fxq 'data.tar.zst' "$stage/archive.txt" || fail 'Package data is not Zstd-compressed.'

# Never silently replace a published package with different contents.
# Increment the revision in CPackLocal.cmake for a new release.
for path in "$package_dir/$filename" "$package_dir/$filename.sha256"; do
    [[ ! -e "$path" && ! -L "$path" ]] ||
        fail "Output already exists: $path (archive it or increment the package revision)."
done

# The checksum uses the final basename, so it remains portable on download.
(cd -- "$stage" && sha256sum -- "$filename" > "$filename.sha256")
mv -- "$deb" "$stage/$filename.sha256" "$package_dir/"
printf '\nCreated:\n  %s\n  %s\n\n' \
    "$package_dir/$filename" "$package_dir/$filename.sha256"
dpkg-deb -I "$package_dir/$filename"
printf '\nInspect package contents and simulate APT installation before installing or releasing.\n'
