extends Control
## Stoneshard replica phase 1 — open-world Tingen.
## Tile grid, click-to-walk dotted path (BFS, dots drawn one by one),
## turn-based enemy step, jagged vision radius day/night, Stoneshard HUD.
## Self-contained: reads hp/sp from save data via `game`, never writes combat state.

var game: Node = null
signal exit_world

const TILE := 48.0
const MW := 64
const MH := 44

var player_tile := Vector2i(32, 24)
var cam := Vector2.ZERO # world px at screen origin
var hover_tile := Vector2i(-1, -1)
var demo_hover := Vector2i(-1, -1)
var path: Array = [] # queued steps (Vector2i)
var dest_tile := Vector2i(-1, -1)
var step_timer := 0.0
var day := 1
var clock_min := 9 * 60 # 09:00
var log_lines: Array = ["Chicken is spotted.", "Tingen is spotted."]
var quest := "Act 1: The Empty Rooms — Ask Sergeant Dunn, then Mara."
var blocked := {}
var trees := {}
var houses: Array = [] # Rect2i footprints
var npcs: Array = [] # {tile, name, col}
var enemy := {"tile": Vector2i(40, 18), "hp": 8, "name": "Brigand"}
var place_banner := "Tingen"
var banner_t := 4.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1349
	mouse_filter = MOUSE_FILTER_STOP
	_build_map()
	_center_cam()

func _build_map() -> void:
	blocked.clear(); trees.clear(); houses.clear(); npcs.clear()
	# Village cluster west-center: houses with roofs (footprint blocked)
	var hs := [Rect2i(24,16,5,4), Rect2i(31,15,5,4), Rect2i(38,16,5,4),
		Rect2i(25,27,5,4), Rect2i(36,27,6,4), Rect2i(44,22,5,4), Rect2i(18,22,4,4)]
	for h in hs:
		houses.append(h)
		for x in range(h.position.x, h.position.x + h.size.x):
			for y in range(h.position.y, h.position.y + h.size.y):
				blocked[Vector2i(x,y)] = true
	# Clustered trees: groves, denser away from village roads
	for i in range(260):
		var t := Vector2i(rng.randi_range(1, MW-2), rng.randi_range(1, MH-2))
		if _on_road(t) or blocked.has(t): continue
		var d := absi(t.x-32) + absi(t.y-23)
		if d < 9 and rng.randf() < 0.85: continue
		trees[t] = rng.randf()
		blocked[t] = true
	# NPCs standing in village
	var names := [["Mara",Vector2i(30,23)],["Dunn",Vector2i(34,22)],["Thom",Vector2i(28,26)],
		["Lena",Vector2i(39,24)],["Bram",Vector2i(43,27)],["Old Neil",Vector2i(22,25)]]
	for n in names:
		npcs.append({"tile": n[1], "name": n[0]})
		blocked[n[1]] = true

func _on_road(t: Vector2i) -> bool:
	# Dirt roads: main east-west through village + north-south + bend
	if t.y in [23,24] and t.x >= 4 and t.x < MW-4: return true
	if t.x in [32,33] and t.y >= 4 and t.y < MH-4: return true
	if t.y == 34 and t.x >= 12 and t.x <= 52: return true
	if t.x == 12 and t.y >= 24 and t.y <= 34: return true
	return false

func _center_cam() -> void:
	cam = Vector2(player_tile) * TILE + Vector2(TILE,TILE)*0.5 - size * 0.5
	cam.x = clampf(cam.x, 0, MW*TILE - size.x)
	cam.y = clampf(cam.y, 0, MH*TILE - size.y)

func _process(delta: float) -> void:
	if not visible: return
	if banner_t > 0: banner_t -= delta
	if not path.is_empty():
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.16
			_step(path.pop_front())
	queue_redraw()

