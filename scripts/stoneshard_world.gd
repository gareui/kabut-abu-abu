extends Control
## Stoneshard replica phase 3 — seamless open world + Stoneshard menus.
## One continuous map: Tingen village, fields, forest, ruined house, bandit
## camp, and a cave interior region inside the same scene (no dungeon-run
## screen). Turn-based enemies chase/attack in-world; loot on corpses.
## Menus (inventory/journal/dialog/shop/loot) are dark ornate overlays here.

var game: Node = null
signal exit_world
signal action(id: String)

const TILE := 48.0
const MW := 96
const MH := 64

var player_tile := Vector2i(32, 24)
var cam := Vector2.ZERO
var hover_tile := Vector2i(-1, -1)
var demo_hover := Vector2i(-1, -1)
var path: Array = []
var dest_tile := Vector2i(-1, -1)
var step_timer := 0.0
var day := 1
var clock_min := 9 * 60
var log_lines: Array = ["Chicken is spotted.", "Tingen is spotted."]
var quest := "Act 1: The Empty Rooms — Ask Sergeant Dunn, then Mara."
var blocked := {}
var trees := {}
var fields := {}
var cave_floor := {}
var houses: Array = []
var ruins: Array = []
var npcs: Array = []
var enemies: Array = []
var corpses: Array = [] # {tile,name,gold,item}
var place_banner := "Tingen"
var banner_t := 4.0
var rng := RandomNumberGenerator.new()
var pois: Array = []
var pending_action := ""
var menu := "" # "", inventory, journal, dialog, shop, loot
var journal_tab := "quests"
var dialog_npc := {}
var loot_ref := {}
var menu_buttons: Array = [] # {rect,id}
var kills := 0
var contract_kills := 0
var spirit_vision := false
var hunger := 12
var thirst := 18
var fatigue := 10
var morale := 72
var steps_taken := 0

const SHOP_ITEMS := ["food","bandage","sedative","paper","torch","bullet","purified_water","night_vanilla"]
const NPC_LINES := {
	"mara": "The fog took another one last night, Raka. Their characteristic was gone — harvested, like the others.",
	"dunn": "Sergeant Dunn. Keep your revolver loaded and your wits sharper. The roads east are not safe anymore.",
	"thom": "Thom at your service. If the fog whispers your name, walk the other way and tell me first.",
	"lena": "Brother! You came back. Promise me you will not follow the gray fog alone.",
	"bram": "Old friend. The camp east of the fields has gone quiet — too quiet, if you ask me.",
	"blacksmith": "Steel remembers every hand that held it. Yours looks tired. Let me see that weapon.",
}

func _ready() -> void:
	rng.seed = 1349
	mouse_filter = MOUSE_FILTER_STOP
	_build_map()
	_center_cam()

func _data() -> Dictionary:
	if game != null and game.get("save_state") != null:
		return game.save_state.data
	return {}

func _build_map() -> void:
	blocked.clear(); trees.clear(); fields.clear(); cave_floor.clear()
	houses.clear(); ruins.clear(); npcs.clear(); pois.clear(); enemies.clear(); corpses.clear()
	var hs := [Rect2i(24,16,5,4), Rect2i(31,15,5,4), Rect2i(38,16,5,4),
		Rect2i(25,27,5,4), Rect2i(36,27,6,4), Rect2i(44,22,5,4), Rect2i(18,22,4,4)]
	for h in hs:
		houses.append(h)
		for x in range(h.position.x, h.position.x + h.size.x):
			for y in range(h.position.y, h.position.y + h.size.y):
				blocked[Vector2i(x,y)] = true
	# Fields east of village (fenced crop rows, walkable)
	for x in range(56, 72):
		for y in range(12, 22):
			if y % 2 == 0: fields[Vector2i(x,y)] = true
	# Ruined house NE (broken walls, open doorway south)
	var ruin := Rect2i(78, 8, 7, 6)
	ruins.append(ruin)
	for x in range(ruin.position.x, ruin.position.x + ruin.size.x):
		blocked[Vector2i(x, ruin.position.y)] = true
		blocked[Vector2i(x, ruin.position.y + ruin.size.y - 1)] = true
	for y in range(ruin.position.y, ruin.position.y + ruin.size.y):
		blocked[Vector2i(ruin.position.x, y)] = true
		blocked[Vector2i(ruin.position.x + ruin.size.x - 1, y)] = true
	blocked.erase(Vector2i(81, 13)) # doorway
	blocked.erase(Vector2i(80, 8)) # collapsed roof gap
	# Cave interior SE: enclosed rock region in same map, entrance west
	for x in range(76, 94):
		for y in range(44, 60):
			cave_floor[Vector2i(x,y)] = true
	for x in range(75, 95):
		blocked[Vector2i(x,43)] = true; blocked[Vector2i(x,60)] = true
	for y in range(43, 61):
		blocked[Vector2i(75,y)] = true; blocked[Vector2i(94,y)] = true
	blocked.erase(Vector2i(75,51)); blocked.erase(Vector2i(75,52)) # cave mouth
	for p in [Vector2i(80,48),Vector2i(84,55),Vector2i(88,47),Vector2i(90,56),Vector2i(82,52)]:
		blocked[p] = true # stalagmites
	# Bandit camp clearing east fields
	for p in [Vector2i(66,32),Vector2i(67,32),Vector2i(66,33)]:
		blocked[p] = true # tents/crates
	# Forest clusters everywhere outside village/fields/cave/roads
	for i in range(700):
		var t := Vector2i(rng.randi_range(1, MW-2), rng.randi_range(1, MH-2))
		if _on_road(t) or blocked.has(t) or fields.has(t) or cave_floor.has(t): continue
		if ruin.has_point(t): continue
		var d := absi(t.x-32) + absi(t.y-23)
		if d < 10 and rng.randf() < 0.88: continue
		if t.x > 52 and t.y > 10 and t.y < 24 and rng.randf() < 0.8: continue # fields open
		trees[t] = rng.randf()
		blocked[t] = true
	var names := [["Mara","mara",Vector2i(30,23)],["Dunn","dunn",Vector2i(34,22)],["Thom","thom",Vector2i(28,26)],
		["Lena","lena",Vector2i(39,24)],["Bram","bram",Vector2i(43,27)],["Blacksmith","blacksmith",Vector2i(22,25)]]
	for n in names:
		npcs.append({"tile": n[2], "name": n[0], "id": n[1]})
		blocked[n[2]] = true
		pois.append({"id": n[1], "label": n[0], "rect": Rect2i(n[2], Vector2i(1,1))})
	var funcs := [["inn","Inn",0],["shop","Shop",1],["brew","Brew",2],["forge","Forge",3],
		["altar","Altar",4],["sefirah","Sefirah Castle",5],["divination","Divination",6]]
	for f in funcs:
		pois.append({"id": f[0], "label": f[1], "rect": houses[f[2]]})
	pois.append({"id": "contracts", "label": "Contract Board", "rect": Rect2i(35,25,1,1)})
	blocked[Vector2i(35,25)] = true
	pois.append({"id": "ruin", "label": "Ruined House", "rect": Rect2i(81,13,1,1)})
	pois.append({"id": "cave", "label": "Fog Cave", "rect": Rect2i(75,51,1,2)})
	pois.append({"id": "camp", "label": "Bandit Camp", "rect": Rect2i(66,32,2,2)})
	# Roaming enemies in the seamless world (scaled by sequence loosely)
	var seq := int(_data().get("sequence", 9))
	var bonus := maxi(0, 9 - seq) * 4
	_spawn_enemy("Brigand", Vector2i(64,30), 14+bonus, 3, Color(0.55,0.25,0.20), 12, "bandage")
	_spawn_enemy("Brigand", Vector2i(69,35), 14+bonus, 3, Color(0.55,0.25,0.20), 9, "food")
	_spawn_enemy("Fog Wolf", Vector2i(58,40), 10+bonus, 2, Color(0.35,0.35,0.42), 0, "food")
	_spawn_enemy("Rogue Seer", Vector2i(81,10), 18+bonus, 4, Color(0.30,0.22,0.45), 35, "characteristic_seer")
	_spawn_enemy("Wraith", Vector2i(86,50), 16+bonus, 4, Color(0.55,0.65,0.75), 20, "sedative")
	_spawn_enemy("Stone Guardian", Vector2i(90,53), 26+bonus, 5, Color(0.42,0.42,0.40), 40, "gargoyle_eyes")

