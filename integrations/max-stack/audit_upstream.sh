#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <project-name> <git-repo-url>" >&2
  exit 1
fi

PROJECT="$1"
REPO_URL="$2"
ROOT_DIR="${HOME}/homelab/binary-builds/max-stack"
SRC_DIR="${ROOT_DIR}/src/${PROJECT}"
AUDIT_DIR="${ROOT_DIR}/audits"
LOG_DIR="${ROOT_DIR}/logs"
DATE_TAG="$(date +%Y-%m-%d)"

mkdir -p "${ROOT_DIR}/src" "${AUDIT_DIR}" "${LOG_DIR}"

if [[ ! -d "${SRC_DIR}/.git" ]]; then
  git clone --depth=1 "${REPO_URL}" "${SRC_DIR}"
else
  git -C "${SRC_DIR}" fetch --depth=1 origin || true
fi

COMMIT="$(git -C "${SRC_DIR}" rev-parse HEAD)"

RAW_LOG="${LOG_DIR}/${PROJECT}-upstream-snapshot-${DATE_TAG}.log"
NOTE_MD="${AUDIT_DIR}/${PROJECT}-${DATE_TAG}.md"

{
  echo "Project: ${PROJECT}"
  echo "Repo: ${REPO_URL}"
  echo "Commit: ${COMMIT}"
  echo
  echo "=== Candidate release/changelog files ==="
  (cd "${SRC_DIR}" && rg --files | rg -i 'release|releasenotes|news|changelog|changes|whatsnew' | sed -n '1,200p' || true)
  echo
  echo "=== Candidate build option files ==="
  (cd "${SRC_DIR}" && rg --files | rg -i 'meson\.options|meson_options\.txt|CMakeLists\.txt|configure(\.ac)?$|wscript|build\.zig|Cargo\.toml' | sed -n '1,200p' || true)
} > "${RAW_LOG}"

cat > "${NOTE_MD}" <<EOF
# ${PROJECT} Upstream Audit (${DATE_TAG})

## Baseline

- Repo: \`${REPO_URL}\`
- Commit: \`${COMMIT}\`
- Raw snapshot: \`${RAW_LOG}\`

## Review Checklist

- [ ] Review release/changelog files from raw snapshot
- [ ] Review build option files from raw snapshot
- [ ] Identify new optional dependencies/features worth enabling
- [ ] Map findings to build script flags
- [ ] Record unresolved blockers (missing deps, incompatible options)
EOF

echo "Raw snapshot: ${RAW_LOG}"
echo "Audit note:   ${NOTE_MD}"