func _step(t: Vector2i) -> void:
	player_tile = t
	clock_min += 2
	if clock_min >= 24*60:
		clock_min -= 24*60; day += 1
		_log("Day %d begins." % day)
	_enemy_turn()
	_center_cam()
	if path.is_empty(): dest_tile = Vector2i(-1,-1)

func _enemy_turn() -> void:
	var et: Vector2i = enemy["tile"]
	var d := absi(et.x-player_tile.x) + absi(et.y-player_tile.y)
	if d > 10 or d <= 1: return
	var best := et; var bd := d
	for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
		var n: Vector2i = et + dir
		if blocked.has(n) or n == player_tile: continue
		var nd := absi(n.x-player_tile.x) + absi(n.y-player_tile.y)
		if nd < bd: bd = nd; best = n
	enemy["tile"] = best
	if bd <= 2: _log("Brigand is spotted.")

func _log(s: String) -> void:
	if log_lines.is_empty() or log_lines[-1] != s:
		log_lines.append(s)
		if log_lines.size() > 5: log_lines.pop_front()

func _bfs(from: Vector2i, to: Vector2i) -> Array:
	if to == from or blocked.has(to): return []
	if to.x < 0 or to.y < 0 or to.x >= MW or to.y >= MH: return []
	var prev := {from: from}
	var q: Array = [from]
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		if cur == to: break
		for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),
				Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]:
			var n: Vector2i = cur + dir
			if prev.has(n) or blocked.has(n): continue
			if n.x < 0 or n.y < 0 or n.x >= MW or n.y >= MH: continue
			prev[n] = cur; q.append(n)
	if not prev.has(to): return []
	var out: Array = []
	var c := to
	while c != from:
		out.push_front(c); c = prev[c]
	return out

