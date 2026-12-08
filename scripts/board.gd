# BoardView — menggambar papan dungeon (grid, dinding, unit, kabut).
# Semua visual digambar dari kode (tanpa aset eksternal): bentuk dasar +
# huruf, di atas latar gelap ala LOTM dengan kabut abu-abu tipis.
# Layout landscape 1280x720 — konstanta (BOARD_ORIGIN / TILE /
# GRID_W / GRID_H) dibaca dari main.gd, dan semua ukuran gambar
# (radius unit, HP bar, teks, flash, popup) diskalakan ke TILE,
# jadi board mengikuti layout otomatis. Logika gambar lain tidak
# berubah dari prototipe.
class_name BoardView
extends Node2D

var game: Node2D  # referensi ke Main (main.gd)
var time := 0.0

# Fase 3: sprite pixel-art (§3 desain). Dimuat di _ready HANYA kalau
# filenya ada — sprite hilang = placeholder code-drawn, TIDAK PERNAH crash.
var sprites: Dictionary = {}
# Status Effects Langkah 1 (api): ikon pip burn di atas HP bar musuh.
# sprites/icons/status_burn.png (file 12x12, api oranye redup, digambar
# 16x16 sejak polish round); bila hilang, fallback code-drawn (dua
# lingkaran api). Muat sekali di _ready.
var _burn_icon: Texture2D = null
# Fase 3 (Klein 2026-12-07): folder override sprite custom — file di sini
# (struktur sama seperti res://sprites/, mis. custom/player/seer_idle.png)
# MENANG atas sprite generate, tanpa edit kode. Lihat resolve_sprite_path.
const CUSTOM_DIR := "res://sprites/custom/"
const CHAR_SIZE := Vector2i(20, 28)  # karakter/NPC: kanvas spek §3.3
const TILE_SIZE := Vector2i(20, 20)  # tile/prop: kanvas spek §3.3
const TILE_KEYS := ["floor_a", "floor_b", "wall", "torch_1", "torch_2",
	"flame_1", "flame_2", "water_1", "water_2"]


# Path custom untuk sebuah path sprite generate (struktur dicerminkan).
static func custom_path_for(generated_path: String) -> String:
	return CUSTOM_DIR + generated_path.trim_prefix("res://sprites/")


# Urutan pemuatan per sprite (§3.8 + override Klein):
#   (a) file custom di res://sprites/custom/ bila ada DAN valid
#       (termuat sebagai image + ukuran == kanvas spek) -> pakai itu;
#   (b) kalau tidak ada / tidak valid -> sprite generate res://sprites/;
#   (c) kalau itu pun tidak ada -> null (caller fallback code-drawn).
# File custom dibaca langsung lewat Image.load_from_file (bukan
# ResourceLoader) supaya file baru di folder custom langsung terbaca
# tanpa perlu re-import Godot. File custom yang ditolak hanya menulis
# warning ke log — tidak pernah crash.
static func load_sprite(generated_path: String, expected_size: Vector2i) -> Texture2D:
	var custom := custom_path_for(generated_path)
	if FileAccess.file_exists(custom):
		var cimg := Image.load_from_file(custom)
		if cimg != null and cimg.get_width() == expected_size.x and cimg.get_height() == expected_size.y:
			return ImageTexture.create_from_image(cimg)
		push_warning("BoardView: custom sprite rejected (must be %dx%d PNG, transparent background): %s" % [expected_size.x, expected_size.y, custom])
	if ResourceLoader.exists(generated_path):
		var gtex := load(generated_path) as Texture2D
		if gtex != null:
			return gtex
	return null


# Ukuran kanvas spek untuk sebuah key sprite (tile 20x20, karakter 20x28).
static func expected_size_for(key: String) -> Vector2i:
	return TILE_SIZE if key in TILE_KEYS else CHAR_SIZE
const SPRITE_PATHS := {
	"player_seer": "res://sprites/player/seer_idle.png",
	"player_seer_walk_1": "res://sprites/player/seer_walk_1.png",
	"player_seer_walk_2": "res://sprites/player/seer_walk_2.png",
	"player_clown": "res://sprites/player/clown_idle.png",
	"player_clown_walk_1": "res://sprites/player/clown_walk_1.png",
	"player_clown_walk_2": "res://sprites/player/clown_walk_2.png",
	"player_magician": "res://sprites/player/magician_idle.png",
	"player_magician_walk_1": "res://sprites/player/magician_walk_1.png",
	"player_magician_walk_2": "res://sprites/player/magician_walk_2.png",
	# Ronde A — Human Start: pemain manusia biasa (Sequence 10).
	"player_human": "res://sprites/player/human_idle.png",
	"player_human_walk_1": "res://sprites/player/human_walk_1.png",
	"brigand": "res://sprites/enemy/brigand_idle.png",
	"brigand_walk_1": "res://sprites/enemy/brigand_walk_1.png",
	"brigand_walk_2": "res://sprites/enemy/brigand_walk_2.png",
	"wraith": "res://sprites/enemy/wraith_idle.png",
	"wraith_hover_1": "res://sprites/enemy/wraith_hover_1.png",
	"rogue_seer": "res://sprites/enemy/rogue_seer_idle.png",
	"rogue_seer_walk_1": "res://sprites/enemy/rogue_seer_walk_1.png",
	"rogue_seer_walk_2": "res://sprites/enemy/rogue_seer_walk_2.png",
	"rogue_clown": "res://sprites/enemy/rogue_clown_idle.png",
	"rogue_clown_walk_1": "res://sprites/enemy/rogue_clown_walk_1.png",
	"rogue_clown_walk_2": "res://sprites/enemy/rogue_clown_walk_2.png",
	"rogue_magician": "res://sprites/enemy/rogue_magician_idle.png",
	"rogue_magician_walk_1": "res://sprites/enemy/rogue_magician_walk_1.png",
	"rogue_magician_walk_2": "res://sprites/enemy/rogue_magician_walk_2.png",
	"wounded_clown": "res://sprites/enemy/wounded_clown_idle.png",
	"wounded_clown_walk_1": "res://sprites/enemy/wounded_clown_walk_1.png",
	"wounded_clown_walk_2": "res://sprites/enemy/wounded_clown_walk_2.png",
	"dying_magician": "res://sprites/enemy/dying_magician_idle.png",
	"dying_magician_walk_1": "res://sprites/enemy/dying_magician_walk_1.png",
	"dying_magician_walk_2": "res://sprites/enemy/dying_magician_walk_2.png",
	"lavos_squid": "res://sprites/enemy/lavos_squid_idle.png",
	"lavos_squid_swim_1": "res://sprites/enemy/lavos_squid_swim_1.png",
	"sewer_rat": "res://sprites/enemy/sewer_rat_idle.png",
	"sewer_rat_walk_1": "res://sprites/enemy/sewer_rat_walk_1.png",
	"sewer_rat_walk_2": "res://sprites/enemy/sewer_rat_walk_2.png",
	"stone_guardian": "res://sprites/enemy/stone_guardian_idle.png",
	"stone_guardian_walk_1": "res://sprites/enemy/stone_guardian_walk_1.png",
	# Ronde C: 3 musuh baru (DESIGN §4.2) — idle saja (board fallback ke
	# idle + bob bila walk_1 tidak ada, seperti wraith/squid/guardian).
	"hornacis_goat": "res://sprites/enemy/hornacis_goat_idle.png",
	"mist_treant": "res://sprites/enemy/mist_treant_idle.png",
	"dark_panther": "res://sprites/enemy/dark_panther_idle.png",
	# Fase 4: The Harvester — 1 idle frame (boss tidak butuh walk cycle).
	"harvester": "res://sprites/enemy/harvester_idle.png",
	"floor_a": "res://sprites/tiles/floor_a.png",
	"floor_b": "res://sprites/tiles/floor_b.png",
	"wall": "res://sprites/tiles/wall.png",
	"torch_1": "res://sprites/tiles/torch_1.png",
	"torch_2": "res://sprites/tiles/torch_2.png",
	"flame_1": "res://sprites/tiles/flame_1.png",
	"flame_2": "res://sprites/tiles/flame_2.png",
	"water_1": "res://sprites/tiles/water_1.png",
	"water_2": "res://sprites/tiles/water_2.png",
}
const ENEMY_SPRITE_KEYS := {
	"brigand": "brigand", "wraith": "wraith",
	"beyonder_liar": "rogue_seer", "beyonder_liar_s8": "rogue_clown",
	"beyonder_liar_s7": "rogue_magician", "beyonder_clown": "wounded_clown",
	"beyonder_magician": "dying_magician", "lavos_squid": "lavos_squid",
	"rat": "sewer_rat", "stone_guardian": "stone_guardian",
	"harvester": "harvester",
	# Ronde C: 3 musuh baru.
	"hornacis_goat": "hornacis_goat", "mist_treant": "mist_treant",
	"dark_panther": "dark_panther",
}


