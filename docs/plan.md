# MessiOS Linux — Master Build Plan

**Target:** An unofficial, fan-made **Arch Linux + KDE Plasma** live & installable distribution inspired by *Hannah Montana Linux*, complete with custom boot splash, login screen, desktop theme, Easter eggs, and a user-friendly **Calamares GUI installer**.

**Target Build Environment:**
- **Host OS:** Linux Mint (with VirtualBox)
- **Hardware:** HP Desktop, Intel Core i7 (8th Gen, 12 threads), 16 GB DDR4 RAM (~15 GiB usable)
- **Workspace Root (Host):** `/home/psycho/lab/messi-linux`

---

## Companion Planning Docs
1. **[vm-and-workflow-guide.md](./vm-and-workflow-guide.md)** — Exact VirtualBox VM sizing for 16 GB RAM, Linux Mint ↔ VM sync workflow (avoiding shared-folder traps), and QA checklists.
2. **[pitfalls-and-edge-cases.md](./pitfalls-and-edge-cases.md)** — All major failure modes (Calamares on Arch, `mkinitcpio-archiso` boot panics, OOM crashes, VirtualBox black screens) and their exact fixes.

---

## 1. Core Strategy: Why This Workflow Is the Most Efficient

Building a custom distro fails or slows down when people rebuild a full 2.5+ GB `.iso` for every tiny CSS/wallpaper tweak. To avoid 10-minute feedback loops on a 16 GB RAM desktop:

### The 2-Tier Iteration Loop
1. **Host Authoring (Linux Mint + AI):**
   All configs, scripts, themes, Calamares YAML files, and `archiso` profiles live in a Git repo on Linux Mint (`/home/psycho/lab/messi-linux`). You never lose work if a VM breaks.
2. **Tier 1 — Live Theme Sandbox (10-second iteration):**
   Test KDE colors, icons, widgets, SDDM login theme, Plymouth splash, `fastfetch`, and sound clips directly inside a **snapshotted installed Arch + KDE VM** before touching `mkarchiso`.
3. **Tier 2 — Clean ISO Build & Install Test (final integration):**
   Once themes look right in Tier 1, `rsync` the repo to a clean **Arch Builder VM** (`ext4` native disk), run `mkarchiso`, and boot the `.iso` in a clean **Test VM** (BIOS + UEFI) to verify Live boot and Calamares installation.

> **16 GB RAM Rule:** Never run the Builder VM and Test VM simultaneously. Allocate **6–8 GB RAM + 6–8 vCPUs** only to whichever VM is active, leaving ~7–9 GB for Linux Mint and your tools.

---

## 2. AI vs. Human Division of Labor

| Area | AI Handles | Human Handles |
| :--- | :--- | :--- |
| **ISO & Build Plumbing** | `archiso` profile (`profiledef.sh`, `packages.x86_64`, `pacman.conf`), sync/build automation scripts | Installing the Builder VM once, ensuring network/disk space, running the build trigger |
| **Installer (Calamares)** | `settings.conf`, module YAML configs (`unpackfs`, `bootloader`, `users`, `shellprocess`), Calamares QML branding & slideshow | Providing/approving slideshow images, running real install tests in Test VM |
| **Boot & Login Branding** | GRUB `theme.txt`, Plymouth `.script`, SDDM QML theme & config, `mkinitcpio.conf` hooks | Visual check during boot/login in VirtualBox (screenshots or feedback if clipped/dark) |
| **Desktop & Easter Eggs** | KDE Global Theme package (`metadata.json`, `colors`, `kwriteconfig6` setup), `os-release`, `fastfetch` ASCII art, `messi` CLI command/MOTD | Picking the aesthetic direction (Argentina / Inter Miami / GOAT Gold), supplying wallpapers & audio clips |
| **Debugging & QA** | Reading build logs, `journalctl` / `calamares -d` logs, fixing permission/dependency errors | Booting VM in BIOS + UEFI modes, testing keyboard/mouse/audio/install-to-disk |

---

## 3. Target Repository Structure (`/home/psycho/lab/messi-linux/`)

