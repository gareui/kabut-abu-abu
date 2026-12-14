#!/usr/bin/env python3
"""Phase 8 original Stoneshard-style pixel art generator (no copied assets).
Characters 36x54, world tiles 48x48, tree 72x96. Muted palette, dark outlines.
"""
import random, math, os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = lambda *p: os.path.join(ROOT, *p)

def C(hexs):
    hexs = hexs.lstrip('#')
    return tuple(int(hexs[i:i+2], 16) for i in (0, 2, 4)) + (255,)

def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + (255,)

OUTLINE = C('#1a1512')

class Px:
    def __init__(self, w, h):
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
    def r(self, x, y, w, h, c):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)
    def p(self, x, y, c):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((x, y), c)
    def line(self, x0, y0, x1, y1, c, w=1):
        self.d.line([x0, y0, x1, y1], fill=c, width=w)
    def ellipse(self, x, y, w, h, c):
        self.d.ellipse([x, y, x + w - 1, y + h - 1], fill=c)
    def poly(self, pts, c):
        self.d.polygon(pts, fill=c)
    def outline(self, col=OUTLINE):
        # dark outline around opaque silhouette
        src = self.im.copy(); px = src.load()
        for y in range(self.im.height):
            for x in range(self.im.width):
                if px[x, y][3] == 0:
                    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                        nx, ny = x+dx, y+dy
                        if 0 <= nx < self.im.width and 0 <= ny < self.im.height and px[nx, ny][3] > 0:
                            self.im.putpixel((x, y), col); break
    def save(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.im.save(path); print(path, self.im.size)

# ---------------------------------------------------------------- characters
def humanoid(skin, hair, coat, trim, pants, boots, style='coat', hat=None,
             bulk=0, accessory=None, dress=False, mask=False, beard=False,
             apron=False, armor=False, hood=False, scarf=None, eyes='#241a14'):
    """36x54 detailed figure, feet at bottom."""
    g = Px(36, 54)
    cx = 18
    bw = 11 + bulk          # body half-width-ish
    # legs / boots
    if dress:
        g.poly([(cx-8, 30), (cx+8, 30), (cx+12, 50), (cx-12, 50)], coat)
        g.poly([(cx-8, 30), (cx, 30), (cx, 50), (cx-12, 50)], shade(coat, 0.82))
        for i in range(5):
            g.line(cx-9+i*4, 34, cx-11+i*5, 49, shade(coat, 0.72))
        g.r(cx-12, 48, 24, 2, trim)
    else:
        for s in (-1, 1):
            lx = cx + s*4 - 3
            g.r(lx, 36, 7, 13, pants)
            g.r(lx, 36, 3, 13, shade(pants, 0.8))
            g.r(lx-1, 48, 9, 4, boots)          # boot
            g.r(lx-1, 48, 9, 1, shade(boots, 1.35))
        g.r(cx-8, 35, 16, 2, shade(pants, 0.7))
    # torso coat
    top, bot = 17, 40 if not dress else 33
    g.poly([(cx-bw, top+3), (cx-bw+3, top), (cx+bw-3, top), (cx+bw, top+3),
            (cx+bw-2, bot), (cx-bw+2, bot)], coat)
    g.poly([(cx-bw, top+3), (cx-2, top), (cx-2, bot), (cx-bw+2, bot)], shade(coat, 0.8))
    g.line(cx, top+2, cx, bot-1, shade(coat, 0.62))            # coat opening
    g.r(cx-2, top+1, 5, 7, trim)                               # shirt/vest V
    g.poly([(cx-5, top), (cx, top+8), (cx-1, top)], shade(coat, 1.18))  # lapels
    g.poly([(cx+5, top), (cx, top+8), (cx+1, top)], shade(coat, 1.05))
    for i in range(3):                                          # buttons
        g.p(cx+2, top+11+i*5, C('#c8a75a'))
    g.r(cx-bw+2, bot-6, bw*2-4, 3, shade(coat, 0.66))          # belt
    g.r(cx-2, bot-6, 5, 3, C('#b08d4a'))                       # buckle
    g.r(cx-1, bot-5, 3, 1, C('#e6c87e'))
    if apron:
        g.poly([(cx-7, top+6), (cx+7, top+6), (cx+9, bot+4), (cx-9, bot+4)], C('#7a6a52'))
        g.poly([(cx-7, top+6), (cx, top+6), (cx, bot+4), (cx-9, bot+4)], C('#65563f'))
        g.r(cx-4, bot-2, 8, 5, C('#57482f'))
    if armor:
        for i in range(4):
            g.r(cx-bw+3, top+3+i*5, bw*2-6, 3, shade(C('#8b8f94'), 1.0 - i*0.08))
            g.r(cx-bw+3, top+3+i*5, bw*2-6, 1, C('#c9ccd0'))
        g.r(cx-3, top+2, 7, 4, C('#6d7076'))
    # arms (sleeves + hands), slight outward angle
    for s in (-1, 1):
        ax = cx + s*(bw+1)
        g.poly([(ax-3, top+2), (ax+3, top+2), (ax+s*2+3, 36), (ax+s*2-3, 36)], shade(coat, 0.9 if s < 0 else 1.0))
        g.r(ax+s*2-3, 33, 6, 3, shade(coat, 0.7))              # cuff
        g.r(ax+s*2-2, 36, 5, 5, skin)                          # hand
        g.r(ax+s*2-2, 36, 2, 5, shade(skin, 0.85))
    # scarf
    if scarf:
        g.r(cx-7, 14, 14, 5, scarf); g.r(cx-7, 14, 14, 2, shade(scarf, 1.25))
        g.r(cx+3, 18, 5, 10, shade(scarf, 0.9))
    # head
    g.r(cx-6, 4, 12, 13, skin)
    g.r(cx-6, 4, 4, 13, shade(skin, 0.88))
    g.r(cx-4, 15, 8, 2, shade(skin, 0.92))                     # jaw
    if mask:
        g.r(cx-6, 4, 12, 13, C('#ddd6c4'))
        g.r(cx-6, 4, 4, 13, C('#b9b09a'))
        g.r(cx-4, 9, 3, 2, C('#17130f')); g.r(cx+2, 9, 3, 2, C('#17130f'))
        g.line(cx-2, 14, cx+2, 14, C('#8a7f68'))
    else:
        g.p(cx-3, 10, C(eyes)); g.p(cx+3, 10, C(eyes))         # eyes
        g.r(cx-4, 8, 3, 1, shade(hair, 0.8)); g.r(cx+2, 8, 3, 1, shade(hair, 0.8))  # brows
        g.p(cx, 12, shade(skin, 0.78))                          # nose
        g.r(cx-2, 14, 4, 1, shade(skin, 0.62))                  # mouth
    if beard:
        g.poly([(cx-6, 11), (cx+6, 11), (cx+4, 20), (cx-4, 20)], hair)
        g.r(cx-2, 13, 4, 1, shade(skin, 0.6))
        for i in range(4):
            g.line(cx-4+i*3, 13, cx-3+i*3, 19, shade(hair, 0.75))
    # hair / hood / hat
    if hood:
        g.poly([(cx-9, 16), (cx-8, 2), (cx, -1), (cx+8, 2), (cx+9, 16),
                (cx+6, 16), (cx+6, 5), (cx-6, 5), (cx-6, 16)], coat)
        g.poly([(cx-9, 16), (cx-8, 2), (cx-2, 0), (cx-6, 5), (cx-6, 16)], shade(coat, 0.78))
    elif hat == 'tophat':
        g.r(cx-9, 5, 18, 2, C('#26221f')); g.r(cx-6, 0, 12, 6, C('#322d28'))
        g.r(cx-6, 0, 4, 6, C('#211d1a')); g.r(cx-6, 4, 12, 2, trim)
    elif hat == 'cap':
        g.poly([(cx-7, 6), (cx-6, 1), (cx+6, 1), (cx+7, 6)], hair)
        g.r(cx-8, 5, 16, 2, shade(hair, 0.8)); g.r(cx+2, 6, 8, 2, shade(hair, 0.7))
    elif hat == 'helmet':
        g.poly([(cx-8, 8), (cx-7, 0), (cx+7, 0), (cx+8, 8)], C('#7d8087'))
        g.r(cx-8, 6, 16, 3, C('#5c5f66')); g.r(cx-1, 0, 3, 8, C('#a8abb2'))
    elif hat == 'long':
        g.r(cx-8, 2, 16, 6, hair); g.r(cx-8, 6, 4, 18, hair); g.r(cx+4, 6, 4, 18, shade(hair, 0.9))
        g.r(cx-6, 2, 12, 3, shade(hair, 1.2))
    elif hat == 'bun':
        g.r(cx-7, 2, 14, 5, hair); g.ellipse(cx-4, 0, 8, 6, hair)
        g.r(cx-7, 5, 3, 10, hair); g.r(cx+4, 5, 3, 10, shade(hair, 0.9))
    elif hat == 'bald':
        g.r(cx-7, 5, 2, 8, hair); g.r(cx+5, 5, 2, 8, hair)
    else:  # short hair
        g.r(cx-7, 2, 14, 5, hair); g.r(cx-7, 5, 3, 6, hair); g.r(cx+4, 5, 3, 6, shade(hair, 0.9))
        g.r(cx-5, 2, 8, 2, shade(hair, 1.25))
    # accessories in right hand (viewer right)
    hx, hy = cx + bw + 1, 38
    if accessory == 'cane':
        g.line(hx+2, 26, hx+3, 52, C('#4a3626'), 2); g.ellipse(hx-1, 22, 6, 6, C('#c8a75a'))
    elif accessory == 'revolver':
        g.r(hx-2, hy-2, 7, 3, C('#3c3f45')); g.r(hx+4, hy-3, 3, 2, C('#565b63'))
        g.r(hx-2, hy+1, 4, 5, C('#5a4030'))
    elif accessory == 'hammer':
        g.line(hx+1, 30, hx+3, 46, C('#6a4c30'), 3); g.r(hx-4, 24, 13, 7, C('#83878e'))
        g.r(hx-4, 24, 13, 2, C('#b9bcc2'))
    elif accessory == 'dagger':
        g.poly([(hx, hy), (hx+9, hy-6), (hx+3, hy+3)], C('#c9ccd0'))
        g.r(hx-3, hy+1, 5, 3, C('#4a3626'))
    elif accessory == 'axe':
        g.line(hx+2, 22, hx+4, 48, C('#6a4c30'), 3)
        g.poly([(hx+2, 20), (hx+8, 24), (hx+7, 32), (hx+2, 30)], C('#9a9ea6'))
    elif accessory == 'book':
        g.r(cx-bw-6, 30, 10, 13, C('#5d2f2a')); g.r(cx-bw-4, 32, 6, 9, C('#e4d9bd'))
    elif accessory == 'lantern':
        g.r(hx-1, 34, 9, 12, C('#3a332a')); g.r(hx+1, 37, 5, 6, C('#f2c14e'))
        g.r(hx+2, 31, 3, 3, C('#3a332a'))
    elif accessory == 'staff':
        g.line(hx+3, 10, hx+4, 52, C('#4a3626'), 2); g.ellipse(hx-1, 2, 8, 8, C('#7e6bb5'))
        g.p(hx+3, 5, C('#d9ccff'))
    g.outline()
    return g

CHARS = {
 # player: Seer — dark coat, top hat, cane, gray scarf
 'player/seer_idle': dict(skin=C('#d9a37e'), hair=C('#3a2c22'), coat=C('#2e3138'), trim=C('#cfc6ae'),
    pants=C('#3d3a36'), boots=C('#241c16'), hat='tophat', accessory='cane', scarf=C('#6d6a63')),
 'npc/mara': dict(skin=C('#e0ac84'), hair=C('#4a3220'), coat=C('#5d3a3a'), trim=C('#e3d3b8'),
    pants=C('#4a3a34'), boots=C('#2c211a'), hat='bun', dress=True, accessory='lantern'),
 'npc/dunn': dict(skin=C('#c98f66'), hair=C('#5a5248'), coat=C('#37402f'), trim=C('#cbb98a'),
    pants=C('#33302a'), boots=C('#201914'), hat='cap', beard=True, accessory='revolver', bulk=2),
 'npc/thom': dict(skin=C('#d9a37e'), hair=C('#6b4a2a'), coat=C('#4c4234'), trim=C('#d8c9a4'),
    pants=C('#40382c'), boots=C('#2a2016'), accessory='book'),
 'npc/lena': dict(skin=C('#e8b58e'), hair=C('#8a5c2e'), coat=C('#3e5a58'), trim=C('#ece0c2'),
    pants=C('#3a4a48'), boots=C('#2c211a'), hat='long', dress=True),
 'npc/bram': dict(skin=C('#c98f66'), hair=C('#2e2620'), coat=C('#54402c'), trim=C('#d8c9a4'),
    pants=C('#3c332a'), boots=C('#241a12'), beard=True, bulk=2, accessory='axe'),
 'npc/blacksmith': dict(skin=C('#b97f56'), hair=C('#241c16'), coat=C('#4a3a30'), trim=C('#cbb98a'),
    pants=C('#36302c'), boots=C('#1e1712'), hat='bald', beard=True, apron=True, bulk=3, accessory='hammer'),
 'enemy/brigand_idle': dict(skin=C('#c98f66'), hair=C('#1e1a16'), coat=C('#5a2e26'), trim=C('#8a7a5c'),
    pants=C('#38302a'), boots=C('#1e1712'), hood=True, accessory='dagger', scarf=C('#3c3630')),
 'enemy/rogue_seer_idle': dict(skin=C('#d3a583'), hair=C('#241f2e'), coat=C('#3a2f52'), trim=C('#b8a8d8'),
    pants=C('#2c2838'), boots=C('#1c1824'), hood=True, accessory='staff', mask=False),
 'enemy/wraith_idle': dict(skin=C('#cfd8dc'), hair=C('#8fa5b0'), coat=C('#5d7183'), trim=C('#dfe9ee'),
    pants=C('#46586a'), boots=C('#33424f'), hood=True, dress=True, mask=True, eyes='#0c1420'),
 'enemy/stone_guardian_idle': dict(skin=C('#9a968c'), hair=C('#6d6a62'), coat=C('#6d6a62'), trim=C('#c8a75a'),
    pants=C('#5c5952'), boots=C('#45423c'), hat='helmet', armor=True, bulk=4, accessory='hammer', eyes='#f2c14e'),
}
for path, kw in CHARS.items():
    humanoid(**kw).save(OUT('sprites', path + '.png'))

# wolf (quadruped) 48x36
g = Px(48, 36); fur, dark = C('#4a4d55'), C('#33363d')
g.poly([(6,16),(14,10),(34,10),(42,15),(42,23),(34,27),(14,27),(6,23)], fur)
g.poly([(6,16),(14,10),(24,10),(24,27),(14,27),(6,23)], dark)
for lx in (12, 18, 32, 38):
    g.r(lx, 25, 4, 9, dark); g.r(lx-1, 33, 6, 3, C('#26282e'))
g.poly([(38,8),(47,12),(47,18),(40,20),(36,14)], fur)          # head
g.poly([(44,15),(48,17),(44,20)], shade(fur, 0.8))             # muzzle
g.poly([(38,8),(40,2),(43,8)], dark); g.poly([(43,8),(46,3),(47,10)], dark)  # ears
g.p(43, 13, C('#f2c14e'))
g.poly([(7,15),(0,8),(3,20)], dark)                            # tail
for i in range(14):
    g.p(10+i*2, 13+(i % 3), shade(fur, 1.25))
g.r(20, 10, 10, 3, shade(fur, 1.18))                           # back highlight
g.outline(); g.save(OUT('sprites/enemy/dark_panther_idle.png'))

# ---------------------------------------------------------------- world tiles
def tile(seed=1):
    return Px(48, 48), random.Random(seed)

def speckle(g, rng, colors, n, y0=0, y1=47, w=2):
    for _ in range(n):
        g.r(rng.randrange(0, 48-w), rng.randrange(y0, y1), w, 1, rng.choice(colors))

# grass variants: layered blades, patches, tiny flowers/stones
for name, seed, base in [('grass_a', 11, '#4a6132'), ('grass_b', 23, '#435a2e')]:
    g, rng = tile(seed)
    g.r(0, 0, 48, 48, C(base))
    for _ in range(9):
        x, y = rng.randrange(44), rng.randrange(44)
        g.ellipse(x, y, rng.randrange(6, 14), rng.randrange(4, 8),
                  C('#546e38') if rng.random() < .5 else C('#3d5229'))
    for _ in range(240):
        x, y = rng.randrange(48), rng.randrange(2, 48)
        c = rng.choice([C('#5d7a3e'), C('#6b8a48'), C('#374d24'), C('#7a9a52')])
        g.line(x, y, x + rng.choice([-1, 0, 1]), y - rng.randrange(2, 5), c)
    for _ in range(5):
        x, y = rng.randrange(46), rng.randrange(46)
        g.p(x, y, rng.choice([C('#d8cf9a'), C('#c9b8d8'), C('#e4e0cc')]))
    speckle(g, rng, [C('#5c5a4e'), C('#6d6a5c')], 14)
    g.save(OUT('sprites/world', name + '.png'))

# dirt road: packed earth, wheel ruts, stones
g, rng = tile(31); g.r(0, 0, 48, 48, C('#7a5f40'))
for _ in range(12):
    g.ellipse(rng.randrange(40), rng.randrange(42), rng.randrange(7, 15), rng.randrange(4, 8),
              rng.choice([C('#86684a'), C('#6d5438'), C('#93755a')]))
speckle(g, rng, [C('#5d4630'), C('#9a7c5c'), C('#a8906e')], 130)
for _ in range(16):
    x, y = rng.randrange(44), rng.randrange(44)
    g.ellipse(x, y, rng.randrange(3, 6), 3, rng.choice([C('#8a8578'), C('#6d6a5e')]))
    g.p(x+1, y, C('#b0aa9a'))
g.save(OUT('sprites/world/dirt.png'))

# field soil furrows + wheat overlay
g, rng = tile(41); g.r(0, 0, 48, 48, C('#5d4630'))
for y in range(2, 48, 8):
    g.r(0, y, 48, 3, C('#4a3826')); g.r(0, y+3, 48, 1, C('#71563c'))
speckle(g, rng, [C('#6d5438'), C('#7d6244')], 80)
g.save(OUT('sprites/world/field_soil.png'))
g, rng = tile(43)
for _ in range(46):
    x, y = rng.randrange(46), rng.randrange(14, 48)
    g.line(x, y, x+rng.choice([-1,0,1]), y-12, C('#a88a44'))
    for k in range(4):
        g.p(x-1, y-12+k*2, C('#d9b45e')); g.p(x+1, y-11+k*2, C('#c8a44e'))
    g.p(x, y-14, C('#e8c87a'))
g.save(OUT('sprites/world/wheat.png'))

# cave floor + rock wall + stone wall
g, rng = tile(51); g.r(0, 0, 48, 48, C('#3d3d44'))
for _ in range(10):
    g.ellipse(rng.randrange(38), rng.randrange(40), rng.randrange(7, 15), rng.randrange(4, 8),
              rng.choice([C('#46464e'), C('#34343c')]))
speckle(g, rng, [C('#55555e'), C('#2c2c33'), C('#6d6d78')], 110)
for _ in range(6):
    x, y = rng.randrange(40), rng.randrange(40)
    g.line(x, y, x+rng.randrange(-8, 9), y+rng.randrange(3, 9), C('#26262c'))
g.save(OUT('sprites/world/cave_floor.png'))
for name, seed, base, hi, lo in [('rock_wall', 53, '#4c4c54', '#6a6a74', '#33333b'),
                                ('stone_wall', 57, '#6d675c', '#8f887a', '#4e4a42')]:
    g, rng = tile(seed); g.r(0, 0, 48, 48, C(base))
    rows = [(0, 12), (12, 12), (24, 12), (36, 12)]
    for ri, (y, hh) in enumerate(rows):
        off = 12 if ri % 2 else 0
        for x in range(-24, 48, 24):
            g.r(x+off+1, y+1, 22, hh-2, shade(C(base), rng.uniform(0.9, 1.12)))
            g.r(x+off+1, y+1, 22, 2, C(hi)); g.r(x+off+1, y+hh-3, 22, 2, C(lo))
    speckle(g, rng, [C(hi), C(lo)], 70)
    g.save(OUT('sprites/world', name + '.png'))

# house walls: plaster+timber frame, timber planks
g, rng = tile(61); g.r(0, 0, 48, 48, C('#c9b795'))
for _ in range(8):
    g.ellipse(rng.randrange(38), rng.randrange(40), 10, 6, rng.choice([C('#bda987'), C('#d6c4a2')]))
speckle(g, rng, [C('#b3a07c'), C('#e0d0ae')], 60)
for x in (0, 44):
    g.r(x, 0, 4, 48, C('#5a4230')); g.r(x, 0, 1, 48, C('#71563c'))
g.r(0, 0, 48, 4, C('#5a4230')); g.r(0, 44, 48, 4, C('#4a3626'))
g.line(4, 44, 20, 28, C('#5a4230'), 3); g.line(44, 44, 28, 28, C('#5a4230'), 3)
g.save(OUT('sprites/world/wall_plaster.png'))
g, rng = tile(63); g.r(0, 0, 48, 48, C('#8a6d4e'))
for x in range(0, 48, 8):
    g.r(x, 0, 7, 48, shade(C('#8a6d4e'), rng.uniform(0.88, 1.1)))
    g.r(x+7, 0, 1, 48, C('#5d4630'))
    for _ in range(4):
        g.line(x+2, rng.randrange(40), x+2, rng.randrange(40, 48), C('#71563c'))
g.r(0, 0, 48, 4, C('#4a3626')); g.r(0, 44, 48, 4, C('#4a3626'))
g.save(OUT('sprites/world/wall_timber.png'))

# roof shingles: overlapping rows, red-brown, moss flecks
g, rng = tile(67); g.r(0, 0, 48, 48, C('#6d3a2c'))
for row, y in enumerate(range(-6, 48, 9)):
    off = 6 if row % 2 else 0
    for x in range(-12, 48, 12):
        c = shade(C('#8a4a34'), rng.uniform(0.85, 1.12))
        g.r(x+off+1, y, 10, 9, c)
        g.r(x+off+1, y+7, 10, 2, shade(c, 0.62))
        g.r(x+off+1, y, 10, 1, shade(c, 1.3))
        g.line(x+off+5, y+1, x+off+5, y+7, shade(c, 0.8))
speckle(g, rng, [C('#5d6136'), C('#4c522c')], 22)
g.save(OUT('sprites/world/roof_shingle.png'))

# door + windows
g, rng = tile(71); g.r(0, 0, 48, 48, C('#c9b795'))
g.r(10, 2, 28, 46, C('#4a3626')); g.r(13, 5, 22, 43, C('#6a4c30'))
for x in range(15, 34, 6):
    g.r(x, 5, 5, 43, shade(C('#6a4c30'), rng.uniform(0.9, 1.08)))
    g.r(x+5, 5, 1, 43, C('#453222'))
g.r(13, 12, 22, 3, C('#3c3f45')); g.r(13, 34, 22, 3, C('#3c3f45'))  # iron bands
for x in (16, 24, 32):
    g.p(x, 13, C('#9a9ea6')); g.p(x, 35, C('#9a9ea6'))
g.ellipse(29, 24, 6, 6, C('#b08d4a')); g.p(31, 26, C('#e6c87e'))
g.save(OUT('sprites/world/door.png'))
for name, lit in [('window', False), ('window_lit', True)]:
    g, rng = tile(73); g.r(0, 0, 48, 48, C('#c9b795'))
    g.r(0, 0, 4, 48, C('#5a4230')); g.r(44, 0, 4, 48, C('#5a4230'))
    g.r(0, 44, 48, 4, C('#4a3626'))
    g.r(11, 8, 26, 30, C('#4a3626'))
    glass = C('#f2c14e') if lit else C('#33424f')
    g.r(14, 11, 20, 24, glass)
    if lit:
        g.r(14, 11, 20, 8, C('#f8d87e')); g.r(22, 24, 4, 11, C('#c98a2e'))
    else:
        g.poly([(16, 33), (24, 13), (28, 13), (20, 33)], C('#54687a'))
    g.r(23, 11, 2, 24, C('#4a3626')); g.r(14, 21, 20, 2, C('#4a3626'))
    g.r(8, 38, 32, 4, C('#71563c'))  # sill + flower box
    for x in range(11, 38, 5):
        g.p(x, 37, C('#5d7a3e')); g.p(x+2, 36, rng.choice([C('#b85c5c'), C('#d8cf9a')]))
    g.save(OUT('sprites/world', name + '.png'))

# tree 72x96: trunk, branches, layered canopy clusters
g = Px(72, 96); rng = random.Random(79)
g.poly([(32, 96), (34, 62), (38, 62), (41, 96)], C('#4a3626'))
g.poly([(32, 96), (34, 62), (36, 62), (36, 96)], C('#38281c'))
for (x0, y0, x1, y1) in [(35,66,18,44),(37,64,54,42),(36,60,36,34),(35,70,12,56),(38,70,60,56)]:
    g.line(x0, y0, x1, y1, C('#453222'), 4)
clusters = [(36,26,30),(18,38,20),(54,38,20),(26,16,20),(47,15,19),(12,52,15),(60,52,15),(36,46,24)]
for (cx, cy, rr) in clusters:
    g.ellipse(cx-rr, cy-rr*3//4, rr*2, rr*3//2, C('#2e4520'))
for (cx, cy, rr) in clusters:
    g.ellipse(cx-rr+3, cy-rr*3//4+2, rr*2-6, rr*3//2-5, C('#3d5a2a'))
for _ in range(700):
    cx, cy, rr = rng.choice(clusters)
    a = rng.uniform(0, 6.28); d = rng.uniform(0, rr-3)
    x, y = int(cx + math.cos(a)*d), int(cy + math.sin(a)*d*0.72)
    g.r(x, y, 2, 2, rng.choice([C('#4c6d34'), C('#5d7f3e'), C('#6f9448'), C('#334d24')]))
for _ in range(90):  # sunlit rim top-left
    cx, cy, rr = rng.choice(clusters)
    a = rng.uniform(2.6, 4.4); d = rng.uniform(rr-7, rr-2)
    g.r(int(cx+math.cos(a)*d), int(cy+math.sin(a)*d*0.72), 2, 2, C('#87a856'))
g.outline(C('#1c2a14')); g.save(OUT('sprites/world/tree.png'))

# bush / rock
g = Px(48, 36); rng = random.Random(83)
for (cx, cy, rr) in [(24,18,17),(12,24,12),(36,24,12)]:
    g.ellipse(cx-rr, cy-rr//2, rr*2, rr, C('#334d24'))
    g.ellipse(cx-rr+3, cy-rr//2+2, rr*2-6, rr-4, C('#425f2e'))
for _ in range(260):
    x, y = rng.randrange(2, 46), rng.randrange(4, 32)
    if g.im.getpixel((x, y))[3]:
        g.r(x, y, 2, 2, rng.choice([C('#52753a'), C('#648a46'), C('#2c4420')]))
for _ in range(8):
    g.p(rng.randrange(6, 42), rng.randrange(8, 26), C('#a8433c'))  # berries
g.outline(C('#1c2a14')); g.save(OUT('sprites/world/bush.png'))
g = Px(48, 36); rng = random.Random(89)
g.poly([(4,34),(8,16),(20,6),(36,8),(44,20),(43,34)], C('#6d6d74'))
g.poly([(4,34),(8,16),(20,6),(24,34)], C('#55555e'))
g.poly([(20,6),(36,8),(44,20),(30,22),(24,12)], C('#83838c'))
g.line(12, 20, 26, 26, C('#45454e'), 2); g.line(30, 14, 36, 28, C('#45454e'), 2)
for _ in range(60):
    x, y = rng.randrange(6, 43), rng.randrange(8, 34)
    if g.im.getpixel((x, y))[3]:
        g.p(x, y, rng.choice([C('#9a9aa2'), C('#4c4c54'), C('#5d6136')]))
g.outline(C('#26262c')); g.save(OUT('sprites/world/rock.png'))

# tent 96x72, board, corpse, fire, stalagmite
g = Px(96, 72); rng = random.Random(97)
g.poly([(48,4),(92,68),(4,68)], C('#7a6a4e'))
g.poly([(48,4),(48,68),(4,68)], C('#65563f'))
for i in range(6):
    g.line(48, 8+i*10, 12+i*2, 66, C('#57482f')); g.line(48, 8+i*10, 84-i*2, 66, C('#8a795a'))
g.poly([(48,30),(62,68),(34,68)], C('#2c2118'))
g.poly([(48,30),(55,68),(41,68)], C('#17110c'))
g.line(48, 2, 48, 30, C('#4a3626'), 3); g.poly([(48,2),(60,6),(48,11)], C('#8a3a30'))
g.r(2, 66, 92, 4, C('#4a3c2a'))
speckle(g, rng, [C('#8a795a'), C('#57482f')], 40, 30, 66)
g.outline(); g.save(OUT('sprites/world/tent.png'))
g = Px(48, 48); rng = random.Random(101)
g.r(8, 26, 5, 22, C('#4a3626')); g.r(35, 26, 5, 22, C('#4a3626'))
g.r(3, 4, 42, 28, C('#6a4c30')); g.r(3, 4, 42, 3, C('#8a6544'))
g.r(7, 9, 15, 19, C('#e4d9bd')); g.r(26, 9, 15, 19, C('#ddd0ae'))
for yy in range(13, 26, 4):
    g.r(9, yy, 11, 1, C('#7a6a52')); g.r(28, yy, 11, 1, C('#7a6a52'))
g.p(14, 11, C('#8a3a30')); g.p(33, 11, C('#8a3a30'))
g.poly([(3,4),(24,-2),(45,4)], C('#5a3a2c'))
g.outline(); g.save(OUT('sprites/world/board.png'))
g = Px(48, 32); rng = random.Random(103)
g.ellipse(4, 18, 40, 12, C('#6d1f1a')); g.ellipse(10, 21, 26, 8, C('#521612'))
g.poly([(8,20),(30,14),(42,20),(40,27),(12,27)], C('#4c4238'))   # body/cloak
g.ellipse(36, 12, 11, 10, C('#c9a37e')); g.r(36, 12, 11, 4, C('#3a2c22'))  # head+hair
g.r(12, 24, 16, 4, C('#38302a')); g.r(6, 26, 7, 4, C('#241c16'))  # legs/boots
g.line(28, 18, 40, 26, C('#574a3c'), 4)                            # arm
g.outline(); g.save(OUT('sprites/world/corpse.png'))
g = Px(48, 48); rng = random.Random(107)
for (x, y, w, h, c) in [(10,40,28,5,'#4a3626'),(14,36,20,5,'#5d4630')]:
    g.r(x, y, w, h, C(c))
for (cx, cy, rr, c) in [(24,30,15,'#b85c26'),(24,32,11,'#d97c2e'),(24,35,7,'#f2a83e'),(24,38,4,'#f8d87e')]:
    g.poly([(cx-rr,44),(cx,cy-rr),(cx+rr,44)], C(c))
for _ in range(16):
    g.p(rng.randrange(12, 37), rng.randrange(6, 30), C('#f8c85e'))
g.save(OUT('sprites/world/fire.png'))
g = Px(48, 48); rng = random.Random(109)
g.poly([(10,48),(20,8),(27,4),(36,48)], C('#55555e'))
g.poly([(10,48),(20,8),(24,48)], C('#42424a'))
g.poly([(30,48),(38,22),(44,48)], C('#4c4c54'))
for _ in range(40):
    x, y = rng.randrange(12, 42), rng.randrange(10, 47)
    if g.im.getpixel((x, y))[3]:
        g.p(x, y, rng.choice([C('#767680'), C('#33333b'), C('#8f9aa8')]))
g.outline(C('#26262c')); g.save(OUT('sprites/world/stalagmite.png'))

# new props: fence, barrel, crate, well
g = Px(48, 48)
for x in (4, 22, 40):
    g.r(x, 12, 6, 34, C('#6a4c30')); g.r(x, 12, 2, 34, C('#57402a'))
    g.poly([(x,12),(x+3,7),(x+6,12)], C('#71563c'))
g.r(0, 20, 48, 5, C('#7d5c3c')); g.r(0, 33, 48, 5, C('#71563c'))
g.r(0, 20, 48, 1, C('#96754e')); g.r(0, 33, 48, 1, C('#8a6544'))
g.outline(); g.save(OUT('sprites/world/fence.png'))
g = Px(36, 48); rng = random.Random(113)
g.poly([(7,4),(29,4),(33,24),(29,45),(7,45),(3,24)], C('#7d5c3c'))
for x in range(8, 30, 5):
    g.line(x, 5, x-2 if x < 18 else x+2, 44, C('#5d4630'), 1)
g.r(4, 12, 28, 4, C('#3c3f45')); g.r(4, 33, 28, 4, C('#3c3f45'))
g.ellipse(7, 1, 22, 7, C('#96754e')); g.ellipse(10, 2, 16, 5, C('#7d5c3c'))
g.outline(); g.save(OUT('sprites/world/barrel.png'))
g = Px(40, 40); rng = random.Random(127)
g.r(2, 4, 36, 34, C('#8a6544'))
for y in range(6, 38, 8):
    g.r(2, y, 36, 6, shade(C('#8a6544'), rng.uniform(0.9, 1.08)))
g.r(2, 4, 36, 4, C('#6a4c30')); g.r(2, 34, 36, 4, C('#6a4c30'))
g.r(2, 4, 4, 34, C('#6a4c30')); g.r(34, 4, 4, 34, C('#6a4c30'))
g.line(6, 8, 34, 34, C('#71563c'), 4); g.line(34, 8, 6, 34, C('#71563c'), 4)
g.outline(); g.save(OUT('sprites/world/crate.png'))
print('done')
