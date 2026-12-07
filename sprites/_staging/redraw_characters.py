#!/usr/bin/env python3
"""Ronde Characters — redraw SEMUA sprite karakter gaya ref 08.

Ref: ~/workspace/game-dev/ui-polish/stoneshard-refs/08-character-style.jpg
(12 portrait wajah pixel-art detail + 12 sprite full-body kecil, outfit
berbeda-beda; tiap karakter punya wajah/ciri khas yang mudah dibedakan).

Digambar LANGSUNG di kanvas spek 20x28 (CHAR_SIZE) dengan PIL — bukan
downscale gambar AI — supaya tiap piksel disengaja: bentuk helm/topi/
jenggot/kumis/ikat kepala, mata, mulut, dan warna outfit adalah ciri
pembeda tiap karakter. Palet TERKUNCI Frenk 16 warna (+ 4 EXTRA rogue
yang sudah ada di sprite_pipeline.py). NEAREST, tanpa smoothing.

Cakupan (25 file, semua yang sudah ada — tidak ada file baru):
  sprites/player/: human, seer, clown, magician (idle + walk_1)
  sprites/npc/:    mara, thom, dunn, lena, bram, blacksmith
  sprites/enemy/:  brigand, wraith, wounded_clown, dying_magician,
                   lavos_squid, sewer_rat, stone_guardian, harvester
                   (+ rogue_seer/clown/magician = palette swap dari
                   sprite pemain baru, dibuat ulang via
                   sprite_pipeline.py --rogues — JANGAN digambar tangan)

Usage:
  python3 redraw_characters.py            # gambar ulang 22 file + audit
  python3 redraw_characters.py --sheet    # + contact sheet /tmp/char_sheet.png
"""
import os
import sys
from PIL import Image, ImageDraw

REPO = os.path.expanduser("~/workspace/game-dev/kabut-abu-abu-repo")
OUT = os.path.join(REPO, "sprites")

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
RSP = (138, 74, 208)    # rogue-seer-purple (EXTRA)
RCO = (208, 105, 31)    # rogue-clown-orange (EXTRA)
RMN = (38, 77, 138)     # rogue-magician-navy (EXTRA)
WCO = (138, 71, 31)     # wounded-clown-orange (EXTRA)

W, H = 20, 28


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


