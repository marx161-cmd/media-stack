# Max Stack Media Builds (mpv + VLC)

Purpose: keep locally built, feature-heavy `mpv` and `vlc` variants documented and reproducible.

## Paths
- Workspace root: `/home/comrade/homelab/binary-builds/max-stack`
- Install prefixes:
  - mpv: `/home/comrade/homelab/binary-builds/install/mpv-max`
  - vlc: `/home/comrade/homelab/binary-builds/install/vlc-max`
- Wrapper commands overriding distro binaries:
  - `/home/comrade/.local/bin/mpv`
  - `/home/comrade/.local/bin/vlc`

## Build + verify
- Build mpv: `./build_mpv_max.sh`
- Verify mpv: `./verify_mpv_max.sh`
- Build vlc: `./build_vlc_max.sh`
- Verify vlc: `./verify_vlc_max.sh`

## Upstream audits
- Workflow doc: `UPSTREAM_AUDIT_WORKFLOW.md`
- Latest snapshots:
  - `audits/mpv-2026-03-10.md`
  - `audits/vlc-2026-03-10.md`

## Logs
- Configure/build/install/version logs are written to: `logs/`

## mpv UX layer
- `uosc` is installed under:
  - `/home/comrade/.config/mpv/scripts/uosc`
  - `/home/comrade/.config/mpv/script-opts/uosc.conf`
  - `/home/comrade/.config/mpv/input.conf`
- Right-click in mpv opens the `uosc` menu (`mbtn_right script-binding uosc/menu`).

## Notes
- To run system versions explicitly: `/usr/bin/mpv` and `/usr/bin/vlc`.
- `vlc-max` launcher in the install prefix sets `LD_LIBRARY_PATH` for local `lib64` before exec.

## FFmpeg Stack Notes
- Custom FFmpeg is now treated as a self-contained prefix under `/opt/ffmpeg-master-custom`.
- `ffmpeg`, `libwhisper`, `libggml`, and ggml backend modules are expected to stay aligned inside that prefix.
- Working whisper GPU path on this host is Vulkan via ggml backend modules in:
  - `/opt/ffmpeg-master-custom/bin/libggml-vulkan.so`
  - `/opt/ffmpeg-master-custom/bin/libggml-cpu.so`
- FFmpeg/whisper verification should show `whisper_backend_init_gpu: using Vulkan0 backend`.

## mpv Pin
- `mpv-max` is currently pinned to commit `07c3ff3725ee7221fe9d8da396877d47734f78f6`.
- Reason: current `mpv` master requires `libplacebo >= 7.360.1`, while this host currently has `libplacebo 7.351.0`.
- Do not unpin `mpv-max` unless `libplacebo` is upgraded intentionally.
