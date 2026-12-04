#!/usr/bin/env bash
# Run once inside the fresh Arch-Builder VM to install build tools and swapfile.

set -euo pipefail

BASE_DIR="${BASE_DIR:-/home/${USER}/messi-build}"
WORK_DIR="${WORK_DIR:-/home/${USER}/work}"
OUT_DIR="${OUT_DIR:-/home/${USER}/out}"

echo "Installing required Arch build packages..."
sudo pacman -Syu --needed --noconfirm \
  archiso \
  base-devel \
  git \
  rsync \
  openssh \
  reflector \
  squashfs-tools \
  dosfstools \
  mtools \
  syslinux

sudo systemctl enable --now sshd

if ! swapon --show | grep -q '/swapfile'; then
  echo "Creating 4 GB swapfile as OOM guard for mksquashfs..."
  sudo mkswap -U clear --size 4G --file /swapfile
  sudo swapon /swapfile
  if ! grep -q '^/swapfile ' /etc/fstab; then
    echo '/swapfile none swap defaults 0 0' | sudo tee -a /etc/fstab >/dev/null
  fi
fi

mkdir -p "${BASE_DIR}/profile" "${BASE_DIR}/localrepo" "${WORK_DIR}" "${OUT_DIR}"

echo "Arch-Builder bootstrap complete."
echo "Next from host: ssh-copy-id -p 2222 ${USER}@127.0.0.1 && ./scripts/sync-to-builder.sh"
