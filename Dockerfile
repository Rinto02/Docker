FROM ubuntu:24.04

LABEL org.opencontainers.image.title="ROTTR Android build environment" \
      org.opencontainers.image.description="Pinned Android SDK/NDK and native build tools for ROTTR-Recomp-Android" \
      org.opencontainers.image.source="https://github.com/Rinto02/Docker"

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Dhaka \
    ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    ANDROID_NDK_HOME=/opt/android-ndk-r29 \
    ANDROID_NDK_ROOT=/opt/android-ndk-r29 \
    NDK_ROOT=/opt/android-ndk-r29 \
    REXSDK_DIR=/opt/rexglue-sdk \
    GRADLE_OPTS="-Dorg.gradle.daemon=false -Dorg.gradle.jvmargs=-Xmx2048m" \
    PATH=/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/usr/lib/llvm-20/bin:$PATH

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        adb aria2 build-essential ca-certificates ccache \
        cmake cpio curl erofs-utils fastboot g++-13 git gnupg gh iproute2 \
        iputils-ping jq lsb-release libasound2-dev libdecor-0-dev libgtk-3-dev libpipewire-0.3-dev \
        libpulse-dev libssl-dev libstdc++-13-dev libvulkan-dev libwayland-bin \
        libwayland-dev libx11-xcb-dev libxkbcommon-dev libxss-dev \
        mingw-w64 nano ninja-build npm openjdk-17-jdk-headless openssh-client \
        openssh-server plocate pkg-config python3 python3-pip rclone rsync \
        silversearcher-ag software-properties-common sudo tar tmate tmux tzdata unzip wget zip \
    && wget -q https://apt.llvm.org/llvm.sh -O /tmp/llvm.sh \
    && chmod +x /tmp/llvm.sh \
    && /tmp/llvm.sh 20 \
    && apt-get install -y --no-install-recommends clang-20 clang-tools-20 lld-20 llvm-20 \
    && update-alternatives --install /usr/bin/clang clang /usr/bin/clang-20 100 \
    && update-alternatives --install /usr/bin/clang++ clang++ /usr/bin/clang++-20 100 \
    && ln -sf /usr/bin/python3 /usr/local/bin/python \
    && ln -sf "/usr/share/zoneinfo/$TZ" /etc/localtime \
    && echo "$TZ" > /etc/timezone \
    && rm -rf /var/lib/apt/lists/* /tmp/llvm.sh

# Preload the pinned ReXGlue SDK and all submodules into the reusable image.
RUN git clone --recursive --branch v0.13.1 https://github.com/rexglue/rexglue-sdk.git "$REXSDK_DIR" \
    && git -C "$REXSDK_DIR" checkout v0.13.1 \
    && git -C "$REXSDK_DIR" submodule update --init --recursive

# Apply the Android compatibility patch and prebuild the host ReXGlue codegen tool.
COPY ./rexglue-sdk-android.patch /tmp/rexglue-sdk-android.patch
RUN --mount=type=cache,id=rottr-rexglue-ccache,target=/root/.cache/ccache,sharing=locked \
    git -C "$REXSDK_DIR" apply /tmp/rexglue-sdk-android.patch \
    && export CCACHE_DIR=/root/.cache/ccache CCACHE_COMPILERCHECK=content CCACHE_MAXSIZE=5G \
    && cd "$REXSDK_DIR" && cmake --preset linux-amd64 -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
    && cmake --build "$REXSDK_DIR/out/build/linux-amd64" --config RelWithDebInfo --target rexglue --parallel 2 \
    && ccache --show-stats \
    && test -x "$REXSDK_DIR/out/linux-amd64/RelWithDebInfo/rexgluerd" \
    && rm /tmp/rexglue-sdk-android.patch

# Keep the existing custom shell configuration and helper utilities.
COPY ./proprietary/ /

RUN mkdir -p "$ANDROID_HOME/cmdline-tools" \
    && curl -fsSL https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o /tmp/android-commandline-tools.zip \
    && unzip -q /tmp/android-commandline-tools.zip -d "$ANDROID_HOME/cmdline-tools" \
    && mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest" \
    && rm /tmp/android-commandline-tools.zip \
    && yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses >/dev/null \
    && sdkmanager --sdk_root="$ANDROID_HOME" \
        "platform-tools" \
        "platforms;android-36" \
        "build-tools;36.0.0" \
        "cmake;3.22.1" \
    && curl -fL --retry 3 https://dl.google.com/android/repository/android-ndk-r29-linux.zip -o /tmp/android-ndk-r29-linux.zip \
    && unzip -q /tmp/android-ndk-r29-linux.zip -d /opt \
    && rm /tmp/android-ndk-r29-linux.zip \
    && test -x "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/clang++" \
    && test -x /usr/bin/clang-20 \
    && test -x /usr/bin/clang++-20 \
    && test -x /usr/bin/ld.lld-20 \
    && llvm_bin="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin" \
    && for tool in clang clang++ llvm-ar llvm-ranlib llvm-strip llvm-nm llvm-objdump llvm-objcopy llvm-readelf ld.lld lld; do ln -sfn "/usr/bin/${tool}-20" "$llvm_bin/$tool"; done \
    && mkdir -p /usr/local/bin \
    && ln -sfn /usr/bin/ld.lld-20 /usr/local/bin/ld.lld \
    && resource_dir="$(clang-20 -print-resource-dir)" \
    && mkdir -p "$resource_dir/lib/linux" \
    && builtins="$(find "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/lib/clang" -path "*/lib/linux/libclang_rt.builtins-aarch64-android.a" -print -quit)" \
    && test -n "$builtins" \
    && cp -f "$builtins" "$resource_dir/lib/linux/" \
    && test -x "$REXSDK_DIR/out/linux-amd64/RelWithDebInfo/rexgluerd" \
    && test -f "$ANDROID_HOME/build-tools/36.0.0/apksigner" \
    && test -f /usr/share/mingw-w64/include/d3d11.h \
    && test -f /usr/share/mingw-w64/include/dxgi.h \
    && apt-get clean

CMD ["bash"]
