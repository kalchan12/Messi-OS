# VirtualBox & Linux Mint Workflow Guide

Tailored specifically for:
- **Host:** Linux Mint + VirtualBox
- **CPU:** Intel i7 8th Gen (12 threads)
- **RAM:** 16 GB DDR4 (~15 GiB usable)

---

## 1. VM Topology (Choosing Lean vs. Full)

Because VirtualBox disks, `mkarchiso` work directories, and ISO files consume significant space, choose based on free space on your Linux Mint partition:

### Option A: Lean 2-VM Setup (Recommended if you have 60–110 GB free)
1. **`Arch-Builder` VM** (~35–45 GB dynamic `.vdi`)
   - Minimal Arch Linux (no GUI needed — SSH only!).
   - Runs `mkarchiso` and builds `calamares` into `localrepo/`.
   - Stores a persistent `pacman` cache (`/var/cache/pacman/pkg`) so rebuilds don't re-download 2 GB every time.
2. **`Messi-Test` VM** (~25–30 GB dynamic `.vdi`)
   - Boots your generated `.iso` as a Live CD and tests Calamares installation onto its `.vdi`.
   - **Bonus:** Once you install MessiOS onto `Messi-Test`, take a VirtualBox Snapshot (`"Installed-Sandbox"`). You can now use this same VM as your **Tier-1 Theme Sandbox** to test KDE/SDDM/Plymouth tweaks in 10 seconds, then revert snapshots when testing a fresh `.iso`!

### Option B: 3-VM Setup (If you have 130+ GB free)
Keep `Arch-Builder`, `Theme-Sandbox` (installed Arch+KDE permanently kept for UI tweaks), and `Messi-Test` (blank target disk wiped on each install test) completely separate.

---

## 2. Exact VirtualBox Settings (Per VM)

### VM 1: `Arch-Builder` (Headless/CLI Build Machine)
| Setting | Value | Why |
| :--- | :--- | :--- |
| **Type / Version** | Linux / Arch Linux (64-bit) | Matches guest kernel |
| **Base Memory (RAM)** | **7168 MB (7 GB)** | Safe on 16 GB host *when Test VM is powered off*; prevents `mksquashfs` OOM |
| **Swap inside VM** | **4 GB swapfile** | Safety net if `zstd`/`xz` spikes during squashfs compression |
| **Processors (vCPU)** | **8 CPUs** | Leaves 4 threads for Linux Mint host responsiveness |
| **Video Memory** | 16 MB (`VMSVGA`, 3D OFF) | CLI-only VM; save RAM/VRAM |
| **Disk** | **45 GB Dynamic VDI (SATA)** | Holds OS (~4 GB) + `pkgcache` (~4 GB) + `work/` (~10 GB) + `out/` (~6 GB) |
| **Network** | **NAT** + Port Forward `Host 127.0.0.1:2222 -> Guest 22` | Reliable internet + fast SSH/rsync from Linux Mint |
| **Shared Folder** | `iso_out` -> `/home/psycho/lab/messi-linux/out` (automount) | **ONLY** for copying finished `.iso` files out — NEVER build inside it! |

### VM 2: `Messi-Test` (Live Boot & Calamares Target)
| Setting | Value | Why |
| :--- | :--- | :--- |
| **Type / Version** | Linux / Arch Linux (64-bit) | Standard x86_64 target |
| **Base Memory (RAM)** | **4096–6144 MB (4–6 GB)** | Enough for Live ISO (which loads squashfs into RAM/zram!) + Calamares + Plasma 6 |
| **Processors (vCPU)** | **6 CPUs** | Smooth Plasma 6 & Calamares unpacking |
| **Video Memory** | **128 MB** | Required for KDE Plasma 6 smoothness |
| **Graphics Controller** | **`VMSVGA`** | Default modern controller for Linux guests |
| **3D Acceleration** | **OFF initially** | Avoids Plasma 6 / SDDM black-screen bugs in VirtualBox (test enabling only after boot works) |
| **Firmware** | Toggle **Enable EFI** ON and OFF in separate test runs | Guarantees your ISO works on both UEFI and Legacy BIOS PCs |
| **Disk** | **25–30 GB Dynamic VDI (SATA)** | Target disk for Calamares install tests |
| **Audio** | PulseAudio / ICH AC97 or Intel HD Audio | Needed to test custom Messi login/UI sounds |

