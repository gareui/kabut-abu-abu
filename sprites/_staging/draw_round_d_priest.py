#!/usr/bin/env python3
"""Ronde D — gambar sprite Harvest Priest gaya ref 08 (DESIGN §6.1).

Digambar LANGSUNG di kanvas spek 20x28 (CHAR_SIZE) dengan PIL — tiap
piksel disengaja, palet TERKUNCI Frenk 16 warna (sprite_pipeline.py).
NEAREST, tanpa smoothing.

  sprites/enemy/harvester_idle.png — Harvest Priest (Mother S7):
    jubah pendeta hijau-emas (pale-sage + trim krem), tudung zaitun
    gelap, janggut abu terang, sabit panen hitam (gagang near-black +
    bilah sabit abu terang melengkung di atas kepala).

Menggantikan sprite Harvester lama (ungu) — nama "Harvester" pensiun
(Keputusan 9). Path file TIDAK berubah, jadi board.gd + .import lama
tetap berlaku (re-import via editor headless sekali).

Usage:
  python3 draw_round_d_priest.py            # gambar 1 file + audit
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


def harvest_priest():
    """Harvest Priest — pendeta panen berjubah hijau-emas + sabit hitam."""
    c = C()
    # Bilah sabit melengkung (abu terang + tepi guardian-gray) — dari
    # gagang (kanan atas) melengkung ke kiri di atas tudung.
    c.px(17, 2, LG); c.px(16, 2, LG); c.px(15, 3, LG); c.px(14, 3, LG)
    c.px(13, 4, LG); c.px(12, 5, LG)
    c.px(17, 3, GG); c.px(16, 3, GG); c.px(15, 4, GG); c.px(14, 4, GG)
    c.px(13, 5, GG)
    # Gagang sabit (near-black), vertikal x17-18 sampai dasar.
    c.rect(17, 4, 2, 23, NB)
    # Tudung runcing (dark-olive-gray): baris 3-8.
    c.rect(8, 3, 5, 2, DOG)
    c.rect(7, 5, 7, 2, DOG)
    c.rect(6, 7, 9, 2, DOG)
    # Wajah (pale-skin) di dalam tudung + mata gelap.
    c.rect(8, 8, 5, 3, PS)
    c.px(9, 9, NB); c.px(11, 9, NB)
    # Janggut abu terang di bawah wajah.
    c.rect(8, 11, 5, 2, LG)
    c.px(9, 12, LG); c.px(10, 12, LG); c.px(11, 12, LG)
    # Jubah hijau (pale-sage), baris 13-27, x5-15.
    c.rect(5, 13, 11, 15, PSG)
    # Bayangan jubah (olive-gray) di sisi + lipatan.
    c.rect(5, 13, 1, 15, OG)
    c.rect(15, 13, 1, 15, OG)
    c.px(8, 16, OG); c.px(8, 20, OG); c.px(8, 24, OG)
    c.px(12, 18, OG); c.px(12, 22, OG); c.px(12, 25, OG)
    # Trim emas (cream): kerah V + garis tengah + kelim bawah.
    c.px(9, 13, CR); c.px(10, 14, CR); c.px(11, 13, CR)
    c.px(10, 15, CR); c.px(10, 16, CR)
    c.px(10, 20, CR); c.px(10, 21, CR); c.px(10, 22, CR)
    c.px(10, 23, CR); c.px(10, 24, CR); c.px(10, 25, CR)
    c.rect(5, 27, 11, 1, CR)
    # Sabuk cokelat + gesper emas (baris 18-19).
    c.rect(5, 18, 11, 2, BH)
    c.px(9, 18, CR); c.px(10, 18, CR)
    c.px(9, 19, CR); c.px(10, 19, CR)
    # Tangan kanan (pale-skin) menggenggam gagang sabit.
    c.rect(16, 12, 2, 2, PS)
    # Tangan kiri (pale-skin) di tepi jubah.
    c.px(5, 15, PS); c.px(5, 16, PS)
    return c


def audit(path):
    im = Image.open(path).convert("RGBA")
    cols = {px[:3] for px in im.getdata() if px[3] > 0}
    extra = cols - PAL
    print(f"{path}: {im.size} opaque-colors={len(cols)} "
          f"{'OK' if not extra else 'EXTRA ' + str(sorted(extra))}")
    return not extra


def main():
    path = os.path.join(OUT, "harvester_idle.png")
    harvest_priest().save(path)
    ok = audit(path)
    print("palette audit: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
