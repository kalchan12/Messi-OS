#!/usr/bin/env bash
# Provision Arch-Builder and Messi-Test VirtualBox VMs on the Linux Mint host.
# Usage: VM_DIR=/mnt/vms/VirtualBox ./scripts/create-vms.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM_DIR="${VM_DIR:-${HOME}/VirtualBox VMs}"
ARCH_ISO="${ARCH_ISO:-${HOME}/Downloads/archlinux-2026.12.01-x86_64.iso}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/out}"

BUILDER_NAME="${BUILDER_NAME:-Arch-Builder}"
TEST_NAME="${TEST_NAME:-Messi-Test}"

if ! command -v VBoxManage >/dev/null 2>&1; then
  echo "Error: VBoxManage not found. Install VirtualBox first." >&2
  exit 1
fi

mkdir -p "${VM_DIR}" "${OUT_DIR}"

vm_exists() {
  VBoxManage list vms | grep -q "\"$1\""
}

create_storage_sata() {
  local vm="$1" vdi="$2" size_mb="$3" attach_iso="${4:-}"
  VBoxManage storagectl "${vm}" --name "SATA" --add sata --controller IntelAhci --portcount 2
  VBoxManage createmedium disk --filename "${vdi}" --size "${size_mb}" --format VDI --variant Standard
  VBoxManage storageattach "${vm}" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "${vdi}"
  if [[ -n "${attach_iso}" ]]; then
    VBoxManage storageattach "${vm}" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "${attach_iso}"
  else
    VBoxManage storageattach "${vm}" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium emptydrive
  fi
}

if vm_exists "${BUILDER_NAME}"; then
  echo "VM '${BUILDER_NAME}' already exists; skipping creation."
else
  if [[ ! -f "${ARCH_ISO}" ]]; then
    echo "Error: Arch ISO not found at ${ARCH_ISO}. Set ARCH_ISO=/path/to/archlinux.iso." >&2
    exit 1
  fi
  echo "Creating ${BUILDER_NAME} in ${VM_DIR}..."
  VBoxManage createvm --name "${BUILDER_NAME}" --ostype "ArchLinux_64" --basefolder "${VM_DIR}" --register
  VBoxManage modifyvm "${BUILDER_NAME}" \
    --memory 7168 \
    --cpus 8 \
    --vram 16 \
    --graphicscontroller vmsvga \
    --accelerate3d off \
    --firmware efi \
    --nic1 nat \
    --natpf1 "ssh,tcp,127.0.0.1,2222,,22" \
    --audio-enabled off
  create_storage_sata "${BUILDER_NAME}" "${VM_DIR}/${BUILDER_NAME}/${BUILDER_NAME}.vdi" 46080 "${ARCH_ISO}"
  VBoxManage sharedfolder add "${BUILDER_NAME}" --name "iso_out" --hostpath "${OUT_DIR}" --automount || true
  echo "Created ${BUILDER_NAME} (NAT SSH 127.0.0.1:2222 -> 22, 45 GB dynamic VDI)."
fi

if vm_exists "${TEST_NAME}"; then
  echo "VM '${TEST_NAME}' already exists; skipping creation."
else
  echo "Creating ${TEST_NAME} in ${VM_DIR}..."
  VBoxManage createvm --name "${TEST_NAME}" --ostype "ArchLinux_64" --basefolder "${VM_DIR}" --register
  VBoxManage modifyvm "${TEST_NAME}" \
    --memory 5120 \
    --cpus 6 \
    --vram 128 \
    --graphicscontroller vmsvga \
    --accelerate3d off \
    --firmware efi \
    --nic1 nat \
    --audio-driver pulse \
    --audio-controller hda \
    --audio-enabled on
  create_storage_sata "${TEST_NAME}" "${VM_DIR}/${TEST_NAME}/${TEST_NAME}.vdi" 30720 ""
  echo "Created ${TEST_NAME} (5 GB RAM, 128 MB VRAM, VMSVGA, 3D off, EFI enabled; toggle EFI off for BIOS QA)."
fi

echo "Done. Remember the 16 GB RAM rule: never run ${BUILDER_NAME} and ${TEST_NAME} at the same time."
