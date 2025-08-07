# 使用 Ubuntu 22.04 作为基础镜像
FROM ubuntu:22.04

# 设置环境变量
ENV DEBIAN_FRONTEND=noninteractive

# 安装必要工具
RUN apt-get update && apt-get install -y \
    git make autoconf automake libtool \
    pkg-config curl texinfo gperf nasm yasm \
    python3 mingw-w64 mingw-w64-tools \
    mingw-w64-x86-64-dev mingw-w64-i686-dev \
    zip unzip wget xz-utils && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# 设置编译器和工具链
ENV MINGW64_PREFIX="x86_64-w64-mingw32" \
    MINGW32_PREFIX="i686-w64-mingw32"

# 设置通用环境变量
ENV PATH="/usr/xcc/x64/bin:$PATH" \
    WIN32_PREFIX="/usr/xcc/x86/x86_64-w64-mingw32" \
    WIN64_PREFIX="/usr/xcc/x64/x86_64-w64-mingw32"

# 创建工作目录
RUN mkdir /build
WORKDIR /build

# 复制构建脚本
COPY build.sh /build/
COPY build_local.sh /build/

# 设置权限
RUN chmod +x build.sh build_local.sh