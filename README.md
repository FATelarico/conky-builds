# conky-builds

<div align="right">
  <a href="#installation" taget="_blank">
    <img src="https://img.shields.io/endpoint?url=https%3A%2F%2Ffatelarico.eu%2Fconky-builds%2Fapt%2Fbadge.json" alt="APT package version" />
  </a>
  <a href="https://fatelarico.eu/conky-builds/apt/conky-builds.asc" taget="_blank">
    <img src="https://img.shields.io/badge/GPG-Signed-lightblue?logo=gnuprivacyguard&labelColor=grey" alt="GPG signed repository" />
  </a>
  <a href="https://www.debian.org/ports/amd64/" taget="_blank">
    <img src="https://img.shields.io/badge/architecture-amd64-purple?labelColor=grey" alt="AMD64 architecture" />
  </a>
  <a href="https://github.com/brndnmtthws/conky/actions/workflows/ci.yaml" target="_blank">
    <img src="https://github.com/brndnmtthws/conky/actions/workflows/ci.yaml/badge.svg?branch=main" />
  </a>
</div>

</br><div align="center">

<img width="480" alt="Logo" src="https://github.com/user-attachments/assets/90043dde-a676-446c-ac2b-1bd20a9410ae" />

</div></br>

Unofficial, lightweight Conky builds for Debian for `x86_64` machines, for either
X11 or Wayland rendering or both plus, optionally, runtime support for the NVIDIA 
Management Library (NVML) monitoring.



> [!NOTE]
>
> The project originated as a Wayland/NVML build for Wayland, and some remants of that configuration
> still remain here and there.
> Yet, they are harmless and will eventually be pruned.


This fork occasionally provide upstream fixes (e.g., ) and provides a reproducible config for
building and packaging Conky so that it can be installed through `apt` rather than running the
official repo's AppImage.

## Quick start

On an `x86_64` machine running Debian or a derivative distro, add the repository signing key, 
configure the APT repository, and install your preferred Conky variant:

```sh
sudo apt install ca-certificates curl

sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://fatelarico.eu/conky-builds/apt/conky-builds.asc \
    -o /etc/apt/keyrings/conky-builds.asc

sudo tee /etc/apt/sources.list.d/conky-builds.sources >/dev/null <<'EOF'
Types: deb
URIs: https://fatelarico.eu/conky-builds/apt/
Suites: testing
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/conky-builds.asc
EOF

sudo apt update
sudo apt install conky-wayland-nvml
```

