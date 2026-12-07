#!/usr/bin/env python3
"""Ronde C — gambar 3 sprite musuh baru gaya ref 08 (DESIGN §4.2).

Digambar LANGSUNG di kanvas spek 20x28 (CHAR_SIZE) dengan PIL — tiap
piksel disengaja, palet TERKUNCI Frenk 16 warna (sprite_pipeline.py).
NEAREST, tanpa smoothing.

  sprites/enemy/hornacis_goat_idle.png  — kambing bertanduk, badan
    cokelat (rat-brown), perut/jenggot krem, tanduk melengkung cokelat.
  sprites/enemy/mist_treant_idle.png    — pohon hidup: batang zaitun
    gelap, dahan, kanopi sage pucat + kabut, wajah mata biru-bulan.
  sprites/enemy/dark_panther_idle.png   — macan kumbang: badan nyaris
    hitam, pola gelap, ekor melengkung, mata biru-bulan menyala.

Usage:
  python3 draw_round_c_enemies.py            # gambar 3 file + audit
"""
import os
import sys
from PIL import Image

REPO = os.path.expanduser("~/workspace/game-dev/kabut-abu-abu-repo")
OUT = os.path.join(REPO, "sprites", "enemy")

# Palet Frenk §3.2 (sama persis dengan sprite_pipeline.py).
GP = (139, 133, 152)    # gray-purple
DOG = (74, 74, 68)      # dark-olive-gray
OG = (85, 85, 80)       # olive-gray
BH = (107, 74, 47)      # brown-hair
TB = (90, 64, 48)       # trouser-brown
DP = (61, 44, 30)       # dark-patch
NB = (42, 37, 32)       # near-black
LG = (184, 184, 190)    # light-gray
PS = (216, 191, 168)    # pale-skin
CR = (216, 203, 176)    # cream
MB = (157, 180, 232)    # moonlight-blue
PSG = (143, 168, 152)   # pale-sage
ST = (38, 153, 166)     # squid-teal
RB = (138, 95, 56)      # rat-brown
GG = (128, 128, 138)    # guardian-gray
BR = (191, 77, 51)      # brigand-red

W, H = 20, 28
PAL = {GP, DOG, OG, BH, TB, DP, NB, LG, PS, CR, MB, PSG, ST, RB, GG, BR}


