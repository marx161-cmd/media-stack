#!/usr/bin/env bash
set -euo pipefail

BIN="${HOME}/homelab/binary-builds/install/vlc-max/bin/vlc-max"
LIBDIR="${HOME}/homelab/binary-builds/install/vlc-max/lib64"
CUSTOM_FFMPEG_PREFIX="${CUSTOM_FFMPEG_PREFIX:-/opt/ffmpeg-master-custom}"

if [[ ! -x "${BIN}" ]]; then
  echo "vlc-max binary not found at ${BIN}" >&2
  exit 1
fi

export LD_LIBRARY_PATH="${LIBDIR}:${LD_LIBRARY_PATH:-}"

echo "=== VLC version ==="
"${BIN}" --version | sed -n '1,20p'
echo
echo "=== runtime linkage ==="
ldd "${HOME}/homelab/binary-builds/install/vlc-max/bin/vlc" | rg -n "libvlc|libvlccore|${CUSTOM_FFMPEG_PREFIX}/lib" -n -S || true
echo
echo "=== Module count ==="
"${BIN}" --list 2>/dev/null | wc -l
echo
echo "=== Render/network highlights ==="
"${BIN}" --list 2>/dev/null | rg -n "vulkan|placebo|wayland|xcb|gl|vaapi|vdpau|srt|rist|nfs|sftp|smb|projectm|chromecast|vnc|freerdp" -i -n -S | sed -n '1,200p'
