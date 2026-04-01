# Upstream Audit Workflow (Max Stack)

For every binary in this stack, run this audit before building.

## 1) Source of truth

Use primary upstream sources only:

- project git repository (default branch + release tags)
- official release notes / changelog in repo
- build-system option definitions (`meson.options`, `CMakeLists.txt`, `configure --help`)

## 2) What to extract

- New build flags/options since last known version
- New optional dependencies/integrations
- Defaults that changed (renderer/backend/hwaccel priority)
- New runtime features worth exposing in a maximal build

## 3) Output artifact

Write one audit note per project under:

`~/homelab/binary-builds/max-stack/audits/<project>-YYYY-MM-DD.md`

Include:

- upstream commit/tag baseline used
- interesting deltas
- exact script flag changes made
- unresolved optional features (blocked by missing deps/pkg names)

## 4) Build script policy

Every build script should:

- capture upstream snapshot into `logs/`
- enable high-value features explicitly
- keep uncertain features in `auto` (so config does not hard-fail)
- log final enabled feature list from configure output