func _ready() -> void:
	# #1 failure mode sprite blur: NEAREST di node Board (dan di setiap
	# TextureRect yang menampilkan sprite — lihat main.gd).
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://sprites/icons/status_burn.png"):
		_burn_icon = load("res://sprites/icons/status_burn.png") as Texture2D
	reload_sprites()


# Sprite pemain per Sequence — Ronde A: Sequence 10 = manusia biasa.
static func player_sprite_key(seq: int) -> String:
	if seq == 10:
		return "player_human"
	if seq == 9:
		return "player_seer"
	if seq == 8:
		return "player_clown"
	return "player_magician"


# Ikon senjata di tangan (Ronde A): cache kecil — ikon 32x32 dari
# GameData.WEAPONS, digambar 18x18 di samping token pemain.
var _weapon_icon_cache: Dictionary = {}


func _weapon_icon_tex(wid: String) -> Texture2D:
	if wid == "" or not GameData.WEAPONS.has(wid):
		return null
	if _weapon_icon_cache.has(wid):
		return _weapon_icon_cache[wid]
	var tex := load_sprite(str((GameData.WEAPONS[wid] as Dictionary).get("icon", "")), Vector2i(32, 32))
	if tex != null:
		_weapon_icon_cache[wid] = tex
	return tex


# Muat (ulang) semua sprite: custom menang atas generate (§3.8 + override).
# Dipakai _ready dan autotest-sprites (setelah menulis file custom uji).
func reload_sprites() -> void:
	sprites.clear()
	# Ronde Sprite Stack: tekstur stack di-cache per tekstur — reload
	# (mis. override custom baru) harus membuang cache basi.
	SpriteStack.clear_cache()
	for key in SPRITE_PATHS.keys():
		var path: String = SPRITE_PATHS[key]
		var tex := load_sprite(path, expected_size_for(key))
		if tex != null:
			sprites[key] = tex


# Sprite untuk key itu (atau null -> fallback code-drawn). Walk frame:
# frame 1 = *_walk_1 kalau ada, kalau tidak ada -> idle + 1 px code bob.
func _sprite_for(key: String, walk_frame: int = 0) -> Texture2D:
	if walk_frame == 1:
		var wk := key + "_walk_1"
		if sprites.has(wk):
			return sprites[wk]
	if sprites.has(key):
		return sprites[key]
	return null


# Gambar sprite karakter 20x28 -> 60x84 px, kaki di baris bawah tile
# (kepala menumpang tile di atas — benar untuk top-down). flip_x untuk
# facing kiri. modulate untuk alpha (ilusi 0.45). bob_px = 1 px code bob.
# stretch (game-feel): skala dari KAKI (pivot tengah-bawah) — dash
# (lebar ~1.6x) dan squash saat kena hit. Default ONE = gambar sama
# persis seperti sebelumnya (rect dihitung dari kaki, bukan dari tengah).
# Ronde Sprite Stack (8 Des 2026): tekstur digambar sebagai STACK
# (SpriteStack: 20x28 -> 20x40, 7 pita) ke rect kaki-anchor 60x120 —
# kaki TETAP di y=0 (tile yang sama), figur menjulang 3D ke atas.
# Bayangan elips halus di bawah kaki menambatkan figur ke tanah.
func _draw_character_sprite(center: Vector2, tex: Texture2D, flip_x: bool, modulate: Color, bob_px: float = 0.0, stretch: Vector2 = Vector2.ONE) -> void:
	var feet := center + Vector2(0, 30 + bob_px)
	draw_set_transform(feet + Vector2(0, 2), 0.0, Vector2(22, 6))
	draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var stex: Texture2D = SpriteStack.stack_texture(tex)
	var sc := Vector2(stretch.x * (-1.0 if flip_x else 1.0), stretch.y)
	draw_set_transform(feet, 0.0, sc)
	var sh := float(SpriteStack.STACKED_H * 3)
	draw_texture_rect(stex, Rect2(Vector2(-30, -sh), Vector2(60, sh)), false, modulate, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Lapisan visual Fase 2 ("juice") — murni kosmetik, tidak menyentuh logika.
var popups: Array = []       # {pos: Vector2, text: String, color: Color, t: float, ttl: float}
var flashes: Dictionary = {} # tile Vector2i -> {color: Color, t: float}
var particles: Array = []    # {pos: Vector2, vel: Vector2, t: float, ttl: float, col: Color, size: float, grav: float}
const FLASH_TTL := 0.25
const PARTICLE_CAP := 100
# Game-feel: kilat putih + squash saat unit kena hit (dipicu _fx_hit di
# main.gd — melee, proyektil, dan serangan musuh ke pemain). tile ->
# {t: float, ttl: float}; ttl disimpan per entri supaya fx_slowmo
# (screenshot 2.5x) ikut memperlambatnya.
var unit_flashes: Dictionary = {}
var unit_squash: Dictionary = {}
const UNIT_FLASH_TTL := 0.08  # referensi: 3 frame @60fps (~0.05 dtk); 0.08 supaya terbaca di turn-based
const UNIT_SQUASH_TTL := 0.15

# --- Combat FX: proyektil + tebasan (Tugas 2, 7 Des 2026) ------------------
# Murni visual: damage sudah diterapkan main.gd SEBELUM efek diterbangkan
# (projectile/slash tidak pernah mengubah angka, giliran, atau state).
# Satu jenis per serangan — Air Bullet = pusaran udara pucat, Paper
# Dagger = belati kertas putih berputar, Flame Controlling = bola api;
# tebasan melee = busur baja + jejak merah (feel reel Bullet Hell
# Zombies, diterjemahkan ke grid turn-based: busur diam di tile target
# + angka damage melayang yang sudah ada). Musuh tidak punya serangan
# jarak jauh (semua melee, lihat _enemy_act) — jadi tidak ada proyektil
# musuh; tebasan musuh dibedakan per tipe lewat warna busur.
var projectiles: Array = []  # {from: Vector2, to: Vector2, to_tile, t, dur, kind, trail_t}
var slashes: Array = []      # {tile: Vector2i, t, ttl, col, dir}
var projectiles_resolved := 0  # test hook: projectile yang sampai target
var slashes_spawned := 0       # test hook: tebasan yang dibuat
var last_slash_kind := ""      # test hook: jenis tebasan terakhir
var fx_slowmo := false  # test hook: screenshot memperlambat efek 2.5x
var _ember_timer := 0.0  # bara naik dari api/obor hidup
const PROJECTILE_DUR := {"air_bullet": 0.28, "paper_dagger": 0.32, "fireball": 0.36}
const SLASH_TTL := 0.30
const SLASH_COLORS := {
	"player": Color(0.92, 0.93, 0.97),          # baja pucat (tebasan pemain)
	"brigand": Color(0.92, 0.93, 0.97),         # pedang brigand
	"wraith": Color(0.62, 0.78, 0.66),          # cakar spektral hijau pucat
	"beyonder_liar": Color(0.62, 0.38, 0.90),   # ungu Beyonder (rogue S9)
	"beyonder_liar_s8": Color(0.62, 0.38, 0.90),
	"beyonder_liar_s7": Color(0.62, 0.38, 0.90),
	"beyonder_clown": Color(0.85, 0.45, 0.15),  # oranye gosong (Clown terluka)
	"beyonder_magician": Color(0.25, 0.45, 0.85),  # biru tua (Magician sekarat)
	"lavos_squid": Color(0.25, 0.75, 0.80),     # tentakel teal
	"rat": Color(0.65, 0.48, 0.30),             # gigitan cokelat
	"stone_guardian": Color(0.70, 0.70, 0.75),  # hantaman batu abu-abu
	"harvester": Color(0.30, 0.50, 0.30),       # sabit hijau panen (Harvest Priest)
	"hornacis_goat": Color(0.75, 0.55, 0.30),   # tandukan cokelat
	"mist_treant": Color(0.45, 0.60, 0.35),     # akar hijau zaitun
	"dark_panther": Color(0.35, 0.30, 0.45),    # cakar ungu gelap
}


func _process(delta: float) -> void:
	time += delta
	_update_popups(delta)
	_update_flashes(delta)
	_update_particles(delta)
	_update_unit_fx(delta)
	_update_projectiles(delta)
	_update_slashes(delta)
	_update_fire_embers(delta)
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	_draw_floor_and_walls()
	_draw_water()
	_draw_light_pools()
	_draw_move_preview()
	_draw_walk_path()
	_draw_torches()
	_draw_flames()
	_draw_rose_tiles()
	_draw_ink_clouds()
	_draw_telegraph_tiles()
	_draw_illusion()
	_draw_hover()
	_draw_targeting()
	_draw_battle_ghosts()
	_draw_units()
	_draw_hallucination()
	_draw_fog()
	_draw_projectiles()
	_draw_slashes()
	_draw_particles()
	_draw_popups()


# Fase 3: air selokan — sprite water_1/2 (shimmer 2-frame) atau teal
# transparan + shimmer kode. Digambar setelah lantai, sebelum unit
# (unit berdiri DI DALAM air, bukan di bawahnya).
func _draw_water() -> void:
	if game.water.is_empty():
		return
	var frame := int(time * 2.0) % 2
	var tex: Texture2D = _sprite_for("water_2" if frame == 1 else "water_1")
	for t in game.water.keys():
		var full := Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE, Vector2(game.TILE, game.TILE))
		if tex != null:
			draw_texture_rect(tex, full, false, Color(1, 1, 1, 0.85), false)
		else:
			var shimmer := 0.05 * sin(time * 2.0 + float(t.x + t.y))
			draw_rect(full, Color(0.15, 0.45, 0.55, 0.55 + shimmer))


