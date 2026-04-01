#!/usr/bin/env bash

set -euo pipefail

FFMPEG_DIR="${FFMPEG_DIR:-/home/comrade/src/FFmpeg-master}"
WHISPER_DIR="${WHISPER_DIR:-/home/comrade/src/whisper.cpp}"
PREFIX="${PREFIX:-/opt/ffmpeg-master-custom}"
JOBS="${JOBS:-$(nproc)}"
WHISPER_INSTALL_PREFIX="${WHISPER_INSTALL_PREFIX:-$PREFIX}"
WHISPER_BUILD_DIR="${WHISPER_BUILD_DIR:-${WHISPER_DIR}/build-vulkan}"
WHISPER_MODEL="${WHISPER_MODEL:-${WHISPER_DIR}/models/ggml-small.bin}"
UPDATE_SOURCES="${UPDATE_SOURCES:-1}"
INSTALL_DEPS="${INSTALL_DEPS:-1}"
SAVE_BASELINE="${SAVE_BASELINE:-0}"
BASELINE_ROOT="${BASELINE_ROOT:-/home/comrade/homelab/ffmpeg-baselines}"

if [[ "$WHISPER_INSTALL_PREFIX" != "$PREFIX" ]]; then
    echo "WHISPER_INSTALL_PREFIX must match PREFIX for the self-contained layout" >&2
    exit 1
fi

backup_non_git_tree() {
    local dir="$1"
    local stamp
    stamp="$(date +%Y%m%d-%H%M%S)"
    mv "$dir" "${dir}.backup-${stamp}"
}

refresh_git_checkout() {
    local dir="$1"
    local remote="$2"
    local branch="$3"

    if git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git -C "$dir" fetch --all --tags --prune
        git -C "$dir" checkout "$branch"
        git -C "$dir" pull --ff-only
        return
    fi

    echo "Source tree is not a git checkout, refreshing from upstream: $dir" >&2
    backup_non_git_tree "$dir"
    git clone --branch "$branch" --depth 1 "$remote" "$dir"
}

require_cmd() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "Missing required command: $1" >&2
        exit 1
    }
}

require_cmd sudo
require_cmd dnf
require_cmd make
require_cmd bash
require_cmd git
require_cmd cmake
require_cmd ninja
require_cmd pkg-config
require_cmd glslc
require_cmd vulkaninfo

if [[ ! -d "$FFMPEG_DIR" ]]; then
    echo "FFmpeg source directory not found: $FFMPEG_DIR" >&2
    exit 1
fi

if [[ ! -d "$WHISPER_DIR" ]]; then
    echo "whisper.cpp source directory not found: $WHISPER_DIR" >&2
    exit 1
fi

install_build_deps() {
    sudo dnf install -y \
        "https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
        "https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm" || true

    sudo dnf install -y \
        git jq curl wget rsync tree file which \
        gcc gcc-c++ make autoconf automake libtool patch diffutils meson ninja-build cmake pkgconf-pkg-config perl texinfo yasm nasm \
        bzip2 bzip2-devel xz xz-devel zlib-devel expat-devel \
        glslang-devel libshaderc-devel spirv-tools-devel vulkan-loader-devel vulkan-headers vulkan-tools \
        OpenCL-ICD-Loader-devel opencl-headers \
        libdrm-devel libva libva-devel libv4l-devel mesa-libgbm-devel mesa-libGL-devel mesa-libEGL-devel mesa-vulkan-drivers \
        AMF-devel \
        fontconfig-devel freetype-devel harfbuzz-devel fribidi-devel libass-devel libplacebo-devel \
        x264-devel x265-devel xvidcore-devel libaom-devel svt-av1-devel rav1e-devel libdav1d-devel libvpx-devel libwebp-devel libjxl-devel openjpeg-devel \
        libogg-devel libvorbis-devel opus-devel lame-devel libtheora-devel fdk-aac-devel twolame-devel vo-amrwbenc-devel opencore-amr-devel speex-devel gsm-devel ilbc-devel liblc3-devel soxr-devel flite-devel libmysofa-devel \
        vid.stab-devel libvmaf-devel lensfun-devel lcms2-devel snappy-devel rubberband-devel libmodplug-devel libopenmpt-devel game-music-emu-devel libbs2b-devel libcaca-devel \
        libcdio-devel libcdio-paranoia-devel libbluray-devel libdvdnav-devel libdvdread-devel libxml2-devel zimg-devel tesseract-devel \
        srt-devel librist-devel librtmp-devel librabbitmq-devel libssh-devel libsmbclient samba-devel zeromq-devel pulseaudio-libs-devel openal-soft-devel jack-audio-connection-kit-devel \
        aribb24-devel libaribcaption-devel libklvanc-devel libiec61883-devel libdc1394-devel librsvg2-devel opencv-devel vapoursynth-devel zvbi-devel qrencode-devel libchromaprint-devel frei0r-devel ladspa-devel lilv-devel openh264-devel sdl2-compat-devel \
        libvpl-devel openssl-devel libgcrypt-devel \
        xevd-devel xeve-devel \
        python3-vapoursynth vapoursynth-tools
}

