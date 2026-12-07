# conky-wayland-nvml

<div align="right">
  <a href="#installation" taget="_blank">
    <img src="https://img.shields.io/endpoint?url=https%3A%2F%2Ffatelarico.eu%2Fconky-wayland-nvml%2Fapt%2Fbadge.json" alt="APT package version" />
  </a>
  <a href="https://fatelarico.eu/conky-wayland-nvml/apt/conky-wayland-nvml.asc" taget="_blank">
    <img src="https://img.shields.io/badge/GPG-Signed-lightblue?logo=gnuprivacyguard&labelColor=grey" alt="GPG signed repository" />
  </a>
  </br>
  <a href="https://www.debian.org/devel/testing" taget="_blank">
    <img src="https://img.shields.io/badge/Channel-Testing-A80030?logo=debian&labelColor=grey" alt="Debian Testing" />
  </a>
  <a href="https://www.debian.org/ports/amd64/" taget="_blank">
    <img src="https://img.shields.io/badge/architecture-amd64-purple?labelColor=grey" alt="AMD64 architecture" />
  </a>

[![CI](https://github.com/brndnmtthws/conky/actions/workflows/ci.yaml/badge.svg?branch=main)](https://github.com/brndnmtthws/conky/actions/workflows/ci.yaml)
</div>

</br><div align="center">

<img width="720" alt="Logo" src="https://github.com/user-attachments/assets/98a2a1ef-0319-4a61-abf4-f3280222d35e" />

</div></br>

An unofficial, lightweight build of [Conky](https://github.com/brndnmtthws/conky) for Debian for:

1. native Wayland rendering; and
2. Better GPU monitoring through NVIDIA Management Library (NVML).

This fork consists of a reproducible building and packaging configuration to install this version of Conky through `apt` rather than running the AppImage.
It was developed for the COSMIC desktop environment, but it is not specific to it.

## Features

- Native Wayland rendering, X11 support is disabled.
- Desktop widgets use the Wayland layer-shell protocol.
- Allows for explicit monitor selection on multi-monitor setups (current Debian-distributed package lacks this feature).
- Native NVIDIA GPU monitoring through NVML (current Debian-distributed package relies on `XNVCtrl`).
- Compatibility workaround for older temperature APIs in NVML.
- Using shared system libraries and stripping some features, the executable is smaller than both the Debian-distributed package and the official AppImage.
- A single-panel example configuration for CPU, GPU, memory, storage and network monitoring.




> [!NOTE]
>
> Instead of XZ, the `deb` file is packaged using zstd, thus requiring also `dpkg` v 1.21.18 or later.




## Compatibility

The custom build has been build and ran on Debian Testing (arch: `amd64`) with COSMIC and a NVIDIA GeForce GPU.
Other Wayland compositors supporting layer-shell should also work, but only KDE on Wayland was tested.

The packaged executable depends on the system libraries and NVIDIA driver runtime.

## Installation

The project provides a signed APT repository for **Debian Testing (`amd64`)**, hosted on GitHub Pages. It distributes stable Conky releases built with native Wayland and NVIDIA NVML support.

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
    https://fatelarico.eu/conky-wayland-nvml/apt/conky-wayland-nvml.asc \
    -o /tmp/conky-wayland-nvml.asc
```

Verify the signing key fingerprint:

```sh
gpg --show-keys --with-fingerprint /tmp/conky-wayland-nvml.asc
```

The expected fingerprint is:

```text
YOUR_GPG_FINGERPRINT
```

Only proceed if the fingerprint matches.

```sh
sudo install -m 0644 \
    /tmp/conky-wayland-nvml.asc \
    /etc/apt/keyrings/conky-wayland-nvml.asc

rm /tmp/conky-wayland-nvml.asc
```

#### Configure the APT repository

Create a repository configuration using the Deb822 format:

```sh
sudo tee /etc/apt/sources.list.d/conky-wayland-nvml.sources \
    >/dev/null <<'EOF'
Types: deb
URIs: https://fatelarico.eu/conky-wayland-nvml/apt/
Suites: testing
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/conky-wayland-nvml.asc
EOF
```

#### Install Conky

```sh
sudo apt update
sudo apt install conky-wayland-nvml
```

#### Updates

Once the repository is configured, subsequent releases are delivered through standard APT updates:

```sh
sudo apt update
sudo apt upgrade
```

There is no need to download or reinstall packages manually when a new release becomes available.

### Manual installation (Advanced)

Alternatively, download the appropriate `.deb` package from the [GitHub Releases](https://github.com/FATelarico/conky-wayland-nvml/releases) page.

Packages follow this naming convention:

```text
conky-wayland-nvml_<UPSTREAM_VERS>-1+wayland.nvml<BUILD_VERS>_amd64.deb
```

Where:

- `UPSTREAM_VERS` is the corresponding upstream Conky release (e.g., `1.27.1`).
- `BUILD_VERS` is the downstream packaging revision.

Each published package is accompanied by a SHA-256 checksum file, which can be used to verify its integrity before installation.

For example:

```sh
sha256sum -c conky-wayland-nvml_1.27.1-1+wayland.nvml1_amd64.deb.sha256

sudo apt install ./conky-wayland-nvml_1.27.1-1+wayland.nvml1_amd64.deb
```

### Verify the installation

Regardless of the installation method, verify the installed executable and its supported features:

```sh
conky --version
conky --doctor
```

The package installs `/usr/bin/conky` and is intended to replace conflicting Debian Conky packages (`conky-all`, `conky-cli`, and `conky-std`).

Users migrating from a previously installed `.deb` of `conky-wayland-nvml` can configure the APT repository without uninstalling the existing package.




> [!NOTE]
> 
> Packages are built against Debian Testing. A version for Debian Stable will be provided.
> 
> Ubuntu and other Debian-based distributions are not in-scope, but specific bug reports will be considered.




## Configuration

The example configuration is maintained separately from the executable. To use it, run:

```sh
cp  config/conky.conf.example ~/.config/conky/conky_test.conf
```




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

For automatic startup, configuration details and troubleshooting, see the
[complete setup guide](packaging/README.md).

## Building and packaging

For the build dependencies and the flags to enable older-API compatibility in NVML as well as CMake and CPack configuration see `packaging/REAMDE.md`.

## Upstream and licensing

This project is an unofficial fork of [`brndnmtthws/conky`](https://github.com/brndnmtthws/conky). It does not replace upstream Conky or the official Debian packages.

The upsteam README remains available as `./README.upstream.md`, together with the associated license files (`LICENSE.md`, `LICENSE.BSD`) and the copyright notices (`AUTHORS`).
The modified source and build instructions are maintained in this repository.

Issues specific to this build or its packaging should be reported to this fork.
General Conky issues should be reported to the upstream project as appropriate.