func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE + Vector2(1, 1),
		Vector2(game.TILE - 2, game.TILE - 2))


func _tile_center(t: Vector2i) -> Vector2:
	return game.BOARD_ORIGIN + Vector2(t) * game.TILE + Vector2(game.TILE, game.TILE) * 0.5


func _draw_floor_and_walls() -> void:
	var floor_a: Texture2D = _sprite_for("floor_a")
	var floor_b: Texture2D = _sprite_for("floor_b")
	var wall_tex: Texture2D = _sprite_for("wall")
	# Fase 4: the ruins beneath Backlund are the darkest place in the
	# game — a dark purple-gray floor tint (board.gd draws the floor
	# per-type; the tint only dims, never replaces, the floor art).
	var floor_tint := Color.WHITE
	var floor_shade := 0.0
	if str(game.get("dungeon_type")) == "backlund_ruins":
		floor_tint = Color(0.62, 0.56, 0.74)
		floor_shade = -0.03
	for x in range(game.GRID_W):
		for y in range(game.GRID_H):
			var t := Vector2i(x, y)
			var r := _tile_rect(t)
			var full := Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE, Vector2(game.TILE, game.TILE))
			if game.is_wall(t):
				if wall_tex != null:
					draw_texture_rect(wall_tex, full, false, Color.WHITE, false)
				else:
					draw_rect(r, Color(0.23, 0.23, 0.30))
					# Tepi atas dinding sedikit lebih terang (kesan batu).
					draw_line(r.position, r.position + Vector2(r.size.x, 0),
						Color(0.35, 0.35, 0.45), 2.0)
			else:
				var tex: Texture2D = floor_a if (x + y) % 2 == 0 else floor_b
				if tex != null:
					draw_texture_rect(tex, full, false, floor_tint, false)
				else:
					var shade := 0.11 if (x + y) % 2 == 0 else 0.095
					draw_rect(r, Color(shade + floor_shade, shade + floor_shade, shade + 0.03 + floor_shade))


# Movement preview (chess-like foreshadow): Ronde UI (ref 01) — WHITE
# outline + faint white fill on every tile the player can reach this
# turn (from main.gd). Was green fill + green border; white = "bisa
# jalan", red = "bisa serang" (hover/targeting), satu bahasa visual.
func _draw_move_preview() -> void:
	if game.phase != "player" or not game.move_preview_on:
		return
	var font := ThemeDB.fallback_font
	var size := int(game.TILE * 0.35)
	for t in game.move_preview.keys():
		var r := _tile_rect(t)
		# Fase 3: tile air = wading — tint biru + marker "~" di nomor langkah.
		if game.is_water(t):
			draw_rect(r, Color(0.15, 0.45, 0.65, 0.35))
			draw_rect(r, Color(0.35, 0.65, 0.9), false, 2.0)
			_draw_centered_text(font, _tile_center(t) + Vector2(0, game.TILE * 0.12),
				"~" + str(int(game.move_preview[t])), size, Color(0.75, 0.9, 1.0))
			continue
		draw_rect(r, Color(0.95, 0.95, 0.95, 0.10))
		draw_rect(r, Color(0.95, 0.95, 0.95), false, 2.0)
		_draw_centered_text(font, _tile_center(t) + Vector2(0, game.TILE * 0.12),
			str(int(game.move_preview[t])), size, Color(0.95, 0.95, 0.95))


# Walk-path highlight (Ronde UI, Klein 8 Des 01:51 — "recognize" tujuan):
# saat pemain mengetuk tile lalu berjalan, jalur yang ditempuh digambar
# dengan outline putih (tujuan akhir outline emas) — feedback instan
# bahwa tap dikenali, lalu token berjalan menyusuri jalur itu.
func _draw_walk_path() -> void:
	if game.battle_walk_path_show.is_empty():
		return
	for i in range(game.battle_walk_path_show.size()):
		var t: Vector2i = game.battle_walk_path_show[i]
		var r := _tile_rect(t)
		if i == game.battle_walk_path_show.size() - 1:
			draw_rect(r, Color(0.79, 0.64, 0.15, 0.12))
			draw_rect(r, Color(0.79, 0.64, 0.15), false, 3.0)
		else:
			draw_rect(r, Color(0.95, 0.95, 0.95, 0.10))
			draw_rect(r, Color(0.95, 0.95, 0.95), false, 2.0)


# Warm light pools (Ronde UI, ref Stoneshard — cahaya hangat halus,
# bukan neon): kolam cahaya emas redup di bawah tiap obor + di bawah
# pemain, digambar di atas lantai sebelum unit — memberi kesan bloom
# lembut tanpa shader. Alpha rendah (0.06-0.10) supaya lantai tetap gelap.
func _draw_light_pools() -> void:
	for t in game.torches:
		var c := _tile_center(t)
		var flick := 1.0 + 0.08 * sin(time * 6.0 + float(t.x * 7 + t.y * 3))
		draw_circle(c + Vector2(0, game.TILE * 0.1), game.TILE * 1.15 * flick,
			Color(0.95, 0.75, 0.35, 0.10))
		draw_circle(c + Vector2(0, game.TILE * 0.1), game.TILE * 0.7 * flick,
			Color(0.98, 0.85, 0.5, 0.08))
	var pc := _tile_center(game.player["pos"])
	if game.battle_walk_active:
		pc = game.battle_walk_render_center
	draw_circle(pc + Vector2(0, game.TILE * 0.1), game.TILE * 0.95,
		Color(0.95, 0.8, 0.45, 0.06))


func _draw_hover() -> void:
	if game.phase != "player":
		return
	var t: Vector2i = game.hover_tile
	if t.x < 0 or game.is_wall(t):
		return
	var r := _tile_rect(t)
	var col := Color(0.5, 0.5, 0.55)
	var e = game.enemy_at(t)
	if e != null:
		# Ref 01: musuh dalam jangkauan senjata = outline MERAH (serang);
		# di luar jangkauan = abu-abu netral.
		col = Color(0.9, 0.25, 0.2) if game.chebyshev(game.player["pos"], t) <= game._weapon_range() else Color(0.5, 0.5, 0.55)
	elif game.adjacent(game.player["pos"], t):
		# Ref 01: tile gerak = outline PUTIH (was hijau).
		col = Color(0.95, 0.95, 0.95)
	draw_rect(r, col, false, 2.0)


# Battle walk ghosts — RETIRED di Ronde UI (Klein 8 Des 01:51): jalan
# kaki menggantikan dash, jadi tidak ada lagi afterimage emas. Array
# game.battle_walk_ghosts tidak pernah diisi lagi; fungsi ini tinggal
# sebagai no-op (dipanggil _draw(), array selalu kosong).
func _draw_battle_ghosts() -> void:
	if game.battle_walk_ghosts.is_empty():
		return
	var seq := int(game.player.get("sequence", 9))
	var pkey := BoardView.player_sprite_key(seq)
	var tex: Texture2D = _sprite_for(pkey, 1)
	if tex == null:
		return
	for g in game.battle_walk_ghosts:
		var a := clampf(float(g["life"]) / 0.28, 0.0, 0.8)
		draw_circle(g["center"] + Vector2(0, game.TILE * 0.28),
			game.TILE * 0.34, Color(0.788, 0.635, 0.153, 0.22 * a))
		_draw_character_sprite(g["center"], tex, game.player_facing < 0,
			Color(1.0, 0.88, 0.45, a))


