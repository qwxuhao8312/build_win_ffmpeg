#!/bin/bash

# build_local.sh - 专门用于处理挂载源码的构建方式
# 此脚本假设源码已经通过Docker挂载到容器中

set -e

build_arch() {
    local ARCH=$1
    local PREFIX=""
    
    if [ "$ARCH" = "x64" ]; then
        PREFIX="$WIN64_PREFIX"
        export CC="x86_64-w64-mingw32-gcc"
        export CXX="x86_64-w64-mingw32-g++"
        export AR="x86_64-w64-mingw32-ar"
        export RANLIB="x86_64-w64-mingw32-ranlib"
        export HOST="x86_64-w64-mingw32"
        OUTPUT_DIR="/build/output/x64"
    else
        PREFIX="$WIN32_PREFIX"
        export CC="i686-w64-mingw32-gcc"
        export CXX="i686-w64-mingw32-g++"
        export AR="i686-w64-mingw32-ar"
        export RANLIB="i686-w64-mingw32-ranlib"
        export HOST="i686-w64-mingw32"
        OUTPUT_DIR="/build/output/x86"
    fi

    export PATH="$PREFIX/bin:$PATH"
    export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"
    export PKG_CONFIG_LIBDIR="$PREFIX/lib/pkgconfig"
    export LD_LIBRARY_PATH="$PREFIX/lib"

    # 创建构建目录
    BUILD_DIR="/build/$ARCH"
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"

    # 编译 x264 (使用挂载的源码)
    echo "编译x264 ($ARCH)"
    if [ -d "/build/x264" ]; then
        cd /build/x264
        make distclean
        # 解决Git所有权问题
        git config --global --add safe.directory "$(pwd)"

        # 检查x264版本，新版本可能不支持--disable-pthread
        if ./configure --help | grep -q disable-pthread; then
            PTHREAD_FLAG="--disable-pthread"
        else
            PTHREAD_FLAG=""
        fi
        
        ./configure \
            --cross-prefix=${HOST}- \
            --host="${HOST}" \
            --enable-static \
            --enable-shared \
            --disable-cli \
            --prefix="$OUTPUT_DIR" \
            --disable-opencl \
            $PTHREAD_FLAG
    else
        echo "错误: 未找到挂载的x264源码目录"
        exit 1
    fi
    
    make -j$(nproc)
    make install
    cd "$BUILD_DIR"

    # 编译 FFmpeg (使用挂载的源码)
    echo "编译FFmpeg ($ARCH)"
    if [ -d "/build/FFmpeg" ]; then
        cd /build/FFmpeg
        make distclean
        # 解决Git所有权问题
        git config --global --add safe.directory "$(pwd)"
        
        # 根据架构选择目标系统
        TARGET_OS="mingw32"
        if [ "$ARCH" = "x64" ]; then
            TARGET_OS="mingw64"
        fi

        # Windows 特定配置
        PKG_CONFIG_PATH="$OUTPUT_DIR/lib/pkgconfig" \
        ./configure \
            --arch=$ARCH \
            --target-os=$TARGET_OS \
            --cross-prefix=${HOST}- \
            --enable-cross-compile \
            --prefix="$OUTPUT_DIR" \
            --pkg-config=pkg-config \
            --enable-gpl \
            --enable-libx264 \
            --enable-shared \
            --disable-static \
            --disable-debug \
            --disable-doc \
            --disable-programs \
            --disable-pthreads \
            --disable-everything \
            --enable-protocol=file \
            --disable-schannel \
            --disable-network \
            --enable-decoder=h264 \
            --enable-decoder=aac \
            --enable-encoder=libx264 \
            --enable-encoder=aac \
            --enable-parser=h264 \
            --enable-parser=aac \
            --enable-muxer=mp4 \
            --enable-demuxer=mov \
            --enable-demuxer=h264 \
            --extra-cflags="-I$OUTPUT_DIR/include" \
            --extra-ldflags="-L$OUTPUT_DIR/lib" \
            --pkg-config-flags="--static"
    else
        echo "错误: 未找到挂载的FFmpeg源码目录"
        exit 1
    fi
        
    make -j$(nproc)
    make install
}

# 编译两个架构
build_arch x64
build_arch x86

echo "本地源码构建完成！"