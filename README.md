# MessiOS Linux

An unofficial, fan-made **Arch Linux + KDE Plasma 6** live and installable Linux distribution inspired by *Hannah Montana Linux*, complete with custom boot splash, login screen, desktop theme, Easter eggs, and a **Calamares** GUI installer.

> **Project Status:** Initial repository scaffold complete. Ready for **Phase 0** (aesthetic preset decision + VirtualBox VM provisioning) and **Phase 1** (minimal bootable `archiso` baseline).

---

## Documentation

All planning, VM sizing, workflow rules, and known failure modes live in [`docs/`](docs/):

- **[Master Build Plan](docs/plan.md)** — Strategy, division of labor, repository layout, and Phases 0–6.
- **[VirtualBox & Linux Mint Workflow Guide](docs/vm-and-workflow-guide.md)** — Exact VM specs for a 16 GB RAM host, `rsync` sync workflow, and the pre-release QA checklist.
- **[Pitfalls, Edge Cases & Exact Fixes](docs/pitfalls-and-edge-cases.md)** — Solutions for `vboxsf` permission breakage, `mksquashfs` OOM crashes, VirtualBox Plasma 6 black screens, `archiso` initramfs leaks, and Calamares packaging.

---

## Development Workflow

To avoid 10-minute ISO rebuilds for small UI tweaks—and to stay safe within a **16 GB RAM Linux Mint + VirtualBox** host—development uses a 2-tier loop:

1. **Author on Host (this repo):** All `archiso` configs, Calamares YAML/QML files, themes, and scripts live here in Git.
2. **Tier 1 — Theme Sandbox (~10s iteration):** Test KDE Look-and-Feel, colors, SDDM, Plymouth, `fastfetch`, and sounds directly in a snapshotted Arch + KDE VM.
3. **Tier 2 — Clean ISO Build & Install Test:** Sync `archiso-profile/` and `localrepo/` over SSH to a dedicated **`Arch-Builder`** VM (`ext4`), build the `.iso` with `mkarchiso`, and test Live boot + Calamares installation in **`Messi-Test`** under both **UEFI** and **Legacy BIOS**.

### Critical Host & VM Rules

- **16 GB RAM Rule:** Never run `Arch-Builder` and `Messi-Test` simultaneously. Power one off before starting the other.
  - `Arch-Builder` (CLI only): **7 GB RAM**, **8 vCPUs**, **4 GB swapfile**, NAT port forward `127.0.0.1:2222 -> 22`.
  - `Messi-Test` (Live + Install QA): **4–6 GB RAM**, **6 vCPUs**, **128 MB VRAM**, **`VMSVGA`**, **3D Acceleration OFF** initially.
- **Never build in a VirtualBox Shared Folder (`vboxsf`):** `vboxsf` strips POSIX ownership, `setuid` bits (`sudo`), and symlinks. Always `rsync` to native `ext4` inside `Arch-Builder` and only export the finished `.iso`.

---

## Repository Structure

