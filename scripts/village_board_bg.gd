# VillageBoardBg — latar desa Tingen sebagai ENVIRONMENT (Tugas 4, 7 Des 2026).
# Dulu (Tugas 2): papan grid — checker rumput/jalan, garis grid tipis,
# bingkai bronze. Sekarang: adegan desa sungguhan, digambar dari kode
# (tanpa aset eksternal), palet terkunci ui_theme.gd. Grid 8x4 TETAP
# sebagai logika posisi (main.gd), tapi secara visual TIDAK ADA lagi
# garis grid, checker per tile, atau bingkai — yang terlihat adalah:
# tanah rumput organik + jalan tanah berliku (jalan utama bawah + gang
# vertikal), karpet merah usang di jalan, pohon + pagar pendek di celah
# atas, meja + bangku + tong di tile kosong, obor menyala di tepi jalan,
# kolam cahaya hangat di bawah tiap bangunan, bayangan tanah di bawah
# tiap objek, dan kabut tipis yang bergerak pelan. Semua posisi
# deterministik (hash tile, tanpa RNG) supaya screenshot stabil.
# Tap di area kosong (bukan di atas tombol objek) diteruskan ke Main
# lewat gui_input -> _village_board_tap.
class_name VillageBoardBg
extends Control

const TILE := Vector2(94, 60)
const COLS := 8
const ROWS := 4

# Warna dari GrayFogTheme (duplikat literal di sini supaya _draw tidak
# bergantung pada load order main.gd; nilainya sama persis) + tone tanah
# hangat (ref 2 Klein: interior kayu gelap, palet HANGAT-gelap).
# Polish round: tanah + rumput dinaikkan sedikit (+0.015-0.02) dan kolam
# cahaya 0.16 -> 0.22 — papan terbaca agak gelap di screenshot (hue
# TIDAK berubah, palet Frenk tetap).
const COL_GROUND := Color(0.105, 0.093, 0.125)   # tanah dasar abu-ungu gelap
const COL_GRASS_A := Color(0.135, 0.138, 0.100)  # rumput olive gelap
const COL_GRASS_B := Color(0.125, 0.112, 0.098)  # rumput cokelat gelap
const COL_GRASS_C := Color(0.145, 0.145, 0.108)  # rumput sedikit terang
const COL_PATH := Color(0.175, 0.155, 0.125)     # jalan tanah
const COL_PATH_IN := Color(0.205, 0.182, 0.145)  # jalan tanah (tengah)
const COL_COBBLE_D := Color(0.130, 0.115, 0.095) # batu jalan gelap
const COL_COBBLE_L := Color(0.235, 0.210, 0.165) # batu jalan terang
const COL_TUFT := Color(0.290, 0.322, 0.251)     # rumpun rumput
const COL_CARPET := Color(0.360, 0.155, 0.115)   # karpet merah usang
const COL_CARPET_D := Color(0.280, 0.115, 0.090) # karpet (tepi/aus)
const COL_WOOD := Color(0.353, 0.251, 0.188)
const COL_WOOD_D := Color(0.251, 0.176, 0.125)
const COL_TREE := Color(0.125, 0.155, 0.105)     # kanopi pohon gelap
const COL_TREE_L := Color(0.175, 0.210, 0.135)   # kanopi (daun terang)
const COL_SHADOW := Color(0, 0, 0, 0.35)         # bayangan tanah
const COL_GOLD := Color(0.788, 0.635, 0.153)
const COL_FOG := Color(0.353, 0.329, 0.412, 0.05) # kabut abu-ungu tipis
const COL_VIGNETTE := Color(0, 0, 0, 0.10)

