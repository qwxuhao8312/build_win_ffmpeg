## 清空
        cd /build/x264
        make distclean
        git reset HEAD --hard

## 下载
./download.sh

## 编译
./build_native.sh


## build(废弃)

> docker build -t ffmpeg-win-builder .
> docker run -v $(pwd)/output:/build/output ffmpeg-builder ./build.sh

> docker build -t ffmpeg-win-builder .
> docker run -v $(pwd)/output:/output ffmpeg-win-builder