func _spawn_enemy(nm: String, t: Vector2i, hp: int, dmg: int, col: Color, gold: int, item: String) -> void:
	enemies.append({"tile": t, "home": t, "hp": hp, "max_hp": hp, "dmg": dmg,
		"name": nm, "col": col, "gold": gold, "item": item, "spotted": false})

func _on_road(t: Vector2i) -> bool:
	if t.y in [23,24] and t.x >= 4 and t.x < 76: return true
	if t.x in [32,33] and t.y >= 4 and t.y < MH-4: return true
	if t.y == 34 and t.x >= 12 and t.x <= 68: return true
	if t.x == 12 and t.y >= 24 and t.y <= 34: return true
	if t.x == 68 and t.y >= 24 and t.y <= 51: return true # road south to cave
	if t.y in [51,52] and t.x >= 68 and t.x <= 75: return true
	if t.x == 81 and t.y >= 13 and t.y <= 23: return true # path to ruin
	return false

func _center_cam() -> void:
	cam = Vector2(player_tile) * TILE + Vector2(TILE,TILE)*0.5 - size * 0.5
	cam.x = clampf(cam.x, 0, MW*TILE - size.x)
	cam.y = clampf(cam.y, 0, MH*TILE - size.y)

func _process(delta: float) -> void:
	if not visible: return
	if banner_t > 0: banner_t -= delta
	if menu == "" and not path.is_empty():
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.16
			_step(path.pop_front())
	queue_redraw()

func _step(t: Vector2i) -> void:
	player_tile = t
	steps_taken += 1
	clock_min += 2
	if steps_taken % 25 == 0:
		hunger = mini(100, hunger+2); thirst = mini(100, thirst+3); fatigue = mini(100, fatigue+2)
	if clock_min >= 24*60:
		clock_min -= 24*60; day += 1
		_log("Day %d begins." % day)
	_enemy_turn()
	_center_cam()
	if path.is_empty():
		dest_tile = Vector2i(-1,-1)
		if pending_action != "":
			var a := pending_action; pending_action = ""
			_arrive(a)

func _arrive(id: String) -> void:
	if id == "shop":
		menu = "shop"; _log("You enter the shop.")
	elif id in ["mara","dunn","thom","lena","bram","blacksmith"]:
		_open_dialog(id)
	elif id in ["ruin","cave","camp"]:
		place_banner = {"ruin":"Ruined House","cave":"Fog Cave","camp":"Bandit Camp"}[id]
		banner_t = 3.0
		_log("You arrive: %s." % place_banner)
	else:
		action.emit(id)

func _open_dialog(id: String) -> void:
	for n in npcs:
		if str(n["id"]) == id: dialog_npc = n
	menu = "dialog"

func _enemy_at(t: Vector2i) -> Dictionary:
	for e in enemies:
		if e["tile"] == t: return e
	return {}