> **Golden RAM Rule:** Power OFF `Arch-Builder` before starting `Messi-Test` (or drop `Arch-Builder` to 1 GB if idle). Never run heavy `mkarchiso` and `Messi-Test` together on 16 GB RAM.

---

## 3. Why You Must NOT Build Inside a VirtualBox Shared Folder (`vboxsf`)

VirtualBox Shared Folders (`vboxsf`) emulate Windows-compatible file semantics and **strip/ignore Linux POSIX ownership, `setuid` bits, device nodes, and symlinks**.

If you point `mkarchiso` at a `vboxsf` path:
- `sudo` inside the ISO breaks (`4755` setuid bit lost).
- `/etc/sudoers.d` fails (`0440` root ownership lost).
- Symlinks in `/usr/lib` or `systemd` fail to create or break silently.

### The Bulletproof Sync Workflow
1. Edit all files on **Linux Mint** in `/home/psycho/lab/messi-linux/` (AI edits here directly).
2. Run a host script (`sync-to-builder.sh`) that `rsync`s files over SSH port `2222` to native `ext4` inside `Arch-Builder`:
   ```bash
   rsync -avz --delete -e "ssh -p 2222" \
     /home/psycho/lab/messi-linux/archiso-profile/ \
     builder@127.0.0.1:/home/builder/messi-build/profile/
   ```
3. Inside `Arch-Builder`, run `mkarchiso` on native `ext4` using a persistent cache:
   ```bash
   sudo mkarchiso -v \
     -w /home/builder/work \
     -o /home/builder/out \
     /home/builder/messi-build/profile
   ```
4. Copy **only the finished `.iso`** back to Linux Mint (`scp -P 2222` or drop into `/media/sf_iso_out/`).
5. Clean `work/` between major milestones if disk fills up: `sudo rm -rf /home/builder/work/*`.

---

## 4. Fast Iteration Loop (Avoid Rebuilding ISOs for UI Tweaks)

```text
  [Edit theme/script on Linux Mint]
                 │
                 ├──► UI/Theme tweak? ──► rsync to Sandbox VM ──► Preview in 10 sec!
                 │                                                      │
                 └──────────────────────── Looks good? ─────────────────┘
                                                │
                                                ▼
                              rsync to Arch-Builder ──► mkarchiso (~3-5 min)
                                                │
                                                ▼
                                   Boot .iso in Messi-Test VM
                                   (Live + Calamares + Cold Reboot)
```

---

## 5. Pre-Release QA Checklist (Run Inside `Messi-Test` VM)

Never declare an ISO "done" until every box passes on a **fresh build**:

### A. Live Environment (Both UEFI and BIOS)
- [ ] Boot menu displays custom title/artwork and auto-boots cleanly.
- [ ] Plymouth boot splash appears cleanly (no ugly kernel text dump blocking it).
- [ ] Live ISO auto-logs into KDE Plasma desktop (or SDDM theme displays cleanly).
- [ ] Screen resolution auto-resizes in VirtualBox (`virtualbox-guest-utils` active).
- [ ] Audio works (login chime / browser audio plays).
- [ ] Network works out of the box (NetworkManager connected).
- [ ] `fastfetch` and `cat /etc/os-release` show **MessiOS** branding.
- [ ] Desktop icon **"Install MessiOS"** launches **Calamares** without asking for an unknown password (or accepts clear live password / polkit rule).

### B. Calamares Installation
- [ ] Custom Messi branding logo, colors, and slideshow render properly (no cut-off text).
- [ ] Erase-disk / automatic partitioning succeeds on empty `.vdi`.
- [ ] User creation, timezone, keyboard, and hostname pages apply cleanly.
- [ ] Unpack + `initcpio` + `grubcfg` + `bootloader` + `shellprocess` finish with **exit code 0**.

### C. Installed System Cold Boot (**Detach `.iso` from VirtualBox first!**)
- [ ] Custom **Messi GRUB theme** appears (both UEFI and BIOS tests).
- [ ] Plymouth splash displays during disk boot.
- [ ] Boots to **SDDM login screen** (NOT autologged into `live` user!).
- [ ] `live` user is completely gone (`id live` returns `no such user`).
- [ ] "Install MessiOS" shortcut is **gone** from the installed user's Desktop.
- [ ] Logging in as the newly created user applies the full Messi KDE Global Theme automatically.
- [ ] `sudo pacman -Syu` works (`pacman` keyring & mirrors functional).
