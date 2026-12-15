# Downstream Debian packaging

The supported distribution target is Debian Testing (`amd64`). Build and package
from the intended checked-out source revision. The scripts do not install Conky.

## Build dependencies

Install the common dependencies in a Debian Testing environment:

```sh
sudo apt-get update
sudo apt-get install --no-install-recommends \
    ca-certificates git build-essential cmake ninja-build pkg-config \
    gperf gettext liblua5.4-dev dpkg-dev python3 fonts-dejavu-core file
```

For Wayland or the dual-backend desktop profile, also install:

```sh
sudo apt-get install --no-install-recommends \
    libcairo2-dev libpango1.0-dev libwayland-dev libwayland-bin \
    wayland-protocols sway
```

For X11 or the dual-backend desktop profile, also install:

```sh
sudo apt-get install --no-install-recommends \
    libx11-dev libxext-dev libxft-dev libxdamage-dev libxfixes-dev \
    libxinerama-dev libxrender-dev libxrandr-dev libxi-dev libxcb1-dev \
    xvfb xauth x11-xserver-utils xfonts-base
```

The NVML build uses the existing vendored NVML interface and the compatibility
fixes in the source tree. No NVIDIA driver or GPU is required to compile it.
The resulting NVML package explicitly depends on the Debian `libnvidia-ml1`
runtime and recommends `nvidia-smi`. Generic packages omit these relationships.
Actual shared-library dependencies are detected by `dpkg-shlibdeps`. Use a
system with the appropriate NVIDIA driver and non-free repository component
when testing NVML installation and hardware monitoring.

## Select a variant

| `CONKY_DISPLAY` | `CONKY_GPU` | Package | Build directory |
| --- | --- | --- | --- |
| `x11` | `generic` | `conky-x11` | `build-conky-x11` |
| `x11` | `nvml` | `conky-x11-nvml` | `build-conky-x11-nvml` |
| `wayland` | `generic` | `conky-wayland` | `build-conky-wayland` |
| `wayland` | `nvml` | `conky-wayland-nvml` | `build` |
| `desktop` | `generic` | `conky-desktop` | `build-conky-desktop` |
| `desktop` | `nvml` | `conky-desktop-nvml` | `build-conky-desktop-nvml` |

The defaults (`wayland`, `nvml`) retain the historical build directory. Use the
same values for both scripts. For example:

```sh
export CONKY_DISPLAY=desktop CONKY_GPU=nvml JOBS=2
./packaging/build.sh
./packaging/package.sh
```

Each variant has a separate CMake cache. Remove or move an old build directory
before switching source trees or toolchains. The common profile and four
backend flags are configured by `build.sh`; `package.sh` checks the cache,
compiled features, package identity, architecture and NVIDIA dependencies.
The CPack metadata is in `CPackLocal.cmake`.

All packages and their portable SHA-256 files are written to `packages/`. Existing
outputs are never overwritten. For local builds of a development revision, use
`RELEASE=OFF ./packaging/build.sh` and `./packaging/package.sh --snapshot` with
the desired variant environment. Snapshots cannot be admitted to the signed
stable APT archive.

## Validate builds and packages

The release workflow `.github/workflows/wayland-nvml.yaml` builds and tests all
six combinations separately. It validates the adapted example configuration
for each compiled display backend and creates an artifact named
`<package>-debian-testing-amd64`. The `release_ready` job succeeds only after
all six build/test/package/upload jobs succeed.

For a local test of the selected variant, from the repository root in an ordinary
unprivileged user session:

```sh
# Select the same variant used to build the executable.
source packaging/variant.sh
select_variant
cmake -S . -B "$build_subdir" -DBUILD_TESTING=ON
cmake --build "$build_subdir" --parallel "${JOBS:-6}"
if [[ "$build_x11" == ON ]]; then
    xvfb-run -a -s '-screen 0 800x600x24 -noreset' sh -c \
        'CONKY_TEST_X11_DISPLAY="$DISPLAY" ctest --test-dir "$1" --output-on-failure --no-tests=error' \
        sh "$build_subdir"
else
    ctest --test-dir "$build_subdir" --output-on-failure --no-tests=error
fi
```

