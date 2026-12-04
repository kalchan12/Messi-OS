#!/usr/bin/env bash
# Sync archiso-profile, localrepo, and builder scripts from the host repo
# to the Arch-Builder VM over SSH (never build inside a vboxsf shared folder).

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

BUILDER_USER="${BUILDER_USER:-builder}"
BUILDER_HOST="${BUILDER_HOST:-127.0.0.1}"
BUILDER_PORT="${BUILDER_PORT:-2222}"
BUILDER_DIR="${BUILDER_DIR:-/home/${BUILDER_USER}/messi-build}"

SSH_TARGET="${BUILDER_USER}@${BUILDER_HOST}"
SSH_CMD="ssh -p ${BUILDER_PORT}"

if [[ ! -f "${REPO_ROOT}/archiso-profile/profiledef.sh" ]]; then
  echo "Error: ${REPO_ROOT}/archiso-profile/profiledef.sh not found." >&2
  echo "Populate archiso-profile/ (Phase 1) before syncing to Arch-Builder." >&2
  exit 1
fi

echo "Ensuring target directories exist on ${SSH_TARGET}:${BUILDER_DIR}..."
${SSH_CMD} "${SSH_TARGET}" "mkdir -p '${BUILDER_DIR}/profile' '${BUILDER_DIR}/localrepo'"

echo "Syncing archiso-profile/ -> ${SSH_TARGET}:${BUILDER_DIR}/profile/ ..."
rsync -avz --delete --exclude='.gitkeep' -e "${SSH_CMD}" \
  "${REPO_ROOT}/archiso-profile/" \
  "${SSH_TARGET}:${BUILDER_DIR}/profile/"

echo "Syncing localrepo/ -> ${SSH_TARGET}:${BUILDER_DIR}/localrepo/ ..."
rsync -avz --delete --exclude='.gitkeep' -e "${SSH_CMD}" \
  "${REPO_ROOT}/localrepo/" \
  "${SSH_TARGET}:${BUILDER_DIR}/localrepo/"

for script in build-iso.sh build-calamares.sh bootstrap-builder.sh; do
  if [[ -f "${REPO_ROOT}/scripts/${script}" ]]; then
    echo "Syncing scripts/${script} -> ${SSH_TARGET}:${BUILDER_DIR}/${script} ..."
    rsync -avz -e "${SSH_CMD}" \
      "${REPO_ROOT}/scripts/${script}" \
      "${SSH_TARGET}:${BUILDER_DIR}/${script}"
  fi
done

echo "Sync complete."
