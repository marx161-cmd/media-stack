# Reproducibility Notes

This repo is good enough to preserve the stack and rebuild it on the same class of Fedora host, but it is not yet a perfectly pinned rebuild from zero.

## What Is Already Captured

- Main rebuild script: [`rebuild_local_max_ffmpeg.sh`](rebuild_local_max_ffmpeg.sh)
- Packaging spec: [`packaging/ffmpeg-master-custom.spec`](packaging/ffmpeg-master-custom.spec)
- Verified baseline outputs: [`docs/baselines/2026-03-25`](docs/baselines/2026-03-25)
- mpv/VLC integration scripts: [`integrations/max-stack`](integrations/max-stack)

## What Is Still Implicit

- `FFmpeg` source is refreshed from upstream `master`
- `whisper.cpp` source is refreshed from upstream `master`
- Fedora host packages are installed by name, not by locked version
- Some `/usr/local` development libraries are assumed to exist and are not fully vendored here

## Good Future Hardening Steps

1. Pin the FFmpeg commit in the rebuild script.
2. Pin the `whisper.cpp` commit in the rebuild script.
3. Save a host dependency manifest for the known-good Fedora environment.
4. Document any remaining `/usr/local` dependencies that are not installed by the rebuild script.
5. Optionally split this into:
   - a public/shareable build profile
   - a personal/maximal build profile