func _draw_units() -> void:
	var font := ThemeDB.fallback_font
	var r: float = game.TILE * 0.36  # unit circle radius, scaled to TILE
	var letter_size := int(game.TILE * 0.36)
	var letter_dy: float = game.TILE * 0.125
	var hp_dy: float = -game.TILE * 0.47
	# Ronde Sprite Stack: IDLE = SATU FRAME STATIS untuk SEMUA unit.
	# Dulu musuh diam memakai jam global (walk_frame) — token
	# "kedip-kedip" padahal diam; sekarang frame 0 saat diam (pemain
	# sudah statis sejak Ronde UI, board.gd ~481-488). Frame 1 hanya
	# saat benar-benar berjalan (enemy_walk_frame, ikut jarak).
	# Y-sort (§3.7): semua unit diurutkan per tile Y — baris bawah
	# menumpang baris atas (kaki-overlap benar untuk top-down).
	var units: Array = []
	units.append({"pos": game.player["pos"], "is_player": true, "e": null})
	for e in game.enemies:
		units.append({"pos": e["pos"], "is_player": false, "e": e})
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["pos"].y) < int(b["pos"].y))
	for u in units:
		var pos: Vector2i = u["pos"]
		var c: Vector2 = _tile_center(pos)
		if bool(u["is_player"]):
			# Battle walk (Ronde UI): selama animasi gerak, token
			# digambar di posisi RENDER (interpolasi pixel), bukan di
			# tile logika (yang sudah pindah ke tujuan) — + frame jalan
			# dari mesin animasi (bukan dari jam global).
			# Ronde UI (Klein 8 Des 01:51): IDLE = SATU FRAME STATIS.
			# Dulu pwf = walk_frame (idle <-> walk_1 tiap 0.5 dtk) —
			# token "kedip-kedip" padahal diam. Sekarang frame idle (0)
			# kecuali saat benar-benar berjalan; musuh TIDAK diubah
			# (animasi gerak musuh = Ronde E, DESIGN.md §8).
			var pwf := 0
			if game.battle_walk_active:
				c = game.battle_walk_render_center
				pwf = int(game.battle_walk_frame)
			# Pemain: sprite per Sequence (Seer/Clown/Magician) atau
			# lingkaran cahaya bulan + cincin putih + huruf S (fallback).
			var seq := int(game.player.get("sequence", 9))
			var pkey := BoardView.player_sprite_key(seq)
			var ptex: Texture2D = _sprite_for(pkey, pwf)
			var bob := 0.0
			if ptex != null and not sprites.has(pkey + "_walk_1"):
				bob = 1.0 if pwf == 1 else 0.0
			# Game-feel: kilat + squash saat kena hit (dari _fx_hit).
			# (Stretch/freeze dash sudah tidak ada — Ronde UI menghapus
			# dash pemain; _unit_fx hanya memberi kilat/squash hit.)
			var pfx := _unit_fx(pos)
			var pmod: Color = pfx[0]
			var pstretch: Vector2 = pfx[1]
			# Ronde C: pemain Membatu (Tatapan Guardian) = keabu-abuan.
			if int(game.player.get("petrified", 0)) > 0 and pmod == Color.WHITE:
				pmod = Color(0.55, 0.55, 0.62)
			if ptex != null:
				_draw_character_sprite(c, ptex, game.player_facing < 0, pmod, bob, pstretch)
			else:
				var pbody := Color(0.62, 0.72, 0.92)
				if pmod != Color.WHITE:
					pbody = pbody * 2.5
				draw_circle(c, r, pbody)
				draw_arc(c, r, 0, TAU, 32, Color(0.95, 0.95, 1.0), 2.0)
				_draw_centered_text(font, c + Vector2(0, letter_dy), "S", letter_size, Color(0.08, 0.08, 0.14))
			# Ronde A: senjata di tangan — ikon kecil di sisi tangan pemain.
			var wtex := _weapon_icon_tex(str(game.player.get("weapon", "")))
			if wtex != null:
				var hx := 16.0 if game.player_facing >= 0 else -16.0
				draw_texture_rect(wtex, Rect2(c + Vector2(hx - 9, -26), Vector2(18, 18)), false, Color.WHITE, false)
			_draw_hp_bar(c + Vector2(-game.TILE * 0.32, hp_dy), game.player["hp"],
				int(game.player.get("max_hp", game.PLAYER_MAX_HP)))  # Tahap 3: max HP naik tiap Sequence
			# Ronde C: akar melilit di kaki pemain yang terakar.
			if int(game.player.get("rooted", 0)) > 0:
				for k in range(3):
					var a0 := TAU * float(k) / 3.0
					var p0: Vector2 = c + Vector2(cos(a0), sin(a0)) * game.TILE * 0.30
					var p1: Vector2 = c + Vector2(cos(a0 + 0.6), sin(a0 + 0.6)) * game.TILE * 0.38
					draw_line(p0, p1, Color(0.35, 0.25, 0.12), 3.0)
			_draw_flash_at(pos)
			continue
		var e: Dictionary = u["e"]
		var etype := str(e.get("type", ""))
		# Ronde E: musuh yang sedang berjalan digambar di posisi RENDER
		# (interpolasi pixel) + frame jalan — pola yang sama dengan
		# battle walk pemain. Tile logika (pos) sudah di tujuan; musuh
		# yang diam memakai frame 0 (idle statis, Ronde Sprite Stack).
		var ewf := 0
		if game.enemy_walk_active and game.enemy_walk_tile == pos:
			c = game.enemy_walk_render_center
			ewf = int(game.enemy_walk_frame)
		# Ronde C: musuh tersembunyi (§4.2). Wraith = "titik dingin":
		# lingkaran biru pucat berdenyut + kepingan salju code-drawn
		# (3 garis bersilangan) — tanpa sprite, tanpa HP bar. Dark
		# Panther tersembunyi = tidak digambar sama sekali.
		if game._enemy_hidden(e):
			if etype == "wraith":
				var pulse := 0.5 + 0.3 * sin(time * 2.0)
				draw_circle(c, r * 0.8, Color(0.65, 0.80, 0.95, 0.25 * pulse))
				draw_arc(c, r * 0.8, 0, TAU, 32, Color(0.75, 0.87, 1.0, 0.5 * pulse), 2.0)
				for k in range(3):
					var a := PI * float(k) / 3.0
					var d := Vector2(cos(a), sin(a)) * r * 0.5
					draw_line(c - d, c + d, Color(0.85, 0.92, 1.0, 0.8 * pulse), 2.0)
			continue
		var ekey: String = ENEMY_SPRITE_KEYS.get(etype, "")
		var etex: Texture2D = _sprite_for(ekey, ewf) if ekey != "" else null
		var ebob := 0.0
		if etex != null and not sprites.has(ekey + "_walk_1"):
			# Hantu/cumi/penjaga melayang, bukan berjalan: bob 2 px.
			ebob = -2.0 if ewf == 1 and etype in ["wraith", "lavos_squid", "stone_guardian"] else (1.0 if ewf == 1 else 0.0)
		var flip := int(e["pos"].x) > int(game.player["pos"].x)
		# Game-feel: kilat + squash saat kena hit (dari _fx_hit).
		var efx := _unit_fx(pos)
		var emod: Color = efx[0]
		var estretch: Vector2 = efx[1]
		# Ronde C: Magician palsu (Ilusi Rogue Magician) — dengan Spirit
		# Vision ia tampak tembus pandang (yang asli tetap solid).
		if bool(e.get("fake", false)) and game.spirit_buff:
			emod = Color(1, 1, 1, 0.6)
		if etex != null:
			_draw_character_sprite(c, etex, flip, emod, ebob, estretch)
		else:
			var body := Color(0.75, 0.30, 0.20)
			var letter := "B"
			if etype == "wraith":
				body = Color(0.55, 0.68, 0.58)
				letter = "W"
			elif etype == "beyonder_liar":
				body = Color(0.55, 0.30, 0.80)
				letter = "Y"
			elif etype == "beyonder_liar_s8":
				# Rogue Clown: bright orange "Y" — clearly lighter than the
				# Wounded Clown boss (dark burnt orange "C") below.
				body = Color(1.0, 0.62, 0.15)
				letter = "Y"
			elif etype == "beyonder_liar_s7":
				# Rogue Magician: bright sky blue "Y" — clearly lighter than
				# the Dying Magician boss (dark navy "M") below.
				body = Color(0.45, 0.75, 1.0)
				letter = "Y"
			elif etype == "beyonder_clown":
				body = Color(0.55, 0.28, 0.12)
				letter = "C"
			elif etype == "beyonder_magician":
				body = Color(0.15, 0.30, 0.55)
				letter = "M"
			elif etype == "lavos_squid":
				body = Color(0.15, 0.60, 0.65)
				letter = "Q"
			elif etype == "rat":
				body = Color(0.55, 0.38, 0.22)
				letter = "R"
			elif etype == "stone_guardian":
				body = Color(0.5, 0.5, 0.55)
				letter = "G"
			elif etype == "harvester":
				# Ronde D: Harvest Priest — hijau panen, huruf "P".
				# (Sprite asli: jubah hijau-emas + sabit hitam.)
				body = Color(0.32, 0.48, 0.30)
				letter = "P"
			elif etype == "hornacis_goat":
				body = Color(0.55, 0.40, 0.25)
				letter = "K"
			elif etype == "mist_treant":
				body = Color(0.35, 0.45, 0.25)
				letter = "T"
			elif etype == "dark_panther":
				body = Color(0.15, 0.12, 0.20)
				letter = "P"
			if emod != Color.WHITE:
				body = body * 2.5
			draw_circle(c, r, body)
			draw_arc(c, r, 0, TAU, 32, Color(0.15, 0.08, 0.08), 2.0)
			_draw_centered_text(font, c + Vector2(0, letter_dy), letter, letter_size, Color(0.95, 0.95, 0.95))
		_draw_hp_bar(c + Vector2(-game.TILE * 0.32, hp_dy), e["hp"], e["max_hp"])
		_draw_status_pips(c, e, hp_dy)
		# Ronde C: telegraph "!" kuning berdenyut di atas kepala musuh
		# (§5.1) + Magician palsu ditandai "?" bila Spirit Vision aktif.
		var tel_e: Dictionary = e.get("telegraph", {})
		if not tel_e.is_empty():
			var pulse_e := 0.7 + 0.3 * sin(time * 6.0)
			_draw_centered_text(font, c + Vector2(0, hp_dy - 22.0), "!", int(game.TILE * 0.5), Color(1.0, 0.85, 0.2, pulse_e))
		if bool(e.get("fake", false)) and game.spirit_buff:
			_draw_centered_text(font, c + Vector2(0, hp_dy - 22.0), "?", int(game.TILE * 0.4), Color(0.95, 0.8, 0.3))
		_draw_flash_at(pos)
		# Spirit Vision aktif: cincin emas di semua musuh.
		if game.spirit_buff:
			draw_arc(c, game.TILE * 0.39, 0, TAU, 32, Color(0.95, 0.8, 0.3), 2.5)
		# Intuisi Bahaya: cincin MERAH di musuh yang akan menyerang.
		if game.danger_tiles.has(pos):
			draw_arc(c, game.TILE * 0.39, 0, TAU, 32, Color(0.95, 0.15, 0.1), 3.0)


