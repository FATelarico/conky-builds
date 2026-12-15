# Shared variant selection for the downstream build, package and CI scripts.
# This file is sourced, not executed. Keep the legacy default build directory.
# shellcheck shell=bash
# shellcheck disable=SC2034
select_variant() {
    CONKY_DISPLAY=${CONKY_DISPLAY:-wayland}
    CONKY_GPU=${CONKY_GPU:-nvml}
    case $CONKY_DISPLAY in
        x11)     build_x11=ON;  build_wayland=OFF ;;
        wayland) build_x11=OFF; build_wayland=ON  ;;
        desktop) build_x11=ON;  build_wayland=ON  ;;
        *) printf 'Error: CONKY_DISPLAY must be x11, wayland or desktop.\n' >&2; return 1 ;;
    esac
    package_name="conky-$CONKY_DISPLAY"
    case $CONKY_GPU in
        generic) build_nvml=OFF ;;
        nvml)    build_nvml=ON; package_name+=-nvml ;;
        *) printf 'Error: CONKY_GPU must be generic or nvml.\n' >&2; return 1 ;;
    esac
    if [[ $package_name == conky-wayland-nvml ]]; then
        build_subdir=build
    else
        build_subdir="build-$package_name"
    fi
}
