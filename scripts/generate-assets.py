#!/usr/bin/env python3
"""Generate MessiOS multi-theme KDE configs and copyright-free PNG assets."""

from __future__ import annotations

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
AIROOTFS = REPO_ROOT / "archiso-profile" / "airootfs"
SYSLINUX = REPO_ROOT / "archiso-profile" / "syslinux"

THEMES = {
    "albiceleste": {
        "id": "org.messios.albiceleste",
        "name": "MessiOS Albiceleste",
        "scheme": "MessiAlbiceleste",
        "desc": "Sky Blue, White, and World Cup Gold theme",
        "bg": (13, 21, 32),
        "bg_alt": (22, 38, 58),
        "accent": (117, 170, 219),
        "gold": (246, 180, 14),
        "fg": (238, 244, 250),
        "stars": 3,
    },
    "miami": {
        "id": "org.messios.miami",
        "name": "MessiOS Inter Miami",
        "scheme": "MessiMiami",
        "desc": "Flamingo Pink, Pitch Black, and White theme",
        "bg": (20, 18, 20),
        "bg_alt": (40, 28, 36),
        "accent": (247, 181, 205),
        "gold": (255, 255, 255),
        "fg": (250, 245, 248),
        "stars": 2,
    },
    "goat": {
        "id": "org.messios.goat",
        "name": "MessiOS GOAT Gold",
        "scheme": "MessiGoat",
        "desc": "Matte Black and Championship Gold theme",
        "bg": (14, 14, 14),
        "bg_alt": (30, 26, 18),
        "accent": (212, 175, 55),
        "gold": (245, 240, 225),
        "fg": (245, 240, 225),
        "stars": 8,
    },
}


def rgb_str(rgb: tuple[int, int, int]) -> str:
    return f"{rgb[0]},{rgb[1]},{rgb[2]}"


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            return ImageFont.truetype(path, size=size)
    return ImageFont.load_default()