# Status Effects Langkah 1 (api): pip status di atas HP bar musuh.
# Polish round: pip 12x12 -> 16x16 + cakram gelap di belakangnya + angka
# 11 -> 13 px — pip lama terlalu kecil di lantai dungeon gelap dan angka
# sisa gilirannya tenggelam. Telegraph (§4.3): ikon berkedip PELAN
# (alpha berdenyut) — musuh ini akan menyebar api bila mati. JANGAN
# pakai outline: cincin merah sudah dipakai Danger Intuition. Langkah 2
# menambah pip bleed (droplet) + racun (vial) di sini, urutan tetap
# api -> bleed -> racun.
func _draw_status_pips(c: Vector2, e: Dictionary, hp_dy: float) -> void:
	var burning := int(e.get("burning", 0))
	if burning <= 0:
		return
	var font := ThemeDB.fallback_font
	var pulse := 0.65 + 0.35 * sin(time * 2.5)
	var top := c + Vector2(-8, hp_dy - 10.0)
	draw_circle(top, 9.0, Color(0, 0, 0, 0.55 * pulse))
	if _burn_icon != null:
		draw_texture_rect(_burn_icon, Rect2(top - Vector2(8, 8), Vector2(16, 16)),
			false, Color(1, 1, 1, pulse), false)
	else:
		# Fallback code-drawn (pola Fase 3): api oranye + inti kuning.
		draw_circle(top, 8.0, Color(0.788, 0.416, 0.118, pulse))
		draw_circle(top + Vector2(0, 2), 4.0, Color(0.949, 0.757, 0.306, pulse))
	_draw_centered_text(font, top + Vector2(15, 5), str(burning),
		13, Color(0.949, 0.757, 0.306, pulse))


# Obor dungeon (Flaming Jump): sprite torch_1/2 (flicker 2-frame,
# siluet berbeda — nyala tinggi vs pendek+lebar) atau tiang + api
# oranye (fallback, radius berdenyut). Frame per tile: ubin tetangga
# berkedip bergantian (pola catur), bukan serentak.
func _flame_frame_at(t: Vector2i) -> int:
	return int(time * 2.0 + float((t.x + t.y) % 2) * 0.5) % 2


# Frame api global (tile 1,1) — test hook: screenshot menunggu frame
# ini berbalik untuk membuktikan api beranimasi.
func flame_frame() -> int:
	return int(time * 2.0) % 2


func _draw_torches() -> void:
	for t in game.torches:
		var frame := _flame_frame_at(t)
		var tex: Texture2D = _sprite_for("torch_2" if frame == 1 else "torch_1")
		if tex != null:
			var full := Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE, Vector2(game.TILE, game.TILE))
			draw_texture_rect(tex, full, false, Color.WHITE, false)
			continue
		var c := _tile_center(t)
		draw_line(c + Vector2(0, game.TILE * 0.06), c + Vector2(0, game.TILE * 0.22), Color(0.4, 0.28, 0.15), 3.0)
		var flick := 0.13 + 0.02 * sin(time * 6.0 + float(t.x * 7 + t.y * 3))
		draw_circle(c + Vector2(0, -game.TILE * 0.03), game.TILE * flick, Color(0.95, 0.55, 0.15))
		draw_circle(c + Vector2(0, -game.TILE * 0.03), game.TILE * (flick * 0.55), Color(1.0, 0.85, 0.3))


# Api Flame Controlling: sprite flame_1/2 (siluet berbeda + bara lepas
# di frame 2) atau tile terbakar (fallback, denyut + frame bergantian).
# Ronde C: api MUSUH (Kendali Api Rogue/Dying Magician) digambar sama —
# bedanya hanya damage (2 / 1 per giliran, bukan 3).
func _draw_flames() -> void:
	for t in game.enemy_flames.keys():
		var frame_e := _flame_frame_at(t)
		var tex_e: Texture2D = _sprite_for("flame_2" if frame_e == 1 else "flame_1")
		if tex_e != null:
			var full_e := Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE, Vector2(game.TILE, game.TILE))
			draw_texture_rect(tex_e, full_e, false, Color(0.85, 0.70, 1.0, 0.9), false)
			continue
		var r_e := _tile_rect(t)
		draw_rect(r_e, Color(0.65, 0.35, 0.85, 0.35))
		draw_circle(_tile_center(t), game.TILE * 0.18, Color(0.75, 0.45, 0.95, 0.8))
	for t in game.flames.keys():
		var frame := _flame_frame_at(t)
		var tex: Texture2D = _sprite_for("flame_2" if frame == 1 else "flame_1")
		if tex != null:
			var full := Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE, Vector2(game.TILE, game.TILE))
			draw_texture_rect(tex, full, false, Color.WHITE, false)
			continue
		var r := _tile_rect(t)
		draw_rect(r, Color(0.9, 0.4, 0.1, 0.35))
		var flick := 0.18 + 0.03 * sin(time * 6.0 + float(t.x * 7 + t.y * 3))
		if frame == 1:
			flick *= 0.85
		draw_circle(_tile_center(t), game.TILE * flick, Color(0.95, 0.55, 0.15, 0.8))
		draw_circle(_tile_center(t), game.TILE * flick * 0.5, Color(1.0, 0.85, 0.3, 0.9))


# Ronde C — Human-Faced Rose (§2.4): tile petik di reruntuhan.
# Mawar merah muda code-drawn (5 kelopak + pusat kuning + wajah kecil:
# dua titik mata) — pemain melangkah ke tile ini untuk memetiknya.
func _draw_rose_tiles() -> void:
	if game.rose_tiles.is_empty():
		return
	for t in game.rose_tiles:
		var c := _tile_center(t)
		var sway := 2.0 * sin(time * 1.5 + float(t.x * 3 + t.y))
		# Batang + daun.
		draw_line(c + Vector2(0, 12), c + Vector2(sway, 2), Color(0.25, 0.45, 0.25), 3.0)
		draw_circle(c + Vector2(-8, 8), 5.0, Color(0.25, 0.45, 0.25))
		# 5 kelopak merah muda di sekitar pusat.
		for i in range(5):
			var a := TAU * float(i) / 5.0 - PI * 0.5
			var pc := c + Vector2(sway, 0) + Vector2(cos(a), sin(a)) * 8.0
			draw_circle(pc, 6.0, Color(0.85, 0.45, 0.60))
		draw_circle(c + Vector2(sway, 0), 5.0, Color(0.95, 0.80, 0.30))
		# Wajah mungil di pusat (dua titik mata).
		draw_circle(c + Vector2(sway - 2, -1), 1.2, Color(0.15, 0.10, 0.10))
		draw_circle(c + Vector2(sway + 2, -1), 1.2, Color(0.15, 0.10, 0.10))