def human(cfg, pose="idle"):
    """Humanoid 20x28. Kepala y2..9 (x7..12), torso y11..19, kaki y20..27.

    cfg keys: skin, hair, hair_c, band_c, eyes, beard, beard_c, coat,
    shirt, trousers, boots, apron, belt, scarf_c, wide, robe, prop,
    hood_c, mask_c (penutup wajah bawah, mis. bandana brigand).
    pose: 'idle' (kaki rapat) atau 'walk' (kaki melangkah).
    """
    c = C()
    skin = cfg.get("skin", PS)
    coat = cfg.get("coat", DOG)
    shirt = cfg.get("shirt", CR)
    trousers = cfg.get("trousers", TB)
    boots = cfg.get("boots", NB)
    wide = cfg.get("wide", False)
    robe = cfg.get("robe", False)
    x0, x1 = (5, 14) if wide else (6, 13)  # torso x range (inklusif)
    ax_l, ax_r = x0 - 1, x1 + 1             # lengan

    # --- kepala: kulit dasar ---
    c.rect(7, 3, 6, 7, skin)          # wajah y3..9
    c.rect(7, 2, 6, 1, skin)          # dahi atas
    # leher
    c.rect(9, 10, 2, 1, skin)

    hair = cfg.get("hair", "short")
    hc = cfg.get("hair_c", NB)
    if hair == "short":
        c.rect(7, 2, 6, 2, hc)        # rambut atas
        c.px(7, 4, hc); c.px(12, 4, hc)  # jambang tipis
    elif hair == "long":
        c.rect(7, 2, 6, 2, hc)
        c.rect(7, 4, 1, 6, hc)        # rambut kiri jatuh ke bahu
        c.rect(12, 4, 1, 6, hc)       # rambut kanan
    elif hair == "bun":
        c.rect(7, 2, 6, 2, hc)
        c.rect(9, 0, 2, 2, hc)        # sanggul
        c.px(7, 4, hc); c.px(12, 4, hc)
    elif hair == "bald":
        pass                          # kulit polos; jenggot yang bicara
    elif hair == "longwhite":         # Thom: botak atas, rambut putih samping
        c.rect(7, 4, 1, 5, LG)
        c.rect(12, 4, 1, 5, LG)
    elif hair == "helmet":            # Dunn: helm baja
        c.rect(7, 1, 6, 3, GG)
        c.rect(6, 3, 8, 1, LG)        # tepi helm
        c.px(10, 4, GG)               # pelindung hidung
        c.px(10, 5, GG)
    elif hair == "hood":              # Seer / Harvester: tudung
        hood = cfg.get("hood_c", GP)
        c.rect(6, 1, 8, 10, hood)
        c.rect(8, 3, 4, 6, skin)      # lubang wajah
        c.rect(6, 10, 8, 1, hood)
    elif hair == "tophat":            # Magician: topi tinggi
        c.rect(8, 0, 4, 3, NB)
        c.rect(6, 3, 8, 1, NB)        # tepi topi
        c.rect(8, 2, 4, 1, CR)        # pita topi
    elif hair == "jester":            # Clown: topi badut dua ujung
        c.rect(7, 2, 6, 2, BR)
        # ujung kiri (merah, pom-pom krem) + ujung kanan (krem, pom-pom merah)
        c.px(6, 1, BR); c.px(5, 1, BR); c.px(5, 0, BR); c.px(4, 0, CR)
        c.px(13, 1, CR); c.px(14, 1, CR); c.px(14, 0, CR); c.px(15, 0, BR)
        c.rect(7, 3, 6, 1, CR)        # pita
    elif hair == "cap":               # Bram: topi datar
        c.rect(7, 2, 6, 2, DP)
        c.rect(7, 3, 6, 1, DP)
        c.px(6, 3, DP); c.px(13, 3, DP)
    # ikat kepala (di atas rambut / atas kepala botak)
    band = cfg.get("band_c")
    if band:
        c.rect(7, 3, 6, 1, band)
        c.px(13, 3, band); c.px(13, 4, band)  # simpul di samping

    # --- wajah ---
    eyes = cfg.get("eyes", "normal")
    ey, ex_l, ex_r = 6, 8, 11
    if eyes == "glow":                # Seer: mata biru menyala
        c.px(ex_l, ey, MB); c.px(ex_r, ey, MB)
        c.px(ex_l, ey + 1, MB); c.px(ex_r, ey + 1, MB)
    elif eyes == "closed":
        c.px(ex_l, ey, DP); c.px(ex_l + 1, ey, DP)
        c.px(ex_r - 1, ey, DP); c.px(ex_r, ey, DP)
    elif eyes == "angry":
        c.px(ex_l, ey, NB); c.px(ex_r, ey, NB)
        # alis miring ke dalam (V terbalik) — TIDAK di atas mata langsung
        # supaya tidak menyatu jadi balok hitam
        c.px(ex_l + 1, ey - 1, NB); c.px(ex_r - 1, ey - 1, NB)
    elif eyes == "tired":
        c.px(ex_l, ey, NB); c.px(ex_r, ey, NB)
        c.px(ex_l, ey - 1, skin); c.px(ex_r, ey - 1, skin)
        c.px(ex_l, ey + 1, DP); c.px(ex_r, ey + 1, DP)  # kantung mata
    else:                             # normal: mata 1 px saja (tanpa alis —
        c.px(ex_l, ey, NB); c.px(ex_r, ey, NB)  # alis di atas mata menyatu
                                        # jadi balok hitam di zoom)
    # hidung (1 px bayangan) — tidak untuk hood dalam (wajah gelap)
    if hair != "hood":
        c.px(10, 7, BH)
    # mulut
    c.rect(9, 8, 2, 1, DP)
    # bandana / masker wajah bawah (brigand)
    mask = cfg.get("mask_c")
    if mask:
        c.rect(7, 7, 6, 3, mask)
        c.px(9, 7, NB); c.px(10, 7, NB)  # simpul masker

    # --- jenggot / kumis (di atas mulut-bawah) ---
    beard = cfg.get("beard", "none")
    bc = cfg.get("beard_c", BH)
    if beard == "mustache":
        c.rect(8, 8, 4, 1, bc)
        c.px(8, 9, bc); c.px(11, 9, bc)
    elif beard == "full":
        c.rect(7, 8, 6, 3, bc)
        c.rect(9, 8, 2, 1, DP)        # mulut tetap kelihatan
    elif beard == "whitefull":        # Thom: jenggot putih sampai dada
        c.rect(7, 8, 6, 3, LG)
        c.rect(8, 11, 4, 3, LG)
        c.rect(9, 8, 2, 1, DP)
    elif beard == "goatee":
        c.rect(9, 9, 2, 2, bc)
    elif beard == "blackfull":
        c.rect(7, 8, 6, 3, NB)
        c.rect(9, 8, 2, 1, DP)

    # --- badan ---
    if robe:
        # Jubah sampai kaki (Seer, Harvester): melebar ke bawah.
        c.rect(x0, 11, x1 - x0 + 1, 9, coat)
        c.rect(x0 - 1, 18, x1 - x0 + 3, 3, coat)
        c.rect(x0, 21, x1 - x0 + 1, 6, coat)
        c.rect(x0 - 1, 25, x1 - x0 + 3, 2, coat)
        c.rect(9, 11, 2, 4, shirt)    # kerah / dada
        # tepi jubah
        c.rect(x0, 26, x1 - x0 + 1, 1, OG if coat == DOG else coat)
        if pose == "walk":
            # langkah jubah: satu sepatu mengintip + ujung jubah bergeser
            c.rect(x0, 25, x1 - x0 + 1, 2, coat)
            c.px(8, 27, NB); c.px(9, 27, NB)
            c.px(12, 26, coat); c.px(13, 26, coat)
    else:
        c.rect(x0, 11, x1 - x0 + 1, 9, coat)   # torso y11..19
        c.rect(9, 11, 2, 3, shirt)             # kemeja V
        # lengan
        c.rect(ax_l, 11, 1, 8, coat)
        c.rect(ax_r, 11, 1, 8, coat)
        c.px(ax_l, 19, skin); c.px(ax_r, 19, skin)  # tangan
        # sabuk
        if cfg.get("belt", True):
            c.rect(x0, 16, x1 - x0 + 1, 1, DP)
            c.px(9, 16, CR); c.px(10, 16, CR)
        # apron (Mara, Blacksmith)
        apron = cfg.get("apron")
        if apron:
            c.rect(8, 12, 4, 8, apron)
            c.rect(8, 12, 4, 1, CR)
        # syal (Human: penjaga malam)
        scarf = cfg.get("scarf_c")
        if scarf:
            c.rect(8, 10, 4, 2, scarf)
            c.px(11, 12, scarf); c.px(11, 13, scarf)
        # kaki
        if pose == "walk":
            c.rect(6, 20, 3, 7, trousers)   # kaki kiri maju
            c.rect(11, 20, 3, 7, trousers)  # kaki kanan mundur
            c.rect(5, 27, 3, 1, boots)
            c.rect(12, 27, 3, 1, boots)
        else:
            c.rect(7, 20, 3, 7, trousers)
            c.rect(10, 20, 3, 7, trousers)
            c.rect(7, 27, 3, 1, boots)
            c.rect(10, 27, 3, 1, boots)

    # --- prop di tangan kanan (x15..17) ---
    prop = cfg.get("prop")
    if prop == "hammer":              # Blacksmith
        c.rect(15, 11, 1, 8, BH)
        c.rect(14, 10, 3, 2, LG)
    elif prop == "dagger":            # Brigand
        c.rect(15, 13, 1, 5, BH)
        c.rect(15, 10, 1, 3, LG)
        c.px(15, 9, LG)
    elif prop == "scythe":            # Harvester
        c.rect(15, 4, 1, 20, BH)
        c.rect(12, 4, 4, 1, LG)
        c.px(11, 5, LG); c.px(12, 5, LG)
    elif prop == "revolver":          # Human
        c.rect(15, 16, 2, 2, NB)
        c.px(15, 18, BH)
    elif prop == "staff":             # Dying Magician
        c.rect(15, 6, 1, 18, BH)
        c.px(15, 5, MB); c.px(14, 5, MB)
    return c


