# SpriteStack — sprite stacking 3D native Godot (Ronde Sprite Stack, 8 Des 2026).
# Keputusan Klein 06:26 WIB: karakter NAMPAK 3D via sprite stack seperti
# reel loktar00 (Sprite Stack Animation) — TANPA tool JS-nya; komposit
# pita dilakukan di sini, di GDScript, tanpa clone/install apa pun.
# Desain karakter TETAP 1:1 ref 08 (wajah + outfit sama); yang berubah
# hanya cara render: flat 20x28 -> tumpukan 7 pita 20x40.
#
# Geometri — TUNING 8 Des 2026 (bukti screenshot): geometri awal
# BAND_H=4 / STEP=4 (total 52) membuat figur jadi "barcode" — wajah
# terpotong jadi 7 strip dengan celah 12 px di layar, karakter TIDAK
# dikenali (gagal kriteria lulus ronde: tetap 1:1 ref 08). STEP diturunkan
# 4 -> 2 (tuning yang diizinkan tugas bila stack tak terbaca 3D):
#   BAND_H = 4 px (tinggi tiap pita — chunky, sesuai pixel-art),
#   STEP = 2 px (geser tiap pita — celah 2 px antar pita),
#   7 pita (28/4) -> tinggi stack 28 + 6*2 = 40 px.
#   Pita j dari bawah (j=0 = kaki) TETAP di baris bawah; tiap pita di
#   atasnya naik j*STEP. Figur ~1,43x lebih tinggi (menjulang 3D) tapi
#   tetap solid dan dikenali: pita 12 px / celah 6 px di skala 3x papan.
#   Pita HARUS digeser tepat: shift > tinggi pita = celah lebar
#   (barcode); shift 0 = flat, bukan stack.
#
# FIX STACK PADAT 8 Des 2026 (playtest Klein 08:14 WIB): celah 2 px
# antar pita — transparan, latar gelap terlihat di antaranya — terbaca
# sebagai figur TERPOTONG-POTONG, bukan 3D. Perbaikan: teknik SLAB —
# tiap pita (kecuali yang paling bawah) DIEKSTRUSI ke bawah sejauh
# STEP, mengisi celah dengan warna tepi bawah pita itu sendiri (per
# kolom, hanya di mana piksel tepi tidak transparan, supaya siluet
# tetap benar). Stack jadi PADAT tanpa celah gelap, tapi tetap berlapis
# dan menjulang: tiap pita bergeser naik 2 px terhadap pita di bawahnya
# sehingga garis luar bertangga (efek voxel) dan wajah tetap 1:1 ref 08.
# Geometri (BAND_H / STEP / STACKED_H) TIDAK berubah — semua rect dan
# pivot pemakai (board.gd, main.gd) tetap berlaku.
class_name SpriteStack

const BAND_H := 4
const STEP := 2
const STACKED_H := 40  # tinggi stack untuk kanvas karakter 20x28

static var _cache: Dictionary = {}


# Komposit tekstur karakter menjadi sprite stack. Robust: tex null /
# get_image() gagal -> kembalikan tex asli (flat fallback, jangan crash).
# Hasil di-cache per tekstur (kunci = resource path bila ada, else
# instance id); panggil clear_cache() bila sprite di-reload (mis.
# BoardView.reload_sprites) supaya override custom baru ikut ke-stack.
static func stack_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var key := str(tex.resource_path) if str(tex.resource_path) != "" else "id:%d" % tex.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var img := tex.get_image()
	if img == null:
		return tex
	# get_image() bisa mengembalikan image internal tekstur — kerjakan
	# di salinan supaya tekstur asli tidak pernah berubah.
	var src := img.duplicate() as Image
	if src == null:
		return tex
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	var bands := (h + BAND_H - 1) / BAND_H
	var stacked_h := h + (bands - 1) * STEP
	var out := Image.create(w, stacked_h, false, Image.FORMAT_RGBA8)
	# Pita j dari bawah (j=0 kaki) digambar ke baris dest
	# [stacked_h-(j+1)*BAND_H-j*STEP, stacked_h-j*(BAND_H+STEP)) —
	# urutan bawah-ke-atas (tidak ada tumpang tindih antar pita, jadi
	# urutan tidak memengaruhi hasil, tapi eksplisit lebih aman).
	# SLAB (fix stack padat): celah STEP di bawah tiap pita (j>0) diisi
	# dengan ekstrusi baris tepi bawah pita itu — per kolom, hanya di
	# mana piksel tepi tidak transparan. Celah terisi penuh warna tepi,
	# jadi stack padat tanpa garis gelap antar irisan.
	for j in range(bands):
		var src_y := h - (j + 1) * BAND_H
		var band_h := BAND_H
		if src_y < 0:
			# Pita teratas bila tinggi bukan kelipatan BAND_H: lebih
			# pendek, tetap menempel di baris paling atas stack.
			band_h += src_y
			src_y = 0
		if band_h <= 0:
			continue
		var dst_y := stacked_h - j * (BAND_H + STEP) - band_h
		out.blit_rect(src, Rect2i(0, src_y, w, band_h), Vector2i(0, dst_y))
		if j > 0 and STEP > 0:
			var edge_y := src_y + band_h - 1
			for x in range(w):
				var c := src.get_pixel(x, edge_y)
				if c.a <= 0.0:
					continue
				for dy in range(STEP):
					out.set_pixel(x, dst_y + band_h + dy, c)
	var stacked := ImageTexture.create_from_image(out)
	_cache[key] = stacked
	return stacked


# Tinggi stack untuk sebuah tinggi kanvas (dipakai pemakai yang butuh
# menghitung rect/pivot dari tinggi asli).
static func stacked_height_for(h: int) -> int:
	var bands := (h + BAND_H - 1) / BAND_H
	return h + (bands - 1) * STEP


static func clear_cache() -> void:
	_cache.clear()
