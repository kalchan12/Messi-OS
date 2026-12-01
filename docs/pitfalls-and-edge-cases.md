# Pitfalls, Edge Cases & Exact Fixes

A catalog of the real problems hit when building a custom Arch + KDE + Calamares ISO on a 16 GB RAM Linux Mint + VirtualBox machine, so we solve them proactively instead of debugging blindly.

---

## A. VirtualBox & Host Hardware Edge Cases

### 1. `vboxsf` Shared Folder Breaks `mkarchiso`
- **Symptom:** `mkarchiso` fails with `Operation not permitted` on `chmod`/`chown`/`ln -s`, or the built ISO boots and `sudo` refuses to run (`sudo: /usr/bin/sudo must be owned by uid 0 and have the setuid bit set`).
- **Root Cause:** VirtualBox Shared Folders (`vboxsf`) do not preserve POSIX ownership, permissions, or symlinks properly.
- **Fix:** Never place `profile/`, `airootfs/`, or `work/` on a `vboxsf` mount. Sync the repo via `rsync` over SSH onto `Arch-Builder`'s native `ext4` disk, build there, and only export the finished `.iso` file.

### 2. 16 GB RAM OOM Crash During `mksquashfs`
- **Symptom:** Builder VM freezes, gets killed mid-ISO compression (`Killed`), or drags the Linux Mint host into severe swap thrashing.
- **Root Cause:** `mksquashfs` defaults to all CPU threads with large compression dictionaries (`xz` or high-level `zstd`), spiking memory by 4–8+ GB—especially fatal if another VM or heavy browser is open on a 16 GB host.
- **Fix:**
  - Keep `Messi-Test` powered OFF while building.
  - Give `Arch-Builder` 7 GB RAM + a **4 GB swapfile**.
  - Set `airootfs_image_tool_options` in `profiledef.sh` to fast dev settings during iteration:
    `('-comp' 'zstd' '-Xcompression-level' '3' '-processors' '6')`
  - Only bump to `-Xcompression-level 15` (still capped at `-processors 6`) for the final release build.

### 3. VirtualBox Black Screen / Flicker on KDE Plasma 6 & SDDM
- **Symptom:** Live ISO boots past Plymouth, then sits on a black screen or frozen cursor under VirtualBox.
- **Root Cause:** KDE Plasma 6 defaults to Wayland + OpenGL compositing, which often glitches under VirtualBox's `VMSVGA` adapter when **3D Acceleration** is enabled or video memory is too low (16–32 MB).
- **Fix:**
  - In VirtualBox VM settings: use `VMSVGA`, **128 MB Video Memory**, and keep **3D Acceleration OFF** initially.
  - Include `virtualbox-guest-utils` and `mesa` in `packages.x86_64`, and enable `vboxservice.service`.
  - Keep `plasma-x11-session` (or test both Wayland and X11 sessions in SDDM) as a reliable fallback for VirtualBox users.

### 4. Disk Space Exhaustion on Host
- **Symptom:** Linux Mint root partition hits 100% full mid-build, corrupting `.vdi` writes or failing `mkarchiso`.
- **Root Cause:** Builder VM `.vdi` + Test VM `.vdi` + `work/` (~10 GB) + multiple 2.5 GB `.iso` builds + VirtualBox `.vdi` snapshots compound quickly (60–120+ GB).
- **Fix:**
  - Delete `work/` inside `Arch-Builder` after milestone builds (`sudo rm -rf /home/builder/work/*`).
  - Keep only the latest 1–2 `.iso` builds in `out/`.
  - Don't hoard multiple VirtualBox snapshots; merge/delete old snapshots once verified.

---

## B. Arch & `archiso` Build Edge Cases

