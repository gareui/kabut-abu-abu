# BoardView — menggambar papan dungeon (grid, dinding, unit, kabut).
# Semua visual digambar dari kode (tanpa aset eksternal): bentuk dasar +
# huruf, di atas latar gelap ala LOTM dengan kabut abu-abu tipis.
# Tahap 1 (Fase 1): papan portrait — konstanta (BOARD_ORIGIN / TILE /
# GRID_W / GRID_H) dibaca dari main.gd, jadi board mengikuti layout
# portrait otomatis. Logika gambar lain tidak berubah dari prototipe.
extends Node2D

var game: Node2D  # referensi ke Main (main.gd)
var time := 0.0

# Lapisan visual Fase 2 ("juice") — murni kosmetik, tidak menyentuh logika.
var popups: Array = []       # {pos: Vector2, text: String, color: Color, t: float, ttl: float}
var flashes: Dictionary = {} # tile Vector2i -> {color: Color, t: float}
var particles: Array = []    # {pos: Vector2, vel: Vector2, t: float, ttl: float, col: Color, size: float}
const FLASH_TTL := 0.25
const PARTICLE_CAP := 100


func _process(delta: float) -> void:
	time += delta
	_update_popups(delta)
	_update_flashes(delta)
	_update_particles(delta)
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	_draw_floor_and_walls()
	_draw_torches()
	_draw_flames()
	_draw_illusion()
	_draw_hover()
	_draw_targeting()
	_draw_units()
	_draw_hallucination()
	_draw_fog()
	_draw_particles()
	_draw_popups()


func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(game.BOARD_ORIGIN + Vector2(t) * game.TILE + Vector2(1, 1),
		Vector2(game.TILE - 2, game.TILE - 2))


func _tile_center(t: Vector2i) -> Vector2:
	return game.BOARD_ORIGIN + Vector2(t) * game.TILE + Vector2(game.TILE, game.TILE) * 0.5


func _draw_floor_and_walls() -> void:
	for x in range(game.GRID_W):
		for y in range(game.GRID_H):
			var t := Vector2i(x, y)
			var r := _tile_rect(t)
			if game.is_wall(t):
				draw_rect(r, Color(0.23, 0.23, 0.30))
				# Tepi atas dinding sedikit lebih terang (kesan batu).
				draw_line(r.position, r.position + Vector2(r.size.x, 0),
					Color(0.35, 0.35, 0.45), 2.0)
			else:
				var shade := 0.11 if (x + y) % 2 == 0 else 0.095
				draw_rect(r, Color(shade, shade, shade + 0.03))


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
		col = Color(0.9, 0.25, 0.2) if game.adjacent(game.player["pos"], t) else Color(0.5, 0.5, 0.55)
	elif game.adjacent(game.player["pos"], t):
		col = Color(0.35, 0.85, 0.45)
	draw_rect(r, col, false, 2.0)


func _draw_units() -> void:
	var font := ThemeDB.fallback_font
	# Pemain: lingkaran cahaya bulan + cincin putih + huruf S (Seer).
	var pc := _tile_center(game.player["pos"])
	draw_circle(pc, 20, Color(0.62, 0.72, 0.92))
	draw_arc(pc, 20, 0, TAU, 32, Color(0.95, 0.95, 1.0), 2.0)
	_draw_centered_text(font, pc + Vector2(0, 7), "S", 20, Color(0.08, 0.08, 0.14))
	_draw_hp_bar(pc + Vector2(-18, -30), game.player["hp"],
		int(game.player.get("max_hp", game.PLAYER_MAX_HP)))  # Tahap 3: max HP naik tiap Sequence
	_draw_flash_at(game.player["pos"])
	# Musuh.
	for e in game.enemies:
		var c: Vector2 = _tile_center(e["pos"])
		var body := Color(0.75, 0.30, 0.20)
		var letter := "B"
		if e["type"] == "wraith":
			body = Color(0.55, 0.68, 0.58)
			letter = "W"
		elif e["type"] == "beyonder_liar":
			body = Color(0.55, 0.30, 0.80)
			letter = "Y"
		elif e["type"] == "beyonder_clown":
			body = Color(0.85, 0.45, 0.20)
			letter = "C"
		elif e["type"] == "beyonder_magician":
			body = Color(0.30, 0.60, 0.85)
			letter = "M"
		elif e["type"] == "lavos_squid":
			body = Color(0.15, 0.60, 0.65)
			letter = "Q"
		elif e["type"] == "rat":
			body = Color(0.55, 0.38, 0.22)
			letter = "R"
		elif e["type"] == "stone_guardian":
			body = Color(0.5, 0.5, 0.55)
			letter = "G"
		draw_circle(c, 19, body)
		draw_arc(c, 19, 0, TAU, 32, Color(0.15, 0.08, 0.08), 2.0)
		_draw_centered_text(font, c + Vector2(0, 7), letter, 20, Color(0.95, 0.95, 0.95))
		_draw_hp_bar(c + Vector2(-18, -29), e["hp"], e["max_hp"])
		_draw_flash_at(e["pos"])
		# Spirit Vision aktif: cincin emas di semua musuh.
		if game.spirit_buff:
			draw_arc(c, 25, 0, TAU, 32, Color(0.95, 0.8, 0.3), 2.5)
		# Intuisi Bahaya: cincin MERAH di musuh yang akan menyerang.
		if game.danger_tiles.has(e["pos"]):
			draw_arc(c, 25, 0, TAU, 32, Color(0.95, 0.15, 0.1), 3.0)