func _enemy_turn() -> void:
	var d := _data()
	for e in enemies:
		var et: Vector2i = e["tile"]
		var dist := absi(et.x-player_tile.x) + absi(et.y-player_tile.y)
		if dist > 11:
			e["spotted"] = false
			continue
		if not e["spotted"]:
			e["spotted"] = true
			_log("%s is spotted." % str(e["name"]))
		if dist <= 1:
			var dmg := int(e["dmg"])
			if not d.is_empty():
				d["hp"] = maxi(0, int(d.get("hp",20)) - dmg)
				if int(d["hp"]) <= 0:
					_log("You collapse in the fog...")
					d["hp"] = maxi(1, int(d.get("max_hp",20)) / 2)
					d["madness"] = mini(100, int(d.get("madness",0)) + 15)
					player_tile = Vector2i(32,24); path = []
					place_banner = "Tingen"; banner_t = 3.0
					_log("You wake in Tingen. Madness +15.")
					_center_cam()
			_log("%s hits you for %d." % [str(e["name"]), dmg])
			continue
		var best := et; var bd := dist
		for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n: Vector2i = et + dir
			if blocked.has(n) or n == player_tile or not _enemy_at(n).is_empty(): continue
			var nd := absi(n.x-player_tile.x) + absi(n.y-player_tile.y)
			if nd < bd: bd = nd; best = n
		e["tile"] = best

func _attack(e: Dictionary, dmg: int, how: String) -> void:
	e["hp"] = int(e["hp"]) - dmg
	_log("You hit %s for %d (%s)." % [str(e["name"]), dmg, how])
	clock_min += 2
	if int(e["hp"]) <= 0:
		enemies.erase(e)
		kills += 1
		corpses.append({"tile": e["tile"], "name": e["name"], "gold": e["gold"], "item": e["item"]})
		_log("%s dies. Tap the corpse to loot." % str(e["name"]))
		morale = mini(100, morale + 3)
		var d := _data()
		if str(d.get("active_contract","")) != "":
			contract_kills += 1
			if contract_kills >= 2:
				var reward := 60
				if game != null and game.get("save_state") != null:
					game.save_state.add_gold(reward)
					var done: Array = d.get("contracts_done", [])
					done.append(str(d["active_contract"])); d["contracts_done"] = done
					d["active_contract"] = ""
				contract_kills = 0
				_log("Contract complete! +%d gold." % reward)
	_enemy_turn()

func _weapon_dmg() -> int:
	var d := _data()
	var w := str(d.get("weapon","belati_tua"))
	if GameData.WEAPONS.has(w):
		return int((GameData.WEAPONS[w] as Dictionary).get("dmg", 5))
	return 5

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

func _poi_at(t: Vector2i) -> Dictionary:
	for poi in pois:
		if (poi["rect"] as Rect2i).has_point(t): return poi
	return {}

func _walk_to_poi(poi: Dictionary) -> void:
	var r: Rect2i = poi["rect"]
	var near := Rect2i(r.position - Vector2i(1,1), r.size + Vector2i(2,2))
	if near.has_point(player_tile):
		pending_action = ""; path = []; dest_tile = Vector2i(-1,-1)
		_arrive(str(poi["id"])); return
	var best: Array = []
	for x in range(r.position.x - 1, r.position.x + r.size.x + 1):
		for y in range(r.position.y - 1, r.position.y + r.size.y + 1):
			var t := Vector2i(x,y)
			if blocked.has(t) or r.has_point(t): continue
			var p := _bfs(player_tile, t)
			if not p.is_empty() and (best.is_empty() or p.size() < best.size()): best = p
	if not best.is_empty():
		path = best; dest_tile = best[-1]; step_timer = 0.0
		pending_action = str(poi["id"])
		_log("Walking to %s." % str(poi["label"]))

func _utility_at(pos: Vector2) -> String:
	var fw := 760.0; var fx := (size.x-fw)/2; var fy := size.y-118
	var ids := ["inventory","journal","title","bandage","sedative","sefirah"]
	var idx := 0
	for sx in [fx-86, fx+fw+22]:
		for i in range(3):
			if Rect2(sx, fy+2+i*38, 58, 34).has_point(pos): return ids[idx]
			idx += 1
	return ""

func _skill_at(pos: Vector2) -> int:
	var fw := 760.0; var fx := (size.x-fw)/2; var fy := size.y-118
	var slot := 68.0; var gap := (fw - slot*10)/9
	for i in range(10):
		if Rect2(fx + i*(slot+gap), fy+32, slot, 62).has_point(pos): return i
	return -1

func _use_skill(i: int) -> void:
	var d := _data()
	if i == 0:
		spirit_vision = not spirit_vision
		_log("Spirit Vision %s." % ("on — wraiths revealed" if spirit_vision else "off"))
	elif i == 1:
		# Air Bullet: 8 dmg, range 4, cost 3 SP (Magician S7; usable demo if SP allows)
		var target := {}
		var bd := 99
		for e in enemies:
			var dist := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
			if dist <= 4 and dist < bd: bd = dist; target = e
		if target.is_empty():
			_log("Air Bullet: no enemy in range 4.")
		elif int(d.get("sp",0)) < 3:
			_log("Air Bullet needs 3 Spirituality.")
		else:
			d["sp"] = int(d.get("sp",0)) - 3
			_attack(target, 8, "Air Bullet")
	elif i == 2:
		menu = "inventory"
	elif i == 3:
		menu = "journal"; journal_tab = "quests"
	else:
		_log("Skill slot %d is empty." % ((i+1)%10))

func _menu_tap(pos: Vector2) -> void:
	for b in menu_buttons:
		if (b["rect"] as Rect2).has_point(pos):
			_menu_action(str(b["id"]))
			return