### 5. Rolling Release Drift & Slow Re-Downloads
- **Symptom:** Every ISO rebuild re-downloads 2 GB of packages, or a mirror returns 404 because Arch repos moved mid-day.
- **Root Cause:** `mkarchiso` cleans its temporary chroot and fetches latest packages unless a persistent cache exists.
- **Fix:**
  - Keep `/var/cache/pacman/pkg` persistent on `Arch-Builder` (and verify `pacman.conf` / mirrorlist uses fast, synced mirrors via `reflector` before building).
  - Run `sudo pacman -Syu` on `Arch-Builder` and verify your `localrepo` `calamares` package still matches current `qt6` / `kpmcore` versions before a major release build.

### 6. Broken Permissions in `airootfs/` (`sudo` / Polkit / Scripts)
- **Symptom:** Custom CLI scripts aren't executable (`Permission denied`), or `sudoers.d` fails syntax/mode checks (`world writable` / wrong owner).
- **Root Cause:** Files copied from host Git repos only carry basic `644`/`755` permissions, and `git` does not track user/group ownership (`0:0`) or `0440` modes.
- **Fix:** Explicitly declare every sensitive path in `archiso-profile/profiledef.sh`:
  ```bash
  file_permissions=(
    ["/etc/shadow"]="0:0:400"
    ["/etc/gshadow"]="0:0:400"
    ["/etc/sudoers.d"]="0:0:750"
    ["/etc/sudoers.d/10-live"]="0:0:440"
    ["/root"]="0:0:750"
    ["/usr/local/bin/messi-firstboot"]="0:0:755"
    ["/usr/local/bin/messi-postinstall"]="0:0:755"
  )
  ```

### 7. Live ISO Bootloader vs. Installed OS Bootloader Confusion
- **Symptom:** You theme `/etc/default/grub` and `/usr/share/grub/themes/messi/`, yet the Live ISO boots with a plain text menu!
- **Root Cause:** `archiso` uses **`syslinux`** (BIOS) and **`systemd-boot`** (UEFI) for booting the **Live ISO**, NOT GRUB—whereas Calamares installs **GRUB** onto the user's hard drive.
- **Fix:** Maintain both intentionally:
  - Customize `archiso-profile/syslinux/*.cfg` and `archiso-profile/efiboot/loader/entries/*.conf` for the **Live ISO** boot screen + `quiet splash` kernel parameters.
  - Customize `/etc/default/grub` + `/usr/share/grub/themes/messi/` for the **installed system** generated by Calamares (`grubcfg` + `bootloader`).

### 8. Plymouth Boot Splash Not Appearing
- **Symptom:** Boot skips the Messi animation and prints systemd text or a black screen.
- **Root Cause:** Either `plymouth` is missing from `HOOKS` in `mkinitcpio.conf`, placed in the wrong order, or kernel parameters lack `quiet splash`.
- **Fix:**
  - In `airootfs/etc/mkinitcpio.conf`: put `plymouth` right after `base udev` (or `base systemd`).
  - Set `plymouth-set-default-theme -R messi` via `customize_airootfs.sh` (or `airootfs/etc/plymouth/plymouthd.conf`).
  - Include `quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0` in **all three** places: `syslinux`, `efiboot`, and `/etc/default/grub`.

---

## C. Calamares Installer Edge Cases (Critical!)

### 9. `calamares` Missing or ABI-Broken on Arch
- **Symptom:** `mkarchiso` fails with `error: target not found: calamares`, or Calamares crashes on launch with `libkpmcore.so` / `libQt6Core.so` symbol errors.
- **Root Cause:** Arch's official repos do not ship `calamares`. Prebuilt AUR packages can lag behind Arch's rolling `qt6`/`boost`/`kpmcore` updates.
- **Fix:** Build `calamares` directly inside `Arch-Builder` right against the current repo state and publish it to `localrepo/` (`repo-add`). If `kpmcore`/`qt6` updates later, recompile `calamares` once into `localrepo/`. (And if rolling maintenance ever gets in the way of your goal, pivoting the base to Debian `live-build` gives `calamares` straight from `apt`.)