def save(img, rel):
    p = os.path.join(OUT, rel)
    img.save(p)
    print(f"  {rel}")


# ---------------------------------------------------------------------------
# PEMAIN — token dungeon + portrait HUD (Seer/Clown/Magician) + desa (Human)
# ---------------------------------------------------------------------------
def draw_players():
    # HUMAN (Raka, penjaga malam): rambut hitam pendek, wajah muda bersih,
    # syal biru-malam, mantel zaitun gelap, revolver di pinggang.
    cfg = dict(skin=PS, hair="short", hair_c=NB, eyes="normal",
               coat=DOG, shirt=CR, trousers=TB, boots=NB,
               scarf_c=MB, prop="revolver")
    save(human(cfg, "idle"), "player/human_idle.png")
    save(human(cfg, "walk"), "player/human_walk_1.png")

    # SEER: tudung gray-purple, mata biru menyala, jubah zaitun gelap.
    # (Jubah DOG/OG supaya swap rogue -> ungu bekerja.)
    cfg = dict(skin=PS, hair="hood", hood_c=GP, eyes="glow",
               coat=DOG, shirt=OG, robe=True)
    save(human(cfg, "idle"), "player/seer_idle.png")
    save(human(cfg, "walk"), "player/seer_walk_1.png")

    # CLOWN: topi badut merah-krem dua ujung, wajah putih, hidung merah,
    # mantel belang merah-krem, celana zaitun (swap rogue -> oranye).
    c = human(dict(skin=CR, hair="jester", eyes="normal",
                   coat=BR, shirt=CR, trousers=DOG, boots=NB), "idle")
    c.px(10, 7, BR)  # hidung badut merah
    c.rect(6, 11, 1, 4, CR)  # belang krem lengan kiri
    c.rect(13, 15, 1, 4, CR)  # belang krem lengan kanan
    c.px(6, 16, BR); c.px(13, 16, BR)
    save(c, "player/clown_idle.png")
    c = human(dict(skin=CR, hair="jester", eyes="normal",
                   coat=BR, shirt=CR, trousers=DOG, boots=NB), "walk")
    c.px(10, 7, BR)
    c.rect(6, 11, 1, 4, CR)
    c.rect(13, 15, 1, 4, CR)
    save(c, "player/clown_walk_1.png")

    # MAGICIAN: topi tinggi hitam + pita krem, kumis tipis, mantel zaitun
    # gelap (swap rogue -> navy), kemeja krem.
    cfg = dict(skin=PS, hair="tophat", eyes="angry", beard="mustache",
               beard_c=NB, coat=DOG, shirt=CR, trousers=TB, boots=NB)
    save(human(cfg, "idle"), "player/magician_idle.png")
    save(human(cfg, "walk"), "player/magician_walk_1.png")