# Ronde C — awan tinta Squid (§5.2): gumpalan ungu-hitam tembus pandang
# di tile awan (2 giliran). Pemain di dalam 50% meleset.
func _draw_ink_clouds() -> void:
	if game.ink_clouds.is_empty():
		return
	for t in game.ink_clouds.keys():
		var c := _tile_center(t)
		var wob := 1.0 + 0.06 * sin(time * 3.0 + float(t.x * 5 + t.y * 2))
		draw_circle(c, game.TILE * 0.42 * wob, Color(0.10, 0.08, 0.22, 0.55))
		draw_circle(c + Vector2(-8, -6), game.TILE * 0.22, Color(0.16, 0.12, 0.32, 0.6))
		draw_circle(c + Vector2(9, 7), game.TILE * 0.20, Color(0.16, 0.12, 0.32, 0.6))
		draw_circle(c + Vector2(7, -8), game.TILE * 0.16, Color(0.22, 0.16, 0.40, 0.6))


# Ronde C — tile yang ditelegraph skill musuh (§5.1): sorot MERAH di
# tile target + "!" kuning berdenyut di atas kepala musuh (yang kedua
# digambar di _draw_units, di atas sprite musuh).
func _draw_telegraph_tiles() -> void:
	for e in game.enemies:
		var tel: Dictionary = e.get("telegraph", {})
		if tel.is_empty():
			continue
		var target: Vector2i = tel.get("target", e["pos"])
		var r := _tile_rect(target)
		var pulse := 0.45 + 0.25 * sin(time * 6.0)
		draw_rect(r, Color(0.90, 0.15, 0.10, pulse * 0.35))
		draw_rect(r, Color(0.90, 0.15, 0.10, pulse), false, 3.0)


# Ilusi Magician: sprite pemain alpha 0.45 atau bayangan tembus pandang (fallback).
func _draw_illusion() -> void:
	var t: Vector2i = game.illusion_tile
	if t.x < 0:
		return
	var c := _tile_center(t)
	var r: float = game.TILE * 0.36
	var seq := int(game.player.get("sequence", 9))
	var pkey := BoardView.player_sprite_key(seq)
	var ptex: Texture2D = _sprite_for(pkey)
	if ptex != null:
		_draw_character_sprite(c, ptex, game.player_facing < 0, Color(1, 1, 1, 0.45))
		return
	draw_circle(c, r, Color(0.62, 0.72, 0.92, 0.45))
	draw_arc(c, r, 0, TAU, 32, Color(0.85, 0.9, 1.0, 0.7), 2.0)
	var font := ThemeDB.fallback_font
	_draw_centered_text(font, c + Vector2(0, game.TILE * 0.125), "I", int(game.TILE * 0.36), Color(0.9, 0.95, 1.0, 0.8))


# Halusinasi (tier Gelisah): sosok palsu "?" — hilang saat diserang.
func _draw_hallucination() -> void:
	if game.hallucination.is_empty():
		return
	var hp: Vector2i = game.hallucination["pos"]
	var c := _tile_center(hp)
	var r: float = game.TILE * 0.36
	draw_circle(c, r, Color(0.55, 0.45, 0.7, 0.55))
	draw_arc(c, r, 0, TAU, 32, Color(0.75, 0.65, 0.9, 0.6), 2.0)
	var font := ThemeDB.fallback_font
	_draw_centered_text(font, c + Vector2(0, game.TILE * 0.125), "?", int(game.TILE * 0.36), Color(0.95, 0.95, 1.0))


# Sorotan target saat ability menunggu tap (tap target di papan).
func _draw_targeting() -> void:
	if game.phase != "player" or game.targeting == "":
		return
	var tid: String = game.targeting
	if tid == "paper_dagger" or tid == "air_bullet":
		for e in game.enemies:
			if game.targeting_enemy_valid(e):
				# Ref 01: target serang = cincin MERAH (was emas).
				draw_arc(_tile_center(e["pos"]), game.TILE * 0.39, 0, TAU, 32, Color(0.9, 0.25, 0.2), 2.5)
	elif tid == "charm_slumber" or tid == "charm_flaring_sun" or tid == "charm_foulness":
		# FIX CHARM: charm bertarget musuh juga butuh cincin merah —
		# tanpa ini pemain tidak tahu musuh mana yang valid.
		for e in game.enemies:
			if game.targeting_enemy_valid(e):
				draw_arc(_tile_center(e["pos"]), game.TILE * 0.39, 0, TAU, 32, Color(0.9, 0.25, 0.2), 2.5)
	elif tid == "charm_teleport":
		for t in game.teleport_targets():
			draw_rect(_tile_rect(t), Color(0.6, 0.75, 1.0), false, 2.0)
	elif tid == "flaming_jump":
		for t in game.flaming_jump_targets():
			draw_rect(_tile_rect(t), Color(0.95, 0.6, 0.2), false, 2.0)
	elif tid == "flame_controlling":
		for t in game.flame_tiles_in_range():
			draw_rect(_tile_rect(t), Color(0.95, 0.4, 0.1), false, 2.0)
	elif tid == "illusion":
		for t in game.illusion_targets():
			draw_rect(_tile_rect(t), Color(0.6, 0.75, 1.0), false, 2.0)


func _draw_hp_bar(pos: Vector2, hp: int, max_hp: int) -> void:
	var frac := clampf(float(maxi(hp, 0)) / float(max_hp), 0.0, 1.0)
	var w: float = game.TILE * 0.64
	draw_rect(Rect2(pos, Vector2(w, 6)), Color(0.05, 0.05, 0.07))
	var col := Color(0.85, 0.25, 0.2) if frac < 0.35 else Color(0.35, 0.8, 0.35)
	draw_rect(Rect2(pos, Vector2(w * frac, 6)), col)