### 10. Installed System Fails to Boot (`archiso` Initramfs Leak)
- **Symptom:** Calamares finishes cleanly, you detach the `.iso` and reboot, and the installed system drops into an emergency shell complaining about `/run/archiso/bootmnt` or missing `airootfs`!
- **Root Cause:** `archiso` overrides `/etc/mkinitcpio.d/linux.preset` and `mkinitcpio.conf` inside the live image with `archiso` hooks, and Calamares `unpackfs` copies that live filesystem directly to the target disk!
- **Fix:**
  - Ship a clean target `/etc/mkinitcpio.d/linux.preset` (or restore it in Calamares `shellprocess` / `initcpiocfg` before `initcpio` runs).
  - Ensure `/etc/mkinitcpio.conf` on the target uses standard hooks (`base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck` — NO `archiso` hooks!), and run `mkinitcpio -P` inside the target chroot.

### 11. Live User, Autologin & Installer Icon Leak Into Installed System
- **Symptom:** After installing to disk and rebooting, the PC automatically logs straight in as `live` instead of asking for your new user's password, and "Install MessiOS" is still sitting on the Desktop.
- **Root Cause:** `unpackfs` clones `airootfs` verbatim, including live SDDM autologin configs and the `live` user account.
- **Fix:** Add a mandatory `shellprocess` cleanup step near the end of Calamares `settings.conf` (after `users` and `displaymanager`):
  - `userdel -r live || true`
  - Remove `/etc/sddm.conf.d/autologin.conf` and `/etc/sudoers.d/10-live`
  - Remove `/etc/skel/Desktop/install-messios.desktop` and `/home/*/Desktop/install-messios.desktop`
  - Disable any live-only systemd services (e.g., `pacman-init.service` if not needed post-install).

### 12. `pacman` Keyring Errors on Live ISO or Installed System
- **Symptom:** Installing extra packages on the Live ISO or running `pacman -Syu` after install fails with `signature from ... is unknown trust` or uninitialized GPG keyring.
- **Root Cause:** Live ISOs don't ship a personalized `/etc/pacman.d/gnupg` keyring ahead of time unless initialized at boot.
- **Fix:** Include and enable `pacman-init.service` (standard in `archiso` `releng`) on the Live ISO, and ensure `archlinux-keyring` is up to date at ISO build time.

---

## D. KDE Plasma Theming & Asset Edge Cases

### 13. Raw `~/.config` Copy Breaks Across Screen Resolutions
- **Symptom:** Copying your Sandbox VM's `~/.config/plasma-org.kde.plasma.desktop-appletsrc` directly into `/etc/skel/.config/` results in a missing panel, wrong screen dimensions, or hardcoded `/home/sandbox/` paths for new users.
- **Root Cause:** KDE Plasma stores monitor connector IDs, screen geometries, and absolute home paths inside user config files.
- **Fix:**
  - Package your layout, colors, splash, and defaults properly as a **KDE Look-and-Feel Global Theme** (`/usr/share/plasma/look-and-feel/org.messios.desktop/`).
  - Use a clean one-shot first-login autostart script (`~/.config/autostart/messi-firstboot.desktop` in `/etc/skel`) that runs `plasma-apply-lookandfeel -a org.messios.desktop` and `kwriteconfig6` commands, then removes itself via a marker file (`~/.config/.messios-initialized`).

### 14. Launching Calamares from the Desktop Without Auth Errors
- **Symptom:** Double-clicking "Install MessiOS" on the Live Desktop silently fails or pops up a Polkit prompt asking for a root password you didn't document.
- **Root Cause:** Calamares requires root privileges (`pkexec` or `sudo`), and Polkit blocks passwordless execution unless explicitly permitted for the `live` user/wheel group.
- **Fix:** Add a clear Polkit rule `/etc/polkit-1/rules.d/49-live-calamares.rules` (only for the `live` user or `wheel` during Live session—and remove it in Calamares post-install `shellprocess`!) or configure `sudo` NOPASSWD for `live` and launch via `sudo -E calamares` / `pkexec calamares`.