func _menu_action(id: String) -> void:
	var d := _data()
	if id == "close":
		menu = ""
	elif id.begins_with("tab_"):
		journal_tab = id.trim_prefix("tab_")
	elif id.begins_with("buy_"):
		var item := id.trim_prefix("buy_")
		var price := int((GameData.ITEMS[item] as Dictionary).get("buy", 0))
		if game != null and game.get("save_state") != null and game.save_state.add_gold(-price):
			game.save_state.add_item(item, 1)
			_log("Bought %s for %d gold." % [str((GameData.ITEMS[item] as Dictionary)["name"]), price])
		else:
			_log("Not enough gold.")
	elif id == "loot_take":
		if game != null and game.get("save_state") != null:
			game.save_state.add_gold(int(loot_ref.get("gold",0)))
			if str(loot_ref.get("item","")) != "":
				game.save_state.add_item(str(loot_ref["item"]), 1)
		_log("Looted %s: %d gold." % [str(loot_ref.get("name","")), int(loot_ref.get("gold",0))])
		corpses.erase(loot_ref); loot_ref = {}; menu = ""
	elif id == "dialog_talk":
		var nid := str(dialog_npc.get("id",""))
		menu = ""
		action.emit(nid)
	elif id == "dialog_trade":
		menu = "shop"
	elif id == "dialog_leave":
		menu = ""

