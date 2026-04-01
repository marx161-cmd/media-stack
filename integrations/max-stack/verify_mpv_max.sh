#!/usr/bin/env bash
set -euo pipefail

BIN="${HOME}/homelab/binary-builds/install/mpv-max/bin/mpv"
CUSTOM_FFMPEG_PREFIX="${CUSTOM_FFMPEG_PREFIX:-/opt/ffmpeg-master-custom}"

if [[ ! -x "${BIN}" ]]; then
  echo "mpv-max binary not found at ${BIN}" >&2
  exit 1
fi

echo "=== mpv version ==="
"${BIN}" --version
echo
echo "=== linked libav* from ==="
ldd "${BIN}" | rg -n "libavcodec|libavformat|libavfilter|libavutil|libswscale|libswresample" -n -S || true
echo
echo "=== must come from custom prefix ==="
ldd "${BIN}" | rg -n "${CUSTOM_FFMPEG_PREFIX}/lib/libavcodec|${CUSTOM_FFMPEG_PREFIX}/lib/libavformat|${CUSTOM_FFMPEG_PREFIX}/lib/libavfilter|${CUSTOM_FFMPEG_PREFIX}/lib/libavutil" -n -S
echo
echo "=== optional stacks ==="
ldd "${BIN}" | rg -n "libplacebo|vulkan|shaderc|spirv|pipewire|pulse|jack|openal|va|vdpau|ass|bluray|dvdnav|archive|uchardet|mujs|luajit|zimg|rubberband" -n -S || true
