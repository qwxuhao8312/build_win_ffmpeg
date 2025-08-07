#!/bin/bash

# 创建源码目录
mkdir -p sources
cd sources

# 下载 x264 源码
if [ ! -d "x264" ]; then
    echo "正在下载 x264 源码..."
    git clone --depth 1 https://code.videolan.org/videolan/x264.git
fi

# 下载 FFmpeg 4.4.4 源码
if [ ! -d "ffmpeg-4.4.4" ]; then
    echo "正在下载 FFmpeg 4.4.4 源码..."
    if wget -q --timeout=20 -O ffmpeg-4.4.4.tar.xz "https://mirrors.tuna.tsinghua.edu.cn/ffmpeg/releases/ffmpeg-4.4.4.tar.xz" || \
       wget -q --timeout=20 -O ffmpeg-4.4.4.tar.xz "https://mirrors.aliyun.com/ffmpeg/releases/ffmpeg-4.4.4.tar.xz" || \
       wget -q --timeout=20 -O ffmpeg-4.4.4.tar.xz "https://ffmpeg.org/releases/ffmpeg-4.4.4.tar.xz"; then
        echo "正在解压 FFmpeg 4.4.4..."
        tar xf ffmpeg-4.4.4.tar.xz
        rm ffmpeg-4.4.4.tar.xz
    else
        echo "FFmpeg 4.4.4 下载失败，请检查网络连接"
        exit 1
    fi
fi

cd ..

构建 Docker 镜像
echo "正在构建 Docker 镜像..."
docker build -t ffmpeg-win-builder .

# # 运行 Docker 容器，挂载本地源码和输出目录
# echo "正在运行 Docker 容器进行编译..."
# docker run --rm \
#     -v "$(pwd)/sources/x264:/build/x264" \
#     -v "$(pwd)/sources/ffmpeg-4.4.4:/build/ffmpeg-4.4.4" \
#     -v "$(pwd)/output:/build/output" \
#     ffmpeg-win-builder \
#     ./build_local.sh