# Pusat tiap bangunan (untuk kolam cahaya + bayangan tanah) — sama
# dengan defs di main.gd _build_village_board (span 2 = 188 px).
const BUILDINGS := [
	{"c": Vector2(94, 30), "rx": 82.0},   # Sefirah Castle (0-1, row 0)
	{"c": Vector2(376, 30), "rx": 82.0},  # Divination (3-4, row 0)
	{"c": Vector2(658, 30), "rx": 82.0},  # Contract Board (6-7, row 0)
	{"c": Vector2(188, 90), "rx": 82.0},  # Inn (1-2, row 1)
	{"c": Vector2(376, 90), "rx": 82.0},  # Shop (3-4, row 1)
	{"c": Vector2(564, 90), "rx": 82.0},  # Brew (5-6, row 1)
	{"c": Vector2(658, 210), "rx": 82.0}, # Depart gate (6-7, row 3)
]
# Pusat tiap NPC (row 2) — bayangan kecil di kaki.
const NPCS := [Vector2(47, 174), Vector2(235, 174), Vector2(423, 174),
	Vector2(611, 174), Vector2(705, 174)]  # Mara / Thom / Dunn / Lena / Bram

var _t := 0.0  # waktu untuk kabut bergerak + obor berkedip


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	# Kabut + obor hanya bergerak saat papan terlihat (layar desa).
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