func _tap(pos: Vector2) -> void:
	if menu != "":
		_menu_tap(pos); return
	var sk := _skill_at(pos)
	if sk >= 0:
		_use_skill(sk); return
	var u := _utility_at(pos)
	if u == "inventory": menu = "inventory"; return
	if u == "journal": menu = "journal"; return
	if u != "":
		action.emit(u); return
	var t := _screen_to_tile(pos)
	var e := _enemy_at(t)
	if not e.is_empty():
		var dist := absi(t.x-player_tile.x) + absi(t.y-player_tile.y)
		if dist <= 1:
			path = []
			_attack(e, _weapon_dmg(), "weapon")
		else:
			# walk adjacent then stop (combat positioning)
			var best: Array = []
			for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var p := _bfs(player_tile, t+dir)
				if not p.is_empty() and (best.is_empty() or p.size() < best.size()): best = p
			if not best.is_empty():
				path = best; dest_tile = best[-1]; step_timer = 0.0; pending_action = ""
		return
	for c in corpses:
		if c["tile"] == t:
			var dist2 := absi(t.x-player_tile.x) + absi(t.y-player_tile.y)
			if dist2 <= 1:
				loot_ref = c; menu = "loot"
			else:
				var p2 := _bfs(player_tile, t)
				if not p2.is_empty(): path = p2; dest_tile = t; step_timer = 0.0
			return
	var poi := _poi_at(t)
	if not poi.is_empty():
		_walk_to_poi(poi); return
	pending_action = ""
	var p := _bfs(player_tile, t)
	if not p.is_empty():
		path = p; dest_tile = t; step_timer = 0.0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_tile = _screen_to_tile(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)
	if event is InputEventScreenTouch and event.pressed:
		hover_tile = _screen_to_tile(event.position)
		_tap(event.position)
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if menu != "": menu = ""
			else: action.emit("title")
		if event.keycode == KEY_I: menu = "" if menu == "inventory" else "inventory"
		if event.keycode == KEY_J: menu = "" if menu == "journal" else "journal"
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
	var in_cave := cave_floor.has(player_tile)
	var radius := 7.0 if in_cave else (9.0 if night else 13.0)
	var x0 := maxi(0, int(cam.x/TILE)-1); var x1 := mini(MW-1, int((cam.x+size.x)/TILE)+1)
	var y0 := maxi(0, int(cam.y/TILE)-1); var y1 := mini(MH-1, int((cam.y+size.y)/TILE)+1)
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var t := Vector2i(x,y); var r := _tile_rect(t)
			var h := float((x*73856093 ^ y*19349663) % 100) / 100.0
			var col := Color(0.16+h*0.05, 0.24+h*0.06, 0.13+h*0.03)
			if _on_road(t): col = Color(0.42+h*0.05, 0.33+h*0.04, 0.22)
			if fields.has(t): col = Color(0.55+h*0.08, 0.48+h*0.05, 0.20)
			if cave_floor.has(t): col = Color(0.16+h*0.03, 0.15+h*0.03, 0.18)
			if night and not cave_floor.has(t): col = col.lerp(Color(0.16,0.08,0.24), 0.55)
			draw_rect(r, col)
			if fields.has(t):
				draw_line(r.position+Vector2(4,36), r.position+Vector2(20,12), Color(0.75,0.65,0.25), 2)
				draw_line(r.position+Vector2(24,38), r.position+Vector2(38,14), Color(0.75,0.65,0.25), 2)
	# Houses + ruin walls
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
		if night:
			for wx in [0.18, 0.72]:
				draw_rect(Rect2(r.position+Vector2(r.size.x*wx, r.size.y-20), Vector2(16,14)), Color(1.0,0.8,0.35))
	for t in blocked.keys():
		if cave_floor.has(t) or (t.x >= 75 and t.x <= 94 and t.y >= 43 and t.y <= 60):
			var r := _tile_rect(t)
			if r.intersects(Rect2(Vector2.ZERO,size)):
				draw_rect(r, Color(0.24,0.23,0.28))
				draw_circle(r.get_center(), 15, Color(0.32,0.31,0.37))
	for ruin in ruins:
		var r := Rect2(Vector2(ruin.position)*TILE - cam, Vector2(ruin.size)*TILE)
		if r.intersects(Rect2(Vector2.ZERO,size)):
			draw_rect(r, Color(0,0,0,0), false, 1)
			for t in blocked.keys():
				if ruin.has_point(t):
					draw_rect(_tile_rect(t), Color(0.38,0.36,0.34))
					draw_rect(_tile_rect(t), Color(0.22,0.21,0.20), false, 2)
			draw_string(font, r.position+Vector2(40,-8), "Ruined House", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92,0.88,0.74))
	# Camp tents + cave mouth label
	var camp_r := _tile_rect(Vector2i(66,32))
	draw_colored_polygon(PackedVector2Array([camp_r.position+Vector2(0,44), camp_r.position+Vector2(48,0), camp_r.position+Vector2(96,44)]), Color(0.45,0.36,0.24))
	draw_string(font, camp_r.position+Vector2(-6,68), "Bandit Camp", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96,0.85,0.70))
	var cave_r := _tile_rect(Vector2i(75,51))
	draw_circle(cave_r.get_center()+Vector2(0,24), 30, Color(0.03,0.03,0.05))
	draw_string(font, cave_r.position+Vector2(-44,-10), "Fog Cave", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85,0.88,0.95))
	# POI signs
	for poi in pois:
		var r: Rect2i = poi["rect"]
		if r.size.x <= 1: continue
		var sr := Rect2(Vector2(r.position)*TILE - cam, Vector2(r.size)*TILE)
		if not sr.intersects(Rect2(Vector2.ZERO,size)): continue
		var lbl := str(poi["label"])
		var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lp := sr.position + Vector2((sr.size.x-lw)/2, sr.size.y+18)
		draw_rect(Rect2(lp-Vector2(6,14), Vector2(lw+12,20)), Color(0.08,0.07,0.05,0.85))
		draw_string(font, lp, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.96,0.90,0.72))
	var board_r := _tile_rect(Vector2i(35,25))
	draw_rect(Rect2(board_r.position+Vector2(6,8), Vector2(36,30)), Color(0.36,0.25,0.14))
	draw_rect(Rect2(board_r.position+Vector2(10,12), Vector2(28,20)), Color(0.88,0.82,0.66))
	draw_string(font, board_r.position+Vector2(-34,54), "Contracts", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96,0.90,0.72))
	var hpoi := _poi_at(hover_tile)
	if menu == "" and not hpoi.is_empty():
		var hr: Rect2i = hpoi["rect"]
		draw_rect(Rect2(Vector2(hr.position)*TILE-cam, Vector2(hr.size)*TILE).grow(2), Color(1.0,0.85,0.35,0.9), false, 3)
		var hint := "Tap: %s" % str(hpoi["label"])
		var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(Vector2((size.x-hw)/2-10, 56), Vector2(hw+20,28)), Color(0.05,0.05,0.08,0.9))
		draw_string(font, Vector2((size.x-hw)/2, 77), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.90,0.60))
	for t in trees.keys():
		var c := _tile_rect(t).get_center()
		if c.x < -60 or c.y < -60 or c.x > size.x+60 or c.y > size.y+60: continue
		var s: float = 0.8 + float(trees[t])*0.5
		draw_rect(Rect2(c+Vector2(-4,8), Vector2(8,16)), Color(0.30,0.20,0.12))
		var leaf := Color(0.10,0.28,0.12) if not night else Color(0.10,0.12,0.20)
		draw_circle(c+Vector2(0,-8), 24*s, leaf)
		draw_circle(c+Vector2(-14,2), 17*s, leaf.lightened(0.08))
		draw_circle(c+Vector2(14,2), 17*s, leaf.darkened(0.08))
	# Corpses + blood
	for c in corpses:
		var cc := _tile_rect(c["tile"]).get_center()
		draw_circle(cc+Vector2(0,10), 16, Color(0.45,0.08,0.08,0.8))
		draw_rect(Rect2(cc+Vector2(-16,2), Vector2(32,10)), Color(0.35,0.30,0.28))
		draw_string(font, cc+Vector2(-18,-14), "loot", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0,0.88,0.55))
	# Dotted path
	var preview: Array = []
	var ht := demo_hover if demo_hover.x >= 0 else hover_tile
	if menu == "" and path.is_empty() and ht.x >= 0:
		preview = _bfs(player_tile, ht)
	var dots: Array = path if not path.is_empty() else preview
	for i in range(dots.size()):
		draw_circle(_tile_rect(dots[i]).get_center(), 5.0, Color(1,1,1,0.95))
	var marker := dest_tile if dest_tile.x >= 0 else ht
	if menu == "" and marker.x >= 0 and not blocked.has(marker):
		draw_rect(_tile_rect(marker).grow(-4), Color(1,1,1,0.9), false, 2.5)
	for n in npcs:
		_draw_figure(_tile_rect(n["tile"]).get_center(), Color(0.65,0.55,0.40), str(n["name"]))
	for e in enemies:
		var et: Vector2i = e["tile"]
		if str(e["name"]) == "Wraith" and not spirit_vision and absi(et.x-player_tile.x)+absi(et.y-player_tile.y) > 2:
			var cc := _tile_rect(et).get_center()
			draw_string(font, cc+Vector2(-8,6), "❄", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75,0.85,1.0))
			continue
		_draw_figure(_tile_rect(et).get_center(), e["col"], str(e["name"]))
		var br := Rect2(_tile_rect(et).position+Vector2(4,-34), Vector2(40,6))
		draw_rect(br, Color(0.15,0.05,0.05))
		draw_rect(Rect2(br.position, Vector2(40.0*clampf(float(e["hp"])/float(e["max_hp"]),0,1),6)), Color(0.80,0.16,0.16))
	_draw_figure(_tile_rect(player_tile).get_center(), Color(0.85,0.80,0.65), "")
	# Jagged vision
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var d := Vector2(x-player_tile.x, y-player_tile.y).length()
			if d > radius:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,1))
			elif d > radius-1.5:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,0.45))
	if night and not in_cave:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.35,0.12,0.45,0.16))
	_draw_hud(font)
	if menu != "":
		_draw_menu(font)