func _draw_centered_text(font: Font, pos: Vector2, text: String, size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, pos + Vector2(-w * 0.5, 0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_fog() -> void:
	# Lima gumpalan kabut abu-abu yang bergerak pelan di atas papan
	# (tiga dari Fase 1 + dua tambahan Fase 2 supaya lebih padat).
	# Posisi dihitung dari BOARD_ORIGIN + GRID*TILE (fraksi area papan),
	# jadi kabut mengikuti layout apa pun.
	var ox: float = game.BOARD_ORIGIN.x
	var oy: float = game.BOARD_ORIGIN.y
	var bw := float(game.GRID_W * game.TILE)
	var bh := float(game.GRID_H * game.TILE)
	var t: float = game.TILE
	var fogs := [
		[Vector2(ox + bw * 0.28 + t * 1.1 * sin(time * 0.21), oy + bh * 0.24 + t * 0.6 * cos(time * 0.17)), t * 2.0],
		[Vector2(ox + bw * 0.63 + t * 0.9 * cos(time * 0.15), oy + bh * 0.78 + t * 0.8 * sin(time * 0.19)), t * 2.3],
		[Vector2(ox + bw * 0.45 + t * 1.25 * sin(time * 0.11), oy + bh * 0.13 + t * 0.5 * cos(time * 0.13)), t * 1.7],
		[Vector2(ox + bw * 0.13 + t * 0.85 * cos(time * 0.13), oy + bh * 0.58 + t * 0.55 * sin(time * 0.16)), t * 1.9],
		[Vector2(ox + bw * 0.76 + t * 1.0 * sin(time * 0.17), oy + bh * 0.28 + t * 0.7 * cos(time * 0.12)), t * 2.1],
	]
	for f in fogs:
		draw_circle(f[0], f[1], Color(0.62, 0.62, 0.68, 0.05))
	# Tier Ambang (Madness 90-99): overlay kabut abu-abu TEBAL di atas papan.
	var mad := int(game.player.get("madness", 0))
	if mad >= 90 and mad < 100:
		draw_rect(Rect2(game.BOARD_ORIGIN,
			Vector2(game.GRID_W * game.TILE, game.GRID_H * game.TILE)),
			Color(0.62, 0.62, 0.68, 0.16))
		draw_circle(Vector2(ox + bw * 0.30 + t * 0.6 * sin(time * 0.13), oy + bh * 0.38), t * 3.0,
			Color(0.68, 0.68, 0.74, 0.14))
		draw_circle(Vector2(ox + bw * 0.61 + t * 0.8 * cos(time * 0.11), oy + bh * 0.55), t * 3.3,
			Color(0.68, 0.68, 0.74, 0.14))


# ---------------------------------------------------------------------------
# Lapisan visual Fase 2 ("juice"): damage numbers, hit flash, partikel.
# Dipanggil dari main.gd; tidak menyentuh logika permainan.
# ---------------------------------------------------------------------------

func spawn_popup(tile: Vector2i, text: String, col: Color) -> void:
	popups.append({
		"pos": _tile_center(tile) + Vector2(0, -game.TILE * 0.4),
		"text": text,
		"color": col,
		"t": 0.0,
		"ttl": 0.9,
	})


func _update_popups(delta: float) -> void:
	for i in range(popups.size() - 1, -1, -1):
		var p: Dictionary = popups[i]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= float(p["ttl"]):
			popups.remove_at(i)


func _draw_popups() -> void:
	var font := ThemeDB.fallback_font
	for p in popups:
		var frac := clampf(1.0 - float(p["t"]) / float(p["ttl"]), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = frac
		# Game-feel: damage number pop 120-160% (Orbiting Blades,
		# @game_feel_prompts, ditulis ulang) — angka muncul membesar
		# ~150% lalu mengecil ke ukuran normal dalam 0.15 dtk.
		var base_size := int(game.TILE * 0.31)
		var sz := base_size
		var pt := float(p["t"])
		if pt < 0.15:
			var pr := 1.0 - pt / 0.15
			sz = int(float(base_size) * (1.0 + 0.5 * pr))
		# Naik ~42 px/dtk selama hidupnya, lalu memudar.
		var pos: Vector2 = p["pos"] + Vector2(0, -42.0 * float(p["t"]))
		_draw_centered_text(font, pos + Vector2(0, 6), p["text"], sz, col)


func flash_tile(tile: Vector2i, col: Color) -> void:
	flashes[tile] = {"color": col, "t": 0.0}


# Game-feel (referensi @game_feel_prompts, ditulis ulang): kilat putih
# (White Flash) + squash saat unit di tile ini kena hit. Dipanggil dari
# _fx_hit (main.gd). Kilat = modulate > 1 (sprite memutih terang);
# squash = 1.2 lebar / 0.85 tinggi, kembali ke 1.0 dalam 0.15 dtk —
# lebih ringan dari 1.38/0.62 referensi (pixel-art tidak boleh lembek).
func flash_unit(tile: Vector2i) -> void:
	var ttl := UNIT_FLASH_TTL * (2.5 if fx_slowmo else 1.0)
	unit_flashes[tile] = {"t": 0.0, "ttl": ttl}


func squash_unit(tile: Vector2i) -> void:
	var ttl := UNIT_SQUASH_TTL * (2.5 if fx_slowmo else 1.0)
	unit_squash[tile] = {"t": 0.0, "ttl": ttl}


func _update_unit_fx(delta: float) -> void:
	_update_unit_fx_dict(unit_flashes, delta)
	_update_unit_fx_dict(unit_squash, delta)


func _update_unit_fx_dict(d: Dictionary, delta: float) -> void:
	var dead: Array = []
	for t in d.keys():
		var f: Dictionary = d[t]
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) >= float(f.get("ttl", 0.1)):
			dead.append(t)
	for t in dead:
		d.erase(t)


# Kilat + squash aktif untuk unit di tile ini (dipakai _draw_units).
# Mengembalikan [modulate, stretch]; default [WHITE, ONE].
func _unit_fx(pos: Vector2i) -> Array:
	var mod := Color.WHITE
	var st := Vector2.ONE
	if unit_flashes.has(pos):
		mod = Color(2.5, 2.5, 2.5)
	if unit_squash.has(pos):
		var sf: Dictionary = unit_squash[pos]
		var r := clampf(1.0 - float(sf["t"]) / float(sf.get("ttl", UNIT_SQUASH_TTL)), 0.0, 1.0)
		st = Vector2(1.0 + 0.2 * r, 1.0 - 0.15 * r)
	return [mod, st]


func _update_flashes(delta: float) -> void:
	var dead: Array = []
	for t in flashes.keys():
		var f: Dictionary = flashes[t]
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) >= FLASH_TTL:
			dead.append(t)
	for t in dead:
		flashes.erase(t)


func _draw_flash_at(t: Vector2i) -> void:
	if not flashes.has(t):
		return
	var f: Dictionary = flashes[t]
	var frac := clampf(1.0 - float(f["t"]) / FLASH_TTL, 0.0, 1.0)
	var col: Color = (f["color"] as Color).lerp(Color.WHITE, 0.7)
	col.a = frac * 0.55
	draw_circle(_tile_center(t), game.TILE * 0.31, col)


func spawn_particles(tile: Vector2i, kind: String) -> void:
	var count := 0
	match kind:
		"dust":
			# Game-feel: 5 puff (referensi Dust Kick) — dulu 4.
			count = 5
		"hit":
			# Game-feel: 12 spark (referensi Spark Burst) — dulu 6.
			count = 12
		"ember":
			count = 10
		_:
			return
	var c := _tile_center(tile)
	for i in range(count):
		if particles.size() >= PARTICLE_CAP:
			return
		var p := {"pos": c, "vel": Vector2.ZERO, "t": 0.0,
			"ttl": 0.6, "col": Color.WHITE, "size": 3.0, "grav": 0.0}
		match kind:
			"dust":
				p["vel"] = Vector2(randf_range(-14.0, 14.0), randf_range(-26.0, -8.0))
				p["ttl"] = randf_range(0.5, 0.8)
				p["col"] = Color(0.7, 0.7, 0.75, 0.8)
				p["size"] = randf_range(3.0, 6.0)
				# Debu jatuh pelan kembali ke lantai.
				p["grav"] = 120.0
			"hit":
				var a := randf_range(0.0, TAU)
				var sp := randf_range(60.0, 140.0)
				p["vel"] = Vector2(cos(a), sin(a)) * sp
				p["ttl"] = randf_range(0.25, 0.45)
				p["col"] = Color(1.0, 0.85, 0.4)
				p["size"] = randf_range(2.0, 4.0)
				# Game-feel: spark punya gravitasi — melengkung jatuh
				# ke lantai (referensi Spark Burst), bukan melayang lurus.
				p["grav"] = 300.0
			"ember":
				p["vel"] = Vector2(randf_range(-10.0, 10.0), randf_range(-70.0, -35.0))
				p["ttl"] = randf_range(0.6, 1.0)
				p["col"] = Color(1.0, randf_range(0.45, 0.65), 0.15)
				p["size"] = randf_range(2.0, 3.5)
				p["grav"] = 0.0  # bara naik, tidak jatuh
		particles.append(p)


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= float(p["ttl"]):
			particles.remove_at(i)
			continue
		# Game-feel: gravitasi per partikel (spark jatuh, debu turun
		# pelan, bara naik) — .get() untuk partikel lama tanpa key.
		var g := float(p.get("grav", 0.0))
		if g != 0.0:
			p["vel"] = (p["vel"] as Vector2) + Vector2(0, g) * delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta


func _draw_particles() -> void:
	for p in particles:
		var frac := clampf(1.0 - float(p["t"]) / float(p["ttl"]), 0.0, 1.0)
		var col: Color = p["col"]
		col.a *= frac
		draw_circle(p["pos"], float(p["size"]), col)


# ---------------------------------------------------------------------------
# Combat FX — proyektil + tebasan (Tugas 2). Murni visual.
# ---------------------------------------------------------------------------

# Partikel mentah di satu titik (untuk jejak proyektil / bara api).
func _spawn_particle_at(pos: Vector2, vel: Vector2, col: Color, size: float, ttl: float) -> void:
	if particles.size() >= PARTICLE_CAP:
		return
	particles.append({"pos": pos, "vel": vel, "t": 0.0, "ttl": ttl, "col": col, "size": size, "grav": 0.0})


# Ronde E: partikel emas di satu titik pixel (jejak dash figurine —
# dipanggil tiap frame _battle_update_walk selama dash emas).
func spawn_gold_particle(pos: Vector2) -> void:
	_spawn_particle_at(pos, Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
		Color(1.0, 0.85, 0.3, 0.9), randf_range(2.0, 3.5), 0.35)


# Terbang dari tile penyerang ke tile target. Damage SUDAH diterapkan
# pemanggil — tapi angka damage + flash + partikel tabrakan BARU muncul
# saat sampai (impact_text), supaya "-8" tidak sudah melayang di
# target selagi proyektil masih di tengah jalan.
func spawn_projectile(from_tile: Vector2i, to_tile: Vector2i, kind: String,
		impact_text: String = "", impact_col: Color = Color.WHITE) -> void:
	var dur: float = float(PROJECTILE_DUR.get(kind, 0.30))
	if fx_slowmo:
		dur *= 2.5
	projectiles.append({
		"from": _tile_center(from_tile), "to": _tile_center(to_tile),
		"to_tile": to_tile, "t": 0.0, "dur": dur, "kind": kind, "trail_t": 0.0,
		"impact_text": impact_text, "impact_col": impact_col,
	})


# Busur tebasan di tile target (melee pemain/musuh). `kind` = "player"
# atau tipe musuh (warna busur dari SLASH_COLORS). Arah sapuan
# bergantian per tile (pola catur) supaya dua tebasan berurutan tidak
# terlihat sama persis.
func spawn_slash(tile: Vector2i, kind: String) -> void:
	var ttl := SLASH_TTL * (2.5 if fx_slowmo else 1.0)
	var col: Color = SLASH_COLORS.get(kind, Color(0.92, 0.93, 0.97))
	slashes.append({"tile": tile, "t": 0.0, "ttl": ttl, "col": col,
		"dir": 1 if (tile.x + tile.y) % 2 == 0 else -1})
	slashes_spawned += 1
	last_slash_kind = kind
	# Jejak merah (feel reel Bullet Hell Zombies): 5 partikel darah
	# gelap menyebar dari titik tebasan, ttl pendek.
	var c := _tile_center(tile)
	for i in range(5):
		var a := randf_range(0.0, TAU)
		_spawn_particle_at(c, Vector2(cos(a), sin(a)) * randf_range(40.0, 110.0),
			Color(0.72, 0.14, 0.10, 0.9), randf_range(2.0, 3.5), 0.28)


# Progres proyektil terjauh (0..1), -1 kalau tidak ada yang terbang.
func projectile_progress() -> float:
	var best := -1.0
	for pr in projectiles:
		best = maxf(best, clampf(float(pr["t"]) / float(pr["dur"]), 0.0, 1.0))
	return best


# Progres tebasan terjauh (0..1), -1 kalau tidak ada tebasan aktif.
func slash_progress() -> float:
	var best := -1.0
	for s in slashes:
		best = maxf(best, clampf(float(s["t"]) / float(s["ttl"]), 0.0, 1.0))
	return best


func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["t"] = float(pr["t"]) + delta
		var frac := clampf(float(pr["t"]) / float(pr["dur"]), 0.0, 1.0)
		var pos: Vector2 = (pr["from"] as Vector2).lerp(pr["to"] as Vector2, frac)
		# Jejak: 1 partikel tiap 0.03 dtk di posisi sekarang.
		pr["trail_t"] = float(pr["trail_t"]) + delta
		if float(pr["trail_t"]) >= 0.03 and frac < 1.0:
			pr["trail_t"] = 0.0
			match String(pr["kind"]):
				"air_bullet":
					_spawn_particle_at(pos, Vector2.ZERO, Color(0.85, 0.88, 0.92, 0.55), 3.0, 0.25)
				"paper_dagger":
					_spawn_particle_at(pos, Vector2.ZERO, Color(0.95, 0.93, 0.88, 0.6), 2.5, 0.22)
				"fireball":
					_spawn_particle_at(pos + Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 4.0)),
						Vector2(randf_range(-8.0, 8.0), randf_range(-55.0, -30.0)),
						Color(1.0, randf_range(0.45, 0.65), 0.15, 0.85), randf_range(2.0, 3.5), 0.5)
		if float(pr["t"]) >= float(pr["dur"]):
			projectiles.remove_at(i)
			projectiles_resolved += 1
			var tt: Vector2i = pr["to_tile"]
			# Angka damage mendarat BERSAMA proyektil (lihat spawn_projectile).
			if String(pr["impact_text"]) != "":
				spawn_popup(tt, String(pr["impact_text"]), pr["impact_col"])
			match String(pr["kind"]):
				"air_bullet":
					flash_tile(tt, Color(0.85, 0.88, 0.95))
					spawn_particles(tt, "hit")
				"paper_dagger":
					flash_tile(tt, Color(0.95, 0.93, 0.88))
					spawn_particles(tt, "hit")
				"fireball":
					flash_tile(tt, Color(1.0, 0.5, 0.1))
					spawn_particles(tt, "ember")