Replace `conky-wayland-nvml` with your preferred package variant (see the [table below](#packages)).

For detailed instructions, including signing key fingerprint
verification, see [Installation](#installation) and [Manual installation](#manual-installation) below.

## Packages

<div align="center">

| <span><img width="32" src="https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/debian.svg"/><br> Package</span> | <span><img width="32" src="https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/nvidia.svg"/><br>NVML</span> | <span><img width="32" src="https://thumb.wikimedia.org/wikipedia/commons/thumb/9/95/X11.svg/330px-X11.svg.png"/><br>X11</span> | <span><img width="32" src="https://upload.wikimedia.org/wikipedia/commons/9/99/Wayland_Logo.svg"/><br> Wayland</span> |
| :----------------------------------------------------------- | :----------------------------------------------------------: | :----------------------------------------------------------: | :----------------------------------------------------------: |
|                     `conky-desktop-nvml`                     | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |
|                       `conky-desktop`                        |                                                              | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |
|                     `conky-wayland-nvml`                     | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |                                                              | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |
|                       `conky-wayland`                        |                                                              |                                                              | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |
|                       `conky-x11-nvml`                       | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |                                                              |
|                         `conky-x11`                          |                                                              | <img width="24" src="https://em-content.zobj.net/source/toss-face/330/check-mark-button_2705.png"/> |                                                              |

</div>


All six variants attempt to implement a lightweight packaging of the upstream version. 
For instance, `nvml` variants use NVML and do not support `XNVCtrl` whereas 
the `generic` variants omit *both* NVIDIA monitoring backends while still supporting AMD 
and Intel GPUs though `hwmon` and other built-in packages.



> [!IMPORTANT]
>
> The variants are mutually exclusive, each of them installs `/usr/bin/conky` and 
> apt records them as replacing one another as well as the version of `conky` in 
> Debian's official repository.



New variants become available through APT when their complete release is approved.

## Features

- Shed some weighy bt support X11, Wayland, or both as needed while disabling the remaining optional features.
- (Forked) On compatible compositors, the desktop widgets use the Wayland layer-shell protocol.
- (Forked) Allows explicitmonitor selection on multi-monitor setups for the `wayland` variants.
- (Contributed upstream) Optional native NVIDIA GPU monitoring via NVML, including a compatibility workaround for older temperature APIs.
- (Forked) An [example configuration](#configuration) for CPU, GPU, memory, storage and network monitoring.



> [!NOTE]
>
> Instead of XZ, the `deb` file is packaged using zstd, thus requiring also `dpkg` v 1.21.18 or later.




## Compatibility

The original Wayland/NVML build was tested on Debian Testing (`amd64`) with COSMIC and an NVIDIA GeForce GPU, and on KDE on Wayland. Other Wayland compositors supporting layer-shell should also work.
The additional variants are covered by the Debian Testing CIs; reports of bugs on specific GPUs or DEs are welcome.

All packaged executables depend on their required shared system libraries. Hence, the `nvml` variants require `libnvidia-ml1` and recommend `nvidia-smi`; the appropriate NVIDIA driver must be installed separately for hardware monitoring.



> [!NOTE]
> 
> On Debian, the NVIDIA runtime is distributed in the `non-free` repo.



## Installation

The project provides a signed APT repository for Debian (arch: `amd64`; channel: *Testing*), hosted on GitHub Pages.

### APT repository (Recommended)

The repository follows Debian Testing on a rolling basis, independently of its current release codename.

#### Add the repository signing key

Install the required utilities:

```sh
sudo apt install ca-certificates curl gnupg
```

Download the public signing key:

```sh
sudo install -d -m 0755 /etc/apt/keyrings

curl -fsSL \
    https://fatelarico.eu/conky-builds/apt/conky-builds.asc \
    -o /tmp/conky-builds.asc
```

Verify the signing key fingerprint:

```sh
gpg --show-keys --with-fingerprint /tmp/conky-builds.asc
```

The expected fingerprint is:

```text
B313A9B5EFBAAD4AA911F8E53647BCCBA267F813
```

Only proceed if the fingerprint matches.

```sh
sudo install -m 0644 \
    /tmp/conky-builds.asc \
    /etc/apt/keyrings/conky-builds.asc

rm /tmp/conky-builds.asc
```

#### Configure the APT repository

Create a repository configuration using the Deb822 format:

```sh
sudo tee /etc/apt/sources.list.d/conky-builds.sources \
    >/dev/null <<'EOF'
Types: deb
URIs: https://fatelarico.eu/conky-builds/apt/
Suites: testing
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/conky-builds.asc
EOF
```

#### Install Conky

```sh
sudo apt update
sudo apt install conky-wayland-nvml
```

Substitute another package name from the table above to select a different
variant. Check `apt-cache policy <package-name>` for availability, and review
APT's proposed removals when switching variants.

#### Update

Once the repository is configured, subsequent releases are delivered through standard APT updates:

```sh
sudo apt update
sudo apt upgrade
```

There is no need to download or reinstall packages manually when a new release becomes available.

### Manual installation (Advanced) {#manual-installation}

Alternatively, download the appropriate `.deb` package from the [GitHub Releases](https://github.com/FATelarico/conky-builds/releases) page.

Packages follow this naming convention:

```text
<PACKAGE>_<UPSTREAM_VERS>-<BUILD_VERS>+conkybuilds_amd64.deb
```

Where:

- `PACKAGE` is one of the six package names.
- `UPSTREAM_VERS` is the corresponding upstream Conky release (e.g., `1.27.2`).
- `BUILD_VERS` is the downstream packaging revision, identical for all six variants.

Each published package is accompanied by a SHA-256 checksum file, which can be used to verify its integrity before installation.

For example:

```sh
sha256sum -c conky-wayland-nvml_1.27.2-2+conkybuilds_amd64.deb.sha256

sudo apt install ./conky-wayland-nvml_1.27.2-2+conkybuilds_amd64.deb
```

### Verify the installation

Regardless of the installation method, verify the installed executable and its supported features:

```sh
conky --version
conky --doctor
```

Each package installs `/usr/bin/conky` and replaces conflicting Debian Conky packages (`conky-all`, `conky-cli`, and `conky-std`) and the other variants 
offered by this soft fork.

Users migrating from a previously installed `.deb` of `conky-wayland-nvml` can configure the APT repository without uninstalling the existing package.




> [!NOTE]
> 
> Packages are built against Debian Testing on amd64. Debian Stable, other architectures and separate feature profiles are not currently in scope.
> 
> Ubuntu and other Debian-based distributions are not in-scope, but specific bug reports will be considered.




## Configuration

The example configuration is maintained separately from the executable and defaults to Wayland/NVML. To use it, run:

```sh
mkdir -p ~/.config/conky
cp config/conky.conf.example ~/.config/conky/conky_test.conf
```

For X11, change `output_backend = 'wayland'` to `output_backend = 'x11'`.
For generic builds (or systems without a supported NVIDIA GPU), change
`local show_nvidia = true` to `local show_nvidia = false`. Review window and
monitor settings for the selected backend.




> [!TIP]
>
> Remember to adjust the network interface, temperature sensor, storage paths and monitor connector to match your system.




Start Conky using the configuration:

```sh
conky -c ~/.config/conky/conky_test.conf
```

To explicitly select a monitor, use its Wayland output name. For example:

```sh
conky --display HDMI-A-2 -c ~/.config/conky/conky.conf
```

For local build and release procedures, see the [packaging guide](packaging/README.md).

## Building and packaging

The existing no-argument build and packaging commands still select Wayland/NVML:

```sh
./packaging/build.sh
./packaging/package.sh
```

Select other variants with the same environment variables for both commands:

```sh
export CONKY_DISPLAY=desktop CONKY_GPU=generic
./packaging/build.sh
./packaging/package.sh
```

See the [packaging guide](packaging/README.md) for dependencies, tests, versioning
and the six-package release approval process.

## Upstream and licensing

This project is an unofficial fork of [`brndnmtthws/conky`](https://github.com/brndnmtthws/conky).

The upsteam README remains available as `./README.upstream.md`, together with the associated license files (`LICENSE.md`, `LICENSE.BSD`) and the copyright notices (`AUTHORS`).
The modified source and build instructions are maintained in this repository.

Issues specific to this build or its packaging should be reported to this fork.

General Conky issues should be reported to the upstream project as appropriate.
