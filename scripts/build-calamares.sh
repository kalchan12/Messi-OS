#!/usr/bin/env bash
# Run inside Arch-Builder (as non-root user with sudo) to compile ckbcomp + calamares
# into localrepo/ and generate the pacman localrepo database.

set -euo pipefail

BASE_DIR="${BASE_DIR:-/home/${USER}/messi-build}"
LOCALREPO_DIR="${LOCALREPO_DIR:-${BASE_DIR}/localrepo}"
SRC_BUILD_DIR="${SRC_BUILD_DIR:-/home/${USER}/aur-build}"

if [[ "$(id -u)" -eq 0 ]]; then
  echo "Error: Run this script as the 'builder' user (makepkg refuses to run as root)." >&2
  exit 1
fi

mkdir -p "${LOCALREPO_DIR}" "${SRC_BUILD_DIR}"

echo "Updating Arch-Builder packages so Calamares links against current Qt6/kpmcore..."
sudo pacman -Syu --needed --noconfirm \
  base-devel git cmake extra-cmake-modules kpmcore yaml-cpp boost \
  qt6-base qt6-declarative qt6-svg qt6-tools qt6-translations \
  polkit-qt6 kcoreaddons kconfig ki18n kiconthemes kio kwidgetsaddons \
  solid kparts kpmcore plasma-framework5 || true

build_aur_pkg() {
  local pkg="$1"
  local pkg_dir="${SRC_BUILD_DIR}/${pkg}"
  rm -rf "${pkg_dir}"
  git clone --depth=1 "https://aur.archlinux.org/${pkg}.git" "${pkg_dir}"
  (
    cd "${pkg_dir}"
    makepkg -s --noconfirm --needed
    cp -f ./*.pkg.tar.zst "${LOCALREPO_DIR}/"
  )
}

build_aur_pkg "ckbcomp"
build_aur_pkg "calamares"

echo "Refreshing localrepo database..."
rm -f "${LOCALREPO_DIR}"/localrepo.db* "${LOCALREPO_DIR}"/localrepo.files*
repo-add "${LOCALREPO_DIR}/localrepo.db.tar.gz" "${LOCALREPO_DIR}"/*.pkg.tar.zst

echo "localrepo packages ready:"
ls -lh "${LOCALREPO_DIR}"
