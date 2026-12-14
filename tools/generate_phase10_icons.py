#!/usr/bin/env python3
"""Phase 10: original Stoneshard-style painted pixel icons for every
pathway skill and job skill. Dark dramatic backgrounds (deep red /
smoke / violet), bold motif, rim light, speckle. NOT copied assets."""
import math, random
from PIL import Image, ImageDraw

S = 64
OUT = "sprites/icons"

FAMILIES = {
    "pathway":  ((26, 18, 40), (86, 30, 44), (150, 190, 255)),
    "marksman": ((34, 22, 14), (110, 44, 20), (255, 190, 90)),
    "daggers":  ((30, 10, 14), (120, 22, 28), (255, 120, 110)),
    "swords":   ((16, 22, 34), (60, 30, 40), (190, 220, 255)),
    "axes":     ((32, 18, 10), (120, 52, 18), (255, 170, 80)),
    "bows":     ((16, 28, 18), (70, 60, 24), (190, 230, 150)),
    "staves":   ((24, 16, 42), (80, 36, 90), (210, 170, 255)),
    "survival": ((14, 30, 22), (40, 80, 50), (160, 240, 190)),
}

def bg(family, seed):
    (c0, c1, _acc) = FAMILIES[family]
    im = Image.new("RGB", (S, S), c0)
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(S):
        t = y / S
        col = tuple(int(c0[i] + (c1[i] - c0[i]) * t * 0.75) for i in range(3))
        d.line([(0, y), (S, y)], fill=col)
    # dramatic diagonal light shaft
    d.polygon([(6, 0), (30, 0), (10, S), (-8, S)], fill=(255, 240, 210, 26))
    d.polygon([(40, 0), (52, 0), (34, S), (24, S)], fill=(255, 255, 255, 14))
    rng = random.Random(seed)
    for _ in range(140):
        x, y = rng.randrange(S), rng.randrange(S)
        v = rng.choice([(255, 255, 255, 18), (0, 0, 0, 40), (255, 200, 160, 16)])
        d.point((x, y), fill=v)
    # vignette
    for i in range(10):
        d.rectangle([i, i, S - 1 - i, S - 1 - i], outline=(0, 0, 0, 22))
    return im, d

def finish(im, d, name):
    d.rectangle([0, 0, S - 1, S - 1], outline=(12, 10, 14), width=2)
    d.rectangle([2, 2, S - 3, S - 3], outline=(120, 96, 58, 160), width=1)
    im.save(f"{OUT}/{name}.png")
    print("wrote", name)

def blade(d, cx, cy, ang, length, wdt, steel=(205, 218, 235), grip=(96, 58, 34)):
    a = math.radians(ang)
    dx, dy = math.sin(a), -math.cos(a)
    px, py = math.cos(a), math.sin(a)
    tip = (cx + dx * length, cy + dy * length)
    base = (cx - dx * length * 0.25, cy - dy * length * 0.25)
    d.polygon([tip, (base[0] + px * wdt, base[1] + py * wdt),
               (base[0] - px * wdt, base[1] - py * wdt)], fill=steel)
    d.line([(cx, cy), tip], fill=(245, 250, 255), width=2)
    d.line([(base[0] - px * wdt * 2.2, base[1] - py * wdt * 2.2),
            (base[0] + px * wdt * 2.2, base[1] + py * wdt * 2.2)],
           fill=(196, 150, 70), width=4)
    grip_end = (base[0] - dx * 13, base[1] - dy * 13)
    d.line([base, grip_end], fill=grip, width=6)
    d.ellipse([grip_end[0] - 4, grip_end[1] - 4, grip_end[0] + 4, grip_end[1] + 4],
              fill=(196, 150, 70))

def flame(d, cx, cy, scale=1.0, col=(255, 120, 40)):
    pts = []
    for i in range(15):
        t = i / 14
        ang = math.pi * (0.15 + 1.7 * t)
        r = (17 - 13 * t) * scale
        pts.append((cx + math.cos(ang) * r * 0.75 + math.sin(t * 9) * 3 * scale,
                    cy + 14 * scale - t * 34 * scale))
    d.polygon(pts, fill=col)
    pts2 = [(x * 0.45 + cx * 0.55, y * 0.55 + (cy + 8) * 0.45) for x, y in pts]
    d.polygon(pts2, fill=(255, 205, 90))
    d.ellipse([cx - 5 * scale, cy + 2, cx + 5 * scale, cy + 14 * scale],
              fill=(255, 245, 190))