Review all test results, including any environment-dependent skips. Inspect each
package with `dpkg-deb -I` and `dpkg-deb -c`, verify its checksum from within
`packages/`, and simulate installation with `apt-get -s install ./packages/<file>.deb`
(replace the placeholder with the selected filename). Test an actual upgrade
and switch between variants in a disposable Debian Testing environment. Real
NVML operation and rendering on a physical desktop require hardware testing;
headless CI does not replace that.

## Stable release and APT approval

All variants share one upstream version and one downstream packaging revision.
The Debian version is `<upstream>-<revision>+conkybuilds`, for example
`1.27.2-2+conkybuilds`. The package name identifies the display and GPU variant;
all six packages in a release have the same version. Revision `2` sorts above
both historical `1.27.2-1+wayland.nvml1` and `1.27.2-1+wayland.nvml2`
versions (and the equivalent old profile-specific versions).
Increment the shared revision in `CPackLocal.cmake` when rebuilding an already
published upstream version. Never replace an approved asset with different
contents. The importer accepts previously approved profile-specific versions
but does not allow mixing the old and new schemes within one release tag.

1. Run the downstream CI against the intended release commit. Check the six
   matrix jobs, the `release_ready` job and the checksums. Download all six
   artifacts from that same successful run into a clean staging directory.
2. Create and publish a stable GitHub release using tag `v<upstream>`
   (for example `v1.27.2`). If that upstream Git tag already exists, do not
   move it; record the exact downstream CI build commit in the release notes.
   Attach exactly the six `.deb` files and their matching `.deb.sha256` files
   from that run. Do not mix builds from different source revisions.
   For subsequent packaging revisions of the same upstream version, use a
   separate tag `v<upstream>-variants<revision>` (e.g. `v1.27.2-variants3`)
   to retain previously approved assets and manifest entries.
3. Append six rows to `packaging/apt-releases.txt` on the existing
   `wayland-nvml` publishing branch, using the exact package names, Debian
   versions and SHA-256 digests of the approved assets. The four-column format
   is `TAG PACKAGE VERSION SHA256`. The historical three-column rows
   (`TAG VERSION SHA256`) must remain unchanged.
4. Review the manifest and publishing workflow result before considering the
   release complete. The importer validates all six rows as a group, checks
   release stability, compares the downloaded checksum asset with the approved
   digest, hashes each `.deb`, and checks its Debian package metadata before
   generating the index. It refuses to generate the Release metadata if a
   multi-variant group is incomplete or invalid.

For example, the following prints candidate manifest rows for a staged release;
it does not publish anything or edit the manifest. Set `release_dir` to the
clean directory containing the six downloaded artifacts (including any
per-artifact subdirectories), and `tag` to the matching release tag:

```bash
find "$release_dir" -type f -name '*.deb' -print0 |
    sort -z |
    while IFS= read -r -d '' deb; do
        (cd -- "$(dirname -- "$deb")" && sha256sum -c "$(basename -- "$deb").sha256") >&2 || exit 1
        printf '%s %s %s %s\n' "$tag" \
            "$(dpkg-deb -f "$deb" Package)" \
            "$(dpkg-deb -f "$deb" Version)" \
            "$(sha256sum -- "$deb" | cut -d ' ' -f 1)"
    done
```

There must be six candidate rows, one for each package. Review them before
appending them to the manifest. The existing publisher still runs from the
trusted `wayland-nvml` branch and signs one APT archive; the URL, public key
filename, suite (`testing`), component (`main`), architecture and historical
packages are preserved. The dynamic README badge continues to show the latest
approved `conky-wayland-nvml` version.

Run the archive importer regression tests locally with `apt-utils`, `dpkg-dev`,
Python 3 and standard shell utilities installed:

```sh
python3 packaging/test-publish-apt.py -v
```

These tests generate local `.deb` fixtures and stub the GitHub CLI; no token,
network access or signing secret is needed. The publication workflow runs the
tests before importing approved releases or accessing signing secrets.
