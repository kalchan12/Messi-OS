#!/usr/bin/env bash
# Run once after returning from partitioning and installing VirtualBox.
# Verifies VirtualBox + ext4 VM directory, sets default machine folder,
# ensures an SSH key exists, and provisions Arch-Builder & Messi-Test VMs.
# Usage: VM_DIR=/mnt/vms/VirtualBox ./scripts/setup-host.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM_DIR="${VM_DIR:-}"

if [[ -z "${VM_DIR}" ]]; then
  echo "Usage: VM_DIR=/path/to/ext4/VirtualBox ./scripts/setup-host.sh" >&2
  exit 1
fi

if ! command -v VBoxManage >/dev/null 2>&1; then
  echo "Error: VBoxManage not found. Install VirtualBox first." >&2
  exit 1
fi

if ! lsmod | grep -q '^vboxdrv'; then
  echo "Warning: vboxdrv kernel module not loaded. Try: sudo modprobe vboxdrv" >&2
fi

mkdir -p "${VM_DIR}"
fstype="$(stat -f -c %T "${VM_DIR}" 2>/dev/null || echo unknown)"
if [[ "${fstype}" != "ext2/ext3" && "${fstype}" != "ext4" && "${fstype}" != "btrfs" && "${fstype}" != "xfs" ]]; then
  echo "Warning: ${VM_DIR} filesystem type is '${fstype}' (native Linux ext4/btrfs/xfs recommended)." >&2
fi

if [[ ! -w "${VM_DIR}" ]]; then
  echo "Error: ${VM_DIR} is not writable by ${USER}. Run: sudo chown -R ${USER}:${USER} '${VM_DIR}'" >&2
  exit 1
fi

echo "Setting VirtualBox default machine folder -> ${VM_DIR}"
VBoxManage setproperty machinefolder "${VM_DIR}"

if [[ ! -f "${HOME}/.ssh/id_ed25519.pub" && ! -f "${HOME}/.ssh/id_rsa.pub" ]]; then
  echo "Generating SSH key (~/.ssh/id_ed25519) for passwordless Arch-Builder access..."
  mkdir -p "${HOME}/.ssh"
  chmod 700 "${HOME}/.ssh"
  ssh-keygen -t ed25519 -N "" -f "${HOME}/.ssh/id_ed25519"
fi

VM_DIR="${VM_DIR}" "${REPO_ROOT}/scripts/create-vms.sh"

echo "Host setup complete."
echo "Next: boot Arch-Builder in VirtualBox, install Arch (user: builder), then run:"
echo "  ssh-copy-id -p 2222 builder@127.0.0.1"
