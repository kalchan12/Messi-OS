#!/usr/bin/env bash
# End-to-end host orchestrator: validate -> start Arch-Builder headless -> sync -> build -> pull ISO.
# Usage: ./scripts/build-and-pull.sh            (auto baseline/full)
#        BUILD_MODE=baseline ./scripts/build-and-pull.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER_NAME="${BUILDER_NAME:-Arch-Builder}"
TEST_NAME="${TEST_NAME:-Messi-Test}"
BUILDER_USER="${BUILDER_USER:-builder}"
BUILDER_HOST="${BUILDER_HOST:-127.0.0.1}"
BUILDER_PORT="${BUILDER_PORT:-2222}"
BUILD_MODE="${BUILD_MODE:-auto}"
RELEASE_BUILD="${RELEASE_BUILD:-0}"
CLEAN_REMOTE_WORK="${CLEAN_REMOTE_WORK:-0}"

if command -v VBoxManage >/dev/null 2>&1; then
  running="$(VBoxManage list runningvms || true)"
  if printf '%s\n' "${running}" | grep -q "\"${TEST_NAME}\""; then
    echo "Error: ${TEST_NAME} is currently running. Power it off first (16 GB RAM rule)." >&2
    exit 1
  fi
  if ! printf '%s\n' "${running}" | grep -q "\"${BUILDER_NAME}\""; then
    echo "Starting ${BUILDER_NAME} headless..."
    VBoxManage startvm "${BUILDER_NAME}" --type headless
  fi
fi

echo "Waiting for SSH on ${BUILDER_USER}@${BUILDER_HOST}:${BUILDER_PORT}..."
for _ in $(seq 1 45); do
  if ssh -p "${BUILDER_PORT}" -o BatchMode=yes -o ConnectTimeout=2 "${BUILDER_USER}@${BUILDER_HOST}" true 2>/dev/null; then
    break
  fi
  sleep 2
done

ssh -p "${BUILDER_PORT}" -o BatchMode=yes "${BUILDER_USER}@${BUILDER_HOST}" true

"${REPO_ROOT}/scripts/validate-repo.sh"
"${REPO_ROOT}/scripts/sync-to-builder.sh"

echo "Running remote ISO build (BUILD_MODE=${BUILD_MODE}, RELEASE_BUILD=${RELEASE_BUILD})..."
ssh -p "${BUILDER_PORT}" "${BUILDER_USER}@${BUILDER_HOST}" \
  "BUILD_MODE='${BUILD_MODE}' RELEASE_BUILD='${RELEASE_BUILD}' /home/${BUILDER_USER}/messi-build/build-iso.sh"

CLEAN_REMOTE_WORK="${CLEAN_REMOTE_WORK}" "${REPO_ROOT}/scripts/pull-iso.sh"
