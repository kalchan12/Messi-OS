#!/usr/bin/env bash
# Launch Messi-Test VM safely (enforces 16 GB RAM rule, attaches latest ISO, sets BIOS/UEFI).
# Usage:
#   ./scripts/test-vm.sh --uefi      # Boot newest ISO in UEFI mode
#   ./scripts/test-vm.sh --bios      # Boot newest ISO in Legacy BIOS mode
#   ./scripts/test-vm.sh --detach    # Detach ISO for cold-boot installed OS test

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER_NAME="${BUILDER_NAME:-Arch-Builder}"
TEST_NAME="${TEST_NAME:-Messi-Test}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/out}"

FIRMWARE=""
DETACH=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --uefi) FIRMWARE="efi"; shift ;;
    --bios) FIRMWARE="bios"; shift ;;
    --detach) DETACH=1; shift ;;
    -h|--help)
      echo "Usage: $0 [--uefi|--bios] [--detach]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if ! command -v VBoxManage >/dev/null 2>&1; then
  echo "Error: VBoxManage not found." >&2
  exit 1
fi

running="$(VBoxManage list runningvms || true)"
if printf '%s\n' "${running}" | grep -q "\"${BUILDER_NAME}\""; then
  echo "Error: ${BUILDER_NAME} is still running. Power it off before starting ${TEST_NAME} (16 GB RAM rule)." >&2
  exit 1
fi

if printf '%s\n' "${running}" | grep -q "\"${TEST_NAME}\""; then
  echo "Error: ${TEST_NAME} is already running. Power it off before changing firmware/media." >&2
  exit 1
fi

if [[ -n "${FIRMWARE}" ]]; then
  echo "Setting ${TEST_NAME} firmware -> ${FIRMWARE}"
  VBoxManage modifyvm "${TEST_NAME}" --firmware "${FIRMWARE}"
fi

if [[ "${DETACH}" == "1" ]]; then
  echo "Detaching optical ISO from ${TEST_NAME} for cold-boot disk test..."
  VBoxManage storageattach "${TEST_NAME}" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium emptydrive
else
  LATEST_ISO="$(ls -t "${OUT_DIR}"/*.iso 2>/dev/null | head -n 1 || true)"
  if [[ -z "${LATEST_ISO}" ]]; then
    echo "Error: No .iso files found in ${OUT_DIR}. Build/pull an ISO first or pass --detach." >&2
    exit 1
  fi
  echo "Attaching $(basename "${LATEST_ISO}") to ${TEST_NAME}..."
  VBoxManage storageattach "${TEST_NAME}" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "${LATEST_ISO}"
fi

echo "Starting ${TEST_NAME}..."
VBoxManage startvm "${TEST_NAME}" --type gui
