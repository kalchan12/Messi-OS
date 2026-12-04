#!/usr/bin/env bash
# Local static validation for MessiOS scripts, archiso profile, and Calamares YAML.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AIROOTFS="${REPO_ROOT}/archiso-profile/airootfs"

echo "==> Checking shell script syntax (bash -n)..."
while IFS= read -r -d '' script; do
  bash -n "${script}"
done < <(find "${REPO_ROOT}/scripts" "${AIROOTFS}/usr/local/bin" -type f \( -name '*.sh' -o -path '*/usr/local/bin/*' \) -print0)
bash -n "${REPO_ROOT}/archiso-profile/profiledef.sh"
echo "    Shell syntax OK."

echo "==> Checking Python generator syntax..."
python3 -m py_compile "${REPO_ROOT}/scripts/generate-assets.py"
echo "    Python syntax OK."

echo "==> Validating JSON & YAML configs..."
python3 - "${REPO_ROOT}" <<'PY'
import json
import sys
from pathlib import Path
import yaml

root = Path(sys.argv[1])
airootfs = root / "archiso-profile" / "airootfs"

for jf in list(airootfs.rglob("*.json")) + list(airootfs.rglob("*.jsonc")):
    json.loads(jf.read_text(encoding="utf-8"))

yaml_files = [
    airootfs / "etc/calamares/settings.conf",
    airootfs / "etc/calamares/branding/messi/branding.desc",
    *(airootfs / "etc/calamares/modules").glob("*.conf"),
]
for yf in yaml_files:
    yaml.safe_load(yf.read_text(encoding="utf-8"))

print(f"    Validated {len(yaml_files)} YAML files and JSON configs OK.")
PY

echo "==> Checking required boot, theme, and permission files..."
required_paths=(
  "archiso-profile/profiledef.sh"
  "archiso-profile/pacman.conf"
  "archiso-profile/packages.x86_64"
  "archiso-profile/syslinux/syslinux.cfg"
  "archiso-profile/syslinux/splash.png"
  "archiso-profile/efiboot/loader/loader.conf"
  "archiso-profile/efiboot/loader/entries/01-archiso-x86_64-linux.conf"
  "archiso-profile/airootfs/etc/mkinitcpio.conf.d/archiso.conf"
  "archiso-profile/airootfs/usr/share/messi-installer/mkinitcpio.conf"
  "archiso-profile/airootfs/usr/share/messi-installer/linux.preset"
  "archiso-profile/airootfs/usr/share/wallpapers/messi/albiceleste.png"
  "archiso-profile/airootfs/usr/share/wallpapers/messi/miami.png"
  "archiso-profile/airootfs/usr/share/wallpapers/messi/goat.png"
  "archiso-profile/airootfs/usr/share/plymouth/themes/messi/badge.png"
  "archiso-profile/airootfs/usr/share/grub/themes/messi/background.png"
  "archiso-profile/airootfs/usr/share/sddm/themes/messi/background.png"
  "archiso-profile/airootfs/etc/calamares/branding/messi/logo.png"
)
for rel in "${required_paths[@]}"; do
  if [[ ! -f "${REPO_ROOT}/${rel}" ]]; then
    echo "Missing required file: ${rel}" >&2
    exit 1
  fi
done
echo "    All required assets and profile files present."