func _screen_to_tile(p: Vector2) -> Vector2i:
	var w := p + cam
	return Vector2i(int(floor(w.x / TILE)), int(floor(w.y / TILE)))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_tile = _screen_to_tile(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Back button zone (top-right)
		if Rect2(size.x-150, 10, 140, 40).has_point(event.position):
			exit_world.emit(); return
		var t := _screen_to_tile(event.position)
		var p := _bfs(player_tile, t)
		if not p.is_empty():
			path = p; dest_tile = t; step_timer = 0.0
			_log("Walking to %d, %d." % [t.x, t.y])
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE: exit_world.emit()
		if event.keycode == KEY_N:
			clock_min = 22*60 if _is_day() else 9*60
			_log("Night falls over Tingen." if not _is_day() else "Morning breaks.")

func _is_day() -> bool:
	return clock_min >= 6*60 and clock_min < 19*60

func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(Vector2(t)*TILE - cam, Vector2(TILE,TILE))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02,0.02,0.03))
	var night := not _is_day()
	var radius := 9.0 if night else 13.0
	var x0 := maxi(0, int(cam.x/TILE)-1); var x1 := mini(MW-1, int((cam.x+size.x)/TILE)+1)
	var y0 := maxi(0, int(cam.y/TILE)-1); var y1 := mini(MH-1, int((cam.y+size.y)/TILE)+1)
	# Ground + roads
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var t := Vector2i(x,y); var r := _tile_rect(t)
			var h := float((x*73856093 ^ y*19349663) % 100) / 100.0
			var col := Color(0.16+h*0.05, 0.24+h*0.06, 0.13+h*0.03)
			if _on_road(t): col = Color(0.42+h*0.05, 0.33+h*0.04, 0.22)
			if night: col = col.lerp(Color(0.16,0.08,0.24), 0.55)
			draw_rect(r, col)
	# Houses: walls + roof (top-down slight tilt: roof covers most, front wall strip)
	for hrect in houses:
		var r := Rect2(Vector2(hrect.position)*TILE - cam, Vector2(hrect.size)*TILE)
		if not r.intersects(Rect2(Vector2.ZERO,size)): continue
		var wall := Color(0.55,0.44,0.32) if not night else Color(0.30,0.20,0.30)
		var roof := Color(0.48,0.22,0.16) if not night else Color(0.26,0.12,0.22)
		draw_rect(r, wall)
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y-26)), roof)
		for i in range(1, int(r.size.y-26) / 18):
			draw_line(r.position+Vector2(0,i*18), r.position+Vector2(r.size.x,i*18), roof.darkened(0.25), 2)
		draw_rect(Rect2(r.position+Vector2(r.size.x*0.42, r.size.y-26), Vector2(30,26)), Color(0.25,0.16,0.10))
		if night: # lit windows
			for wx in [0.18, 0.72]:
				draw_rect(Rect2(r.position+Vector2(r.size.x*wx, r.size.y-20), Vector2(16,14)), Color(1.0,0.8,0.35))
	# Trees clustered
	for t in trees.keys():
		var c := _tile_rect(t).get_center()
		if c.x < -60 or c.y < -60 or c.x > size.x+60 or c.y > size.y+60: continue
		var s: float = 0.8 + float(trees[t])*0.5
		draw_rect(Rect2(c+Vector2(-4,8), Vector2(8,16)), Color(0.30,0.20,0.12))
		var leaf := Color(0.10,0.28,0.12) if not night else Color(0.10,0.12,0.20)
		draw_circle(c+Vector2(0,-8), 24*s, leaf)
		draw_circle(c+Vector2(-14,2), 17*s, leaf.lightened(0.08))
		draw_circle(c+Vector2(14,2), 17*s, leaf.darkened(0.08))
	# Dotted path preview to hover (separate round dots, bends via BFS)
	var preview: Array = []
	var ht := demo_hover if demo_hover.x >= 0 else hover_tile
	if path.is_empty() and ht.x >= 0:
		preview = _bfs(player_tile, ht)
	var dots: Array = path if not path.is_empty() else preview
	for i in range(dots.size()):
		var c := _tile_rect(dots[i]).get_center()
		draw_circle(c, 5.0, Color(1,1,1,0.95))
	var marker := dest_tile if dest_tile.x >= 0 else ht
	if marker.x >= 0 and not blocked.has(marker):
		var r := _tile_rect(marker)
		draw_rect(r.grow(-4), Color(1,1,1,0.9), false, 2.5)
	# NPCs + enemy + player (small figures, name on hover-near)
	for n in npcs:
		_draw_figure(_tile_rect(n["tile"]).get_center(), Color(0.65,0.55,0.40), str(n["name"]))
	_draw_figure(_tile_rect(enemy["tile"]).get_center(), Color(0.55,0.25,0.20), "Brigand")
	_draw_figure(_tile_rect(player_tile).get_center(), Color(0.85,0.80,0.65), "")
	# Jagged vision radius: black tiles outside radius (tile-edge steps)
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var d := Vector2(x-player_tile.x, y-player_tile.y).length()
			if d > radius:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,1))
			elif d > radius-1.5:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,0.45))
	if night:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.35,0.12,0.45,0.16))
	_draw_hud(font)

func _draw_figure(c: Vector2, col: Color, label: String) -> void:
	draw_circle(c+Vector2(0,14), 13, Color(0,0,0,0.35))
	draw_rect(Rect2(c+Vector2(-9,-6), Vector2(18,24)), col)
	draw_circle(c+Vector2(0,-14), 8, Color(0.92,0.76,0.60))
	draw_rect(Rect2(c+Vector2(-9,-22), Vector2(18,7)), Color(0.16,0.14,0.18))
	if label != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c+Vector2(-w/2, -30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95,0.92,0.82))