```text
Messi-OS/
├── README.md
├── .gitignore
├── docs/                                # Master plan, VM workflow, pitfalls & fixes
├── scripts/
│   ├── sync-to-builder.sh               # Host -> Arch-Builder rsync over SSH (port 2222)
│   └── build-iso.sh                     # Runs inside Arch-Builder on native ext4
├── archiso-profile/                     # Archiso build profile (populated in Phase 1+)
│   ├── syslinux/                        # Live ISO Legacy BIOS boot menu & kernel args
│   ├── efiboot/loader/entries/          # Live ISO UEFI systemd-boot entries & kernel args
│   └── airootfs/
│       ├── etc/
│       │   ├── default/                 # Installed system GRUB defaults
│       │   ├── sddm.conf.d/             # Live autologin + Messi SDDM config
│       │   ├── sudoers.d/               # Live user & wheel sudo rules (0440 via profiledef.sh)
│       │   ├── polkit-1/rules.d/        # Live Calamares launch rule (cleaned post-install)
│       │   ├── plymouth/                # Default Plymouth theme selection
│       │   ├── mkinitcpio.d/            # Clean target kernel preset (no archiso hooks)
│       │   ├── calamares/
│       │   │   ├── branding/messi/      # Calamares logo, palette & slideshow QML
│       │   │   └── modules/             # Calamares module configs
│       │   └── skel/                    # Minimal first-boot autostart & desktop launcher
│       └── usr/
│           ├── local/bin/               # messi-firstboot, messi CLI, post-install cleanup
│           └── share/
│               ├── plasma/look-and-feel/org.messios.desktop/
│               ├── plymouth/themes/messi/
│               ├── grub/themes/messi/
│               ├── sddm/themes/messi/
│               ├── wallpapers/messi/
│               └── sounds/messi/
├── localrepo/                           # Prebuilt calamares*.pkg.tar.zst + repo DB (gitignored binaries)
├── assets-raw/                          # Unprocessed wallpapers, SVGs, audio (gitignored)
└── out/                                 # Exported .iso artifacts from Arch-Builder (gitignored)
```

> **Note:** Empty scaffold directories contain `.gitkeep` markers. `scripts/sync-to-builder.sh` automatically passes `--exclude='.gitkeep'` so placeholder files never leak into the ISO filesystem.

---

## Helper Scripts

### 1. `scripts/sync-to-builder.sh` (Run on Host)

Syncs `archiso-profile/`, `localrepo/`, and `scripts/build-iso.sh` to `Arch-Builder` over SSH:

```bash
./scripts/sync-to-builder.sh
```

Optional environment overrides: `BUILDER_USER` (default `builder`), `BUILDER_HOST` (default `127.0.0.1`), `BUILDER_PORT` (default `2222`), `BUILDER_DIR` (default `/home/$BUILDER_USER/messi-build`).

### 2. `scripts/build-iso.sh` (Run inside `Arch-Builder`)

Verifies `mkarchiso` is installed, guards against `vboxsf` paths, and builds the ISO on native `ext4`:

```bash
~/messi-build/build-iso.sh
```

Optional environment overrides: `BASE_DIR`, `PROFILE_DIR`, `WORK_DIR`, `OUT_DIR`.

---

## Phased Roadmap

- **Phase 0 — Decisions & VM Provisioning:** Choose aesthetic direction (*Albiceleste*, *Inter Miami*, or *GOAT Gold/Black*), provision `Arch-Builder` and `Messi-Test`, and verify SSH port `2222`.
- **Phase 1 — Minimal Bootable Baseline:** Populate `archiso-profile/` from Arch `releng` with minimal KDE Plasma 6 + VirtualBox guest tools and verify UEFI & BIOS Live boot.
- **Phase 2 — Calamares `localrepo`:** Compile `calamares` + AUR dependencies inside `Arch-Builder` into `localrepo/`.
- **Phase 3 — Visual Theme & Easter Eggs:** Build Plymouth, SDDM, GRUB, KDE Global Theme (`org.messios.desktop`), `fastfetch`, `messi` CLI, and sounds in the Tier-1 Sandbox.
- **Phase 4 — Calamares Config & Post-Install Cleanup:** Configure one-click installation and target cleanup (`userdel live`, autologin removal, clean `mkinitcpio` preset).
- **Phase 5 — Dual-Firmware QA:** Test full Live -> Calamares -> Cold Boot flow in both UEFI and BIOS modes.
- **Phase 6 — Release Build:** Switch to release `zstd` compression, generate `sha256sum`, and clean up `work/`.

---

## Legal & Distribution Notice

This is an **unofficial fan parody project** and is not affiliated with or endorsed by Lionel Messi, AFA, FC Barcelona, PSG, Inter Miami CF, or Arch Linux. Do not commit or redistribute copyrighted sports photography, official brand trademarks, or club crests in public repositories—use original vector art and fan illustrations.
