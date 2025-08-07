#!/bin/bash

#  ./build.sh x64  
#  ./build.sh x86 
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

    # 编译 x264
    if [ -d "/build/x264" ]; then
        # 使用挂载的源码
        echo "使用挂载的x264源码"
        cd /build/x264
        # 解决Git所有权问题
        git config --global --add safe.directory /build/x264
        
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
        # 下载源码（兼容原始方式）
        echo "下载x264源码"
        if [ ! -d "x264" ]; then
            git clone --depth 1 https://code.videolan.org/videolan/x264.git
            cd x264
        else
            cd x264
        fi
        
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
    fi
    
    make -j$(nproc)
    make install
    cd "$BUILD_DIR"

    # 编译 FFmpeg
    if [ -d "/build/FFmpeg" ]; then
        # 使用挂载的源码
        echo "使用挂载的FFmpeg源码"
        cd /build/FFmpeg
        # 解决Git所有权问题
        git config --global --add safe.directory /build/FFmpeg
    else
        # 下载源码（兼容原始方式）
        echo "下载FFmpeg源码"
        if [ ! -d "FFmpeg" ]; then
            FFMPEG_VERSION="4.4.4"
            # 尝试多个下载源
            download_ffmpeg() {
                # 首先尝试从镜像站下载源码包
                echo "正在从镜像站下载 FFmpeg ${FFMPEG_VERSION}..."
                if wget -q --timeout=20 -O ffmpeg.tar.xz "https://mirrors.tuna.tsinghua.edu.cn/ffmpeg/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" || \
                   wget -q --timeout=20 -O ffmpeg.tar.xz "https://mirrors.aliyun.com/ffmpeg/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" || \
                   wget -q --timeout=20 -O ffmpeg.tar.xz "https://mirrors.bfsu.edu.cn/ffmpeg/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" || \
                   wget -q --timeout=20 -O ffmpeg.tar.xz "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"; then
                    echo "下载成功，正在解压..."
                    tar xf ffmpeg.tar.xz
                    rm ffmpeg.tar.xz
                    mv "ffmpeg-${FFMPEG_VERSION}" FFmpeg
                    return 0
                fi

                # 如果下载源码包失败，尝试使用 git clone
                echo "源码包下载失败，尝试使用 git..."
                if git clone --depth 1 -b n${FFMPEG_VERSION} https://gitee.com/mirrors/ffmpeg.git FFmpeg || \
                   git clone --depth 1 -b n${FFMPEG_VERSION} https://git.ffmpeg.org/ffmpeg.git FFmpeg || \
                   git clone --depth 1 -b n${FFMPEG_VERSION} https://github.com/FFmpeg/FFmpeg.git FFmpeg; then
                    return 0
                fi

                echo "所有下载方式都失败了"
                return 1
            }

            # 尝试下载，如果失败则退出
            if ! download_ffmpeg; then
                echo "无法下载 FFmpeg 源码，请检查网络连接或手动下载"
                exit 1
            fi
        fi
        cd FFmpeg
        # 解决Git所有权问题
        git config --global --add safe.directory /build/FFmpeg
    fi
    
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
        
    make -j$(nproc)
    make install
}

# 编译两个架构
build_arch x64
build_arch x86