update_sources() {
    if [[ "$UPDATE_SOURCES" != "1" ]]; then
        return
    fi

    refresh_git_checkout "$FFMPEG_DIR" https://github.com/FFmpeg/FFmpeg.git master
    refresh_git_checkout "$WHISPER_DIR" https://github.com/ggml-org/whisper.cpp.git master
}

clean_ffmpeg_install() {
    sudo mkdir -p "$PREFIX/bin" "$PREFIX/lib" "$PREFIX/lib64" "$PREFIX/include"

    sudo rm -f \
        "$PREFIX/bin/ffmpeg" \
        "$PREFIX/bin/ffplay" \
        "$PREFIX/bin/ffprobe"

    sudo rm -f \
        "$PREFIX/lib"/libav*.so* \
        "$PREFIX/lib"/libpostproc*.so* \
        "$PREFIX/lib"/libsw*.so* \
        "$PREFIX/lib64"/libav*.so* \
        "$PREFIX/lib64"/libpostproc*.so* \
        "$PREFIX/lib64"/libsw*.so*

    sudo rm -rf \
        "$PREFIX/include/libavcodec" \
        "$PREFIX/include/libavdevice" \
        "$PREFIX/include/libavfilter" \
        "$PREFIX/include/libavformat" \
        "$PREFIX/include/libavutil" \
        "$PREFIX/include/libpostproc" \
        "$PREFIX/include/libswresample" \
        "$PREFIX/include/libswscale"

    sudo rm -f \
        "$PREFIX/include/config.h" \
        "$PREFIX/include/config_components.h" \
        "$PREFIX/lib/pkgconfig"/libav*.pc \
        "$PREFIX/lib/pkgconfig"/libpostproc.pc \
        "$PREFIX/lib/pkgconfig"/libsw*.pc \
        "$PREFIX/lib64/pkgconfig"/libav*.pc \
        "$PREFIX/lib64/pkgconfig"/libpostproc.pc \
        "$PREFIX/lib64/pkgconfig"/libsw*.pc
}

clean_whisper_install() {
    sudo mkdir -p "$WHISPER_INSTALL_PREFIX/bin" "$WHISPER_INSTALL_PREFIX/lib" "$WHISPER_INSTALL_PREFIX/include" "$WHISPER_INSTALL_PREFIX/lib/pkgconfig"
    sudo rm -f \
        "$WHISPER_INSTALL_PREFIX"/lib/libwhisper.so* \
        "$WHISPER_INSTALL_PREFIX"/lib/libggml*.so* \
        "$WHISPER_INSTALL_PREFIX"/bin/libggml-*.so* \
        "$WHISPER_INSTALL_PREFIX"/lib/pkgconfig/whisper.pc \
        "$WHISPER_INSTALL_PREFIX"/include/whisper.h \
        "$WHISPER_INSTALL_PREFIX"/include/ggml*.h
}

rebuild_whisper_vulkan() {
    export CMAKE_PREFIX_PATH="/usr/lib64/cmake:/usr/local/lib64/cmake:${CMAKE_PREFIX_PATH:-}"

    rm -rf "$WHISPER_BUILD_DIR"
    clean_whisper_install

    cmake -S "$WHISPER_DIR" -B "$WHISPER_BUILD_DIR" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$WHISPER_INSTALL_PREFIX" \
        -DCMAKE_INSTALL_BINDIR=bin \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DBUILD_SHARED_LIBS=ON \
        -DWHISPER_BUILD_SHARED_LIB=ON \
        -DWHISPER_NO_SHARED=OFF \
        -DWHISPER_BUILD_TESTS=OFF \
        -DWHISPER_BUILD_EXAMPLES=OFF \
        -DWHISPER_BUILD_SERVER=OFF \
        -DGGML_STATIC=OFF \
        -DGGML_NATIVE=OFF \
        -DGGML_BACKEND_DL=ON \
        -DGGML_BACKEND_DIR="$WHISPER_INSTALL_PREFIX/bin" \
        -DGGML_VULKAN=ON \
        -DGGML_OPENCL=OFF \
        -DGGML_HIP=OFF \
        -DGGML_CUDA=OFF

    cmake --build "$WHISPER_BUILD_DIR" -j"$JOBS"
    sudo cmake --install "$WHISPER_BUILD_DIR"

    if [[ -f "$WHISPER_INSTALL_PREFIX/lib/pkgconfig/whisper.pc" ]]; then
        sudo sed -i 's|^libdir=.*|libdir=${exec_prefix}/lib|' "$WHISPER_INSTALL_PREFIX/lib/pkgconfig/whisper.pc"
        sudo sed -i 's|-L${libdir} -lggml  -lggml-base -lwhisper|-L${libdir} -lwhisper|' "$WHISPER_INSTALL_PREFIX/lib/pkgconfig/whisper.pc"
    fi

    sudo ldconfig
}