```text
messi-linux/
├── plan.md
├── vm-and-workflow-guide.md
├── pitfalls-and-edge-cases.md
├── scripts/
│   ├── sync-to-builder.sh       # rsync repo from Linux Mint -> Builder VM (native ext4)
│   └── build-iso.sh             # Runs inside Builder VM with persistent pkgcache
├── archiso-profile/
│   ├── profiledef.sh            # ISO metadata, compression flags, explicit file_permissions
│   ├── packages.x86_64          # Base, KDE Plasma, VirtualBox guest utils, network, audio, calamares
│   ├── pacman.conf              # Official repos + localrepo for Calamares
│   ├── syslinux/                # Live ISO BIOS boot menu + kernel args (quiet splash)
│   ├── efiboot/                 # Live ISO UEFI systemd-boot entries + kernel args
│   └── airootfs/
│       ├── etc/
│       │   ├── os-release       # PRETTY_NAME="MessiOS 10"
│       │   ├── mkinitcpio.conf  # Adds plymouth hook cleanly
│       │   ├── default/grub     # Installed system GRUB theme & quiet splash args
│       │   ├── sddm.conf.d/     # Live autologin + Messi SDDM theme
│       │   ├── sudoers.d/       # Live user & wheel sudo rules (0440!)
│       │   ├── calamares/       # All Calamares configs + branding/messi/
│       │   └── skel/            # Minimal first-boot defaults for new users
│       └── usr/
│           ├── local/bin/       # messi-firstboot, messi-stats CLI, calamares cleanup hook
│           └── share/
│               ├── plasma/look-and-feel/org.messios.desktop/
│               ├── plymouth/themes/messi/
│               ├── grub/themes/messi/
│               ├── sddm/themes/messi/
│               ├── wallpapers/messi/
│               └── sounds/messi/
├── localrepo/                   # Prebuilt calamares*.pkg.tar.zst + repo DB
├── assets-raw/                  # Unprocessed wallpapers, SVGs, audio (gitignored if huge)
└── out/                         # Output .iso files pulled back from Builder VM (gitignored)
```

---

## 4. Phased Execution Plan

