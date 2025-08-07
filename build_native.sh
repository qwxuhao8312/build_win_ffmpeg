#!/bin/bash

# build_native.sh - 用于在本地源码环境下构建FFmpeg Windows版本
# 此脚本会启动Docker容器并将本地源码目录挂载进去

set -e

# 检查源码目录是否存在
if [ ! -d "sources/x264" ] || [ ! -d "sources/ffmpeg-4.4.4" ]; then
    echo "错误: 本地源码目录不存在"
    echo "请确保以下目录存在:"
    echo "  - sources/x264"
    echo "  - sources/ffmpeg-4.4.4"
    echo ""
    echo "可以通过运行 download.sh 脚本下载源码:"
    echo "  ./download.sh"
    exit 1
fi

# 检查Docker镜像是否存在
if ! docker image inspect ffmpeg-win-builder >/dev/null 2>&1; then
    echo "正在构建Docker镜像..."
    docker build -t ffmpeg-win-builder .
fi

echo "正在运行Docker容器进行编译..."
echo "挂载源码目录: $(pwd)/sources"
echo "挂载输出目录: $(pwd)/output"

# 创建输出目录（如果不存在）
mkdir -p output

# 运行Docker容器，挂载本地源码和输出目录
docker run --rm \
    -v "$(pwd)/sources/x264:/build/x264" \
    -v "$(pwd)/sources/ffmpeg-4.4.4:/build/FFmpeg" \
    -v "$(pwd)/output:/build/output" \
    ffmpeg-win-builder \
    ./build_local.sh

echo "构建完成！输出文件位于: $(pwd)/output"