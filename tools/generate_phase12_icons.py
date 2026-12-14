#!/usr/bin/env python3
"""Phase 12: original Stoneshard-style HUD utility icons (icon-only
buttons flanking bars/slots). Dark inset bg, bold motif, rim light.
NOT copied assets."""
import math, random
from PIL import Image, ImageDraw

S = 64
OUT = "sprites/icons"

def bg(c0, c1, seed):
    im = Image.new("RGB", (S, S), c0)
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(S):
        t = y / S
        d.line([(0, y), (S, y)], fill=tuple(int(c0[i]+(c1[i]-c0[i])*t*0.8) for i in range(3)))
    d.polygon([(8,0),(30,0),(12,S),(-6,S)], fill=(255,240,210,24))
    rng = random.Random(seed)
    for _ in range(120):
        d.point((rng.randrange(S), rng.randrange(S)),
                fill=rng.choice([(255,255,255,16),(0,0,0,38),(255,200,160,14)]))
    for i in range(9):
        d.rectangle([i,i,S-1-i,S-1-i], outline=(0,0,0,22))
    return im, d

def finish(im, d, name):
    d.rectangle([0,0,S-1,S-1], outline=(12,10,14), width=2)
    d.rectangle([2,2,S-3,S-3], outline=(140,110,64,170), width=1)
    im.save(f"{OUT}/{name}.png"); print("wrote", name)

# BAG: leather backpack
im,d = bg((30,22,14),(84,52,26),1)
d.rounded_rectangle([16,20,48,56],6,fill=(112,74,40),outline=(46,28,14),width=3)
d.rounded_rectangle([20,14,44,30],5,fill=(132,90,50),outline=(46,28,14),width=3)
d.rectangle([16,34,48,40],fill=(84,52,28))
d.rectangle([28,32,36,44],fill=(196,150,70),outline=(90,64,26),width=2)
d.line([(22,44),(22,54)],fill=(70,44,22),width=3); d.line([(42,44),(42,54)],fill=(70,44,22),width=3)
d.arc([24,6,40,22],180,360,fill=(160,110,60),width=4)
finish(im,d,"ui_bag")

# BOOK: journal
im,d = bg((18,24,38),(52,44,74),2)
d.polygon([(32,14),(52,10),(52,52),(32,56)],fill=(74,96,140),outline=(20,26,44))
d.polygon([(32,14),(12,10),(12,52),(32,56)],fill=(96,120,168),outline=(20,26,44))
d.polygon([(32,18),(47,15),(47,48),(32,51)],fill=(232,220,190))
d.polygon([(32,18),(17,15),(17,48),(32,51)],fill=(244,234,206))
for i in range(4):
    y=24+i*6
    d.line([(20,y),(29,y+1)],fill=(120,104,78),width=2)
    d.line([(35,y+1),(44,y)],fill=(120,104,78),width=2)
d.polygon([(44,10),(48,10),(48,24),(46,20),(44,24)],fill=(170,40,44))
finish(im,d,"ui_book")

# SKILL: crossed spark / ability star over sword
im,d = bg((34,12,20),(110,26,36),3)
d.polygon([(32,8),(38,26),(56,32),(38,38),(32,56),(26,38),(8,32),(26,26)],fill=(255,196,80),outline=(120,64,18))
d.polygon([(32,18),(35,29),(46,32),(35,35),(32,46),(29,35),(18,32),(29,29)],fill=(255,238,180))
d.ellipse([27,27,37,37],fill=(255,255,240))
finish(im,d,"ui_skill")

# HEAL: bandage roll + red cross
im,d = bg((36,20,18),(96,44,36),4)
d.rounded_rectangle([12,24,52,42],8,fill=(238,226,200),outline=(120,96,66),width=3)
for x in (20,28,44):
    d.line([(x,25),(x-3,41)],fill=(206,188,152),width=3)
d.rectangle([29,14,35,52],fill=(196,44,44))
d.rectangle([20,27,44,35],fill=(196,44,44))
d.rectangle([29,14,35,52],outline=(110,24,24)); d.rectangle([20,27,44,35],outline=(110,24,24))
finish(im,d,"ui_heal")

# CALM: crescent moon + vial
im,d = bg((14,18,40),(44,44,92),5)
d.ellipse([10,8,46,52],fill=(244,228,168))
d.ellipse([24,4,56,48],fill=(24,28,62))
for (x,y) in [(48,16),(54,30),(44,44)]:
    d.polygon([(x,y-5),(x+2,y-1),(x+6,y),(x+2,y+2),(x,y+6),(x-2,y+2),(x-6,y),(x-2,y-1)],fill=(220,232,255))
d.rounded_rectangle([38,38,52,58],4,fill=(110,180,200),outline=(30,60,80),width=2)
d.rectangle([42,32,48,40],fill=(150,104,58))
finish(im,d,"ui_calm")

# TITLE: door / home gate
im,d = bg((24,18,26),(66,44,52),6)
d.polygon([(10,20),(32,6),(54,20)],fill=(120,52,44),outline=(52,24,20))
d.rectangle([16,20,48,58],fill=(96,64,40),outline=(44,28,16),width=3)
d.rounded_rectangle([25,28,39,58],6,fill=(52,34,22),outline=(160,116,64),width=2)
d.ellipse([35,42,39,46],fill=(230,190,90))
d.rectangle([19,24,23,30],fill=(255,214,110)); d.rectangle([41,24,45,30],fill=(255,214,110))
finish(im,d,"ui_title")