class C:
    """Kanvas 20x28 + helper gambar piksel."""

    def __init__(self):
        self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    def px(self, x, y, c):
        if 0 <= x < W and 0 <= y < H and c is not None:
            self.im.putpixel((x, y), c + (255,))

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c)

    def save(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.im.save(path)


def goat():
    """Kambing Hornacis — quadruped menghadap kanan, tanduk melengkung."""
    c = C()
    # Tanduk melengkung (cokelat tua + krem): dari kepala ke atas-belakang.
    c.px(14, 7, BH); c.px(15, 6, BH); c.px(16, 5, BH); c.px(17, 5, CR)
    c.px(13, 8, BH); c.px(14, 6, CR); c.px(16, 6, CR)
    c.px(12, 6, BH); c.px(12, 5, BH); c.px(13, 5, CR)
    # Kepala (kanan): moncong + telinga + mata.
    c.rect(13, 8, 6, 6, RB)
    c.rect(17, 10, 2, 3, RB)          # moncong
    c.px(18, 11, NB)                  # hidung
    c.rect(12, 9, 2, 2, TB)           # telinga
    c.px(15, 10, NB); c.px(16, 10, NB)  # mata
    # Jenggot krem di bawah dagu.
    c.px(15, 14, CR); c.px(16, 14, CR); c.px(16, 15, CR)
    # Badan horizontal.
    c.rect(3, 13, 11, 8, RB)
    c.rect(4, 18, 9, 3, CR)           # perut krem
    c.px(6, 15, DP); c.px(9, 17, DP); c.px(11, 14, DP)  # bercak gelap
    # Kristal tanduk kecil di punggung (ciri bahan utama S8): abu terang.
    c.px(7, 12, LG); c.px(8, 11, LG); c.px(8, 12, LG)
    # Ekor pendek.
    c.px(2, 14, RB); c.px(2, 15, CR)
    # 4 kaki.
    c.rect(4, 21, 2, 6, TB)
    c.rect(7, 21, 2, 6, TB)
    c.rect(11, 21, 2, 6, TB)
    c.rect(14, 21, 2, 6, TB)
    # Kuku.
    c.rect(4, 26, 2, 1, NB); c.rect(7, 26, 2, 1, NB)
    c.rect(11, 26, 2, 1, NB); c.rect(14, 26, 2, 1, NB)
    return c


def treant():
    """Mist Treant — pohon hidup: batang, dahan, kanopi sage + kabut."""
    c = C()
    # Kanopi (daun sage pucat + zaitun), bentuk gumpalan.
    c.rect(5, 2, 10, 3, PSG)
    c.rect(4, 5, 12, 3, PSG)
    c.px(6, 3, OG); c.px(11, 4, OG); c.px(8, 6, OG); c.px(13, 6, OG)
    c.px(5, 7, PSG); c.px(14, 7, PSG)
    c.rect(6, 8, 3, 2, PSG); c.rect(11, 8, 3, 2, PSG)
    # Dahan / lengan ke samping.
    c.rect(2, 10, 5, 2, DOG)
    c.px(2, 9, DOG); c.px(3, 9, OG)
    c.rect(13, 10, 5, 2, DOG)
    c.px(17, 9, DOG); c.px(16, 9, OG)
    # Batang.
    c.rect(8, 10, 4, 12, DOG)
    c.px(8, 12, OG); c.px(11, 15, OG); c.px(8, 18, OG); c.px(10, 20, OG)
    # Wajah di batang: mata biru-bulan + mulut.
    c.px(9, 13, MB); c.px(10, 13, MB)
    c.px(9, 16, NB); c.px(10, 16, NB); c.px(11, 16, NB)
    # Akar di kaki.
    c.rect(7, 22, 6, 2, DP)
    c.px(6, 24, DP); c.px(13, 24, DP); c.px(8, 25, DP); c.px(11, 25, DP)
    c.rect(8, 24, 4, 3, DOG)
    # Kabut di dasar (sage pucat, putus-putus).
    c.px(4, 26, PSG); c.px(6, 27, PSG); c.px(13, 26, PSG); c.px(15, 27, PSG)
    return c


def panther():
    """Dark Panther — macan kumbang menghadap kiri, ekor melengkung."""
    c = C()
    # Ekor melengkung ke atas (kanan).
    c.px(18, 15, NB); c.px(19, 13, NB); c.px(19, 11, NB)
    c.px(18, 9, NB); c.px(17, 8, NB); c.px(17, 7, DP)
    # Badan panjang rendah.
    c.rect(5, 15, 13, 6, NB)
    c.px(7, 16, DP); c.px(10, 18, DP); c.px(13, 16, DP); c.px(15, 19, DP)
    c.px(8, 19, DP); c.px(12, 17, DP)
    # Kepala (kiri) + telinga.
    c.rect(2, 11, 5, 6, NB)
    c.px(2, 10, NB); c.px(5, 10, NB)
    c.px(3, 10, DP); c.px(4, 10, DP)
    # Moncong + hidung + mata biru-bulan menyala.
    c.px(1, 14, DP); c.px(1, 15, NB)
    c.px(3, 13, MB); c.px(4, 13, MB)
    c.px(3, 15, LG); c.px(4, 15, LG)  # taring / moncong terang
    # Kaki (depan + belakang), posisi siap melompat.
    c.rect(4, 21, 2, 6, NB)
    c.rect(7, 21, 2, 6, DP)
    c.rect(13, 21, 2, 6, NB)
    c.rect(16, 21, 2, 6, DP)
    # Cakar.
    c.px(4, 27, LG); c.px(7, 27, LG); c.px(13, 27, LG); c.px(16, 27, LG)
    return c


def audit(path):
    im = Image.open(path).convert("RGBA")
    cols = {px[:3] for px in im.getdata() if px[3] > 0}
    extra = cols - PAL
    print(f"{path}: {im.size} opaque-colors={len(cols)} "
          f"{'OK' if not extra else 'EXTRA ' + str(sorted(extra))}")
    return not extra


def main():
    jobs = [
        ("hornacis_goat_idle.png", goat()),
        ("mist_treant_idle.png", treant()),
        ("dark_panther_idle.png", panther()),
    ]
    ok = True
    for name, canvas in jobs:
        path = os.path.join(OUT, name)
        canvas.save(path)
        ok = audit(path) and ok
    print("palette audit: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
