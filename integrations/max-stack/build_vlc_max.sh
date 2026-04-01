#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${HOME}/homelab/binary-builds/max-stack"
SRC_DIR="${ROOT_DIR}/src/vlc"
BUILD_DIR="${SRC_DIR}/build-max"
INSTALL_DIR="${HOME}/homelab/binary-builds/install/vlc-max"
LOG_DIR="${ROOT_DIR}/logs"
CUSTOM_FFMPEG_PREFIX="${CUSTOM_FFMPEG_PREFIX:-/opt/ffmpeg-master-custom}"
CUSTOM_FFMPEG_PKGCONFIG="${CUSTOM_FFMPEG_PREFIX}/lib/pkgconfig"
CUSTOM_FFMPEG_LIBDIR="${CUSTOM_FFMPEG_PREFIX}/lib"

mkdir -p "${ROOT_DIR}/src" "${LOG_DIR}" "${INSTALL_DIR}"

echo "[1/6] Installing dependencies for maximal VLC build..."
sudo dnf -y install --skip-unavailable \
  git gcc gcc-c++ make meson ninja-build pkgconf-pkg-config gettext \
  python3-docutils flex bison autoconf automake libtool \
  rust cargo \
  qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel qt6-qtdeclarative-private-devel \
  dbus-devel \
  wayland-devel wayland-protocols-devel \
  libX11-devel libXpm-devel libxcb-devel xcb-util-devel xcb-util-image-devel xcb-util-keysyms-devel xcb-util-renderutil-devel xcb-util-wm-devel \
  libdrm-devel mesa-libEGL-devel mesa-libGLES-devel vulkan-loader-devel libplacebo-devel \
  alsa-lib-devel pipewire-devel pulseaudio-libs-devel \
  gnutls-devel libgcrypt-devel libsecret-devel \
  libxml2-devel avahi-devel libupnp-devel microdns-devel protobuf-devel \
  srt-devel librist-devel live555-devel libdsm-devel libssh2-devel libnfs-devel \
  libarchive-devel libbluray-devel libdvdnav-devel libdvdread-devel libdvbpsi-devel libdc1394-devel libdvbcsa-devel \
  libebml-devel libmatroska-devel \
  libshout-devel ncurses-devel \
  freetype-devel fontconfig-devel fribidi-devel harfbuzz-devel libass-devel \
  libpng-devel libjpeg-turbo-devel librsvg2-devel cairo-devel \
  libogg-devel libvorbis-devel opus-devel flac-devel mpg123-devel faad2-devel \
  libtheora-devel twolame-devel speex-devel speexdsp-devel libsamplerate-devel soxr-devel \
  x264-devel x265-devel libvpx-devel libaom-devel rav1e-devel libdav1d-devel svt-av1-devel \
  libchromaprint-devel taglib-devel libmodplug-devel zlib-devel \
  libgme-devel libmpcdec-devel libsidplayfp-devel \
  libprojectM-devel \
  lua-devel luajit-devel \
  libcaca-devel zvbi-devel libkate-devel \
  libvncserver-devel freerdp-devel \
  libmtp-devel \
  aribb24-devel aribb25-devel libaribcaption-devel \
  libvpl-devel onevpl-devel

echo "[1.5/6] Ensuring Meson >= 1.10.0..."
MESON_BIN="$(command -v meson)"
MESON_VER="$(${MESON_BIN} --version)"
if [[ "$(printf '%s\n' "1.10.0" "${MESON_VER}" | sort -V | head -n1)" != "1.10.0" ]]; then
  python3 -m pip install --user --upgrade meson
  export PATH="${HOME}/.local/bin:${PATH}"
  MESON_BIN="$(command -v meson)"
fi
echo "Using meson: ${MESON_BIN} ($(${MESON_BIN} --version))"

echo "[2/6] Fetching VLC source..."
if [[ ! -d "${SRC_DIR}/.git" ]]; then
  git clone --depth=1 https://github.com/videolan/vlc.git "${SRC_DIR}"
else
  git -C "${SRC_DIR}" fetch --depth=1 origin master
  git -C "${SRC_DIR}" reset --hard origin/master
fi

echo "[3/6] Capturing upstream feature snapshot..."
{
  echo "Commit: $(git -C "${SRC_DIR}" rev-parse HEAD)"
  echo
  echo "=== NEWS (head) ==="
  sed -n '1,260p' "${SRC_DIR}/NEWS"
  echo
  echo "=== meson_options.txt ==="
  sed -n '1,420p' "${SRC_DIR}/meson_options.txt"
} > "${LOG_DIR}/vlc-upstream-snapshot.log"

echo "[4/6] Configuring Meson build..."
test -d "${CUSTOM_FFMPEG_PKGCONFIG}"
export PKG_CONFIG_PATH="${CUSTOM_FFMPEG_PKGCONFIG}:${PKG_CONFIG_PATH:-}"
export LD_LIBRARY_PATH="${INSTALL_DIR}/lib64:${CUSTOM_FFMPEG_LIBDIR}:${LD_LIBRARY_PATH:-}"
export CFLAGS="-O3 -pipe -march=native"
export CXXFLAGS="-O3 -pipe -march=native"
export LDFLAGS="-Wl,-rpath,${CUSTOM_FFMPEG_LIBDIR}"