func _draw_hud(font: Font) -> void:
	var hp := 20; var maxhp := 20; var sp := 10; var maxsp := 10
	if game != null and game.get("save_state") != null:
		var d: Dictionary = game.save_state.data
		hp = int(d.get("hp", hp)); maxhp = int(d.get("max_hp", maxhp))
		sp = int(d.get("sp", sp)); maxsp = int(d.get("max_sp", maxsp))
	# Quest top-left
	draw_string(font, Vector2(16,28), quest, HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Color(0.92,0.88,0.72))
	# Status icons top-center
	for i in range(4):
		var r := Rect2(size.x/2 - 90 + i*48, 10, 38, 38)
		draw_rect(r, Color(0.08,0.08,0.12,0.9)); draw_rect(r, Color(0.55,0.48,0.32), false, 2)
		draw_string(font, r.position+Vector2(12,26), ["S9","◈","☾","⚗"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9,0.85,0.65))
	# Back button top-right
	var br := Rect2(size.x-150, 10, 140, 40)
	draw_rect(br, Color(0.08,0.08,0.12,0.92)); draw_rect(br, Color(0.65,0.55,0.30), false, 2)
	draw_string(font, br.position+Vector2(22,27), "← VILLAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95,0.90,0.75))
	# Place banner
	if banner_t > 0:
		var w := font.get_string_size(place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		draw_string(font, Vector2((size.x-w)/2, 130), place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.96,0.93,0.84, minf(1.0,banner_t)))
	# Day + log bottom-left
	var ly := size.y - 150
	for line in log_lines:
		draw_string(font, Vector2(16,ly), str(line), HORIZONTAL_ALIGNMENT_LEFT, 360, 14, Color(0.88,0.86,0.80))
		ly += 19
	draw_string(font, Vector2(16,size.y-24), "Day %d" % day, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.96,0.94,0.88))
	draw_string(font, Vector2(16,size.y-58), "%02d:%02d" % [clock_min/60, clock_min%60], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85,0.82,0.72))
	# Bottom-center ornate frame: HP red + energy blue over skill slots 1-0
	var fw := 760.0; var fx := (size.x-fw)/2; var fy := size.y-118
	draw_rect(Rect2(fx-14,fy-10,fw+28,122), Color(0.05,0.05,0.08,0.94))
	draw_rect(Rect2(fx-14,fy-10,fw+28,122), Color(0.45,0.38,0.24), false, 3)
	draw_rect(Rect2(fx-8,fy-4,fw+16,110), Color(0.65,0.55,0.32), false, 1.5)
	var bw := (fw-12)/2
	_bar(font, Rect2(fx,fy,bw,22), hp, maxhp, Color(0.72,0.14,0.14))
	_bar(font, Rect2(fx+bw+12,fy,bw,22), sp, maxsp, Color(0.16,0.38,0.78))
	var slot := 68.0; var gap := (fw - slot*10)/9
	for i in range(10):
		var r := Rect2(fx + i*(slot+gap), fy+32, slot, 62)
		draw_rect(r, Color(0.10,0.10,0.14)); draw_rect(r, Color(0.50,0.43,0.28), false, 2)
		draw_string(font, r.position+Vector2(6,58), str((i+1)%10), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85,0.80,0.65))
	if sp > 0:
		draw_circle(Vector2(fx+slot/2, fy+58), 17, Color(0.85,0.70,0.25))
		draw_string(font, Vector2(fx+slot/2-7, fy+65), "◉", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.15,0.12,0.05))
	# Side icon stacks like reference
	for sx in [fx-86, fx+fw+22]:
		for i in range(3):
			var r := Rect2(sx, fy+2+i*38, 58, 34)
			draw_rect(r, Color(0.08,0.08,0.12,0.92)); draw_rect(r, Color(0.50,0.43,0.28), false, 2)

func _bar(font: Font, r: Rect2, v: int, mx: int, col: Color) -> void:
	draw_rect(r, Color(0.12,0.05,0.05))
	var f := clampf(float(v)/float(maxi(mx,1)), 0.0, 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x*f, r.size.y)), col)
	draw_rect(r, Color(0.60,0.52,0.34), false, 2)
	var s := "%d/%d" % [v,mx]
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2,17), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