# Obor dungeon (Flaming Jump): tiang + api oranye.
func _draw_torches() -> void:
	for t in game.torches:
		var c := _tile_center(t)
		draw_line(c + Vector2(0, 4), c + Vector2(0, 14), Color(0.4, 0.28, 0.15), 3.0)
		draw_circle(c + Vector2(0, -2), 9, Color(0.95, 0.55, 0.15))
		draw_circle(c + Vector2(0, -2), 5, Color(1.0, 0.85, 0.3))


# Api Flame Controlling: tile terbakar (3 damage/giliran).
func _draw_flames() -> void:
	for t in game.flames.keys():
		var r := _tile_rect(t)
		draw_rect(r, Color(0.9, 0.4, 0.1, 0.35))
		draw_circle(_tile_center(t), 12, Color(0.95, 0.55, 0.15, 0.8))
		draw_circle(_tile_center(t), 6, Color(1.0, 0.85, 0.3, 0.9))


# Ilusi Magician: bayangan tembus pandang berbentuk pemain (huruf I).
func _draw_illusion() -> void:
	var t: Vector2i = game.illusion_tile
	if t.x < 0:
		return
	var c := _tile_center(t)
	draw_circle(c, 19, Color(0.62, 0.72, 0.92, 0.45))
	draw_arc(c, 19, 0, TAU, 32, Color(0.85, 0.9, 1.0, 0.7), 2.0)
	var font := ThemeDB.fallback_font
	_draw_centered_text(font, c + Vector2(0, 7), "I", 20, Color(0.9, 0.95, 1.0, 0.8))


# Halusinasi (tier Gelisah): sosok palsu "?" — hilang saat diserang.
func _draw_hallucination() -> void:
	if game.hallucination.is_empty():
		return
	var hp: Vector2i = game.hallucination["pos"]
	var c := _tile_center(hp)
	draw_circle(c, 19, Color(0.55, 0.45, 0.7, 0.55))
	draw_arc(c, 19, 0, TAU, 32, Color(0.75, 0.65, 0.9, 0.6), 2.0)
	var font := ThemeDB.fallback_font
	_draw_centered_text(font, c + Vector2(0, 7), "?", 20, Color(0.95, 0.95, 1.0))


# Sorotan target saat ability menunggu tap (tap target di papan).
func _draw_targeting() -> void:
	if game.phase != "player" or game.targeting == "":
		return
	var tid: String = game.targeting
	if tid == "paper_dagger" or tid == "air_bullet":
		for e in game.enemies:
			if game.targeting_enemy_valid(e):
				draw_arc(_tile_center(e["pos"]), 25, 0, TAU, 32, Color(0.95, 0.8, 0.3), 2.5)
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
	draw_rect(Rect2(pos, Vector2(36, 5)), Color(0.05, 0.05, 0.07))
	var col := Color(0.85, 0.25, 0.2) if frac < 0.35 else Color(0.35, 0.8, 0.35)
	draw_rect(Rect2(pos, Vector2(36 * frac, 5)), col)