# ---------------------------------------------------------------------------
# NPC DESA — portrait dialog + ikon desa + toko
# ---------------------------------------------------------------------------
def draw_npcs():
    # MARA (Innkeeper): wanita, rambut abu-abu disanggul, senyum hangat,
    # gaun zaitun + apron krem.
    cfg = dict(skin=PS, hair="bun", hair_c=LG, eyes="closed",
               coat=OG, shirt=CR, trousers=TB, boots=NB, apron=CR)
    save(human(cfg), "npc/mara.png")

    # THOM (Shopkeeper): tua, botak + rambut putih samping, JENGGOT PUTIH
    # panjang sampai dada, ikat kepala merah, jubah coklat.
    cfg = dict(skin=PS, hair="longwhite", hair_c=LG, band_c=BR,
               eyes="tired", beard="whitefull", coat=TB, shirt=CR,
               trousers=DP, boots=NB, belt=False)
    save(human(cfg), "npc/thom.png")

    # DUNN (Sergeant Nighthawks): HELM BAJA + kumis coklat tebal, mata
    # tajam, seragam zaitun gelap.
    cfg = dict(skin=PS, hair="helmet", eyes="angry", beard="mustache",
               beard_c=BH, coat=DOG, shirt=OG, trousers=TB, boots=NB)
    save(human(cfg), "npc/dunn.png")

    # LENA (adik): gadis muda, rambut coklat panjang sampai bahu, ikat
    # kepala krem, gaun sage pucat.
    cfg = dict(skin=PS, hair="long", hair_c=BH, band_c=CR,
               eyes="normal", coat=PSG, shirt=CR, trousers=TB, boots=NB)
    save(human(cfg), "npc/lena.png")

    # BRAM (sahabat): pemuda, topi datar coklat, rambut hitam, bintik
    # (freckles) di pipi, kemeja zaitun.
    c = human(dict(skin=PS, hair="cap", eyes="normal",
                   coat=OG, shirt=CR, trousers=TB, boots=NB))
    c.px(8, 7, BH); c.px(11, 7, BH)  # freckles
    save(c, "npc/bram.png")

    # BLACKSMITH: BADAN LEBAR, jenggot hitam lebat, ikat kepala merah,
    # lengan telanjang, apron gelap, palu di tangan.
    cfg = dict(skin=PS, hair="short", hair_c=NB, band_c=BR,
               eyes="angry", beard="blackfull", coat=TB, shirt=DP,
               trousers=DP, boots=NB, wide=True, apron=NB, prop="hammer")
    c = human(cfg)
    # lengan telanjang (kulit) — timpa lengan mantel
    c.rect(4, 11, 1, 8, PS)
    c.rect(15, 11, 1, 8, PS)
    save(c, "npc/blacksmith.png")