rm -rf "${BUILD_DIR}"
"${MESON_BIN}" setup "${BUILD_DIR}" "${SRC_DIR}" \
  --prefix="${INSTALL_DIR}" \
  --buildtype=release \
  -Dvlc=true \
  -Dtests=disabled \
  -Dnls=enabled \
  -Dstream_outputs=true \
  -Dvideolan_manager=true \
  -Daddon_manager=true \
  -Dupdate-check=enabled \
  -Dcss_engine=enabled \
  -Dchromecast=enabled \
  -Dqt=enabled \
  -Dqt_gtk=enabled \
  -Dskins2=enabled \
  -Ddbus=enabled \
  -Dwayland=enabled \
  -Dx11=enabled \
  -Dxcb=enabled \
  -Davcodec=enabled \
  -Dmerge-ffmpeg=true \
  -Dlibva=enabled \
  -Davformat=enabled \
  -Dalsa=enabled \
  -Dpipewire=enabled \
  -Dpulse=enabled \
  -Dogg=enabled \
  -Dmpg123=enabled \
  -Dopenapv=auto \
  -Drsvg=enabled \
  -Dcairo=enabled \
  -Dfreetype=enabled \
  -Dflac=enabled \
  -Dopus=enabled \
  -Dtheoraenc=enabled \
  -Dtheoradec=enabled \
  -Dvorbis=enabled \
  -Dx265=enabled \
  -Dx264=enabled \
  -Dvpx=enabled \
  -Daom=enabled \
  -Drav1e=enabled \
  -Ddav1d=enabled \
  -Dtwolame=enabled \
  -Dvpl=enabled \
  -Dsamplerate=enabled \
  -Dsoxr=enabled \
  -Dspeex=enabled \
  -Dspeexdsp=enabled \
  -Dcaca=auto \
  -Ddrm=enabled \
  -Davahi=enabled \
  -Dupnp=enabled \
  -Dlibxml2=enabled \
  -Dmedialibrary=auto \
  -Dfaad=enabled \
  -Dfluidsynth=enabled \
  -Dmicrodns=auto \
  -Dgnutls=enabled \
  -Dlibsecret=enabled \
  -Dmatroska=enabled \
  -Dlibdvbpsi=enabled \
  -Ddvbcsa=auto \
  -Daribb24=enabled \
  -Dlibmodplug=enabled \
  -Dtaglib=enabled \
  -Dlibass=enabled \
  -Dlibchromaprint=auto \
  -Dmad=auto \
  -Dpng=enabled \
  -Djpeg=enabled \
  -Dtelx=enabled \
  -Dzvbi=enabled \
  -Dkate=auto \
  -Dtiger=auto \
  -Dlibplacebo=enabled \
  -Dgles2=enabled \
  -Dlua=enabled \
  -Dsrt=enabled \
  -Dvulkan=enabled \
  -Dscreen=enabled \
  -Dfreerdp=auto \
  -Dvnc=enabled \
  -Dswscale=enabled \
  -Dpostproc=enabled \
  -Debur128=enabled \
  -Drnnoise=enabled \
  -Dmtp=enabled \
  -Ddc1394=enabled \
  -Ddvdnav=enabled \
  -Ddvdread=enabled \
  -Dbluray=enabled \
  -Dshout=enabled \
  -Dncurses=enabled \
  -Dudev=enabled \
  -Ddsm=auto \
  -Dlive555=auto \
  -Drist=enabled \
  -Dlibgcrypt=enabled \
  -Dfontconfig=enabled \
  -Dfribidi=enabled \
  -Dharfbuzz=enabled \
  -Dprojectm=auto \
  -Dlibssh2=enabled \
  -Dsftp=enabled \
  -Darchive=enabled \
  -Daribb25=enabled \
  -Daribcaption=auto \
  -Dgme=auto \
  -Dmpc=enabled \
  -Dsid=auto \
  -Dnvdec=enabled \
  -Dnfs=enabled \
  -Drust=auto \
  2>&1 | tee "${LOG_DIR}/vlc-meson-configure.log"

echo "[5/6] Building and installing..."
"${MESON_BIN}" compile -C "${BUILD_DIR}" -j"$(nproc)" 2>&1 | tee "${LOG_DIR}/vlc-build.log"
"${MESON_BIN}" install -C "${BUILD_DIR}" 2>&1 | tee "${LOG_DIR}/vlc-install.log"

cat > "${INSTALL_DIR}/bin/vlc-max" <<EOF
#!/usr/bin/env bash
set -euo pipefail
SELF_DIR="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="\$(cd "\${SELF_DIR}/.." && pwd)"
export LD_LIBRARY_PATH="${CUSTOM_FFMPEG_LIBDIR}:\${ROOT_DIR}/lib64:\${LD_LIBRARY_PATH:-}"
exec "\${SELF_DIR}/vlc" "\$@"
EOF
chmod +x "${INSTALL_DIR}/bin/vlc-max"

echo "[6/6] Verifying result..."
export LD_LIBRARY_PATH="${CUSTOM_FFMPEG_LIBDIR}:${INSTALL_DIR}/lib64:${LD_LIBRARY_PATH:-}"
"${INSTALL_DIR}/bin/vlc-max" --version | tee "${LOG_DIR}/vlc-version.log"
"${INSTALL_DIR}/bin/vlc-max" --list 2>/dev/null | wc -l | tee "${LOG_DIR}/vlc-plugin-count.log"
"${INSTALL_DIR}/bin/vlc-max" --list 2>/dev/null | rg -n "avcodec|avformat|swscale|postproc|placebo|vulkan" -i -S | tee "${LOG_DIR}/vlc-feature-highlights.log" || true

echo "Done."
echo "Binary: ${INSTALL_DIR}/bin/vlc-max"
