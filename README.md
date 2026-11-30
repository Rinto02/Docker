# ROTTR Android build image

This repository builds the reusable toolchain image used by
[Rinto02/ROTTR-Recomp-Android](https://github.com/Rinto02/ROTTR-Recomp-Android).

The image is based on Ubuntu 24.04 and contains:

- OpenJDK 17, Android SDK platform 34 and build-tools 34.0.0
- Android NDK 27.2.12479018 and CMake 3.22.1
- LLVM/Clang, LLD, CMake, Ninja and ccache
- MinGW-w64, including the D3D11 and DXGI headers used by COM generation
- Python 3, Git, adb/fastboot and the existing shell/helper utilities

The Dockerfile intentionally does not download or contain a copy of Rise of the
Tomb Raider. Keep the game executable and data archives outside Git and mount
the owner's game-data directory only when a local runtime workflow needs it.

## Build

The GitHub Actions workflow builds and publishes
`ghcr.io/rinto02/rottr-android-builder:latest` and a commit-SHA tag. It uses
the GitHub Actions BuildKit cache rather than disabling the build cache.

## Allow the ROTTR workflow to pull the private image

GitHub Container Registry creates new packages as private. After the first successful publish, open the `rottr-android-builder` package under your GitHub profile, then **Package settings → Manage Actions access → Add repository**. Add `Rinto02/ROTTR-Recomp-Android` with **Read** access. This keeps the toolchain image private; the Android workflow already authenticates with its repository-scoped `GITHUB_TOKEN`.

## Use locally

From the ROTTR-Recomp-Android checkout:

```bash
docker run --rm -it \
  --cpus=16 --memory=32g \
  -v "$PWD:/workspace" -w /workspace \
  ghcr.io/rinto02/rottr-android-builder:latest
```

Inside the container, build the Android debug APK with:

```bash
cd android
./gradlew assembleDebug
```

CPU and memory limits are runtime options to `docker run`; they cannot be
configured with Dockerfile `CMD` instructions.
