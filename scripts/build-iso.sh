#!/usr/bin/env bash
# Run inside the Arch-Builder VM on native ext4 storage to build the MessiOS ISO.
# Supports BUILD_MODE=baseline (Phase 1 without Calamares/localrepo) or BUILD_MODE=full (default).

set -euo pipefail

BASE_DIR="${BASE_DIR:-/home/${USER}/messi-build}"
PROFILE_DIR="${PROFILE_DIR:-${BASE_DIR}/profile}"
LOCALREPO_DIR="${LOCALREPO_DIR:-${BASE_DIR}/localrepo}"
WORK_DIR="${WORK_DIR:-/home/${USER}/work}"
OUT_DIR="${OUT_DIR:-/home/${USER}/out}"
BUILD_MODE="${BUILD_MODE:-auto}" # auto | baseline | full
RELEASE_BUILD="${RELEASE_BUILD:-0}"

if ! command -v mkarchiso >/dev/null 2>&1; then
  echo "Error: mkarchiso not found. Run ~/messi-build/bootstrap-builder.sh first." >&2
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

if [[ "${BUILD_MODE}" == "auto" ]]; then
  if ls "${LOCALREPO_DIR}"/*.pkg.tar.zst >/dev/null 2>&1 && [[ -f "${LOCALREPO_DIR}/localrepo.db.tar.gz" ]]; then
    BUILD_MODE="full"
  else
    echo "Note: localrepo has no Calamares packages yet; defaulting to BUILD_MODE=baseline (Phase 1)."
    BUILD_MODE="baseline"
  fi
fi

STAGED_PROFILE="$(mktemp -d /tmp/messi-profile.XXXXXX)"
cleanup() {
  rm -rf "${STAGED_PROFILE}"
}
trap cleanup EXIT

cp -a "${PROFILE_DIR}/." "${STAGED_PROFILE}/"

# Resolve localrepo path in pacman.conf to actual LOCALREPO_DIR on Arch-Builder.
sed -i "s|__LOCALREPO_DIR__|${LOCALREPO_DIR}|g" "${STAGED_PROFILE}/pacman.conf"

if [[ "${BUILD_MODE}" == "baseline" ]]; then
  echo "Preparing Phase 1 baseline profile (excluding Calamares + [localrepo])..."
  sed -i '/^calamares$/d;/^ckbcomp$/d' "${STAGED_PROFILE}/packages.x86_64"
  sed -i '/^\[localrepo\]/,+2d' "${STAGED_PROFILE}/pacman.conf"
  rm -f "${STAGED_PROFILE}/airootfs/etc/skel/Desktop/install-messios.desktop"
  rm -f "${STAGED_PROFILE}/airootfs/etc/polkit-1/rules.d/49-live-calamares.rules"
fi

if [[ "${RELEASE_BUILD}" == "1" ]]; then
  echo "Using release zstd -15 compression..."
  sed -i "s|'-Xcompression-level' '3'|'-Xcompression-level' '15'|g" "${STAGED_PROFILE}/profiledef.sh"
fi

echo "Building MessiOS ISO (${BUILD_MODE} mode)..."
sudo mkarchiso -v -w "${WORK_DIR}" -o "${OUT_DIR}" "${STAGED_PROFILE}"

echo "Build finished. Output ISOs in ${OUT_DIR}:"
ls -lh "${OUT_DIR}"/*.iso
