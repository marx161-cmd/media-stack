#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${HOME}/homelab/binary-builds/max-stack"
SRC_DIR="${ROOT_DIR}/src/mpv"
BUILD_DIR="${SRC_DIR}/build-max"
INSTALL_DIR="${HOME}/homelab/binary-builds/install/mpv-max"
LOG_DIR="${ROOT_DIR}/logs"
CUSTOM_FFMPEG_PREFIX="${CUSTOM_FFMPEG_PREFIX:-/opt/ffmpeg-master-custom}"
CUSTOM_FFMPEG_PKGCONFIG="${CUSTOM_FFMPEG_PREFIX}/lib/pkgconfig"
CUSTOM_FFMPEG_LIBDIR="${CUSTOM_FFMPEG_PREFIX}/lib"
MPV_REF="${MPV_REF:-07c3ff3725ee7221fe9d8da396877d47734f78f6}"

mkdir -p "${ROOT_DIR}/src" "${LOG_DIR}" "${INSTALL_DIR}"

echo "[1/5] Installing dependencies for maximal Linux mpv build..."
sudo dnf -y install --skip-unavailable \
  git gcc gcc-c++ make meson ninja-build pkgconf-pkg-config python3-docutils \
  libX11-devel libXext-devel libXinerama-devel libXrandr-devel libXi-devel libXScrnSaver-devel libXpresent-devel \
  wayland-devel wayland-protocols-devel \
  vulkan-loader-devel shaderc spirv-cross \
  libdrm-devel libva-devel libvdpau-devel \
  libplacebo-devel libass-devel libarchive-devel uchardet-devel \
  luajit-devel mujs-devel \
  zimg-devel rubberband-devel \
  libcdio-devel libdvdnav-devel libbluray-devel \
  sdl2-compat-devel jack-audio-connection-kit-devel openal-soft-devel \
  pipewire-devel pulseaudio-libs-devel \
  libcaca-devel libsixel-devel \
  libjpeg-turbo-devel lcms2-devel

echo "[2/5] Fetching mpv source..."
if [[ ! -d "${SRC_DIR}/.git" ]]; then
  git clone --depth=1 https://github.com/mpv-player/mpv.git "${SRC_DIR}"
else
  git -C "${SRC_DIR}" fetch --tags origin
fi
git -C "${SRC_DIR}" fetch origin "${MPV_REF}" --depth=1
git -C "${SRC_DIR}" checkout -f FETCH_HEAD

echo "[3/5] Capturing upstream feature snapshot..."
{
  echo "Commit: $(git -C "${SRC_DIR}" rev-parse HEAD)"
  echo
  echo "=== RELEASE_NOTES (head) ==="
  sed -n '1,220p' "${SRC_DIR}/RELEASE_NOTES"
  echo
  echo "=== meson.options ==="
  sed -n '1,260p' "${SRC_DIR}/meson.options"
} > "${LOG_DIR}/mpv-upstream-snapshot.log"

echo "[4/5] Configuring build..."
test -d "${CUSTOM_FFMPEG_PKGCONFIG}"
export PKG_CONFIG_PATH="${CUSTOM_FFMPEG_PKGCONFIG}:${PKG_CONFIG_PATH:-}"
export LD_LIBRARY_PATH="${CUSTOM_FFMPEG_LIBDIR}:${LD_LIBRARY_PATH:-}"
export CFLAGS="-O3 -pipe -march=native"
export CXXFLAGS="-O3 -pipe -march=native"
export LDFLAGS="-Wl,-rpath,${CUSTOM_FFMPEG_LIBDIR}"

rm -rf "${BUILD_DIR}"
meson setup "${BUILD_DIR}" "${SRC_DIR}" \
  --prefix="${INSTALL_DIR}" \
  --buildtype=release \
  -Dgpl=true \
  -Dcplayer=true \
  -Dlibmpv=true \
  -Dbuild-date=true \
  -Djavascript=enabled \
  -Dlua=luajit \
  -Dx11=enabled \
  -Dwayland=enabled \
  -Dvulkan=enabled \
  -Dshaderc=auto \
  -Dspirv-cross=auto \
  -Dlibarchive=enabled \
  -Duchardet=enabled \
  -Dzimg=enabled \
  -Drubberband=enabled \
  -Dlibbluray=enabled \
  -Ddvdnav=enabled \
  -Dcdda=enabled \
  -Dpipewire=enabled \
  -Dpulse=enabled \
  -Djack=enabled \
  -Dopenal=enabled \
  -Dvaapi=enabled \
  -Dvdpau=enabled \
  -Dcaca=enabled \
  -Dsixel=auto \
  -Dlibavdevice=enabled \
  -Dvapoursynth=auto \
  2>&1 | tee "${LOG_DIR}/mpv-meson-configure.log"

echo "[5/5] Building and installing..."
meson compile -C "${BUILD_DIR}" -j"$(nproc)" 2>&1 | tee "${LOG_DIR}/mpv-build.log"
meson install -C "${BUILD_DIR}" 2>&1 | tee "${LOG_DIR}/mpv-install.log"

echo "[6/6] Verifying result..."
"${INSTALL_DIR}/bin/mpv" --version | tee "${LOG_DIR}/mpv-version.log"
ldd "${INSTALL_DIR}/bin/mpv" | tee "${LOG_DIR}/mpv-ldd.log"

echo "Done."
echo "Binary: ${INSTALL_DIR}/bin/mpv"
echo "Library: ${INSTALL_DIR}/lib64/libmpv.so"
echo "Run: ${INSTALL_DIR}/bin/mpv --version"
