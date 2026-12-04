#!/usr/bin/env bash
# Pull the newest built ISO (and checksum) from Arch-Builder back to host out/.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER_USER="${BUILDER_USER:-builder}"
BUILDER_HOST="${BUILDER_HOST:-127.0.0.1}"
BUILDER_PORT="${BUILDER_PORT:-2222}"
REMOTE_OUT="${REMOTE_OUT:-/home/${BUILDER_USER}/out}"
LOCAL_OUT="${LOCAL_OUT:-${REPO_ROOT}/out}"
CLEAN_REMOTE_WORK="${CLEAN_REMOTE_WORK:-0}"

SSH_TARGET="${BUILDER_USER}@${BUILDER_HOST}"
SSH_CMD=(ssh -p "${BUILDER_PORT}")

mkdir -p "${LOCAL_OUT}"

LATEST_ISO="$("${SSH_CMD[@]}" "${SSH_TARGET}" "ls -t '${REMOTE_OUT}'/*.iso 2>/dev/null | head -n 1" || true)"
if [[ -z "${LATEST_ISO}" ]]; then
  echo "Error: No .iso files found in ${SSH_TARGET}:${REMOTE_OUT}" >&2
  exit 1
fi

echo "Generating remote sha256sum for $(basename "${LATEST_ISO}")..."
"${SSH_CMD[@]}" "${SSH_TARGET}" "cd '${REMOTE_OUT}' && sha256sum '$(basename "${LATEST_ISO}")' > '$(basename "${LATEST_ISO}").sha256'"

echo "Pulling $(basename "${LATEST_ISO}") and .sha256 to ${LOCAL_OUT}..."
rsync -av --progress -e "ssh -p ${BUILDER_PORT}" \
  "${SSH_TARGET}:${LATEST_ISO}" \
  "${SSH_TARGET}:${LATEST_ISO}.sha256" \
  "${LOCAL_OUT}/"

if [[ "${CLEAN_REMOTE_WORK}" == "1" ]]; then
  echo "Cleaning remote work directory..."
  "${SSH_CMD[@]}" "${SSH_TARGET}" "sudo rm -rf /home/${BUILDER_USER}/work/*"
fi

echo "Local out/ contents:"
ls -lh "${LOCAL_OUT}"
