FROM ubuntu:24.04

LABEL org.opencontainers.image.title="ROTTR Android build environment" \
      org.opencontainers.image.description="Pinned Android SDK/NDK and native build tools for ROTTR-Recomp-Android" \
      org.opencontainers.image.source="https://github.com/Rinto02/Docker"

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Dhaka \
    ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    ANDROID_NDK_HOME=/opt/android-sdk/ndk/27.2.12479018 \
    ANDROID_NDK_ROOT=/opt/android-sdk/ndk/27.2.12479018 \
    GRADLE_OPTS="-Dorg.gradle.daemon=false -Dorg.gradle.jvmargs=-Xmx2048m" \
    PATH=/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:$PATH

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        adb \
        aria2 \
        build-essential \
        ca-certificates \
        ccache \
        clang \
        cmake \
        cpio \
        curl \
        erofs-utils \
        fastboot \
        git \
        iproute2 \
        iputils-ping \
        jq \
        libssl-dev \
        libvulkan-dev \
        lld \
        llvm \
        mingw-w64 \
        nano \
        ninja-build \
        npm \
        openjdk-17-jdk-headless \
        openssh-client \
        openssh-server \
        plocate \
        pkg-config \
        python3 \
        python3-pip \
        rclone \
        rsync \
        silversearcher-ag \
        sudo \
        tar \
        tmate \
        tmux \
        tzdata \
        unzip \
        wget \
        zip \
    && ln -sf /usr/bin/python3 /usr/local/bin/python \
    && ln -sf "/usr/share/zoneinfo/$TZ" /etc/localtime \
    && echo "$TZ" > /etc/timezone \
    && rm -rf /var/lib/apt/lists/*

# Keep the existing custom shell configuration and helper utilities.
COPY ./proprietary/ /

RUN mkdir -p "$ANDROID_HOME/cmdline-tools" \
    && curl -fsSL https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o /tmp/android-commandline-tools.zip \
    && unzip -q /tmp/android-commandline-tools.zip -d "$ANDROID_HOME/cmdline-tools" \
    && mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest" \
    && rm /tmp/android-commandline-tools.zip

RUN yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses >/dev/null

RUN sdkmanager --sdk_root="$ANDROID_HOME" \
        "platform-tools" \
        "platforms;android-34" \
        "build-tools;34.0.0" \
        "cmake;3.22.1" \
        "ndk;27.2.12479018" \
    && test -x "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/clang++" \
    && test -f /usr/share/mingw-w64/include/d3d11.h \
    && test -f /usr/share/mingw-w64/include/dxgi.h \
    && apt-get clean

CMD ["bash"]
