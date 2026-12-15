# Local Debian packaging settings for the downstream Conky variants.
# Invoke through packaging/package.sh, which checks the configured build
# and passes the selected display and GPU profile to CPack.
# CPack loads this file for the selected generator, after its base config.

if(NOT CPACK_GENERATOR STREQUAL "DEB")
    return()
endif()

# Package identity. Increment the shared revision for packaging-only updates.
# Defaults preserve the original Wayland/NVML package name. All variants
# use the same Debian revision; 2 sorts above the historical 1+... suffixes.
if(NOT DEFINED CPACK_LOCAL_DISPLAY)
    set(CPACK_LOCAL_DISPLAY "wayland")
endif()
if(NOT DEFINED CPACK_LOCAL_GPU)
    set(CPACK_LOCAL_GPU "nvml")
endif()
if(CPACK_LOCAL_DISPLAY STREQUAL "x11")
    set(display_description "X11 rendering")
elseif(CPACK_LOCAL_DISPLAY STREQUAL "wayland")
    set(display_description "native Wayland rendering")
elseif(CPACK_LOCAL_DISPLAY STREQUAL "desktop")
    set(display_description "X11 and native Wayland rendering")
else()
    message(FATAL_ERROR "Unsupported display profile: ${CPACK_LOCAL_DISPLAY}")
endif()
set(CPACK_PACKAGE_NAME "conky-${CPACK_LOCAL_DISPLAY}")
if(CPACK_LOCAL_GPU STREQUAL "nvml")
    string(APPEND CPACK_PACKAGE_NAME "-nvml")
    set(gpu_description "NVIDIA GPU monitoring via NVML")
    # NVML is loaded dynamically and may not be detected by dpkg-shlibdeps.
    set(CPACK_DEBIAN_PACKAGE_DEPENDS "libnvidia-ml1")
    set(CPACK_DEBIAN_PACKAGE_RECOMMENDS "nvidia-smi")
elseif(CPACK_LOCAL_GPU STREQUAL "generic")
    set(gpu_description "no NVIDIA-specific GPU monitoring backend")
    # Clear the upstream DEB defaults; derive actual dependencies below.
    set(CPACK_DEBIAN_PACKAGE_DEPENDS "")
    unset(CPACK_DEBIAN_PACKAGE_RECOMMENDS)
else()
    message(FATAL_ERROR "Unsupported GPU profile: ${CPACK_LOCAL_GPU}")
endif()
set(CPACK_PACKAGE_CONTACT "FATelarico <contact.fatelarico@dewdata.com>")
set(CPACK_DEBIAN_PACKAGE_NAME "${CPACK_PACKAGE_NAME}")
# Stable builds use the intended upstream release. Snapshot builds are
# explicitly selected by package.sh and use the version in the binary.
if(DEFINED CPACK_LOCAL_SNAPSHOT_VERSION)
    set(CPACK_DEBIAN_PACKAGE_VERSION "${CPACK_LOCAL_SNAPSHOT_VERSION}")
else()
    set(CPACK_DEBIAN_PACKAGE_VERSION "${CPACK_PACKAGE_VERSION}")
endif()

set(CPACK_DEBIAN_PACKAGE_RELEASE "2+conkybuilds")
set(CPACK_DEBIAN_PACKAGE_MAINTAINER "${CPACK_PACKAGE_CONTACT}")
set(CPACK_DEBIAN_PACKAGE_HOMEPAGE "https://github.com/brndnmtthws/conky")
set(CPACK_DEBIAN_PACKAGE_SECTION "utils")
set(CPACK_DEBIAN_PACKAGE_PRIORITY "optional")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Conky system monitor with ${display_description}")
set(CPACK_DEBIAN_PACKAGE_DESCRIPTION
    "An unofficial, size-optimized Conky build with ${display_description} and ${gpu_description}.")

# All variants install the same executable and cannot coexist. Preserve the
# existing relationships with official Debian and older downstream packages.
set(CPACK_DEBIAN_PACKAGE_PROVIDES "conky")
set(conflicting_packages conky-all conky-std conky-cli conky-cosmic
    conky-x11 conky-x11-nvml conky-wayland conky-wayland-nvml
    conky-desktop conky-desktop-nvml)
list(REMOVE_ITEM conflicting_packages "${CPACK_PACKAGE_NAME}")
string(JOIN ", " CPACK_DEBIAN_PACKAGE_CONFLICTS ${conflicting_packages})
set(CPACK_DEBIAN_PACKAGE_REPLACES "${CPACK_DEBIAN_PACKAGE_CONFLICTS}")
set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)

# One package, installed under /usr. Architecture is detected by CPack.
set(CPACK_PACKAGING_INSTALL_PREFIX "/usr")
set(CPACK_DEB_COMPONENT_INSTALL OFF)
set(CPACK_DEBIAN_FILE_NAME "DEB-DEFAULT")
set(CPACK_DEBIAN_COMPRESSION_TYPE "zstd")
# Compression-level control for the DEB generator requires CMake 4.3+.
set(CPACK_DEBIAN_COMPRESSION_LEVEL 10)
set(CPACK_STRIP_FILES ON)
