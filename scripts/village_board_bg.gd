# VillageBoardBg — latar papan desa Tingen (Tugas 2, 7 Des 2026).
# Control kustom, digambar dari kode (tanpa aset eksternal), palet terkunci
# ui_theme.gd: jalan batu (cobble) di baris bawah + kolom tengah, rumput
# gelap di tile lain, garis grid tipis. Tap di area kosong (bukan di atas
# tombol objek) diteruskan ke Main lewat gui_input -> _village_board_tap.
class_name VillageBoardBg
extends Control

const TILE := Vector2(94, 60)
const COLS := 8
const ROWS := 4

# Warna dari GrayFogTheme (duplikat literal di sini supaya _draw tidak
# bergantung pada load order main.gd; nilainya sama persis).
const COL_BG := Color(0.090, 0.078, 0.114)
const COL_GRASS_A := Color(0.105, 0.110, 0.090)
const COL_GRASS_B := Color(0.115, 0.120, 0.098)
const COL_PATH := Color(0.165, 0.153, 0.135)
const COL_PATH_B := Color(0.150, 0.140, 0.125)
const COL_GRID := Color(0.353, 0.329, 0.412, 0.35)
const COL_BORDER := Color(0.549, 0.420, 0.290)
const COL_TUFT := Color(0.290, 0.322, 0.251)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
	var w := size.x if size.x > 0.0 else 752.0
	var h := size.y if size.y > 0.0 else 272.0
	draw_rect(Rect2(0, 0, w, h), COL_BG)
	# Tile checker: rumput gelap; jalan batu di baris bawah (row 3) dan
	# kolom tengah (col 3) — jalur yang dilalui token pemain.
	for y in range(ROWS):
		for x in range(COLS):
			var r := Rect2(x * TILE.x, y * TILE.y, TILE.x, TILE.y)
			var path := (y == ROWS - 1) or (x == 3)
			if path:
				draw_rect(r, COL_PATH if (x + y) % 2 == 0 else COL_PATH_B)
			else:
				draw_rect(r, COL_GRASS_A if (x + y) % 2 == 0 else COL_GRASS_B)
			# Rumpun rumput kecil (posisi tetap dari hash tile, tanpa RNG).
			if not path:
				var h1 := (x * 7 + y * 13) % 5
				var h2 := (x * 11 + y * 5) % 7
				draw_rect(Rect2(r.position + Vector2(12 + h1 * 9, 14 + h2 * 4), Vector2(2, 4)), COL_TUFT)
				draw_rect(Rect2(r.position + Vector2(60 - h1 * 5, 44 - h2 * 2), Vector2(2, 4)), COL_TUFT)
	# Garis grid tipis + bingkai bronze.
	for x in range(1, COLS):
		draw_line(Vector2(x * TILE.x, 0), Vector2(x * TILE.x, h), COL_GRID, 1.0)
	for y in range(1, ROWS):
		draw_line(Vector2(0, y * TILE.y), Vector2(w, y * TILE.y), COL_GRID, 1.0)
	draw_rect(Rect2(0, 0, w, h), COL_BORDER, false, 2.0)
