#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="messios"
iso_label="MESSIOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="MessiOS Community <https://github.com/messios-linux>"
iso_application="MessiOS Live/Installable Linux"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=(
  'bios.syslinux.mbr'
  'bios.syslinux.eltorito'
  'uefi-x64.systemd-boot.esp'
  'uefi-x64.systemd-boot.eltorito'
)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '3' '-processors' '6')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/10-live"]="0:0:440"
  ["/etc/polkit-1/rules.d"]="0:0:750"
  ["/root"]="0:0:750"
  ["/usr/local/bin/messi"]="0:0:755"
  ["/usr/local/bin/messi-firstboot"]="0:0:755"
  ["/usr/local/bin/messi-postinstall"]="0:0:755"
)