func _draw_centered_text(font: Font, pos: Vector2, text: String, size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, pos + Vector2(-w * 0.5, 0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_fog() -> void:
	# Lima gumpalan kabut abu-abu yang bergerak pelan di atas papan
	# (tiga dari Fase 1 + dua tambahan Fase 2 supaya lebih padat).
	# Koordinat disesuaikan ke area papan portrait (x 24..696, y 210..658).
	var fogs := [
		[Vector2(200.0 + 70.0 * sin(time * 0.21), 320.0 + 40.0 * cos(time * 0.17)), 130.0],
		[Vector2(500.0 + 60.0 * cos(time * 0.15), 520.0 + 50.0 * sin(time * 0.19)), 150.0],
		[Vector2(360.0 + 80.0 * sin(time * 0.11), 260.0 + 30.0 * cos(time * 0.13)), 110.0],
		[Vector2(120.0 + 55.0 * cos(time * 0.13), 430.0 + 35.0 * sin(time * 0.16)), 120.0],
		[Vector2(600.0 + 65.0 * sin(time * 0.17), 300.0 + 45.0 * cos(time * 0.12)), 135.0],
	]
	for f in fogs:
		draw_circle(f[0], f[1], Color(0.62, 0.62, 0.68, 0.05))
	# Tier Ambang (Madness 90-99): overlay kabut abu-abu TEBAL di atas papan.
	var mad := int(game.player.get("madness", 0))
	if mad >= 90 and mad < 100:
		draw_rect(Rect2(game.BOARD_ORIGIN,
			Vector2(game.GRID_W * game.TILE, game.GRID_H * game.TILE)),
			Color(0.62, 0.62, 0.68, 0.16))
		draw_circle(Vector2(250.0 + 40.0 * sin(time * 0.13), 380.0), 190.0,
			Color(0.68, 0.68, 0.74, 0.14))
		draw_circle(Vector2(480.0 + 50.0 * cos(time * 0.11), 480.0), 210.0,
			Color(0.68, 0.68, 0.74, 0.14))


# ---------------------------------------------------------------------------
# Lapisan visual Fase 2 ("juice"): damage numbers, hit flash, partikel.
# Dipanggil dari main.gd; tidak menyentuh logika permainan.
# ---------------------------------------------------------------------------

func spawn_popup(tile: Vector2i, text: String, col: Color) -> void:
	popups.append({
		"pos": _tile_center(tile) + Vector2(0, -26),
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
		# Naik ~42 px/dtk selama hidupnya, lalu memudar.
		var pos: Vector2 = p["pos"] + Vector2(0, -42.0 * float(p["t"]))
		_draw_centered_text(font, pos + Vector2(0, 6), p["text"], 18, col)


func flash_tile(tile: Vector2i, col: Color) -> void:
	flashes[tile] = {"color": col, "t": 0.0}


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
	draw_circle(_tile_center(t), 20, col)


func spawn_particles(tile: Vector2i, kind: String) -> void:
	var count := 0
	match kind:
		"dust":
			count = 4
		"hit":
			count = 6
		"ember":
			count = 10
		_:
			return
	var c := _tile_center(tile)
	for i in range(count):
		if particles.size() >= PARTICLE_CAP:
			return
		var p := {"pos": c, "vel": Vector2.ZERO, "t": 0.0,
			"ttl": 0.6, "col": Color.WHITE, "size": 3.0}
		match kind:
			"dust":
				p["vel"] = Vector2(randf_range(-14.0, 14.0), randf_range(-26.0, -8.0))
				p["ttl"] = randf_range(0.5, 0.8)
				p["col"] = Color(0.7, 0.7, 0.75, 0.8)
				p["size"] = randf_range(3.0, 6.0)
			"hit":
				var a := randf_range(0.0, TAU)
				var sp := randf_range(60.0, 140.0)
				p["vel"] = Vector2(cos(a), sin(a)) * sp
				p["ttl"] = randf_range(0.25, 0.45)
				p["col"] = Color(1.0, 0.85, 0.4)
				p["size"] = randf_range(2.0, 4.0)
			"ember":
				p["vel"] = Vector2(randf_range(-10.0, 10.0), randf_range(-70.0, -35.0))
				p["ttl"] = randf_range(0.6, 1.0)
				p["col"] = Color(1.0, randf_range(0.45, 0.65), 0.15)
				p["size"] = randf_range(2.0, 3.5)
		particles.append(p)


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= float(p["ttl"]):
			particles.remove_at(i)
			continue
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta


func _draw_particles() -> void:
	for p in particles:
		var frac := clampf(1.0 - float(p["t"]) / float(p["ttl"]), 0.0, 1.0)
		var col: Color = p["col"]
		col.a *= frac
		draw_circle(p["pos"], float(p["size"]), col)