# ---------------------------------------------------------------------------
# MUSUH — sprite dungeon (idle saja; walk_1 tidak ada filenya, fallback
# code bob 1 px tetap berlaku seperti sebelumnya)
# ---------------------------------------------------------------------------
def draw_enemies():
    # BRIGAND: bandana merah menutup wajah bawah, rompi kulit coklat,
    # belati di tangan.
    c = human(dict(skin=PS, hair="short", hair_c=BH, band_c=BR,
                   eyes="angry", mask_c=BR, coat=TB, shirt=DP,
                   trousers=DP, boots=NB, prop="dagger"))
    save(c, "enemy/brigand_idle.png")

    # WRAITH: hantu pucat — tudung sage, wajah gelap tanpa mulut, mata
    # biru-malam, tubuh menyempit jadi ekor asap (tanpa kaki).
    c = C()
    c.rect(6, 1, 8, 10, PSG)          # tudung
    c.rect(8, 3, 4, 6, NB)            # wajah gelap
    c.px(8, 5, MB); c.px(11, 5, MB)   # mata menyala
    c.px(8, 6, MB); c.px(11, 6, MB)
    c.rect(6, 11, 8, 7, PSG)          # jubah hantu
    c.rect(7, 18, 6, 4, PSG)          # menyempit
    c.rect(8, 22, 4, 3, PSG)
    c.rect(9, 25, 2, 2, MB)           # ekor asap biru
    c.px(9, 27, MB)
    save(c, "enemy/wraith_idle.png")

    # WOUNDED CLOWN: badut oranye luka — perban krem menutup mata kiri,
    # bercak merah di bahu, mantel oranye kusam.
    c = human(dict(skin=CR, hair="jester", eyes="tired",
                   coat=WCO, shirt=CR, trousers=DOG, boots=NB))
    c.px(10, 7, BR)                   # hidung merah
    c.rect(7, 5, 3, 2, LG)            # perban mata kiri (abu terang —
                                      # krem tidak kelihatan di wajah putih)
    c.px(9, 5, DP)                    # simpul perban
    c.px(7, 10, BR); c.px(8, 10, BR)  # bercak darah bahu
    c.rect(6, 11, 1, 3, CR)           # belang krem
    save(c, "enemy/wounded_clown_idle.png")

    # DYING MAGICIAN: penyihir sekarat — jubah abu-abu compang-camping,
    # wajah pucat pasi, topi miring, tongkat dengan ujung biru redup.
    c = human(dict(skin=LG, hair="tophat", eyes="tired", beard="goatee",
                   beard_c=LG, coat=GG, shirt=CR, trousers=DP,
                   boots=NB, prop="staff", belt=False))
    c.rect(6, 0, 2, 1, NB)            # topi miring: tepi kiri terangkat
    c.rect(13, 3, 1, 1, NB)
    c.rect(6, 20, 2, 2, NB)           # compang-camping: sobekan jubah
    c.rect(13, 22, 2, 2, NB)
    save(c, "enemy/dying_magician_idle.png")

    # LAVOS SQUID: cumi teal — badan bulat, SATU MATA BESAR, tentakel.
    c = C()
    c.rect(7, 4, 6, 10, ST)           # badan
    c.rect(6, 6, 8, 6, ST)
    c.rect(8, 14, 4, 2, ST)
    c.px(8, 5, PSG); c.px(11, 5, PSG); c.px(10, 12, PSG)  # bintik
    c.rect(8, 7, 4, 4, CR)            # mata besar
    c.rect(9, 8, 2, 2, NB)            # pupil
    c.px(9, 7, LG)                    # kilau mata
    # tentakel
    c.rect(6, 16, 2, 8, ST); c.rect(9, 16, 2, 9, ST); c.rect(12, 16, 2, 8, ST)
    c.px(6, 24, PSG); c.px(10, 25, PSG); c.px(13, 24, PSG)
    # sirip atas
    c.px(9, 3, ST); c.px(10, 3, ST); c.px(8, 2, ST)
    save(c, "enemy/lavos_squid_idle.png")

    # SEWER RAT: tikus coklat — badan rendah, telinga bulat, ekor panjang,
    # mata merah, perut krem.
    c = C()
    c.rect(6, 14, 9, 7, RB)           # badan
    c.rect(5, 16, 2, 4, RB)           # pantat
    c.rect(13, 10, 5, 5, RB)          # kepala
    c.px(13, 9, RB); c.px(16, 9, RB)  # telinga
    c.px(14, 9, CR); c.px(17, 9, CR)
    c.px(15, 12, BR); c.px(16, 12, BR)  # mata merah
    c.px(18, 13, DP)                  # hidung
    c.rect(8, 18, 5, 3, CR)           # perut krem
    c.rect(7, 21, 2, 3, RB); c.rect(12, 21, 2, 3, RB)  # kaki
    c.px(7, 24, DP); c.px(13, 24, DP)
    # ekor melengkung ke kiri
    c.rect(2, 18, 4, 1, DP); c.px(2, 17, DP); c.px(2, 19, DP)
    c.px(1, 18, DP)
    save(c, "enemy/sewer_rat_idle.png")

    # STONE GUARDIAN: golem batu — BADAN KOTAK LEBAR, retakan terang,
    # mata biru menyala, tinju besar, tanpa leher.
    c = C()
    c.rect(7, 4, 6, 6, GG)            # kepala (menyatu dengan badan)
    c.rect(5, 10, 10, 11, GG)         # badan kotak
    c.rect(6, 21, 3, 4, GG); c.rect(11, 21, 3, 4, GG)  # kaki batu
    c.rect(6, 25, 3, 2, LG); c.rect(11, 25, 3, 2, LG)
    c.rect(3, 11, 2, 9, GG); c.rect(15, 11, 2, 9, GG)  # lengan
    c.rect(3, 20, 3, 3, GG); c.rect(14, 20, 3, 3, GG)  # tinju
    c.px(8, 6, MB); c.px(9, 6, MB)    # mata kiri menyala
    c.px(11, 6, MB); c.px(12, 6, MB)  # mata kanan menyala
    c.px(10, 8, NB); c.px(10, 9, NB)  # celah mulut
    # retakan terang
    c.px(7, 12, LG); c.px(8, 13, LG); c.px(8, 14, LG)
    c.px(12, 15, LG); c.px(13, 16, LG); c.px(13, 17, LG)
    c.px(6, 18, LG); c.px(14, 12, LG)
    save(c, "enemy/stone_guardian_idle.png")

    # HARVESTER (boss): sosok berjubah ungu bertudung, wajah pucat,
    # sabit panjang di tangan.
    c = human(dict(skin=PS, hair="hood", hood_c=RSP, eyes="glow",
                   coat=RSP, shirt=DP, robe=True, prop="scythe"))
    # wajah lebih pucat + mata ungu-merah: timpa mata biru
    c.px(8, 6, BR); c.px(11, 6, BR)
    c.px(8, 7, BR); c.px(11, 7, BR)
    save(c, "enemy/harvester_idle.png")