### Phase 0 — Decisions & VirtualBox Provisioning
1. Lock the aesthetic preset before generating assets:
   - **Theme direction:** e.g., *Albiceleste* (Sky Blue `#75AADB`, White `#FFFFFF`, Gold `#F6B40E`), *Inter Miami* (Pink `#F7B5CD`, Black `#231F20`), or *GOAT Gold/Black*.
   - **Desktop:** KDE Plasma 6 (best match for Hannah Montana Linux's KDE roots and easiest to script via Look-and-Feel + `kwriteconfig6`).
2. Provision the VirtualBox VMs per `vm-and-workflow-guide.md` (`Arch-Builder` + `Messi-Test-VM`).
3. Verify SSH (`rsync` over NAT port-forward `2222`) works from Linux Mint to `Arch-Builder`.

### Phase 1 — Minimal Bootable `archiso` Baseline (Do This First!)
**Goal:** Produce a plain, unbranded Arch + KDE Live ISO that boots cleanly in `Messi-Test-VM` *before* adding Plymouth, custom themes, or Calamares.
- Copy Arch's `releng` profile into `archiso-profile/`.
- Add minimal KDE Plasma (`plasma-meta` or slim subset, `sddm`, `konsole`, `dolphin`, `firefox`, `networkmanager`, `pipewire`, `virtualbox-guest-utils`).
- Add `live` user, `autologin` for Live mode, and verify `mkarchiso` builds with fast `zstd -3` compression.
- **Gate:** ISO boots to a working KDE desktop in VirtualBox under both UEFI and BIOS.

### Phase 2 — Build `calamares` Once into `localrepo/`
**Goal:** Solve Arch's biggest obstacle (`calamares` not in official repos) cleanly and reproducibly.
- Inside `Arch-Builder` (or a clean build chroot), build `calamares` (and `ckbcomp` / required AUR deps) with `makepkg`.
- Store the compiled `.pkg.tar.zst` files in `localrepo/` and generate `localrepo.db.tar.gz` via `repo-add`.
- Reference `file:///path/to/localrepo` in `archiso-profile/pacman.conf` (inside the Builder VM).
- **Alternative fallback:** If AUR `calamares` hits Qt6/KF6 ABI breakage during a build week, switch either to a pinned Chaotic-AUR mirror or pivot the base to **Debian `live-build`** (where `calamares` is in official `apt`).

### Phase 3 — Visual Theme & Easter Egg Pack (Tier-1 Sandbox Iteration)
**Goal:** Rapidly craft and preview all visual/audio elements inside a snapshotted KDE VM before rebuilding ISOs.
1. **System identity:** `/etc/os-release`, `/etc/issue`, `fastfetch` config + custom ASCII trophy/jersey art.
2. **Boot & Login:**
   - Plymouth theme (`/usr/share/plymouth/themes/messi/`)
   - SDDM theme (`/usr/share/sddm/themes/messi/`)
   - GRUB theme (`/usr/share/grub/themes/messi/`)
3. **Desktop:**
   - Proper KDE Look-and-Feel Global Theme (`org.messios.desktop`) + color scheme + wallpapers + custom app launcher icon (`10` or GOAT badge).
   - First-boot script (`messi-firstboot`) using `plasma-apply-lookandfeel` & `kwriteconfig6` (more portable than dumping raw `~/.config` files).
4. **Fun extras:**
   - `messi` terminal command (random quotes, career stats, ASCII goal celebration).
   - Optional login/shutdown sound chime via KDE notification config.

### Phase 4 — Calamares Configuration & Post-Install Hooks
**Goal:** Make installation genuinely one-click ("Next → Next → Install") and ensure the installed OS boots cleanly.
- Configure `calamares/settings.conf` sequence:
  `welcome` → `locale` → `keyboard` → `partition` → `users` → `summary` → `unpackfs` → `machineid` → `fstab` → `initcpiocfg` → `initcpio` → `users` → `displaymanager` → `networkcfg` → `hwclock` → `services-systemd` → `grubcfg` → `bootloader` → `shellprocess` → `umount` → `finished`.
- Add critical **post-install `shellprocess` script** (runs inside target chroot):
  - Deletes the `live` user and its home directory.
  - Removes SDDM autologin (`[Autologin]` override) so the installed user sees the custom Messi SDDM login screen.
  - Removes the "Install MessiOS" `.desktop` file from `/etc/skel/Desktop` and installed user's Desktop.
  - Restores standard `/etc/mkinitcpio.d/linux.preset` (removing `archiso` live hooks!) and regenerates `mkinitcpio -P` + `grub-mkconfig -o /boot/grub/grub.cfg`.
- Add Calamares Messi branding (`branding/messi/branding.desc`, custom logo, and 4–5 slideshow QML slides).

### Phase 5 — Full Integration & Dual-Firmware QA
1. Sync `archiso-profile/` + `localrepo/` to `Arch-Builder` via `scripts/sync-to-builder.sh`.
2. Build dev ISO (`zstd -3` — fast build).
3. Test in `Messi-Test-VM` using **both** VirtualBox firmware modes:
   - **UEFI Mode (`Enable EFI` checked)** → Live boot → Run Calamares → Detach ISO → Cold boot installed OS.
   - **Legacy BIOS Mode (`Enable EFI` unchecked)** → Live boot → Run Calamares → Detach ISO → Cold boot installed OS.
4. Run full verification checklist in `vm-and-workflow-guide.md`.

### Phase 6 — Release Build & Cleanup
1. Switch `profiledef.sh` compression to release profile (`-Xcompression-level 15` with `-processors 6` so RAM stays safe under 16 GB).
2. Rebuild clean (`rm -rf work/*` before final build).
3. Generate `sha256sum` for the `.iso`.
4. Delete `work/` (~10 GB) and older dev ISOs to reclaim disk space on Linux Mint.

---

## 5. Legal & Distribution Note
- **Personal / friend-group meme use:** Anything goes.
- **Public release (GitHub / SourceForge / Reddit):** Do not redistribute copyrighted Getty/AP sports photography, official Adidas/Nike logos, or club crests (FC Barcelona, PSG, Inter Miami, AFA). Stick to stylized original vector art, fan illustrations, and clearly mark it as an **unofficial fan parody project**.
