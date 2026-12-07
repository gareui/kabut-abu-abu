#!/usr/bin/env python3
"""Gray Fog Fase 3 — sprite pipeline (§3 desain).

Force generated sprites into the locked Frenk style:
  1. Crop to the figure (non-background pixels).
  2. Downscale NEAREST to the spec canvas (20x28 chars / 20x20 tiles).
  3. Quantize to the 16-color palette §3.2 ONLY.
  4. Background -> transparent.
  5. Save as RGBA PNG at the res:// path.

Usage:
  python3 sprite_pipeline.py <raw_png> <dest_png> <20x28|20x20>
  python3 sprite_pipeline.py --tiles   (procedural tiles/props, §3.4)
  python3 sprite_pipeline.py --report  (palette audit of sprites/)
"""
import sys, os
from PIL import Image

PALETTE = {
    "gray-purple": (0x8B, 0x85, 0x98),
    "dark-olive-gray": (0x4A, 0x4A, 0x44),
    "olive-gray": (0x55, 0x55, 0x50),
    "brown-hair": (0x6B, 0x4A, 0x2F),
    "trouser-brown": (0x5A, 0x40, 0x30),
    "dark-patch": (0x3D, 0x2C, 0x1E),
    "near-black": (0x2A, 0x25, 0x20),
    "light-gray": (0xB8, 0xB8, 0xBE),
    "pale-skin": (0xD8, 0xBF, 0xA8),
    "cream": (0xD8, 0xCB, 0xB0),
    "moonlight-blue": (0x9D, 0xB4, 0xE8),
    "pale-sage": (0x8F, 0xA8, 0x98),
    "squid-teal": (0x26, 0x99, 0xA6),
    "rat-brown": (0x8A, 0x5F, 0x38),
    "guardian-gray": (0x80, 0x80, 0x8A),
    "brigand-red": (0xBF, 0x4D, 0x33),
}
PAL = list(PALETTE.values())
# Extra board colors that must stay consistent with sprites (§3.2):
EXTRA = {
    "rogue-seer-purple": (0x8A, 0x4A, 0xD0),
    "rogue-clown-orange": (0xD0, 0x69, 0x1F),
    "rogue-magician-navy": (0x26, 0x4D, 0x8A),
    "wounded-clown-orange": (0x8A, 0x47, 0x1F),
}


def nearest(rgb):
    best, bd = PAL[0], 1e9
    for c in PAL:
        d = (rgb[0]-c[0])**2 + (rgb[1]-c[1])**2 + (rgb[2]-c[2])**2
        if d < bd:
            bd, best = d, c
    return best


def process(raw_path, dest_path, size, bg_thresh=60, crop_box=None):
    im = Image.open(raw_path).convert("RGBA")
    w, h = im.size
    px = im.load()
    has_alpha = im.getchannel("A").getextrema()[0] < 128
    # Background = most common corner color (generated images use a flat bg),
    # or transparency when the image already has an alpha channel.
    corners = [px[0, 0][:3], px[w-1, 0][:3], px[0, h-1][:3], px[w-1, h-1][:3]]
    bg = max(set(corners), key=corners.count)
    # Figure bbox: pixels far from the background color (or opaque).
    def is_bg(c):
        if has_alpha and c[3] < 128:
            return True
        return abs(c[0]-bg[0]) + abs(c[1]-bg[1]) + abs(c[2]-bg[2]) < bg_thresh
    if crop_box is not None:
        box = crop_box
    else:
        minx, miny, maxx, maxy = w, h, -1, -1
        for y in range(0, h, 2):
            for x in range(0, w, 2):
                if not is_bg(px[x, y]):
                    minx, miny = min(minx, x), min(miny, y)
                    maxx, maxy = max(maxx, x), max(maxy, y)
        if maxx < 0:
            raise SystemExit(f"no figure found in {raw_path} (bg={bg})")
        pad = 4
        box = (max(0, minx-pad), max(0, miny-pad), min(w, maxx+pad+1), min(h, maxy+pad+1))
    crop = im.crop(box)
    # Fit inside the canvas preserving aspect (NEAREST), centered; feet at bottom.
    tw, th = size
    scale = min(tw / crop.width, th / crop.height)
    nw, nh = max(1, int(crop.width * scale)), max(1, int(crop.height * scale))
    small = crop.resize((nw, nh), Image.NEAREST)
    out = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ox = (tw - nw) // 2
    oy = th - nh  # feet on the bottom row
    spx = small.load()
    for y in range(nh):
        for x in range(nw):
            c = spx[x, y]
            if is_bg(c):
                continue
            out.putpixel((ox + x, oy + y), nearest(c) + (255,))
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    out.save(dest_path)
    colors = out.convert("RGB").getcolors(maxcolors=100000)
    n = len([c for c in (colors or []) if c[0] > 0])
    print(f"{dest_path}: {tw}x{th} colors={len(set(out.getdata()))} bbox={box} bg={bg}")