def audit():
    """Audit palet: semua file karakter hanya pakai warna yang diizinkan."""
    allowed = {GP, DOG, OG, BH, TB, DP, NB, LG, PS, CR, MB, PSG, ST, RB,
               GG, BR, RSP, RCO, RMN, WCO}
    bad = 0
    for d in ("player", "npc", "enemy"):
        for f in sorted(os.listdir(os.path.join(OUT, d))):
            if not f.endswith(".png"):
                continue
            p = os.path.join(OUT, d, f)
            im = Image.open(p).convert("RGBA")
            if im.size != (20, 28):
                print(f"  SIZE FAIL {p}: {im.size}")
                bad += 1
                continue
            cols = {px[:3] for px in im.getdata() if px[3] > 0}
            extra = cols - allowed
            if extra:
                print(f"  PALETTE FAIL {p}: {sorted(extra)}")
                bad += 1
    print(f"audit: {'PASS' if bad == 0 else f'FAIL ({bad})'}")


def sheet():
    """Contact sheet 6x untuk QC visual."""
    files = []
    for d in ("player", "npc", "enemy"):
        for f in sorted(os.listdir(os.path.join(OUT, d))):
            if f.endswith(".png"):
                files.append((d, f))
    S, cols = 6, 6
    cw, ch = 20 * S + 4, 28 * S + 16
    rows = (len(files) + cols - 1) // cols
    out = Image.new("RGB", (cols * cw, rows * ch), (40, 40, 44))
    dr = ImageDraw.Draw(out)
    for i, (d, f) in enumerate(files):
        im = Image.open(os.path.join(OUT, d, f)).convert("RGBA")
        im = im.resize((20 * S, 28 * S), Image.NEAREST)
        x, y = (i % cols) * cw, (i // cols) * ch
        out.paste(im, (x + 2, y), im)
        dr.text((x + 2, y + 28 * S + 2), f[:18], fill=(255, 255, 255))
    out.save("/tmp/char_sheet.png")
    print(f"sheet: /tmp/char_sheet.png ({len(files)} sprites)")


if __name__ == "__main__":
    print("redrawing players...")
    draw_players()
    print("redrawing npcs...")
    draw_npcs()
    print("redrawing enemies...")
    draw_enemies()
    print("audit...")
    audit()
    if "--sheet" in sys.argv:
        sheet()