def eye(d, cx, cy, acc, r=17):
    d.polygon([(cx - r - 6, cy), (cx - r // 2, cy - r * 0.62), (cx + r // 2, cy - r * 0.62),
               (cx + r + 6, cy), (cx + r // 2, cy + r * 0.62), (cx - r // 2, cy + r * 0.62)],
              fill=(232, 228, 216))
    d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=acc)
    d.ellipse([cx - 4, cy - 6, cx + 4, cy + 6], fill=(10, 8, 14))
    d.ellipse([cx + 2, cy - 7, cx + 6, cy - 3], fill=(255, 255, 255))

def mask(d, cx, cy, col=(225, 218, 205), eye_col=(30, 20, 30)):
    d.polygon([(cx - 15, cy - 20), (cx + 15, cy - 20), (cx + 12, cy + 8),
               (cx, cy + 24), (cx - 12, cy + 8)], fill=col)
    d.polygon([(cx, cy - 20), (cx + 15, cy - 20), (cx + 12, cy + 8), (cx, cy + 24)],
              fill=tuple(max(0, c - 42) for c in col))
    d.ellipse([cx - 11, cy - 8, cx - 2, cy - 1], fill=eye_col)
    d.ellipse([cx + 2, cy - 8, cx + 11, cy - 1], fill=eye_col)
    d.arc([cx - 8, cy + 4, cx + 8, cy + 16], 15, 165, fill=eye_col, width=3)

def arrow(d, x0, y0, x1, y1, col=(230, 200, 150)):
    d.line([(x0, y0), (x1, y1)], fill=col, width=4)
    a = math.atan2(y1 - y0, x1 - x0)
    for da in (2.6, -2.6):
        d.line([(x1, y1), (x1 + 11 * math.cos(a + da), y1 + 11 * math.sin(a + da))],
               fill=col, width=4)

def bow(d, cx, cy, acc):
    d.arc([cx - 30, cy - 30, cx + 14, cy + 30], 100, 260, fill=(150, 96, 52), width=6)
    d.arc([cx - 30, cy - 30, cx + 14, cy + 30], 100, 260, fill=(196, 140, 80), width=2)
    top = (cx - 8 - 22 * math.cos(math.radians(80)), cy - 30 * math.sin(math.radians(80)))
    bot = (top[0], cy + 30 * math.sin(math.radians(80)))
    d.line([top, (cx + 6, cy), bot], fill=(235, 230, 215), width=2)
    arrow(d, cx + 6, cy, cx + 30, cy, acc)

def axe(d, cx, cy, ang=28):
    a = math.radians(ang)
    dx, dy = math.sin(a), -math.cos(a)
    top = (cx + dx * 24, cy + dy * 24)
    bot = (cx - dx * 24, cy - dy * 24)
    d.line([bot, top], fill=(120, 76, 42), width=7)
    d.line([bot, top], fill=(160, 108, 62), width=3)
    px, py = math.cos(a), math.sin(a)
    head = [top,
            (top[0] + px * 22 - dx * 4, top[1] + py * 22 - dy * 4),
            (top[0] + px * 24 + dx * 12, top[1] + py * 24 + dy * 12),
            (top[0] + px * 6 + dx * 16, top[1] + py * 6 + dy * 16)]
    d.polygon(head, fill=(190, 200, 215))
    d.line([head[1], head[2]], fill=(245, 250, 255), width=3)

def staff(d, cx, cy, acc):
    d.line([(cx - 8, cy + 26), (cx + 8, cy - 14)], fill=(110, 72, 40), width=7)
    d.line([(cx - 8, cy + 26), (cx + 8, cy - 14)], fill=(150, 104, 60), width=3)
    d.ellipse([cx - 2, cy - 30, cx + 22, cy - 6], fill=acc)
    d.ellipse([cx + 3, cy - 26, cx + 13, cy - 16], fill=(255, 255, 255, 200))
    for ang in range(0, 360, 60):
        x = cx + 10 + 17 * math.cos(math.radians(ang))
        y = cy - 18 + 17 * math.sin(math.radians(ang))
        d.line([(cx + 10, cy - 18), (x, y)], fill=acc, width=2)

def slash(d, col=(255, 90, 70)):
    for off in (-9, 0, 9):
        d.line([(14 + off, 50), (50 + off, 14)], fill=col, width=5)
        d.line([(14 + off, 50), (50 + off, 14)], fill=(255, 220, 200), width=2)

def target(d, cx, cy, acc):
    for r, col in [(24, (210, 200, 180)), (17, (150, 40, 36)), (10, (225, 215, 195)), (4, (170, 30, 30))]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    arrow(d, cx + 26, cy - 26, cx + 2, cy - 2, acc)

# id -> (family, painter)
def make(name, family, painter):
    im, d = bg(family, hash(name) % 9999)
    acc = FAMILIES[family][2]
    painter(d, acc)
    finish(im, d, name)

# ---- Pathway skills ----
make("skill_spirit_vision", "pathway", lambda d, a: (eye(d, 32, 32, (120, 180, 255), 19),
     [d.line([(32, 32), (32 + 27 * math.cos(math.radians(t)), 32 + 27 * math.sin(math.radians(t)))],
             fill=(150, 200, 255, 160), width=2) for t in range(0, 360, 45)]))
make("skill_air_bullet", "pathway", lambda d, a: (
     [d.line([(8, 44 - i * 7), (38, 36 - i * 7)], fill=(170, 215, 255), width=3) for i in range(3)],
     d.polygon([(34, 26), (58, 32), (34, 40)], fill=(235, 245, 255)),
     d.ellipse([40, 27, 52, 37], fill=(255, 255, 255))))
make("skill_paper_dagger", "pathway", lambda d, a: (
     blade(d, 32, 34, 35, 26, 6, steel=(245, 238, 220), grip=(170, 60, 50)), slash(d, (255, 170, 120))))
make("skill_flame_controlling", "pathway", lambda d, a: flame(d, 32, 36, 1.15))
make("skill_illusion", "pathway", lambda d, a: (
     mask(d, 24, 32, (190, 200, 225)), mask(d, 42, 32, (240, 232, 215))))
make("skill_paper_figurine", "pathway", lambda d, a: (
     d.polygon([(32, 8), (44, 26), (52, 44), (38, 40), (36, 56), (28, 56), (26, 40), (12, 44), (20, 26)],
               fill=(245, 238, 220)),
     d.line([(32, 8), (32, 56)], fill=(200, 185, 155), width=2),
     d.ellipse([28, 16, 36, 24], fill=(60, 50, 60))))
make("skill_damage_transfer", "pathway", lambda d, a: (
     d.polygon([(24, 12), (40, 12), (40, 30), (32, 52), (24, 30)], fill=(150, 40, 44)),
     arrow(d, 14, 20, 14, 46, (255, 190, 120)), arrow(d, 50, 46, 50, 20, (255, 190, 120))))
make("skill_flaming_jump", "pathway", lambda d, a: (
     flame(d, 22, 40, 0.9), flame(d, 44, 34, 0.7, (255, 90, 50)),
     d.arc([10, 8, 56, 48], 180, 330, fill=(255, 200, 120), width=4)))
make("skill_divination", "pathway", lambda d, a: (
     d.line([(32, 6), (32, 34)], fill=(220, 210, 190), width=3),
     d.polygon([(32, 30), (44, 46), (32, 58), (20, 46)], fill=(150, 190, 255)),
     d.polygon([(32, 30), (44, 46), (32, 58)], fill=(110, 150, 230)),
     d.ellipse([27, 40, 37, 50], fill=(240, 248, 255))))
make("skill_paper_weapons", "pathway", lambda d, a: (
     blade(d, 20, 36, -30, 22, 5, steel=(245, 238, 220)),
     blade(d, 32, 32, 0, 25, 5, steel=(250, 244, 228)),
     blade(d, 44, 36, 30, 22, 5, steel=(245, 238, 220))))

# ---- Job skills ----
make("job_marksman_1", "marksman", lambda d, a: target(d, 30, 34, a))
make("job_marksman_2", "marksman", lambda d, a: (
     d.arc([6, 14, 58, 62], 180, 320, fill=a, width=4), target(d, 46, 22, a),
     d.polygon([(12, 48), (24, 42), (20, 54)], fill=(220, 210, 190))))
make("job_marksman_3", "marksman", lambda d, a: (
     d.rectangle([10, 30, 46, 40], fill=(70, 52, 40)), d.rectangle([40, 26, 56, 34], fill=(50, 40, 34)),
     d.ellipse([24, 18, 40, 32], fill=(150, 170, 190)), d.ellipse([29, 21, 35, 29], fill=(40, 60, 90)),
     slash(d, (255, 190, 90))))
make("job_daggers_1", "daggers", lambda d, a: blade(d, 32, 34, 30, 25, 6))
make("job_daggers_2", "daggers", lambda d, a: (
     blade(d, 28, 30, 35, 24, 6),
     [d.polygon([(44 + i * 4, 34 + i * 6), (50 + i * 4, 42 + i * 6), (42 + i * 4, 44 + i * 6)],
                fill=(200, 30, 36)) for i in range(3)]))
make("job_daggers_3", "daggers", lambda d, a: (
     d.polygon([(32, 6), (50, 22), (48, 52), (16, 52), (14, 22)], fill=(34, 28, 40)),
     d.ellipse([22, 28, 30, 34], fill=(255, 70, 60)), d.ellipse([34, 28, 42, 34], fill=(255, 70, 60)),
     blade(d, 46, 44, 45, 16, 4)))
make("job_swords_1", "swords", lambda d, a: blade(d, 32, 34, 25, 28, 6))
make("job_swords_2", "swords", lambda d, a: (
     blade(d, 26, 34, 20, 26, 6),
     d.polygon([(42, 12), (56, 18), (54, 40), (42, 54), (36, 38), (36, 18)], fill=(120, 130, 150)),
     d.polygon([(42, 16), (52, 20), (50, 38), (42, 48)], fill=(160, 172, 195))))
make("job_swords_3", "swords", lambda d, a: (blade(d, 32, 34, 40, 27, 6), slash(d)))
make("job_axes_1", "axes", lambda d, a: axe(d, 30, 34, 25))
make("job_axes_2", "axes", lambda d, a: (
     axe(d, 28, 30, 30),
     d.ellipse([16, 44, 52, 60], fill=(140, 96, 56)),
     d.ellipse([22, 47, 46, 58], fill=(196, 152, 96)),
     d.line([(34, 46), (34, 59)], fill=(90, 60, 34), width=4)))
make("job_axes_3", "axes", lambda d, a: (axe(d, 30, 34, 35), slash(d, (255, 140, 60))))
make("job_bows_1", "bows", lambda d, a: bow(d, 28, 32, a))
make("job_bows_2", "bows", lambda d, a: (
     bow(d, 24, 36, a), arrow(d, 20, 16, 52, 8, a), arrow(d, 18, 24, 54, 20, a)))
make("job_bows_3", "bows", lambda d, a: (eye(d, 32, 24, (150, 220, 130), 15), bow(d, 28, 44, a)))
make("job_staves_1", "staves", lambda d, a: staff(d, 28, 34, a))
make("job_staves_2", "staves", lambda d, a: (
     staff(d, 26, 36, a),
     d.arc([14, 10, 56, 52], 300, 140, fill=a, width=4),
     d.arc([20, 16, 50, 46], 120, 300, fill=(255, 200, 240), width=3)))
make("job_staves_3", "staves", lambda d, a: (
     d.polygon([(18, 22), (46, 22), (40, 54), (24, 54)], fill=(70, 60, 90)),
     d.ellipse([18, 14, 46, 28], fill=a), d.ellipse([25, 17, 39, 25], fill=(245, 235, 255))))
make("job_survival_1", "survival", lambda d, a: (
     d.polygon([(32, 8), (50, 26), (44, 56), (20, 56), (14, 26)], fill=(60, 120, 70)),
     d.line([(32, 14), (32, 52)], fill=(170, 240, 180), width=3),
     [d.line([(32, 24 + i * 8), (32 + (12 if i % 2 else -12), 18 + i * 8)], fill=(150, 230, 165), width=3)
      for i in range(3)]))
make("job_survival_2", "survival", lambda d, a: eye(d, 32, 32, (120, 230, 160), 19))
make("job_survival_3", "survival", lambda d, a: (
     d.ellipse([20, 26, 44, 50], fill=(255, 190, 90)),
     [d.line([(32 + 20 * math.cos(math.radians(t)), 38 + 20 * math.sin(math.radians(t))),
              (32 + 27 * math.cos(math.radians(t)), 38 + 27 * math.sin(math.radians(t)))],
             fill=(255, 215, 130), width=4) for t in range(180, 361, 30)],
     d.rectangle([8, 48, 56, 54], fill=(60, 90, 60))))

# Bow weapon + arrow item icons (same painted style)
make("weapon_hunting_bow", "bows", lambda d, a: bow(d, 28, 32, a))
make("item_arrow", "bows", lambda d, a: (
     arrow(d, 10, 52, 50, 14, (235, 210, 160)),
     d.polygon([(10, 52), (20, 50), (14, 42)], fill=(200, 80, 70)),
     d.polygon([(10, 52), (12, 42), (20, 50)], fill=(170, 60, 60))))
print("done")