configure_ffmpeg() {
    export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib64/pkgconfig:$WHISPER_INSTALL_PREFIX/lib/pkgconfig:/usr/local/lib/pkgconfig:/usr/local/lib64/pkgconfig:${PKG_CONFIG_PATH:-}"
    export LD_LIBRARY_PATH="$PREFIX/lib:$PREFIX/lib64:$WHISPER_INSTALL_PREFIX/lib:/usr/local/lib:/usr/local/lib64:${LD_LIBRARY_PATH:-}"

    local -a flags=(
        --prefix="$PREFIX"
        --extra-cflags=-I"$PREFIX"/include
        --extra-cflags=-I"$WHISPER_INSTALL_PREFIX"/include
        --extra-cflags=-I/usr/local/include
        --extra-ldflags=-L"$WHISPER_INSTALL_PREFIX"/lib
        --extra-ldflags=-L"$PREFIX"/lib64
        --extra-ldflags=-L"$PREFIX"/lib
        --extra-ldflags=-L/usr/local/lib64
        --extra-ldflags=-L/usr/local/lib
        --extra-ldflags=-Wl,-rpath,"$PREFIX"/lib:"$PREFIX"/lib64:"$WHISPER_INSTALL_PREFIX"/lib:/usr/local/lib64:/usr/local/lib
        --enable-gpl
        --enable-version3
        --enable-nonfree
        --enable-lto
        --enable-shared
        --disable-static
        --enable-libfontconfig
        --enable-libfreetype
        --enable-libfribidi
        --enable-libharfbuzz
        --enable-libass
        --enable-libplacebo
        --enable-libshaderc
        --enable-libdrm
        --enable-libv4l2
        --enable-opengl
        --enable-vulkan
        --enable-opencl
        --enable-libx264
        --enable-libx265
        --enable-libxvid
        --enable-libaom
        --enable-libsvtav1
        --enable-librav1e
        --enable-libvpx
        --enable-libwebp
        --enable-libjxl
        --enable-libdav1d
        --enable-libopenjpeg
        --enable-libvorbis
        --enable-libopus
        --enable-libmp3lame
        --enable-libtheora
        --enable-libfdk-aac
        --enable-libtwolame
        --enable-libvo-amrwbenc
        --enable-libopencore-amrwb
        --enable-libopencore-amrnb
        --enable-libspeex
        --enable-libgsm
        --enable-libilbc
        --enable-liblc3
        --enable-libsoxr
        --enable-libflite
        --enable-libmysofa
        --enable-libvidstab
        --enable-libvmaf
        --enable-liblensfun
        --enable-lcms2
        --enable-libsnappy
        --enable-librubberband
        --enable-libmodplug
        --enable-libopenmpt
        --enable-libgme
        --enable-libbs2b
        --enable-libcaca
        --enable-libcdio
        --enable-libbluray
        --enable-libdvdnav
        --enable-libdvdread
        --enable-libxml2
        --enable-libzimg
        --enable-libtesseract
        --enable-libsrt
        --enable-librist
        --enable-librtmp
        --enable-librabbitmq
        --enable-libssh
        --enable-libsmbclient
        --enable-libzmq
        --enable-libpulse
        --enable-openal
        --enable-libjack
        --enable-libaribb24
        --enable-libaribcaption
        --enable-libklvanc
        --enable-libiec61883
        --enable-libdc1394
        --enable-librsvg
        --enable-libopencv
        --enable-vapoursynth
        --enable-libzvbi
        --enable-libqrencode
        --enable-chromaprint
        --enable-frei0r
        --enable-ladspa
        --enable-lv2
        --enable-libopenh264
        --enable-sdl2
        --enable-whisper
        --enable-libvpl
        --enable-amf
        --enable-openssl
        --enable-gcrypt
        --enable-libxeve
        --enable-libxevd
    )

    cd "$FFMPEG_DIR"
    make distclean >/dev/null 2>&1 || true
    ./configure "${flags[@]}"
}