func _draw_figure(c: Vector2, col: Color, label: String) -> void:
	draw_circle(c+Vector2(0,14), 13, Color(0,0,0,0.35))
	draw_rect(Rect2(c+Vector2(-9,-6), Vector2(18,24)), col)
	draw_circle(c+Vector2(0,-14), 8, Color(0.92,0.76,0.60))
	draw_rect(Rect2(c+Vector2(-9,-22), Vector2(18,7)), Color(0.16,0.14,0.18))
	if label != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c+Vector2(-w/2, -30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95,0.92,0.82))

func _frame(r: Rect2) -> void:
	draw_rect(r, Color(0.07,0.07,0.10,0.97))
	draw_rect(r, Color(0.45,0.38,0.24), false, 3)
	draw_rect(r.grow(-6), Color(0.65,0.55,0.32), false, 1.5)
	for c in [r.position, r.position+Vector2(r.size.x,0), r.position+Vector2(0,r.size.y), r.position+r.size]:
		draw_circle(c, 7, Color(0.65,0.55,0.32))

func _btn(font: Font, r: Rect2, label: String, id: String, fs: int = 16) -> void:
	menu_buttons.append({"rect": r, "id": id})
	draw_rect(r, Color(0.12,0.11,0.14))
	draw_rect(r, Color(0.55,0.47,0.30), false, 2)
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2, r.size.y/2+fs*0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94,0.90,0.76))