func _update_slashes(delta: float) -> void:
	for i in range(slashes.size() - 1, -1, -1):
		var s: Dictionary = slashes[i]
		s["t"] = float(s["t"]) + delta
		if float(s["t"]) >= float(s["ttl"]):
			slashes.remove_at(i)


# Bara naik dari api/obor yang hidup: 1 partikel tiap 0.4 dtk dari satu
# tile api (atau obor kalau tidak ada api) — api "bernapas" walau tidak
# ada yang menyerang. Dibatasi PARTICLE_CAP lewat _spawn_particle_at.
func _update_fire_embers(delta: float) -> void:
	_ember_timer += delta
	if _ember_timer < 0.4:
		return
	_ember_timer = 0.0
	var tile := Vector2i(-1, -1)
	if not game.flames.is_empty():
		var keys: Array = game.flames.keys()
		tile = keys[randi() % keys.size()]
	elif not game.torches.is_empty():
		tile = game.torches[randi() % game.torches.size()]
	if tile.x < 0:
		return
	var c := _tile_center(tile)
	_spawn_particle_at(c + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 6.0)),
		Vector2(randf_range(-6.0, 6.0), randf_range(-45.0, -25.0)),
		Color(1.0, randf_range(0.5, 0.7), 0.2, 0.8), randf_range(2.0, 3.0), 0.9)


func _draw_projectiles() -> void:
	for pr in projectiles:
		var frac := clampf(float(pr["t"]) / float(pr["dur"]), 0.0, 1.0)
		var pos: Vector2 = (pr["from"] as Vector2).lerp(pr["to"] as Vector2, frac)
		var dirv: Vector2 = (pr["to"] as Vector2) - (pr["from"] as Vector2)
		if dirv.length() > 0.01:
			dirv = dirv.normalized()
		match String(pr["kind"]):
			"air_bullet":
				# Pusaran udara pucat: inti putih + 2 busur abu-abu
				# berputar + garis hembusan di belakang.
				var spin := float(pr["t"]) * 14.0
				draw_line(pos - dirv * 32.0, pos - dirv * 10.0, Color(0.85, 0.88, 0.92, 0.8), 3.0)
				draw_line(pos - dirv * 42.0, pos - dirv * 20.0, Color(0.85, 0.88, 0.92, 0.4), 2.0)
				draw_arc(pos, 14.0, spin, spin + PI * 0.9, 16, Color(0.88, 0.90, 0.94, 0.9), 3.0)
				draw_arc(pos, 9.0, spin + PI, spin + PI * 1.8, 16, Color(0.75, 0.78, 0.84, 0.9), 2.5)
				draw_circle(pos, 6.0, Color(0.96, 0.97, 1.0))
			"paper_dagger":
				# Belati kertas putih berputar: belah ketupat + bayangan
				# abu-abu, putaran cepat selama terbang.
				var ang := float(pr["t"]) * 18.0
				var ca := cos(ang)
				var sa := sin(ang)
				var pts := PackedVector2Array()
				for corner in [Vector2(0, -16), Vector2(6, 0), Vector2(0, 16), Vector2(-6, 0)]:
					pts.append(pos + Vector2(corner.x * ca - corner.y * sa, corner.x * sa + corner.y * ca))
				draw_colored_polygon(pts, Color(0.96, 0.94, 0.88))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.55, 0.53, 0.48), 1.5)
				draw_line(pos - dirv * 22.0, pos - dirv * 8.0, Color(0.95, 0.93, 0.88, 0.6), 2.0)
			"fireball":
				# Bola api: oranye berdenyut + inti emas + pusat krem.
				var flick := 13.0 + 2.0 * sin(time * 20.0)
				draw_circle(pos, flick, Color(0.95, 0.45, 0.12, 0.95))
				draw_circle(pos, flick * 0.62, Color(0.98, 0.70, 0.18, 0.95))
				draw_circle(pos, flick * 0.32, Color(1.0, 0.88, 0.45, 0.95))


func _draw_slashes() -> void:
	for s in slashes:
		var frac := clampf(float(s["t"]) / float(s["ttl"]), 0.0, 1.0)
		var c := _tile_center(s["tile"])
		var col: Color = s["col"]
		var dirv := int(s["dir"])
		# Sapuan 200 derajat: busur jejak merah di belakang bilah,
		# bilah terang di ujung sapuan — snappy, hilang dalam 0.3 dtk.
		var a0 := -PI * 0.75
		var sweep := PI * 1.1 * float(dirv)
		var a_now := a0 + sweep * frac
		var trail_col := Color(0.72, 0.14, 0.10, 0.85 * (1.0 - frac))
		draw_arc(c, 26.0, minf(a0, a_now), maxf(a0, a_now), 24, trail_col, 5.0)
		var blade_end := c + Vector2(cos(a_now), sin(a_now)) * 26.0
		var blade_col := col
		blade_col.a = 1.0 - frac * 0.6
		draw_line(c, blade_end, blade_col, 4.0)
		draw_arc(c, 26.0, a_now - 0.25 * float(dirv), a_now + 0.25 * float(dirv), 12, Color(1, 1, 1, 0.9 * (1.0 - frac)), 2.0)
