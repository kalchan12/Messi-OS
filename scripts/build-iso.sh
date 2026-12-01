#!/usr/bin/env bash
# Run inside the Arch-Builder VM on native ext4 storage to build the MessiOS ISO.

set -euo pipefail

BASE_DIR="${BASE_DIR:-/home/${USER}/messi-build}"
PROFILE_DIR="${PROFILE_DIR:-${BASE_DIR}/profile}"
WORK_DIR="${WORK_DIR:-/home/${USER}/work}"
OUT_DIR="${OUT_DIR:-/home/${USER}/out}"

if ! command -v mkarchiso >/dev/null 2>&1; then
  echo "Error: mkarchiso not found. Install 'archiso' inside Arch-Builder first." >&2
  exit 1
fi

if [[ ! -f "${PROFILE_DIR}/profiledef.sh" ]]; then
  echo "Error: ${PROFILE_DIR}/profiledef.sh not found. Sync the profile first." >&2
  exit 1
fi

# Refuse to build on VirtualBox shared folders (breaks permissions, setuid, symlinks).
for dir in "${PROFILE_DIR}" "${WORK_DIR}" "${OUT_DIR}"; do
  mkdir -p "${dir}"
  fstype="$(stat -f -c %T "${dir}" 2>/dev/null || echo unknown)"
  if [[ "${fstype}" == "vboxsf" ]]; then
    echo "Error: ${dir} is on vboxsf. Move build directories to native ext4." >&2
    exit 1
  fi
done

echo "Building MessiOS ISO from ${PROFILE_DIR}..."
sudo mkarchiso -v -w "${WORK_DIR}" -o "${OUT_DIR}" "${PROFILE_DIR}"

echo "Build finished. Output ISOs in ${OUT_DIR}:"
ls -lh "${OUT_DIR}"/*.iso