# Hash deterministik 0..1 dari (ix, iy, salt) — penempatan properti
# stabil antar run, jadi screenshot before/after bisa dibandingkan.
func _hash01(ix: int, iy: int, salt: int) -> float:
	var n := ix * 374761393 + iy * 668265263 + salt * 974634781
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / float(0x7fffffff)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(rx, ry))
	draw_circle(Vector2.ZERO, 1.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Kolam cahaya lembut: lingkaran berlapis, makin ke tengah makin hangat.
func _soft_glow(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, Color(col.r, col.g, col.b, col.a * 0.30))
	draw_circle(c, r * 0.62, Color(col.r, col.g, col.b, col.a * 0.55))
	draw_circle(c, r * 0.34, Color(col.r, col.g, col.b, col.a))


func _draw() -> void:
	var w := size.x if size.x > 0.0 else 752.0
	var h := size.y if size.y > 0.0 else 240.0
	draw_rect(Rect2(0, 0, w, h), COL_GROUND)
	# --- Tanah rumput organik: gumpalan besar, tanpa checker/tile. ---
	for i in range(14):
		var bx := _hash01(i, 1, 11) * w
		var by := _hash01(i, 2, 13) * h
		var br := 34.0 + _hash01(i, 3, 17) * 42.0
		var bc: Color = COL_GRASS_A if i % 3 == 0 else (COL_GRASS_B if i % 3 == 1 else COL_GRASS_C)
		draw_circle(Vector2(bx, by), br, bc)
		draw_circle(Vector2(bx + br * 0.5, by + br * 0.25), br * 0.6, bc)
		draw_circle(Vector2(bx - br * 0.45, by + br * 0.3), br * 0.55, bc)
	# --- Jalan tanah: jalur utama (baris bawah) + gang vertikal (kol 3). --
	# Rangkaian lingkaran yang tumpang tindih = tepi organik, bukan rect.
	var road_y := (ROWS - 1) * TILE.y + TILE.y * 0.5  # 210
	var x := 0.0
	while x <= w:
		var wob := (_hash01(int(x), 7, 21) - 0.5) * 10.0
		draw_circle(Vector2(x, road_y + wob), 30.0, COL_PATH)
		x += 22.0
	x = 11.0
	while x <= w:
		var wob2 := (_hash01(int(x), 9, 23) - 0.5) * 8.0
		draw_circle(Vector2(x, road_y + wob2), 20.0, COL_PATH_IN)
		x += 26.0
	var lane_x := 3.5 * TILE.x  # 329
	var y := 0.0
	while y <= road_y:
		var wob3 := (_hash01(5, int(y), 29) - 0.5) * 8.0
		draw_circle(Vector2(lane_x + wob3, y), 26.0, COL_PATH)
		y += 20.0
	y = 10.0
	while y <= road_y:
		var wob4 := (_hash01(6, int(y), 31) - 0.5) * 6.0
		draw_circle(Vector2(lane_x + wob4, y), 17.0, COL_PATH_IN)
		y += 24.0
	# Tanah aus di depan tiap pintu bangunan (bukan di jalan utama).
	for b in BUILDINGS:
		var bc2: Vector2 = b["c"]
		# Hanya apron untuk bangunan yang stand-nya bukan di jalan/gang.
		if bc2.y < 120.0 and absf(bc2.x - lane_x) > 100.0:
			_ellipse(Vector2(bc2.x, bc2.y + 52.0), 40.0, 13.0, COL_PATH)
			_ellipse(Vector2(bc2.x, bc2.y + 52.0), 28.0, 8.0, COL_PATH_IN)
	# Batu-batu kecil di jalan (speckle deterministik).
	for i in range(70):
		var px := _hash01(i, 4, 37) * w
		var py := road_y - 24.0 + _hash01(i, 5, 41) * 48.0
		# Hanya di atas jalan utama / gang, bukan di rumput.
		var on_lane := absf(px - lane_x) < 24.0 and py < road_y
		if py > road_y - 30.0 or on_lane:
			draw_rect(Rect2(px, py, 3, 2),
				COL_COBBLE_L if i % 3 == 0 else COL_COBBLE_D)
	# Rumpun rumput + bunga kecil di luar jalan.
	for i in range(46):
		var gx := _hash01(i, 8, 43) * w
		var gy := _hash01(i, 9, 47) * h
		var on_road := gy > road_y - 30.0 or absf(gx - lane_x) < 28.0
		if on_road:
			continue
		draw_rect(Rect2(gx, gy, 2, 4), COL_TUFT)
		if i % 7 == 0:
			draw_rect(Rect2(gx + 3, gy - 2, 2, 2), Color(0.85, 0.80, 0.60, 0.8))
	# --- Karpet merah usang di sepanjang jalan bawah (runner utuh). ---
	var carpet := Rect2(6, road_y - 14, w - 12, 28)
	draw_rect(carpet, COL_CARPET)
	draw_circle(Vector2(carpet.position.x, road_y), 14, COL_CARPET)
	draw_circle(Vector2(carpet.end.x, road_y), 14, COL_CARPET)
	# Tepi aus: titik-titik gelap di sepanjang tepi atas/bawah karpet.
	for i in range(40):
		var fx := 8.0 + _hash01(i, 10, 53) * (w - 16.0)
		draw_rect(Rect2(fx, carpet.position.y, 3, 2), COL_CARPET_D)
		draw_rect(Rect2(fx + 5, carpet.end.y - 2, 3, 2), COL_CARPET_D)
	# --- Bayangan tanah di bawah tiap objek (menambatkan sprite). ---
	for b in BUILDINGS:
		var bc3: Vector2 = b["c"]
		_ellipse(Vector2(bc3.x, bc3.y + 24.0), float(b["rx"]) * 0.85, 7.0, COL_SHADOW)
	for n in NPCS:
		_ellipse(n, 16.0, 5.0, COL_SHADOW)
	# --- Kolam cahaya hangat dari bangunan (bukan outline). ---
	# Polish round: alpha 0.16 -> 0.22 (lihat atas).
	for b in BUILDINGS:
		var bc4: Vector2 = b["c"]
		_soft_glow(bc4, 52.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.22))
	# --- Pohon di dua celah atas (tile kosong 2,0 dan 5,0). ---
	for tx in [2.5 * TILE.x, 5.5 * TILE.x]:
		var tc := Vector2(tx, 30)
		_ellipse(Vector2(tx, 54), 26.0, 7.0, COL_SHADOW)
		draw_rect(Rect2(tx - 3, 30, 6, 22), COL_WOOD_D)  # batang
		draw_circle(Vector2(tx, 20), 16, COL_TREE)       # kanopi
		draw_circle(Vector2(tx - 12, 27), 11, COL_TREE)
		draw_circle(Vector2(tx + 12, 27), 11, COL_TREE)
		draw_circle(Vector2(tx - 6, 11), 10, COL_TREE)
		draw_circle(Vector2(tx + 7, 12), 9, COL_TREE)
		draw_circle(Vector2(tx - 5, 16), 5, COL_TREE_L)
		draw_circle(Vector2(tx + 8, 22), 4, COL_TREE_L)
		# Pagar pendek di sisi pohon (dua segmen, kayu gelap).
		for side in [-1.0, 1.0]:
			var fx0: float = tx + side * 34.0
			draw_rect(Rect2(minf(fx0, fx0 + side * 26.0), 46, 26, 2), COL_WOOD_D)
			draw_rect(Rect2(minf(fx0, fx0 + side * 26.0), 53, 26, 2), COL_WOOD_D)
			draw_rect(Rect2(fx0 - 1, 44, 3, 13), COL_WOOD)
			draw_rect(Rect2(fx0 + side * 26.0 - 1, 44, 3, 13), COL_WOOD)
	# --- Meja + bangku kayu + lilin di tile kosong (7,1) + tong. ---
	var mtx := 7 * TILE.x
	var mty := 1 * TILE.y
	draw_rect(Rect2(mtx + 14, mty + 4, 66, 8), COL_WOOD_D)   # bangku atas
	draw_rect(Rect2(mtx + 18, mty + 14, 58, 24), COL_WOOD)  # meja
	draw_rect(Rect2(mtx + 18, mty + 14, 58, 4), COL_WOOD_D)
	draw_rect(Rect2(mtx + 14, mty + 40, 66, 8), COL_WOOD_D)  # bangku bawah
	draw_rect(Rect2(mtx + 44, mty + 20, 4, 4), COL_GOLD)     # lilin
	# Tong kayu di sudut bawah tile yang sama.
	draw_circle(Vector2(mtx + 84, mty + 48), 8, COL_WOOD)
	draw_rect(Rect2(mtx + 76, mty + 45, 16, 2), COL_WOOD_D)
	draw_rect(Rect2(mtx + 76, mty + 50, 16, 2), COL_WOOD_D)
	# --- Obor di tepi jalan (kiri + dekat gerbang), api berkedip. ---
	for torch_x in [10.0, w - 10.0]:
		var flame_h := 7.0 + _hash01(int(_t * 8.0), 5, 3) * 4.0
		var flame_c := Vector2(torch_x, road_y - 16.0)
		# Polish round: 0.14 -> 0.18 / 0.10 -> 0.13 (lihat atas).
		_soft_glow(flame_c, 30.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.18))
		_soft_glow(flame_c, 16.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.13))
		draw_rect(Rect2(torch_x - 1.5, road_y - 12, 3, 20), COL_WOOD_D)  # tiang
		draw_circle(Vector2(torch_x, road_y - 16.0 - flame_h * 0.3), 4.0 + flame_h * 0.25, Color(0.85, 0.55, 0.15, 0.9))
		draw_circle(Vector2(torch_x, road_y - 15.0), 2.5, Color(0.95, 0.80, 0.35, 0.95))
		if _hash01(int(_t * 8.0), 6, 5) > 0.6:
			draw_rect(Rect2(torch_x + 2, road_y - 26, 2, 2), COL_GOLD)  # bara naik
	# --- Kabut tipis yang bergerak pelan + vignette sudut. ---
	for i in range(3):
		var fx := 200.0 + i * 180.0 + sin(_t * 0.10 + float(i) * 2.0) * 30.0
		var fy := 70.0 + float(i) * 70.0 + cos(_t * 0.07 + float(i) * 1.7) * 6.0
		_ellipse(Vector2(fx, fy), 150.0, 26.0, COL_FOG)
	_ellipse(Vector2(0, 0), 190.0, 90.0, COL_VIGNETTE)
	_ellipse(Vector2(w, 0), 190.0, 90.0, COL_VIGNETTE)
	_ellipse(Vector2(0, h), 190.0, 90.0, COL_VIGNETTE)
	_ellipse(Vector2(w, h), 190.0, 90.0, COL_VIGNETTE)