build_and_install() {
    cd "$FFMPEG_DIR"
    make -j"$JOBS"
    if ! clean_ffmpeg_install; then
        echo "Warning: could not fully clean $PREFIX, continuing with in-place install" >&2
    fi
    sudo make install
    sudo ln -sf "$PREFIX/bin/ffmpeg" /usr/local/bin/ffmpeg
    sudo ln -sf "$PREFIX/bin/ffprobe" /usr/local/bin/ffprobe
    sudo ln -sf "$PREFIX/bin/ffplay" /usr/local/bin/ffplay
    sudo ldconfig
}

verify_whisper_gpu() {
    ffmpeg -hide_banner -filters | rg whisper
    ffmpeg -hide_banner -h filter=whisper | rg 'use_gpu|gpu_device'

    if [[ ! -f "$WHISPER_MODEL" ]]; then
        echo "Skipping whisper GPU smoke test because model is missing: $WHISPER_MODEL"
        return
    fi

    local tmp_log
    tmp_log="$(mktemp)"
    ffmpeg -loglevel debug -hide_banner \
        -f lavfi -i sine=frequency=1000:duration=1 \
        -af "whisper=model=${WHISPER_MODEL}:use_gpu=true" \
        -f null - >"$tmp_log" 2>&1 || {
            cat "$tmp_log"
            rm -f "$tmp_log"
            exit 1
        }

    if rg -q 'whisper_backend_init_gpu: no GPU found' "$tmp_log"; then
        cat "$tmp_log"
        rm -f "$tmp_log"
        echo "whisper.cpp still did not detect a GPU backend" >&2
        exit 1
    fi

    rg 'whisper_backend_init_gpu|backends|devices|using .* backend' "$tmp_log" || true
    rm -f "$tmp_log"
}

verify_runtime_layout() {
    ldd "$PREFIX/bin/ffmpeg" | rg "libwhisper\\.so\\.1 => $PREFIX/lib/libwhisper\\.so\\.1"
    ldd "$PREFIX/bin/ffmpeg" | rg "libggml\\.so\\.0 => $PREFIX/lib/libggml\\.so\\.0"
    ldd "$PREFIX/bin/ffmpeg" | rg "libggml-base\\.so\\.0 => $PREFIX/lib/libggml-base\\.so\\.0"
    test -f "$PREFIX/bin/libggml-vulkan.so"
    test -f "$PREFIX/bin/libggml-cpu.so"
}

save_baseline() {
    local stamp out_dir
    stamp="$(date +%F)"
    out_dir="$BASELINE_ROOT/$stamp"
    mkdir -p "$out_dir"
    ffmpeg -hide_banner -version >"$out_dir/version.txt"
    ffmpeg -hide_banner -buildconf >"$out_dir/buildconf.txt"
    ffmpeg -hide_banner -hwaccels >"$out_dir/hwaccels.txt"
    ffmpeg -hide_banner -filters >"$out_dir/filters.txt"
    ffmpeg -hide_banner -codecs >"$out_dir/codecs.txt"
    ffmpeg -hide_banner -formats >"$out_dir/formats.txt"
    ffmpeg -hide_banner -encoders >"$out_dir/encoders.txt"
    ffmpeg -hide_banner -decoders >"$out_dir/decoders.txt"
    echo "Saved FFmpeg baseline to $out_dir"
}

verify_stack() {
    ffmpeg -hide_banner -version
    ffmpeg -hide_banner -buildconf
    ffmpeg -hide_banner -hwaccels | rg 'opencl|vulkan|amf'
    ffmpeg -hide_banner -filters | rg 'sr_amf|vpp_amf|libplacebo|nnedi|zscale|whisper'
    ffmpeg -hide_banner -formats | rg 'vapoursynth|vpy'
    verify_runtime_layout
    python3 - <<'PY'
import vapoursynth as vs
print("vapoursynth-api", vs.__api_version__.api_major, vs.__api_version__.api_minor)
PY
    command -v vspipe
    verify_whisper_gpu

    if [[ "$SAVE_BASELINE" == "1" ]]; then
        save_baseline
    fi
}

if [[ "$INSTALL_DEPS" == "1" ]]; then
    install_build_deps
fi
update_sources
rebuild_whisper_vulkan
configure_ffmpeg
build_and_install
verify_stack