func _draw_menu(font: Font) -> void:
	menu_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO,size), Color(0,0,0,0.55))
	var d := _data()
	if menu == "dialog":
		var r := Rect2(90, size.y-250, size.x-180, 190)
		_frame(r)
		_portrait(font, Rect2(r.position+Vector2(24,24), Vector2(110,140)), str(dialog_npc.get("name","?")), Color(0.65,0.55,0.40))
		_portrait(font, Rect2(r.position+Vector2(r.size.x-134,24), Vector2(110,140)), "Raka", Color(0.85,0.80,0.65))
		draw_string(font, r.position+Vector2(160,44), str(dialog_npc.get("name","")), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0,0.90,0.62))
		var line := str(NPC_LINES.get(str(dialog_npc.get("id","")), "..."))
		var words := line.split(" "); var lines: Array = []; var cur := ""
		for w in words:
			if font.get_string_size(cur + " " + w, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > r.size.x - 340:
				lines.append(cur); cur = w
			else:
				cur = (cur + " " + w).strip_edges()
		if cur != "": lines.append(cur)
		for li in range(lines.size()):
			draw_string(font, r.position+Vector2(160,78+li*24), str(lines[li]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.93,0.91,0.84))
		_btn(font, Rect2(r.position+Vector2(160,128), Vector2(210,42)), "1. Talk", "dialog_talk")
		if str(dialog_npc.get("id","")) == "blacksmith":
			_btn(font, Rect2(r.position+Vector2(386,128), Vector2(210,42)), "2. Trade", "dialog_trade")
		_btn(font, Rect2(r.position+Vector2(612,128), Vector2(210,42)), "Leave", "dialog_leave")
		return
	var r := Rect2(70, 46, size.x-140, size.y-110)
	_frame(r)
	_btn(font, Rect2(r.position+Vector2(r.size.x-118,14), Vector2(96,40)), "Close ✕", "close")
	if menu == "inventory":
		draw_string(font, r.position+Vector2(28,48), "CHARACTER & INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		# Body silhouette + slots
		var bx := r.position.x + 70
		draw_circle(Vector2(bx+90, r.position.y+130), 34, Color(0.35,0.33,0.38))
		draw_rect(Rect2(bx+48, r.position.y+168, 84, 150), Color(0.30,0.28,0.34))
		draw_rect(Rect2(bx+8, r.position.y+176, 34, 130), Color(0.30,0.28,0.34))
		draw_rect(Rect2(bx+138, r.position.y+176, 34, 130), Color(0.30,0.28,0.34))
		draw_rect(Rect2(bx+52, r.position.y+322, 34, 130), Color(0.30,0.28,0.34))
		draw_rect(Rect2(bx+94, r.position.y+322, 34, 130), Color(0.30,0.28,0.34))
		var slots := [["Head",Vector2(bx-56,r.position.y+96)],["Torso",Vector2(bx-56,r.position.y+210)],
			["R.Hand",Vector2(bx+196,r.position.y+210)],["L.Hand",Vector2(bx-56,r.position.y+320)],
			["Legs",Vector2(bx+196,r.position.y+360)]]
		for s in slots:
			var sr := Rect2(s[1], Vector2(64,64))
			draw_rect(sr, Color(0.11,0.11,0.15)); draw_rect(sr, Color(0.55,0.47,0.30), false, 2)
			draw_string(font, sr.position+Vector2(4,80), str(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.90,0.86,0.72))
		var wname := str(d.get("weapon","belati_tua"))
		if GameData.WEAPONS.has(wname): wname = str((GameData.WEAPONS[wname] as Dictionary)["name"])
		draw_string(font, Vector2(bx+196, r.position.y+292), wname, HORIZONTAL_ALIGNMENT_LEFT, 150, 14, Color(1.0,0.88,0.55))
		# Stats panel
		var sx := r.position.x + 420
		var stats := [
			"Health   %d/%d" % [int(d.get("hp",20)), int(d.get("max_hp",20))],
			"Energy   %d/%d" % [int(d.get("sp",10)), int(d.get("max_sp",10))],
			"Psyche   Madness %d" % int(d.get("madness",0)),
			"Sequence %s · %s" % [str(d.get("sequence",9)), str(d.get("pathway","Seer"))],
			"Digestion %d%%" % int(d.get("digestion",0)),
			"Hunger %d%%   Thirst %d%%" % [hunger, thirst],
			"Fatigue %d%%   Morale %d%%" % [fatigue, morale],
			"Gold %d" % int(d.get("gold",0)),
		]
		var sy := r.position.y + 104
		for s in stats:
			draw_string(font, Vector2(sx,sy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.93,0.90,0.80)); sy += 34
		# Inventory grid
		var gx := r.position.x + 700; var gy := r.position.y + 84
		draw_string(font, Vector2(gx,gy-14), "INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0,0.90,0.62))
		var inv: Dictionary = d.get("inventory", {})
		var keys := inv.keys(); keys.sort()
		for i in range(24):
			var cell := Rect2(gx + (i%4)*92, gy + (i/4)*76, 84, 68)
			draw_rect(cell, Color(0.11,0.11,0.15)); draw_rect(cell, Color(0.50,0.43,0.28), false, 2)
			if i < keys.size():
				var iid := str(keys[i])
				var nm := iid
				if GameData.ITEMS.has(iid): nm = str((GameData.ITEMS[iid] as Dictionary)["name"])
				draw_string(font, cell.position+Vector2(6,24), nm, HORIZONTAL_ALIGNMENT_LEFT, 74, 13, Color(0.93,0.90,0.80))
				draw_string(font, cell.position+Vector2(58,60), "×%d" % int(inv[iid]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0,0.88,0.55))
	elif menu == "journal":
		draw_string(font, r.position+Vector2(28,48), "JOURNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		var tabs := [["quests","Quests"],["map","Map"],["reputation","Reputation"],["statistics","Statistics"]]
		for i in range(tabs.size()):
			var tr := Rect2(r.position+Vector2(28+i*190, 66), Vector2(178,44))
			_btn(font, tr, ("▶ " if journal_tab == tabs[i][0] else "") + tabs[i][1], "tab_"+tabs[i][0], 18)
		var cy := r.position.y + 160
		if journal_tab == "quests":
			draw_string(font, Vector2(r.position.x+36,cy), quest, HORIZONTAL_ALIGNMENT_LEFT, r.size.x-80, 20, Color(0.94,0.91,0.82)); cy += 44
			var ac := str(d.get("active_contract",""))
			draw_string(font, Vector2(r.position.x+36,cy), "Active contract: " + (ac if ac != "" else "none — take one at the Contract Board, hunt in the wilds."), HORIZONTAL_ALIGNMENT_LEFT, r.size.x-80, 18, Color(0.90,0.87,0.76)); cy += 38
			draw_string(font, Vector2(r.position.x+36,cy), "Contracts done: %d" % (d.get("contracts_done",[]) as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.90,0.87,0.76))
		elif journal_tab == "map":
			var mr := Rect2(r.position+Vector2(60,140), Vector2(r.size.x-120, r.size.y-190))
			draw_rect(mr, Color(0.14,0.20,0.12)); draw_rect(mr, Color(0.55,0.47,0.30), false, 2)
			var sc := Vector2(mr.size.x/MW, mr.size.y/MH)
			for h in houses:
				draw_rect(Rect2(mr.position+Vector2(h.position)*sc, Vector2(h.size)*sc), Color(0.55,0.30,0.20))
			for t in trees.keys():
				draw_circle(mr.position+(Vector2(t)+Vector2(0.5,0.5))*sc, 2.2, Color(0.12,0.32,0.14))
			for poi in pois:
				var pr: Rect2i = poi["rect"]
				draw_circle(mr.position+(Vector2(pr.position)+Vector2(0.5,0.5))*sc, 4, Color(1.0,0.85,0.40))
			draw_circle(mr.position+(Vector2(player_tile)+Vector2(0.5,0.5))*sc, 7, Color.WHITE)
			draw_string(font, mr.position+Vector2(12,24), "Tingen · Fields · Ruined House · Bandit Camp · Fog Cave   (white dot = you)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95,0.92,0.82))
		elif journal_tab == "reputation":
			var reps := ["Nighthawks — Trusted", "Tingen Village — Friendly", "Church of the Evernight — Neutral", "Harvesters — Hostile"]
			for s in reps:
				draw_string(font, Vector2(r.position.x+36,cy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.93,0.90,0.80)); cy += 42
		else:
			var sts := ["Day %d" % day, "Steps taken: %d" % steps_taken, "Enemies slain: %d" % kills,
				"Gold: %d" % int(d.get("gold",0)), "Sequence: %s" % str(d.get("sequence",9)),
				"Madness: %d" % int(d.get("madness",0)), "Expeditions: %d" % int(d.get("expeditions",0))]
			for s in sts:
				draw_string(font, Vector2(r.position.x+36,cy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.93,0.90,0.80)); cy += 38
	elif menu == "shop":
		draw_string(font, r.position+Vector2(28,48), "SHOP", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		draw_string(font, r.position+Vector2(170,48), "Gold %d" % int(d.get("gold",0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0,0.88,0.55))
		var sy := r.position.y + 84
		for item in SHOP_ITEMS:
			var it: Dictionary = GameData.ITEMS[item]
			var row := Rect2(r.position.x+36, sy, r.size.x-420, 52)
			draw_rect(row, Color(0.11,0.11,0.15)); draw_rect(row, Color(0.50,0.43,0.28), false, 2)
			draw_string(font, row.position+Vector2(14,24), str(it["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.94,0.91,0.82))
			draw_string(font, row.position+Vector2(14,44), str(it["desc"]), HORIZONTAL_ALIGNMENT_LEFT, row.size.x-140, 13, Color(0.78,0.76,0.70))
			draw_string(font, row.position+Vector2(row.size.x-90,33), "%d g" % int(it["buy"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.55))
			_btn(font, Rect2(row.position+Vector2(row.size.x+16,4), Vector2(110,44)), "Buy", "buy_"+item)
			sy += 62
	elif menu == "loot":
		draw_string(font, r.position+Vector2(28,48), "LOOT — %s" % str(loot_ref.get("name","")), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		var gx := r.position.x + 60; var gy := r.position.y + 110
		var cells := ["%d gold" % int(loot_ref.get("gold",0))]
		if str(loot_ref.get("item","")) != "":
			var iid := str(loot_ref["item"])
			cells.append(str((GameData.ITEMS[iid] as Dictionary)["name"]) if GameData.ITEMS.has(iid) else iid)
		for i in range(8):
			var cell := Rect2(gx + (i%4)*150, gy + (i/4)*110, 138, 98)
			draw_rect(cell, Color(0.11,0.11,0.15)); draw_rect(cell, Color(0.50,0.43,0.28), false, 2)
			if i < cells.size():
				draw_string(font, cell.position+Vector2(10,40), cells[i], HORIZONTAL_ALIGNMENT_LEFT, 120, 16, Color(0.94,0.91,0.82))
		_btn(font, Rect2(r.position+Vector2(60,360), Vector2(220,52)), "Take All", "loot_take", 20)

func _portrait(font: Font, r: Rect2, nm: String, col: Color) -> void:
	draw_rect(r, Color(0.13,0.12,0.16)); draw_rect(r, Color(0.60,0.52,0.34), false, 3)
	draw_circle(r.get_center()+Vector2(0,-22), 30, Color(0.92,0.76,0.60))
	draw_rect(Rect2(r.get_center()+Vector2(-34,-58), Vector2(68,22)), Color(0.16,0.14,0.18))
	draw_rect(Rect2(r.position+Vector2(18,92), Vector2(r.size.x-36,48)), col)
	var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2, r.size.y-6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95,0.92,0.82))

func _draw_hud(font: Font) -> void:
	var hp := 20; var maxhp := 20; var sp := 10; var maxsp := 10
	var d := _data()
	if not d.is_empty():
		hp = int(d.get("hp", hp)); maxhp = int(d.get("max_hp", maxhp))
		sp = int(d.get("sp", sp)); maxsp = int(d.get("max_sp", maxsp))
	draw_string(font, Vector2(16,28), quest, HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Color(0.92,0.88,0.72))
	for i in range(4):
		var r := Rect2(size.x/2 - 90 + i*48, 10, 38, 38)
		draw_rect(r, Color(0.08,0.08,0.12,0.9)); draw_rect(r, Color(0.55,0.48,0.32), false, 2)
		draw_string(font, r.position+Vector2(12,26), ["S9","◈","☾","⚗"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9,0.85,0.65))
	if not d.is_empty():
		var st := "Gold %d   Madness %d   Contract: %s" % [int(d.get("gold",0)), int(d.get("madness",0)), (str(d.get("active_contract","")) if str(d.get("active_contract","")) != "" else "—")]
		var sw := font.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(Vector2(size.x-sw-28,10), Vector2(sw+20,30)), Color(0.05,0.05,0.08,0.88))
		draw_string(font, Vector2(size.x-sw-18,31), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94,0.88,0.70))
	if banner_t > 0:
		var w := font.get_string_size(place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		draw_string(font, Vector2((size.x-w)/2, 130), place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.96,0.93,0.84, minf(1.0,banner_t)))
	var ly := size.y - 150
	for line in log_lines:
		draw_string(font, Vector2(16,ly), str(line), HORIZONTAL_ALIGNMENT_LEFT, 150, 14, Color(0.88,0.86,0.80))
		ly += 19
	draw_string(font, Vector2(16,size.y-24), "Day %d" % day, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.96,0.94,0.88))
	draw_string(font, Vector2(16,size.y-58), "%02d:%02d" % [clock_min/60, clock_min%60], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85,0.82,0.72))
	var fw := 760.0; var fx := (size.x-fw)/2; var fy := size.y-118
	draw_rect(Rect2(fx-14,fy-10,fw+28,122), Color(0.05,0.05,0.08,0.94))
	draw_rect(Rect2(fx-14,fy-10,fw+28,122), Color(0.45,0.38,0.24), false, 3)
	draw_rect(Rect2(fx-8,fy-4,fw+16,110), Color(0.65,0.55,0.32), false, 1.5)
	var bw := (fw-12)/2
	_bar(font, Rect2(fx,fy,bw,22), hp, maxhp, Color(0.72,0.14,0.14))
	_bar(font, Rect2(fx+bw+12,fy,bw,22), sp, maxsp, Color(0.16,0.38,0.78))
	var slot := 68.0; var gap := (fw - slot*10)/9
	var icons := ["👁","◉","🎒","📖","","","","","",""]
	for i in range(10):
		var r := Rect2(fx + i*(slot+gap), fy+32, slot, 62)
		draw_rect(r, Color(0.10,0.10,0.14)); draw_rect(r, Color(0.50,0.43,0.28), false, 2)
		if icons[i] != "":
			draw_string(font, r.position+Vector2(20,40), icons[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.95,0.90,0.75))
		draw_string(font, r.position+Vector2(6,58), str((i+1)%10), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85,0.80,0.65))
	var ulabels := ["🎒 Inv","📖 Jrnl","Title","Band.","Sedat.","Castle"]
	var uidx := 0
	for sx in [fx-86, fx+fw+22]:
		for i in range(3):
			var r := Rect2(sx, fy+2+i*38, 58, 34)
			draw_rect(r, Color(0.08,0.08,0.12,0.92)); draw_rect(r, Color(0.50,0.43,0.28), false, 2)
			draw_string(font, r.position+Vector2(5,22), ulabels[uidx], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92,0.87,0.70))
			uidx += 1

func _bar(font: Font, r: Rect2, v: int, mx: int, col: Color) -> void:
	draw_rect(r, Color(0.12,0.05,0.05))
	var f := clampf(float(v)/float(maxi(mx,1)), 0.0, 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x*f, r.size.y)), col)
	draw_rect(r, Color(0.60,0.52,0.34), false, 2)
	var s := "%d/%d" % [v,mx]
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2,17), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