def draw_gradient(img: Image.Image, top: tuple[int, int, int], bottom: tuple[int, int, int]) -> None:
    draw = ImageDraw.Draw(img)
    w, h = img.size
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        draw.line([(0, y), (w, y)], fill=c)


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    xy: tuple[int, int],
    text: str,
    font: ImageFont.ImageFont,
    fill: tuple[int, int, int, int] | tuple[int, int, int],
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.text((xy[0] - tw // 2, xy[1] - th // 2), text, font=font, fill=fill)


def write_color_scheme(key: str, cfg: dict) -> None:
    out = AIROOTFS / "usr/share/color-schemes" / f"{cfg['scheme']}.colors"
    out.parent.mkdir(parents=True, exist_ok=True)
    bg = rgb_str(cfg["bg"])
    bg_alt = rgb_str(cfg["bg_alt"])
    accent = rgb_str(cfg["accent"])
    fg = rgb_str(cfg["fg"])
    gold = rgb_str(cfg["gold"])

    content = f"""[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[Colors:Button]
BackgroundAlternate={bg_alt}
BackgroundNormal={bg_alt}
DecorationFocus={accent}
DecorationHover={gold}
ForegroundActive={gold}
ForegroundLink={accent}
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundNormal={fg}
ForegroundPositive=39,174,96

[Colors:Selection]
BackgroundAlternate={accent}
BackgroundNormal={accent}
DecorationFocus={gold}
DecorationHover={gold}
ForegroundActive=18,18,18
ForegroundNormal=18,18,18

[Colors:View]
BackgroundAlternate={bg_alt}
BackgroundNormal={bg}
DecorationFocus={accent}
DecorationHover={gold}
ForegroundActive={gold}
ForegroundLink={accent}
ForegroundNormal={fg}

[Colors:Window]
BackgroundAlternate={bg_alt}
BackgroundNormal={bg}
DecorationFocus={accent}
DecorationHover={gold}
ForegroundActive={gold}
ForegroundLink={accent}
ForegroundNormal={fg}

[General]
ColorScheme={cfg['scheme']}
Name={cfg['name']}
shadeSortColumn=true

[WM]
activeBackground={bg}
activeBlend={accent}
activeForeground={fg}
inactiveBackground={bg_alt}
inactiveBlend={bg_alt}
inactiveForeground=160,168,176
"""
    out.write_text(content, encoding="utf-8")


def write_look_and_feel(key: str, cfg: dict) -> None:
    base = AIROOTFS / "usr/share/plasma/look-and-feel" / cfg["id"]
    (base / "contents").mkdir(parents=True, exist_ok=True)

    metadata = {
        "KPackageStructure": "Plasma/LookAndFeel",
        "KPlugin": {
            "Authors": [{"Name": "MessiOS Contributors"}],
            "Description": cfg["desc"],
            "Id": cfg["id"],
            "License": "GPL-3.0-or-later",
            "Name": cfg["name"],
            "Website": "https://github.com/messios-linux",
        },
    }
    (base / "metadata.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")

    defaults = f"""[kdeglobals][General]
ColorScheme={cfg['scheme']}

[kdeglobals][KDE]
widgetStyle=Breeze

[kwinrc][org.kde.kdecoration2]
library=org.kde.breeze

[Wallpaper]
defaultWallpaperTheme=MessiOS
defaultFileSuffix=.png
Image=/usr/share/wallpapers/messi/{key}.png
"""
    (base / "contents/defaults").write_text(defaults, encoding="utf-8")


def generate_wallpaper(key: str, cfg: dict) -> Path:
    wp_dir = AIROOTFS / "usr/share/wallpapers/messi"
    wp_dir.mkdir(parents=True, exist_ok=True)
    path = wp_dir / f"{key}.png"

    w, h = 1920, 1080
    img = Image.new("RGB", (w, h), cfg["bg"])
    draw_gradient(img, cfg["bg"], cfg["bg_alt"])
    draw = ImageDraw.Draw(img, "RGBA")

    # Subtle diagonal jersey stripes
    stripe_color = (*cfg["accent"], 36)
    for x_off in (-260, -100, 60, 220):
        pts = [(w // 2 + x_off - 350, 0), (w // 2 + x_off - 280, 0), (w // 2 + x_off + 280, h), (w // 2 + x_off + 210, h)]
        draw.polygon(pts, fill=stripe_color)

    # Center shield emblem
    cx, cy = w // 2, h // 2 - 20
    r = 165
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(*cfg["bg"], 220), outline=(*cfg["accent"], 255), width=6)
    draw.ellipse((cx - r + 14, cy - r + 14, cx + r - 14, cy + r - 14), outline=(*cfg["gold"], 210), width=3)

    draw_centered_text(draw, (cx, cy - 12), "10", load_font(128), cfg["fg"])
    draw_centered_text(draw, (cx, cy + 84), "MESSIOS", load_font(28), cfg["gold"])

    # Stars above emblem
    stars = cfg["stars"]
    star_spacing = 32
    start_x = cx - ((stars - 1) * star_spacing) // 2
    star_font = load_font(26)
    for i in range(stars):
        draw_centered_text(draw, (start_x + i * star_spacing, cy - r - 28), "*", star_font, cfg["gold"])

    draw_centered_text(draw, (cx, h - 72), cfg["name"].upper(), load_font(24), (*cfg["accent"], 210))
    img.save(path, "PNG")
    return path


def generate_badge_png(path: Path, size: int = 256) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    c = size // 2
    r = int(size * 0.44)
    draw.ellipse((c - r, c - r, c + r, c + r), fill=(13, 21, 32, 240), outline=(117, 170, 219, 255), width=max(4, size // 40))
    r2 = r - max(8, size // 24)
    draw.ellipse((c - r2, c - r2, c + r2, c + r2), outline=(246, 180, 14, 240), width=max(2, size // 64))
    draw_centered_text(draw, (c, c - size // 16), "10", load_font(int(size * 0.42)), (255, 255, 255, 255))
    draw_centered_text(draw, (c, c + int(size * 0.23)), "MESSIOS", load_font(max(12, size // 11)), (246, 180, 14, 255))
    img.save(path, "PNG")


def generate_grub_assets() -> None:
    grub_dir = AIROOTFS / "usr/share/grub/themes/messi"
    grub_dir.mkdir(parents=True, exist_ok=True)

    bg = Image.new("RGB", (1920, 1080), (13, 21, 32))
    draw_gradient(bg, (10, 16, 26), (22, 42, 66))
    bg.save(grub_dir / "background.png", "PNG")

    # 9-slice selection box expected by GRUB selected_item_pixmap_style="select_*.png"
    slice_names = ["c", "n", "s", "e", "w", "ne", "nw", "se", "sw"]
    for name in slice_names:
        tile = Image.new("RGBA", (8, 8), (246, 180, 14, 235))
        tile.save(grub_dir / f"select_{name}.png", "PNG")


def generate_plymouth_assets() -> None:
    ply_dir = AIROOTFS / "usr/share/plymouth/themes/messi"
    generate_badge_png(ply_dir / "badge.png", size=240)

    bar_bg = Image.new("RGBA", (360, 10), (255, 255, 255, 45))
    bar_bg.save(ply_dir / "bar_bg.png", "PNG")

    bar_fg = Image.new("RGBA", (360, 10), (246, 180, 14, 255))
    bar_fg.save(ply_dir / "bar_fg.png", "PNG")


def generate_calamares_assets() -> None:
    brand_dir = AIROOTFS / "etc/calamares/branding/messi"
    generate_badge_png(brand_dir / "logo.png", size=256)

    slides = [
        ("welcome.png", "Welcome to MessiOS 10", "Arch Linux + KDE Plasma 6 — Built for Champions"),
        ("slide1.png", "Rolling Arch Power", "Preconfigured PipeWire audio, NetworkManager, and KDE Plasma 6."),
        ("slide2.png", "3 Themes Included", "Switch anytime with: messi theme albiceleste | miami | goat"),
        ("slide3.png", "Terminal Easter Eggs", "Open Konsole and try: fastfetch, messi stats, or messi goal"),
        ("slide4.png", "Clean Target Install", "Zero live-ISO leftovers — clean GRUB, Plymouth, and SDDM out of the box."),
    ]
    for fname, title, subtitle in slides:
        img = Image.new("RGB", (800, 450), (13, 21, 32))
        draw_gradient(img, (13, 21, 32), (24, 46, 72))
        draw = ImageDraw.Draw(img)
        draw.rectangle((40, 40, 760, 410), outline=(117, 170, 219), width=3)
        draw_centered_text(draw, (400, 185), title, load_font(38), (246, 180, 14))
        draw_centered_text(draw, (400, 250), subtitle, load_font(20), (235, 242, 248))
        img.save(brand_dir / fname, "PNG")


def generate_syslinux_splash() -> None:
    SYSLINUX.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGB", (640, 480), (13, 21, 32))
    draw_gradient(img, (10, 16, 26), (26, 52, 82))
    draw = ImageDraw.Draw(img)
    draw_centered_text(draw, (320, 52), "MESSIOS 10", load_font(34), (246, 180, 14))
    img.save(SYSLINUX / "splash.png", "PNG")


def main() -> None:
    albi_wp: Path | None = None
    for key, cfg in THEMES.items():
        write_color_scheme(key, cfg)
        write_look_and_feel(key, cfg)
        wp = generate_wallpaper(key, cfg)
        if key == "albiceleste":
            albi_wp = wp

    if albi_wp is not None:
        sddm_bg = AIROOTFS / "usr/share/sddm/themes/messi/background.png"
        sddm_bg.parent.mkdir(parents=True, exist_ok=True)
        sddm_bg.write_bytes(albi_wp.read_bytes())

    generate_grub_assets()
    generate_plymouth_assets()
    generate_calamares_assets()
    generate_syslinux_splash()
    generate_badge_png(AIROOTFS / "usr/share/icons/hicolor/256x256/apps/messios-installer.png", size=256)
    print("Generated all MessiOS themes, color schemes, and PNG assets.")


if __name__ == "__main__":
    main()