def tile(dest_path, kind, variant=0):
    """Procedural 20x20 tile/prop — geometric, perfect palette, seamless."""
    tw = th = 20
    out = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    P = PALETTE
    if kind == "floor_a":
        for y in range(20):
            for x in range(20):
                base = P["near-black"] if (x + y) % 2 == 0 else P["dark-olive-gray"]
                if (x * 7 + y * 3) % 17 == 0:
                    base = P["olive-gray"]
                out.putpixel((x, y), base + (255,))
    elif kind == "floor_b":
        for y in range(20):
            for x in range(20):
                base = P["dark-olive-gray"] if (x + y) % 2 == 0 else P["near-black"]
                if (x * 5 + y * 11) % 19 == 0:
                    base = P["olive-gray"]
                out.putpixel((x, y), base + (255,))
    elif kind == "wall":
        for y in range(20):
            for x in range(20):
                c = P["dark-olive-gray"]
                if y < 3:
                    c = P["gray-purple"]
                if (x % 7 == 0 and y > 3) or (y % 6 == 0 and y > 3):
                    c = P["near-black"]
                out.putpixel((x, y), c + (255,))
    elif kind in ("torch_1", "torch_2"):
        flame = (0xBF, 0x4D, 0x33) if variant == 0 else (0xD0, 0x69, 0x1F)
        core = (0xD8, 0xCB, 0xB0)
        for y in range(20):
            for x in range(20):
                c = None
                if 8 <= x <= 11 and 4 <= y <= 9:
                    c = flame
                if 9 <= x <= 10 and 5 <= y <= 7:
                    c = core
                if x == 9 or x == 10:
                    if 10 <= y <= 19:
                        c = P["trouser-brown"]
                if c:
                    out.putpixel((x, y), c + (255,))
    elif kind in ("flame_1", "flame_2"):
        flame = (0xD0, 0x69, 0x1F) if variant == 0 else (0xBF, 0x4D, 0x33)
        core = (0xD8, 0xCB, 0xB0)
        for y in range(20):
            for x in range(20):
                c = None
                if 5 <= x <= 14 and 6 <= y <= 15:
                    c = flame
                if 8 <= x <= 11 and 8 <= y <= 13:
                    c = core
                if y == 16 and 6 <= x <= 13:
                    c = P["dark-patch"]
                if c:
                    out.putpixel((x, y), c + (255,))
    elif kind in ("water_1", "water_2"):
        teal = P["squid-teal"]
        dark = P["pale-sage"]
        for y in range(20):
            for x in range(20):
                c = teal if (x + y) % 2 == 0 else dark
                wave = 3 if variant == 0 else 15
                if y in (wave, wave + 1) and x % 4 < 2:
                    c = (0x9D, 0xB4, 0xE8)
                out.putpixel((x, y), c + (200,))
    else:
        raise SystemExit(f"unknown tile kind {kind}")
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    out.save(dest_path)
    print(f"{dest_path}: tile {kind} v{variant}")


def report(root):
    bad = 0
    for dirpath, _dirs, files in os.walk(root):
        if "_staging" in dirpath or "custom" in dirpath:
            continue
        for f in sorted(files):
            if not f.endswith(".png"):
                continue
            p = os.path.join(dirpath, f)
            im = Image.open(p).convert("RGBA")
            cols = set()
            for px in im.getdata():
                if px[3] > 0:
                    cols.add(px[:3])
            extra = cols - set(PAL) - set(EXTRA.values())
            status = "OK" if not extra else f"EXTRA {len(extra)} colors: {sorted(extra)[:4]}"
            if extra:
                bad += 1
            print(f"{p}: {im.size} opaque-colors={len(cols)} {status}")
    print(f"palette audit: {'PASS' if bad == 0 else f'FAIL ({bad} files with off-palette colors)'}")


def swap(src_path, dest_path, mapping):
    """Palette swap (doc §3.6: rogues = palette-swapped player sprites)."""
    im = Image.open(src_path).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            if c[3] == 0:
                continue
            key = c[:3]
            if key in mapping:
                px[x, y] = mapping[key] + (255,)
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    im.save(dest_path)
    print(f"{dest_path}: palette swap from {src_path}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if args and args[0] == "--tiles":
        repo = os.path.expanduser("~/workspace/game-dev/kabut-abu-abu-repo/sprites/tiles")
        for kind, var in [("floor_a", 0), ("floor_b", 0), ("wall", 0),
                          ("torch_1", 0), ("torch_2", 1),
                          ("flame_1", 0), ("flame_2", 1),
                          ("water_1", 0), ("water_2", 1)]:
            tile(os.path.join(repo, kind + ".png"), kind, var)
    elif args and args[0] == "--rogues":
        repo = os.path.expanduser("~/workspace/game-dev/kabut-abu-abu-repo/sprites")
        P = PALETTE
        E = EXTRA
        # Rogue Seer: olive coat -> rogue purple; keep hair/skin/trousers.
        swap(os.path.join(repo, "player/seer_idle.png"),
             os.path.join(repo, "enemy/rogue_seer_idle.png"),
             {P["dark-olive-gray"]: E["rogue-seer-purple"],
              P["olive-gray"]: E["rogue-seer-purple"]})
        # Rogue Clown: olive coat -> rogue orange.
        swap(os.path.join(repo, "player/clown_idle.png"),
             os.path.join(repo, "enemy/rogue_clown_idle.png"),
             {P["dark-olive-gray"]: E["rogue-clown-orange"],
              P["olive-gray"]: E["rogue-clown-orange"]})
        # Rogue Magician: olive coat -> rogue navy.
        swap(os.path.join(repo, "player/magician_idle.png"),
             os.path.join(repo, "enemy/rogue_magician_idle.png"),
             {P["dark-olive-gray"]: E["rogue-magician-navy"],
              P["olive-gray"]: E["rogue-magician-navy"]})
    elif args and args[0] == "--report":
        report(os.path.expanduser("~/workspace/game-dev/kabut-abu-abu-repo/sprites"))
    elif len(args) >= 3 and args[2].split("x")[0].isdigit():
        w, h = map(int, args[2].split("x"))
        thresh, crop = 60, None
        for a in args[3:]:
            if a.startswith("--bg="):
                thresh = int(a.split("=", 1)[1])
            elif a.startswith("--crop="):
                crop = tuple(map(int, a.split("=", 1)[1].split(",")))
        process(args[0], args[1], (w, h), thresh, crop)
    else:
        print(__doc__)
        raise SystemExit(2)
