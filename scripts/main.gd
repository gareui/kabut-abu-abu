# Kabut Abu-Abu — Fase 1, Tahap 3 (progresi: acting + ritual + minum potion) — Godot 4.7, GDScript
# ---------------------------------------------------------------------------
# Game turn-based grid ala Stoneshard, tema Lord of the Mysteries.
# Mobile-first: portrait 720x1280, SEMUA aksi lewat tombol / tap.
# Keyboard (V / Spasi / R) hanya bonus di layar dungeon.
#
# Arsitektur (Tahap 1):
#   scripts/data.gd  — GameData: semua data statis (item, resep, kontrak,
#                      ability, anchor, tier Madness, tipe musuh).
#   scripts/state.gd — GameState: state pemain + save/load JSON.
#   scripts/main.gd  — Main: mesin screen + combat dungeon (file ini).
#   scripts/board.gd — BoardView: gambar papan (grid, unit, kabut).
#
# Tahap 2 menambah (di file ini): generator dungeon (3 template reruntuhan
# + 1 template jalan desa, spawn musuh acak di tile terjangkau, 2 obor),
# semua ability S9–S7 dari GameData.ABILITIES (panel Ability di HUD dungeon),
# musuh baru Beyonder Liar + Lavos Squid, efek tier Madness (§6 dokumen),
# loot musuh (emas / bahan / karakteristik), dan Divinasi di desa.
# Penyederhanaan vs RENCANA-PROGRESI-LOTM.md §4/§6 — lihat README.
#
# Tahap 3 menambah (di file ini): acting + pencernaan 0–100% per Sequence
# (Seer: Divinasi +20% maks 5x & dungeon selesai +10%; Clown: akhiri giliran
# dengan HP <25% tanpa kabur +34%; Magician: pertarungan dimulai dengan
# persiapan sebelum serangan pertama +34%), ritual sederhana (S9→S8: bunuh
# 1 Wraith; S8→S7: bunuh 1 Beyonder Liar), minum potion → naik Sequence
# (syarat: punya potion, pencernaan 100%, ritual selesai; gagal = potion
# hangus + Madness +30; Madness 100 saat minum = kehilangan kendali, run
# berakhir), kehilangan Anchor saat kalah HP 0 (25%: 1 anchor hilang,
# Madness +10 langsung, batas aman −10/anchor), panel popup generik
# (konfirmasi minum / hasil / kehilangan kendali), dan autotest progresi.
# Tahap 3 juga memperbaiki 2 blocker progresi: (a) musuh baru Beyonder
# Liar S8/S7 + kontrak Buru Beyonder Clown/Magician sebagai sumber
# Karakteristik Beyonder Clown/Magician; (b) brew kini bisa memakai
# karakteristik dari data["characteristics"] (via _ingredient_count),
# bukan hanya inventory. Daftar resep di layar brew kini di dalam
# ScrollContainer supaya tombol MINUM + "Kembali ke Desa" tetap terlihat
# (+ perbaikan yang sama di toko: shop_rows EXPAND_FILL).
# Penyederhanaan vs RENCANA-PROGRESI-LOTM.md §2/§5/§6 — lihat README.
#
# Screen (var `screen`): "title" | "village" | "dungeon" | "shop" |
# "brew" | "contracts" | "sefirah". Hanya SATU screen aktif; tiap screen
# adalah PanelContainer di CanvasLayer HUD; show_screen(name) mengatur
# visibilitas. Layar dungeon memakai dungeon_hud + Board (Node2D).
#
# Interface publik untuk board.gd (JANGAN ubah nama):
#   const GRID_W / GRID_H / TILE / BOARD_ORIGIN
#   var walls / player / enemies / phase / hover_tile / spirit_buff
#   func is_wall(t) / enemy_at(t) / adjacent(a, b) / chebyshev(a, b)
#
# Alur state <-> combat: di luar dungeon, sumber kebenaran adalah
# save_state.data (GameState). Saat masuk dungeon, start_game() menyalin
# hp/sp/madness ke dict `player` (combat). Saat dungeon selesai
# (_win / _lose / _flee_dungeon), _sync_combat_to_state() menulis balik
# ke save_state.data lalu save().
#
# Mode tes otomatis (headless):
#   godot --headless --path . -- --autotest            -> AI main sampai menang
#   godot --headless --path . -- --autotest-madness    -> uji kalah (Madness)
#   godot --headless --path . -- --autotest-lose       -> uji kalah (HP 0)
#   godot --headless --path . -- --autotest-shop       -> beli item, cek emas+inventory
#   godot --headless --path . -- --autotest-brew       -> brew potion S9, cek inventory
#   godot --headless --path . -- --autotest-abilities  -> Paper Dagger (S8) + Air Bullet (S7)
#   godot --headless --path . -- --autotest-madness-tier -> tier Gelisah/Gangguan + bisikan
#   godot --headless --path . -- --autotest-loot       -> bunuh Beyonder Liar, cek karakteristik
#   godot --headless --path . -- --autotest-progression -> alur lengkap S9->S8->S7 (brew, acting,
#     ritual, minum potion) + acting Magician; PASS hanya jika semua langkah terverifikasi
#   godot --headless --path . -- --autotest-progression-fail -> minum gagal (force fail):
#     potion hangus, Madness +30, Sequence tetap
#   (di bawah Xvfb) -- --screenshot                    -> 1 frame dungeon
#   (di bawah Xvfb) -- --screenshot-village            -> 1 frame desa Tingen
#   (di bawah Xvfb) -- --screenshot-abilities          -> dungeon S7 + panel Ability
#   (di bawah Xvfb) -- --screenshot-brew               -> layar brew S9 (pencernaan 100%,
#     ritual selesai, potion S8 siap diminum)
# ---------------------------------------------------------------------------
extends Node2D

# --- Konstanta papan (portrait) --------------------------------------------
const TILE := 56
const GRID_W := 12
const GRID_H := 8
const BOARD_ORIGIN := Vector2(24.0, 210.0)

# --- Konstanta pemain ------------------------------------------------------
const PLAYER_MAX_HP := 20
const PLAYER_MAX_SP := 10
const PLAYER_MAX_MADNESS := 100
const MELEE_DMG := 5
const SPIRIT_COST := 3          # Spirituality untuk Spirit Vision
const SPIRIT_MADNESS := 10      # Madness naik tiap Spirit Vision
const SPIRIT_BONUS := 3         # Bonus damage serangan berikutnya
const SP_REGEN := 2             # Spirituality pulih tiap giliran
const HIT_MADNESS := 3          # Madness naik tiap kali terkena serangan
const WHISPER_CHANCE := 0.10   # Tier Gangguan: peluang aksi diganti aksi acak
const AMBANG_MADNESS_EXTRA := 5 # Tier Ambang: semua ability +5 Madness
const BODY_CONTROL_DODGE := 0.25 # Kontrol Tubuh (Clown S8): peluang musuh meleset
const FLAME_DMG := 3           # Flame Controlling: damage per giliran
const FLAME_TURNS := 2         # Flame Controlling: durasi api (giliran)
const ILLUSION_TURNS := 2      # Ilusi: durasi (giliran)

const SEFIRAH_REST_MADNESS := 30   # Istirahat Sefirah: Madness -30
const SEFIRAH_ANCHOR_MADNESS := 15 # Kunjungi Anchor: Madness -15
const LOSE_HP_RESTORE_FRAC := 0.5  # Kalah: HP pulih 50% saat kembali ke desa

# --- Konstanta progresi (Tahap 3, §2/§4/§5/§6 dokumen) ----------------------
const DIGEST_SEER_DIVINATION := 20  # Seer: +20% tiap Divinasi (maks 5x)
const DIGEST_SEER_DIVINATION_MAX := 5
const DIGEST_SEER_DUNGEON := 10     # Seer: +10% tiap dungeon selesai
const DIGEST_CLOWN_TURN := 34       # Clown: +34% tiap giliran berakhir HP <25%
const DIGEST_MAGICIAN_PREP := 34    # Magician: +34% tiap pertarungan diawali persiapan
const DRINK_MADNESS := 20           # Minum potion berhasil: Madness +20
const DRINK_FAIL_MADNESS := 30      # Minum potion gagal: Madness +30
const DRINK_FAIL_CHANCE := 0.5      # Minum sebelum pencernaan 100%: 50% gagal
const SEQ_UP_HP := 5                # Naik Sequence: max HP +5, HP penuh
const SEQ_UP_SP := 2                # Naik Sequence: max SP +2, SP penuh
const ANCHOR_LOSS_CHANCE := 0.25    # Kalah HP 0: 25% satu anchor hilang
const ANCHOR_LOSS_MADNESS := 10     # Anchor hilang: Madness +10 langsung
const ANCHOR_SAFE_MADNESS := 10     # Tiap anchor hilang: batas aman Madness -10

# --- State -----------------------------------------------------------------
var walls: Dictionary = {}
var player: Dictionary = {}
var enemies: Array = []
var turn := 1
var phase := "start"  # start | player | enemy | over
var spirit_buff := false
var hover_tile := Vector2i(-1, -1)
var log_lines: Array[String] = []
var fast := false  # true saat autotest: tanpa jeda animasi giliran musuh
var autotest_mode := ""
var end_reason := ""  # "win" | "hp" | "madness"

# --- State dungeon Tahap 2 -------------------------------------------------
var torches: Array[Vector2i] = []  # 2 tile obor (Flaming Jump)
var targeting := ""  # ability id yang menunggu tap target ("" = tidak ada)
var cooldowns: Dictionary = {}  # ability_id -> sisa giliran cooldown
var once_used: Dictionary = {}  # ability_id -> true (1x per pertarungan)
var damage_transfer_active := false  # perisai Damage Transfer
var figurine_active := false  # perisai Paper Figurine Substitute
var flames: Dictionary = {}  # tile (Vector2i) -> sisa giliran api
var illusion_tile := Vector2i(-1, -1)  # tile ilusi (x < 0 = tidak ada)
var illusion_turns := 0  # sisa durasi ilusi (giliran)
var moves_left := 1  # gerakan tersisa giliran ini (2 dengan Kontrol Tubuh)
var hallucination: Dictionary = {}  # {"pos": Vector2i} musuh palsu (tier Gelisah)
var danger_tiles: Array[Vector2i] = []  # posisi musuh yang akan menyerang (Intuisi Bahaya)
var loot_gold := 0  # emas loot dungeon ini (belum disinkronkan)
var loot_items: Dictionary = {}  # item loot dungeon ini
var loot_characteristics: Array = []  # karakteristik loot dungeon ini
var loot_applied := false  # loot sudah ditulis ke save_state (sekali saja)
var tier_effects_seen: Array[String] = []  # efek tier Madness yang tercatat (autotest)

# --- State progresi Tahap 3 (per pertarungan) ------------------------------
var prep_done := false  # Magician: persiapan (api/ilusi/boneka) sudah dipasang
var attacked_this_combat := false  # serangan pertama sudah dilakukan di pertarungan ini

var board: Node2D
var save_state: GameState

# --- Screen ----------------------------------------------------------------
var screen := "title"  # title | village | dungeon | shop | brew | contracts | sefirah
var hud: CanvasLayer
var screens: Dictionary = {}  # nama screen -> PanelContainer
var dungeon_hud: Control

# --- Referensi HUD dungeon -------------------------------------------------
var dungeon_title: Label
var hp_label: Label
var sp_label: Label
var mad_label: Label
var hp_bar: ProgressBar
var sp_bar: ProgressBar
var mad_bar: ProgressBar
var turn_label: Label
var log_label: Label
var buff_label: Label
var spirit_button: Button
var wait_button: Button
var dungeon_info: Label
var enemy_status: Label
var mad_tier_label: Label
var ability_panel: VBoxContainer
var ability_grid: GridContainer
var ability_buttons: Dictionary = {}  # ability_id -> Button
var passive_label: Label
var intent_label: Label
var targeting_label: Label
var end_panel: PanelContainer
var end_title: Label
var end_text: Label
var end_button: Button

# --- Referensi screen lain -------------------------------------------------
var continue_button: Button
var title_msg: Label
var village_stats: Label
var village_msg: Label
var shop_gold: Label
var shop_rows: VBoxContainer
var shop_msg: Label
var contracts_rows: VBoxContainer
var contracts_msg: Label
var brew_rows: VBoxContainer
var brew_msg: Label
var brew_owned: Label
var sefirah_stats: Label
var sefirah_msg: Label
var rest_button: Button
var sefirah_anchor_buttons: Array[Button] = []
var brew_digestion_label: Label
var brew_ritual_label: Label
var brew_drink_reqs: Label
var brew_drink_button: Button

# --- Panel popup generik (Tahap 3) ------------------------------------------
var popup_panel: PanelContainer
var popup_title: Label
var popup_text: Label
var popup_primary: Button
var popup_secondary: Button
var popup_mode := ""  # confirm_drink | drink_success | drink_fail | lose_control


func _ready() -> void:
	randomize()
	save_state = GameState.new()
	_parse_args()
	_generate_dungeon("reruntuhan")
	board = $Board
	board.game = self
	_build_hud()
	_setup_default_board_state()
	show_screen("title")

	if autotest_mode != "":
		fast = true
		if autotest_mode in ["screenshot", "screenshot-village", "screenshot-abilities", "screenshot-brew", "screenshot-shop", "screenshot-contracts"]:
			call_deferred("_take_screenshot")
		else:
			call_deferred("_run_autotest")


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		# get_cmdline_user_args mengembalikan argumen BESERTA "--" di depan.
		var clean: String = a.trim_prefix("--")
		if clean in ["autotest", "autotest-madness", "autotest-lose",
				"autotest-shop", "autotest-brew",
				"autotest-abilities", "autotest-madness-tier", "autotest-loot",
				"autotest-progression", "autotest-progression-fail",
				"screenshot", "screenshot-village", "screenshot-abilities",
				"screenshot-brew", "screenshot-shop", "screenshot-contracts"]:
			autotest_mode = clean


# --- Setup papan: generator dungeon (Tahap 2) -------------------------------
# Satu tipe "reruntuhan" dengan 3 template layout dinding buatan tangan
# (dipilih acak per ekspedisi); tipe lain ("jalan_desa") memakai 1 template
# terbuka. Musuh di-spawn acak hanya di tile lantai yang TERJANGKAU dari
# tile start pemain (BFS 8 arah), jadi jalur selalu ada. 2 tile obor
# diletakkan di lantai untuk Flaming Jump (tidak memblokir jalan).
func _generate_dungeon(dungeon_type: String) -> void:
	walls.clear()
	for x in range(GRID_W):
		walls[Vector2i(x, 0)] = true
		walls[Vector2i(x, GRID_H - 1)] = true
	for y in range(GRID_H):
		walls[Vector2i(0, y)] = true
		walls[Vector2i(GRID_W - 1, y)] = true
	var templates: Array = []
	if dungeon_type == "reruntuhan":
		templates = [
			# A: bentuk huruf L + dua tiang (peta Tahap 1).
			[Vector2i(5, 2), Vector2i(5, 3), Vector2i(6, 3),
				Vector2i(3, 5), Vector2i(8, 5)],
			# B: dinding tegak berlubang di tengah + dua balok.
			[Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3),
				Vector2i(4, 5), Vector2i(4, 6),
				Vector2i(8, 5), Vector2i(9, 5)],
			# C: tiang-tiang tersebar (ruang terbuka).
			[Vector2i(2, 2), Vector2i(5, 1), Vector2i(9, 2),
				Vector2i(3, 4), Vector2i(7, 4),
				Vector2i(10, 6), Vector2i(5, 6)],
		]
	else:
		# jalan_desa / tipe lain: hampir terbuka, hanya dua batu.
		templates = [[Vector2i(5, 2), Vector2i(8, 5)]]
	var chosen: Array = templates[randi() % templates.size()]
	for t in chosen:
		walls[t] = true
	torches = _pick_torch_tiles()


# Semua tile lantai yang terjangkau dari `from` (BFS 8 arah, lewati dinding).
func _reachable_floor_tiles(from: Vector2i) -> Array[Vector2i]:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var i := 0
	while i < queue.size():
		var cur: Vector2i = queue[i]
		i += 1
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt := cur + Vector2i(dx, dy)
				if not in_bounds(nt) or is_wall(nt) or seen.has(nt):
					continue
				seen[nt] = true
				queue.append(nt)
	return queue


# 2 tile obor acak di lantai yang terjangkau (jarak >= 3 dari tile start).
func _pick_torch_tiles() -> Array[Vector2i]:
	var start := Vector2i(1, 6)
	var cands: Array[Vector2i] = []
	for t in _reachable_floor_tiles(start):
		if chebyshev(t, start) >= 3:
			cands.append(t)
	var out: Array[Vector2i] = []
	while not cands.is_empty() and out.size() < 2:
		var idx := randi() % cands.size()
		out.append(cands[idx])
		cands.remove_at(idx)
	return out


# `count` tile spawn acak: lantai terjangkau, jarak >= min_dist dari start,
# bukan tile obor. Dipakai spawn musuh (start_game) & papan default.
func _pick_spawn_tiles(count: int, min_dist: int) -> Array[Vector2i]:
	var start := Vector2i(1, 6)
	var cands: Array[Vector2i] = []
	for t in _reachable_floor_tiles(start):
		if chebyshev(t, start) < min_dist:
			continue
		if torches.has(t):
			continue
		cands.append(t)
	var out: Array[Vector2i] = []
	while not cands.is_empty() and out.size() < count:
		var idx := randi() % cands.size()
		out.append(cands[idx])
		cands.remove_at(idx)
	return out


# Tile-tile bebas di sebelah `p` (8 arah): tidak dinding, tidak dihuni.
func _free_adjacent_tiles(p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var t := p + Vector2i(dx, dy)
			if not in_bounds(t) or is_wall(t) or is_occupied(t):
				continue
			out.append(t)
	return out


# 1 tile bebas acak di sebelah `p`; (-1,-1) kalau tidak ada.
func _random_safe_tile_around(p: Vector2i) -> Vector2i:
	var opts := _free_adjacent_tiles(p)
	if opts.is_empty():
		return Vector2i(-1, -1)
	return opts[randi() % opts.size()]


# 1 tile lantai bebas dalam jarak `dist` dari pemain (untuk autotest).
func _find_free_tile_near(dist: int) -> Vector2i:
	var p: Vector2i = player["pos"]
	for dx in range(-dist, dist + 1):
		for dy in range(-dist, dist + 1):
			var t := p + Vector2i(dx, dy)
			if chebyshev(p, t) == 0 or chebyshev(p, t) > dist:
				continue
			if not in_bounds(t) or is_wall(t) or is_occupied(t):
				continue
			return t
	return Vector2i(-1, -1)


# State papan default (untuk gambar awal board sebelum dungeon dimulai).
func _setup_default_board_state() -> void:
	player = {"pos": Vector2i(1, 6), "hp": PLAYER_MAX_HP, "max_hp": PLAYER_MAX_HP,
		"sp": PLAYER_MAX_SP, "max_sp": PLAYER_MAX_SP, "madness": 0, "sequence": 9, "name": "Seer"}
	var spawns := _pick_spawn_tiles(3, 3)
	var types := ["brigand", "brigand", "wraith"]
	enemies = []
	for i in range(types.size()):
		var t: Dictionary = GameData.ENEMY_TYPES[types[i]]
		var pos := Vector2i(10, 1 + i)
		if i < spawns.size():
			pos = spawns[i]
		enemies.append({"type": types[i], "name": t["name"], "pos": pos,
			"hp": int(t["hp"]), "max_hp": int(t["hp"]),
			"dmg": int(t["dmg"]), "slow": bool(t["slow"]), "skip": false})
	turn = 1
	spirit_buff = false
	log_lines.clear()
	_update_hud()
	board.queue_redraw()


# Mulai dungeon dari kontrak aktif. HP/SP/Madness diambil dari save_state.
# Dungeon di-generate dari CONTRACTS[].dungeon; komposisi musuh dari
# CONTRACTS[].enemies; spawn acak di tile lantai terjangkau.
func start_game() -> void:
	var d: Dictionary = save_state.data
	player = {"pos": Vector2i(1, 6),
		"hp": int(d.get("hp", PLAYER_MAX_HP)),
		"max_hp": int(d.get("max_hp", PLAYER_MAX_HP)),
		"sp": int(d.get("sp", PLAYER_MAX_SP)),
		"max_sp": int(d.get("max_sp", PLAYER_MAX_SP)),
		"madness": int(d.get("madness", 0)),
		"sequence": int(d.get("sequence", 9)), "name": "Seer"}
	var cid: String = str(d.get("active_contract", ""))
	var dtype := "reruntuhan"
	if cid != "" and GameData.CONTRACTS.has(cid):
		dtype = str(GameData.CONTRACTS[cid].get("dungeon", "reruntuhan"))
	_generate_dungeon(dtype)
	# Komposisi musuh dari kontrak aktif (GameData.CONTRACTS).
	var comp: Array = ["brigand", "brigand", "wraith"]
	if cid != "" and GameData.CONTRACTS.has(cid):
		comp = GameData.CONTRACTS[cid]["enemies"]
	var spawns := _pick_spawn_tiles(comp.size(), 3)
	enemies = []
	for i in range(comp.size()):
		var etype: String = str(comp[i])
		var t: Dictionary = GameData.ENEMY_TYPES[etype]
		var pos := Vector2i(10, 1)
		if i < spawns.size():
			pos = spawns[i]
		enemies.append({"type": etype, "name": t["name"],
			"pos": pos,
			"hp": int(t["hp"]), "max_hp": int(t["hp"]),
			"dmg": int(t["dmg"]), "slow": bool(t["slow"]), "skip": false})
	turn = 1
	phase = "player"
	spirit_buff = false
	end_reason = ""
	# Reset state combat Tahap 2.
	targeting = ""
	cooldowns = {}
	once_used = {}
	damage_transfer_active = false
	figurine_active = false
	flames = {}
	illusion_tile = Vector2i(-1, -1)
	illusion_turns = 0
	hallucination = {}
	loot_gold = 0
	loot_items = {}
	loot_characteristics = []
	loot_applied = false
	tier_effects_seen = []
	prep_done = false  # Tahap 3: persiapan Magician di-reset tiap pertarungan
	attacked_this_combat = false
	moves_left = 2 if int(d.get("sequence", 9)) <= 8 else 1
	log_lines.clear()
	end_panel.visible = false
	var cname := "Reruntuhan"
	if cid != "" and GameData.CONTRACTS.has(cid):
		cname = GameData.CONTRACTS[cid]["name"]
	dungeon_title.text = "KABUT ABU-ABU  ·  %s" % cname
	dungeon_info.text = "Kontrak: %s — kalahkan semua musuh." % cname
	_rebuild_ability_buttons()
	show_screen("dungeon")
	_log("Kau memasuki dungeon...")
	_log("Kalahkan semua musuh untuk menang. Jaga kewarasanmu.")
	_update_hud()
	board.queue_redraw()


# Tulis balik hp/sp/madness combat ke save_state (tanpa save file).
# Loot yang terkumpul di dungeon ini ikut ditulis — sekali saja
# (dipanggil juga saat kabur / kalah, jadi loot tetap milikmu).
func _sync_combat_to_state() -> void:
	save_state.data["hp"] = maxi(int(player.get("hp", 0)), 0)
	save_state.data["sp"] = int(player.get("sp", 0))
	save_state.data["madness"] = int(player.get("madness", 0))
	if not loot_applied:
		loot_applied = true
		if loot_gold > 0:
			save_state.add_gold(loot_gold)
		for id in loot_items.keys():
			save_state.add_item(id, int(loot_items[id]))
		if not loot_characteristics.is_empty():
			var ch: Dictionary = save_state.data.get("characteristics", {})
			for cid in loot_characteristics:
				ch[cid] = int(ch.get(cid, 0)) + 1
			save_state.data["characteristics"] = ch


# --- Helper grid -----------------------------------------------------------
func in_bounds(t: Vector2i) -> bool:
	return t.x >= 0 and t.x < GRID_W and t.y >= 0 and t.y < GRID_H


func is_wall(t: Vector2i) -> bool:
	return walls.has(t)


func enemy_at(t: Vector2i) -> Variant:
	for e in enemies:
		if e["pos"] == t:
			return e
	return null


func is_occupied(t: Vector2i) -> bool:
	if player.get("pos", Vector2i(-99, -99)) == t:
		return true
	return enemy_at(t) != null


func chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func adjacent(a: Vector2i, b: Vector2i) -> bool:
	return chebyshev(a, b) == 1


func _signi(v: int) -> int:
	return 1 if v > 0 else (-1 if v < 0 else 0)


# Satu langkah (8 arah) menuju target — BFS dari target, jadi selalu
# memutar lewat celah dinding (bukan greedy yang bisa terjebak di balik
# dinding). Tile yang dihuni unit lain tidak bisa dilewati; tile asal dan
# tile target sendiri dikecualikan. Mengembalikan Vector2i.ZERO kalau
# tidak ada langkah yang mendekatkan.
func _step_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	var dist := {to: 0}
	var queue: Array[Vector2i] = [to]
	var i := 0
	while i < queue.size():
		var cur: Vector2i = queue[i]
		i += 1
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt := cur + Vector2i(dx, dy)
				if not in_bounds(nt) or is_wall(nt) or dist.has(nt):
					continue
				if nt != from and is_occupied(nt):
					continue
				dist[nt] = int(dist[cur]) + 1
				queue.append(nt)
	var best := Vector2i.ZERO
	var best_d := 9999
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nt := from + Vector2i(dx, dy)
			if not in_bounds(nt) or is_wall(nt) or is_occupied(nt):
				continue
			if dist.has(nt) and int(dist[nt]) < best_d:
				best_d = int(dist[nt])
				best = Vector2i(dx, dy)
	return best


# --- Input -----------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if screen != "dungeon":
			return
		var t := _mouse_to_tile()
		if t != hover_tile:
			hover_tile = t
			board.queue_redraw()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_on_board_click()
		return
	if event is InputEventKey:
		# Keyboard hanya bonus — semua aksi ada tombolnya.
		if screen != "dungeon":
			return
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			match k.keycode:
				KEY_V:
					_use_spirit_vision()
				KEY_SPACE:
					_player_wait()
				KEY_R:
					start_game()


func _mouse_to_tile() -> Vector2i:
	var local: Vector2 = get_global_mouse_position() - BOARD_ORIGIN
	var t := Vector2i(int(floor(local.x / TILE)), int(floor(local.y / TILE)))
	if in_bounds(t):
		return t
	return Vector2i(-1, -1)


func _on_board_click() -> void:
	if screen != "dungeon" or phase != "player":
		return
	var t := _mouse_to_tile()
	if t.x < 0:
		return
	# Ability yang menunggu target: tap diarahkan ke ability itu dulu.
	if targeting != "":
		_handle_targeting_click(t)
		return
	# Halusinasi (Madness 30-59): sosok palsu — hilang saat diserang.
	if not hallucination.is_empty() and hallucination.get("pos") == t:
		if adjacent(player["pos"], t):
			hallucination = {}
			_log("Halusinasi itu buyar saat kau menyerangnya!")
			_update_hud()
			board.queue_redraw()
			_end_player_turn()
		else:
			_log("Sosok itu... terlalu jauh. Apakah itu nyata?")
		return
	var e = enemy_at(t)
	if e != null:
		if adjacent(player["pos"], t):
			_player_attack(e)
		else:
			_log("Terlalu jauh — dekati dulu musuh itu.")
		return
	if is_wall(t):
		_log("Dinding menghalangi jalan.")
		return
	if is_occupied(t):
		return
	if adjacent(player["pos"], t):
		_player_move(t)
	else:
		_log("Terlalu jauh — kamu hanya bisa bergerak 1 tile.")


# --- Aksi pemain -----------------------------------------------------------
# Kontrol Tubuh (Clown S8): gerakan pertama tidak mengakhiri giliran —
# pemain boleh bergerak 2x per giliran.
func _player_move(t: Vector2i) -> void:
	if phase != "player":
		return
	if _maybe_whisper_hijack():
		return
	player["pos"] = t
	_log("Kamu bergerak.")
	if _has_body_control() and moves_left > 1:
		moves_left -= 1
		_log("Kontrol Tubuh: kau masih bisa bergerak 1 tile lagi.")
		_update_hud()
		board.queue_redraw()
		return
	_end_player_turn()


func _player_attack(e: Dictionary) -> void:
	if phase != "player":
		return
	if _maybe_whisper_hijack():
		return
	_mark_first_attack()
	var dmg := MELEE_DMG + (SPIRIT_BONUS if spirit_buff else 0)
	if spirit_buff:
		spirit_buff = false
		_log("Spirit Vision memperkuat seranganmu! (+%d)" % SPIRIT_BONUS)
	e["hp"] -= dmg
	_log("Kamu menyerang %s: -%d HP." % [e["name"], dmg])
	if e["hp"] <= 0:
		_kill_enemy(e)
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Musuh gugur: hapus dari papan + beri loot (lihat _grant_loot).
# Tahap 3: bunuh musuh ritual (Wraith di S9, Beyonder Liar di S8)
# menandai ritual Sequence itu selesai (sekali per kenaikan).
func _kill_enemy(e: Dictionary) -> void:
	enemies.erase(e)
	_log("%s gugur." % e["name"])
	_grant_loot(e)
	var seq := _player_sequence()
	var rtype := _ritual_target_for(seq)
	if rtype != "" and str(e.get("type", "")) == rtype and not _ritual_done_for(seq):
		var rd: Dictionary = save_state.data.get("ritual_done", {})
		rd[str(seq)] = true
		save_state.data["ritual_done"] = rd
		_log("Ritual %s→%s SELESAI! (%s gugur — syarat ritual terpenuhi.)" % [
			_sequence_name(seq), _sequence_name(seq - 1), e["name"]])


# Loot saat musuh gugur (angka dari §4/§2 dokumen + data ENEMY_TYPES).
# Brigand -> emas 5-10; Wraith -> emas 10-15 + 50% Kristal Bintang;
# Beyonder Liar -> 1 Karakteristik Beyonder Seer; Lavos Squid -> 1 Darah Lavos.
# Beyonder Clown/Magician (Tahap 3) -> 1 Karakteristik Beyonder Clown/Magician.
func _grant_loot(e: Dictionary) -> void:
	var etype := str(e.get("type", ""))
	match etype:
		"brigand":
			var g := randi_range(5, 10)
			loot_gold += g
			_log("Loot: +%d emas." % g)
		"wraith":
			var g2 := randi_range(10, 15)
			loot_gold += g2
			_log("Loot: +%d emas." % g2)
			if randf() < 0.5:
				loot_items["star_crystal"] = int(loot_items.get("star_crystal", 0)) + 1
				_log("Loot: Kristal Bintang x1.")
		"beyonder_liar":
			loot_characteristics.append("characteristic_seer")
			_log("Loot: Karakteristik Beyonder Seer mengendap!")
		"beyonder_clown":
			loot_characteristics.append("characteristic_clown")
			_log("Loot: Karakteristik Beyonder Clown mengendap!")
		"beyonder_magician":
			loot_characteristics.append("characteristic_magician")
			_log("Loot: Karakteristik Beyonder Magician mengendap!")
		"lavos_squid":
			loot_items["lavos_blood"] = int(loot_items.get("lavos_blood", 0)) + 1
			_log("Loot: Darah Lavos Squid x1.")


func _loot_text() -> String:
	var parts: Array[String] = []
	if loot_gold > 0:
		parts.append("+%d emas" % loot_gold)
	for id in loot_items.keys():
		parts.append("%s x%d" % [str(GameData.ITEMS[id]["name"]), int(loot_items[id])])
	for cid in loot_characteristics:
		parts.append(str(GameData.ITEMS[cid]["name"]))
	if parts.is_empty():
		return ""
	return "Loot: " + ", ".join(parts)


# Spirit Vision: aksi bebas (tidak menghabiskan giliran), tapi mahal:
# 3 Spirituality + 10 Madness. Menandai semua musuh (cincin emas) dan
# memberi +3 damage pada serangan berikutnya.
func _use_spirit_vision() -> void:
	if phase != "player":
		return
	if spirit_buff:
		_log("Spirit Vision sudah aktif.")
		return
	if player["sp"] < SPIRIT_COST:
		_log("Spirituality tidak cukup (butuh %d)." % SPIRIT_COST)
		return
	player["sp"] -= SPIRIT_COST
	var mad_gain := _apply_ability_madness(SPIRIT_MADNESS)
	spirit_buff = true
	_log("Spirit Vision! Matamu melihat menembus kabut. (+%d Madness)" % mad_gain)
	_log("Seranganmu berikutnya +%d damage." % SPIRIT_BONUS)
	_update_hud()
	board.queue_redraw()
	_check_end()


# --- Ability S9–S7 (Tahap 2) ------------------------------------------------
# Aturan umum: ability aktif mengikuti pola _use_spirit_vision (cek phase,
# cek SP, ubah state, _update_hud, board.queue_redraw, _check_end).
# Ability tampil/aktif hanya kalau Sequence pemain sudah mencapainya:
# ability Sequence N bisa dipakai kalau sequence pemain <= N (9=Seer,
# 8=Clown, 7=Magician). Serangan (Paper Dagger, Air Bullet, Flame, Ilusi,
# Flaming Jump) menghabiskan giliran; Spirit Vision, Damage Transfer dan
# Paper Figurine adalah aksi bebas.
func _player_sequence() -> int:
	return int(player.get("sequence", 9))


func _has_body_control() -> bool:
	return _player_sequence() <= 8  # Kontrol Tubuh (Clown S8)


func _has_paper_as_weapons() -> bool:
	return _player_sequence() <= 7  # Kertas Jadi Senjata (Magician S7)


# Madness tambahan saat memakai ability. Tier Ambang (90-99): +5 Madness.
# Mengembalikan total Madness yang ditambahkan.
func _apply_ability_madness(base: int) -> int:
	var extra := 0
	if _madness_tier_index(int(player.get("madness", 0))) == 3:
		extra = AMBANG_MADNESS_EXTRA
	var total := base + extra
	if total > 0:
		player["madness"] = int(player.get("madness", 0)) + total
	return total


# --- Targeting (tap target di papan) ---------------------------------------
func _on_ability_button(ability_id: String) -> void:
	if phase != "player":
		return
	if targeting == ability_id:
		targeting = ""
		_log("Dibatalkan.")
		_update_hud()
		board.queue_redraw()
		return
	match ability_id:
		"damage_transfer":
			_use_damage_transfer()
		"paper_figurine_substitute":
			_use_paper_figurine()
		_:
			targeting = ability_id
			_log(_targeting_hint(ability_id))
			_update_hud()
			board.queue_redraw()


func _targeting_hint(ability_id: String) -> String:
	match ability_id:
		"paper_dagger":
			return "Paper Dagger: tap musuh dalam jangkauan 3 tile."
		"air_bullet":
			return "Air Bullet: tap musuh dalam jangkauan 4 tile."
		"flaming_jump":
			return "Flaming Jump: tap tile lantai dalam radius 5 di sebelah obor."
		"flame_controlling":
			return "Flame Controlling: tap tile dalam jangkauan 3 tile untuk dibakar."
		"illusion":
			return "Ilusi: tap tile kosong di sebelahmu."
	return ""


func _handle_targeting_click(t: Vector2i) -> void:
	match targeting:
		"paper_dagger":
			var e = enemy_at(t)
			if e == null:
				_log("Paper Dagger: pilih musuh sebagai target.")
				return
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["paper_dagger"]["range"]):
				_log("Paper Dagger: di luar jangkauan (maks 3 tile).")
				return
			_execute_paper_dagger(e)
		"air_bullet":
			var e2 = enemy_at(t)
			if e2 == null:
				_log("Air Bullet: pilih musuh sebagai target.")
				return
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["air_bullet"]["range"]):
				_log("Air Bullet: di luar jangkauan (maks 4 tile).")
				return
			_execute_air_bullet(e2)
		"flaming_jump":
			if _flaming_jump_targets().has(t):
				_execute_flaming_jump(t)
			else:
				_log("Flaming Jump: pilih tile lantai dalam radius 5 di sebelah obor.")
		"flame_controlling":
			if is_wall(t):
				_log("Flame Controlling: tidak bisa membakar dinding.")
			elif chebyshev(player["pos"], t) > int(GameData.ABILITIES["flame_controlling"]["range"]):
				_log("Flame Controlling: di luar jangkauan (maks 3 tile).")
			else:
				_execute_flame_controlling(t)
		"illusion":
			if _illusion_targets().has(t):
				_execute_illusion(t)
			else:
				_log("Ilusi: pilih tile kosong di sebelahmu.")


# Musuh dalam jangkauan `r` dari pemain (untuk disable tombol).
func _enemies_in_range(r: int) -> Array:
	var out: Array = []
	for e in enemies:
		if chebyshev(player["pos"], e["pos"]) <= r:
			out.append(e)
	return out


# Tile tujuan Flaming Jump yang valid: lantai, tidak dihuni, radius 5,
# bersebelahan dengan tile obor.
func _flaming_jump_targets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(GRID_W):
		for y in range(GRID_H):
			var t := Vector2i(x, y)
			if is_wall(t) or is_occupied(t):
				continue
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["flaming_jump"]["range"]):
				continue
			for torch in torches:
				if adjacent(t, torch):
					out.append(t)
					break
	return out


# Tile yang bisa dibakar Flame Controlling: lantai dalam jangkauan 3.
func _flame_tiles_in_range() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := int(GameData.ABILITIES["flame_controlling"]["range"])
	for x in range(GRID_W):
		for y in range(GRID_H):
			var t := Vector2i(x, y)
			if is_wall(t):
				continue
			if chebyshev(player["pos"], t) <= r:
				out.append(t)
	return out


# Tile tujuan Ilusi yang valid: tile kosong di sebelah pemain.
func _illusion_targets() -> Array[Vector2i]:
	return _free_adjacent_tiles(player["pos"])


# Apakah musuh `e` target yang valid untuk ability targeting aktif (board.gd).
func targeting_enemy_valid(e: Dictionary) -> bool:
	if targeting == "paper_dagger":
		return chebyshev(player["pos"], e["pos"]) <= int(GameData.ABILITIES["paper_dagger"]["range"])
	if targeting == "air_bullet":
		return chebyshev(player["pos"], e["pos"]) <= int(GameData.ABILITIES["air_bullet"]["range"])
	return false


# --- Eksekusi ability ------------------------------------------------------
# Paper Dagger (Clown S8): 2 SP, jangkauan 3, 6 damage. Butuh 1 kertas —
# kecuali Magician S7 (Kertas Jadi Senjata: tidak mengonsumsi kertas).
func _execute_paper_dagger(e: Dictionary) -> void:
	if phase != "player":
		return
	if player["sp"] < 2:
		_log("Spirituality tidak cukup untuk Paper Dagger (butuh 2).")
		return
	if _player_sequence() == 8 and not save_state.has_item("paper", 1):
		_log("Paper Dagger butuh 1 kertas (beli di toko).")
		return
	if chebyshev(player["pos"], e["pos"]) > 3:
		_log("Paper Dagger: target di luar jangkauan.")
		return
	_mark_first_attack()
	player["sp"] -= 2
	if _player_sequence() == 8:
		save_state.take_item("paper", 1)
	_apply_ability_madness(0)
	var dmg := int(GameData.ABILITIES["paper_dagger"]["damage"])
	e["hp"] -= dmg
	_log("Paper Dagger! Belati kertas menghantam %s: -%d HP." % [e["name"], dmg])
	if e["hp"] <= 0:
		_kill_enemy(e)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Air Bullet (Magician S7): 3 SP, jangkauan 4, 8 damage, cooldown 2 giliran.
func _execute_air_bullet(e: Dictionary) -> void:
	if phase != "player":
		return
	if player["sp"] < 3:
		_log("Spirituality tidak cukup untuk Air Bullet (butuh 3).")
		return
	if int(cooldowns.get("air_bullet", 0)) > 0:
		_log("Air Bullet masih cooldown.")
		return
	if chebyshev(player["pos"], e["pos"]) > 4:
		_log("Air Bullet: target di luar jangkauan.")
		return
	_mark_first_attack()
	player["sp"] -= 3
	cooldowns["air_bullet"] = int(GameData.ABILITIES["air_bullet"]["cooldown"])
	_apply_ability_madness(0)
	var dmg := int(GameData.ABILITIES["air_bullet"]["damage"])
	e["hp"] -= dmg
	_log("Air Bullet! Tembakan udara menghantam %s: -%d HP. (Letusan terdengar jauh...)" % [e["name"], dmg])
	if e["hp"] <= 0:
		_kill_enemy(e)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Damage Transfer (Magician S7): 5 SP, 1x per pertarungan, aksi bebas.
# Perisai: serangan fatal berikutnya dibatalkan, HP sisa 1.
func _use_damage_transfer() -> void:
	if phase != "player":
		return
	if bool(once_used.get("damage_transfer", false)):
		_log("Damage Transfer sudah terpakai di pertarungan ini.")
		return
	if damage_transfer_active:
		_log("Damage Transfer sudah aktif.")
		return
	if player["sp"] < 5:
		_log("Spirituality tidak cukup untuk Damage Transfer (butuh 5).")
		return
	player["sp"] -= 5
	_apply_ability_madness(0)
	once_used["damage_transfer"] = true
	damage_transfer_active = true
	_log("Damage Transfer aktif — serangan fatal berikutnya akan dipindahkan (HP sisa 1).")
	_update_hud()
	board.queue_redraw()
	_check_end()


# Flaming Jump (Magician S7): 4 SP, cooldown 3, teleport ke tile lantai
# dalam radius 5 yang bersebelahan dengan tile obor.
func _execute_flaming_jump(t: Vector2i) -> void:
	if phase != "player":
		return
	if player["sp"] < 4:
		_log("Spirituality tidak cukup untuk Flaming Jump (butuh 4).")
		return
	if int(cooldowns.get("flaming_jump", 0)) > 0:
		_log("Flaming Jump masih cooldown.")
		return
	if not _flaming_jump_targets().has(t):
		_log("Flaming Jump: tile tujuan tidak valid.")
		return
	player["sp"] -= 4
	cooldowns["flaming_jump"] = int(GameData.ABILITIES["flaming_jump"]["cooldown"])
	_apply_ability_madness(0)
	player["pos"] = t
	_log("Flaming Jump! Kau melompat lewat api.")
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Paper Figurine Substitute (Magician S7): 4 SP, 1x per pertarungan, aksi
# bebas. Butuh 1 boneka kertas. Serangan berikutnya yang mengenai pemain
# dibatalkan + pemain pindah 1 tile acak yang aman.
func _use_paper_figurine() -> void:
	if phase != "player":
		return
	if bool(once_used.get("paper_figurine_substitute", false)):
		_log("Paper Figurine Substitute sudah terpakai di pertarungan ini.")
		return
	if figurine_active:
		_log("Boneka kertas sudah terpasang.")
		return
	if player["sp"] < 4:
		_log("Spirituality tidak cukup untuk Paper Figurine (butuh 4).")
		return
	if not save_state.has_item("paper_figurine", 1):
		_log("Paper Figurine butuh 1 boneka kertas (beli di toko).")
		return
	player["sp"] -= 4
	save_state.take_item("paper_figurine", 1)
	_apply_ability_madness(0)
	once_used["paper_figurine_substitute"] = true
	figurine_active = true
	prep_done = true  # Tahap 3: boneka terpasang = persiapan Magician
	_log("Boneka kertas terpasang — serangan berikutnya akan mengenai boneka itu.")
	_update_hud()
	board.queue_redraw()
	_check_end()


# Flame Controlling (Magician S7): 2 SP, jangkauan 3. Bakar 1 tile — siapa
# pun di tile itu kena 3 damage/giliran x 2 giliran (musuh DAN kamu).
func _execute_flame_controlling(t: Vector2i) -> void:
	if phase != "player":
		return
	if player["sp"] < 2:
		_log("Spirituality tidak cukup untuk Flame Controlling (butuh 2).")
		return
	if is_wall(t) or chebyshev(player["pos"], t) > 3:
		_log("Flame Controlling: tile tidak valid.")
		return
	player["sp"] -= 2
	_apply_ability_madness(0)
	flames[t] = FLAME_TURNS
	prep_done = true  # Tahap 3: api dinyalakan = persiapan Magician
	_log("Api menyala di tile itu selama %d giliran." % FLAME_TURNS)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Ilusi (Magician S7): 3 SP, durasi 2 giliran. Buat ilusi di 1 tile —
# musuh menyerang ilusi dulu; ilusi hilang setelah 1 serangan.
func _execute_illusion(t: Vector2i) -> void:
	if phase != "player":
		return
	if player["sp"] < 3:
		_log("Spirituality tidak cukup untuk Ilusi (butuh 3).")
		return
	if illusion_tile.x >= 0:
		_log("Ilusi sudah ada di papan.")
		return
	if not _illusion_targets().has(t):
		_log("Ilusi: tile tidak valid.")
		return
	player["sp"] -= 3
	_apply_ability_madness(0)
	illusion_tile = t
	illusion_turns = ILLUSION_TURNS
	prep_done = true  # Tahap 3: ilusi dibuat = persiapan Magician
	_log("Ilusi dirimu muncul di kabut — musuh akan menyerangnya dulu.")
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# --- Efek tier Madness (§6 dokumen) -----------------------------------------
# 30-59 Gelisah: 1 musuh palsu (halusinasi) muncul; hilang saat diserang.
# 60-89 Gangguan: bisikan — 10% aksi pemain diganti aksi acak (lihat
#   _maybe_whisper_hijack) + Divinasi bisa salah (lihat _divination_reveal).
# 90-99 Ambang: overlay kabut tebal (board.gd) + semua ability +5 Madness
#   (lihat _apply_ability_madness). 100 = kalah (sudah ada, _check_end).
func _madness_tier_index(m: int) -> int:
	for i in range(GameData.MADNESS_TIERS.size()):
		var t: Dictionary = GameData.MADNESS_TIERS[i]
		if m >= int(t["min"]) and m <= int(t["max"]):
			return i
	return 0


# Halusinasi: muncul saat Madness masuk tier Gelisah, hilang saat Madness
# keluar dari tier itu atau saat diserang (lihat _on_board_click).
func _update_hallucination() -> void:
	var tier := _madness_tier_index(int(player.get("madness", 0)))
	if tier == 1:
		if hallucination.is_empty():
			var spots: Array[Vector2i] = []
			for t in _reachable_floor_tiles(player["pos"]):
				if chebyshev(t, player["pos"]) < 2:
					continue
				if is_occupied(t) or torches.has(t):
					continue
				spots.append(t)
			if not spots.is_empty():
				hallucination = {"pos": spots[randi() % spots.size()]}
				_log("Sosok samar muncul di kabut... apakah itu nyata?")
				tier_effects_seen.append("hallucination")
				board.queue_redraw()
	else:
		if not hallucination.is_empty():
			hallucination = {}
			board.queue_redraw()


# Bisikan (tier Gangguan): 10% aksi gerak/serang diganti aksi acak.
# Mengembalikan true kalau aksi asli diganti (pemanggil harus return).
func _maybe_whisper_hijack() -> bool:
	if _madness_tier_index(int(player.get("madness", 0))) != 2:
		return false
	if randf() >= WHISPER_CHANCE:
		return false
	_do_whisper_hijack()
	return true


func _do_whisper_hijack() -> void:
	tier_effects_seen.append("whisper")
	_log("Bisikan mengacaukan langkahmu...")
	if randf() < 0.5:
		var dest := _random_safe_tile_around(player["pos"])
		if dest.x >= 0:
			player["pos"] = dest
			_log("...kakimu melangkah sendiri ke arah yang salah.")
		else:
			_log("...kau terpaku di tempat.")
	else:
		_log("...kau terpaku, menahan napas.")
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


func _player_wait() -> void:
	if phase != "player":
		return
	_log("Kamu menunggu, menahan napas...")
	_end_player_turn()


# Kabur: keluar dungeon kembali ke desa TANPA reward. Kontrak tetap aktif.
# Loot yang sudah terkumpul tetap milikmu.
func _flee_dungeon() -> void:
	if phase == "over":
		return
	var lt := _loot_text()
	_sync_combat_to_state()
	save_state.save()
	phase = "over"
	show_screen("village")
	village_msg.text = "Kau kabur dari dungeon tanpa hadiah." + (
		" " + lt + " tetap milikmu." if lt != "" else "") + " Kontrak masih aktif."
	_update_hud()


# --- Alur giliran ----------------------------------------------------------
func _end_player_turn() -> void:
	if phase != "player":
		return
	# Tahap 3 (Clown): giliran berakhir dengan HP <25% tanpa kabur.
	_on_clown_turn_ended()
	_update_hud()
	board.queue_redraw()
	if _check_end():
		return
	phase = "enemy"
	_enemy_phase()


func _enemy_phase() -> void:
	for e in enemies.duplicate():
		if phase == "over":
			return
		if not enemies.has(e):
			continue
		if not fast:
			await get_tree().create_timer(0.3).timeout
		if phase == "over":
			return
		_enemy_act(e)
		_update_hud()
		board.queue_redraw()
		if _check_end():
			return
	if phase == "over":
		return
	_start_player_turn()


func _enemy_act(e: Dictionary) -> void:
	var p: Vector2i = player["pos"]
	# Ilusi: musuh menyerang ilusi dulu kalau bersebelahan dengannya.
	if illusion_tile.x >= 0 and adjacent(e["pos"], illusion_tile):
		illusion_tile = Vector2i(-1, -1)
		illusion_turns = 0
		_log("%s menyerang ilusimu — ilusi hancur!" % e["name"])
		return
	if adjacent(e["pos"], p):
		# Kontrol Tubuh (Clown S8): +25% peluang musuh meleset.
		if _has_body_control() and randf() < BODY_CONTROL_DODGE:
			_log("%s menyerang, tapi kau menghindar (Kontrol Tubuh)!" % e["name"])
			return
		# Paper Figurine Substitute: batalkan serangan + pindah 1 tile acak yang aman.
		if figurine_active:
			figurine_active = false
			var dest := _random_safe_tile_around(p)
			if dest.x >= 0:
				player["pos"] = dest
			_log("Boneka kertas menggantikanmu! %s menyerang boneka itu — kau berpindah." % e["name"])
			return
		# Damage Transfer: serangan fatal dibatalkan, HP sisa 1.
		if damage_transfer_active and int(player["hp"]) - int(e["dmg"]) <= 0:
			damage_transfer_active = false
			player["hp"] = 1
			player["madness"] = mini(player["madness"] + HIT_MADNESS, PLAYER_MAX_MADNESS)
			_log("Damage Transfer! Luka fatal dipindahkan — HP-mu sisa 1. (+%d Madness)" % HIT_MADNESS)
			return
		player["hp"] -= e["dmg"]
		player["madness"] = mini(player["madness"] + HIT_MADNESS, PLAYER_MAX_MADNESS)
		_log("%s menyerangmu: -%d HP. (+%d Madness)" % [e["name"], e["dmg"], HIT_MADNESS])
		return
	# Musuh lambat (Wraith, Lavos Squid): hanya bergerak tiap giliran musuh ke-2.
	if bool(e.get("slow", false)):
		e["skip"] = not e.get("skip", false)
		if e["skip"]:
			_log("%s bergerak perlahan..." % e["name"])
			return
	var step := _step_toward(e["pos"], p)
	if step != Vector2i.ZERO:
		e["pos"] = e["pos"] + step


func _start_player_turn() -> void:
	turn += 1
	player["sp"] = mini(player["sp"] + SP_REGEN, PLAYER_MAX_SP)
	# Cooldown ability berkurang 1 tiap giliran.
	for k in cooldowns.keys():
		cooldowns[k] = maxi(int(cooldowns[k]) - 1, 0)
	# Api (Flame Controlling): siapa pun di tile api kena 3 damage, lalu api berkurang.
	if not flames.is_empty():
		for t in flames.keys():
			if player.get("pos") == t:
				player["hp"] -= FLAME_DMG
				_log("Api membakarmu: -%d HP." % FLAME_DMG)
			else:
				var fe = enemy_at(t)
				if fe != null:
					fe["hp"] -= FLAME_DMG
					_log("Api membakar %s: -%d HP." % [fe["name"], FLAME_DMG])
					if fe["hp"] <= 0:
						_kill_enemy(fe)
			flames[t] = int(flames[t]) - 1
		for t in flames.keys():
			if int(flames[t]) <= 0:
				flames.erase(t)
		if _check_end():
			return
	# Ilusi memudar setelah durasinya habis.
	if illusion_tile.x >= 0:
		illusion_turns -= 1
		if illusion_turns <= 0:
			illusion_tile = Vector2i(-1, -1)
			_log("Ilusi memudar menjadi kabut.")
	moves_left = 2 if _has_body_control() else 1
	phase = "player"
	_log("— Giliran %d —" % turn)
	# Intuisi Bahaya (pasif Seer): musuh yang bersebelahan akan menyerang
	# di fase musuh — ditandai cincin merah (board.gd) + satu baris log.
	var dangers: Array = []
	for e in enemies:
		if adjacent(player["pos"], e["pos"]):
			dangers.append(e)
	if not dangers.is_empty():
		var names: Array[String] = []
		for e in dangers:
			names.append(str(e["name"]))
		_log("Intuisimu berteriak: %s akan menyerang!" % ", ".join(names))
	_update_hud()
	board.queue_redraw()


func _check_end() -> bool:
	if enemies.is_empty():
		_win()
		return true
	if player["hp"] <= 0:
		_lose("hp")
		return true
	if player["madness"] >= PLAYER_MAX_MADNESS:
		_lose("madness")
		return true
	return false


func _win() -> void:
	phase = "over"
	end_reason = "win"
	# Hadiah dari kontrak aktif (GameData.CONTRACTS).
	var cid: String = str(save_state.data.get("active_contract", ""))
	var reward_text := ""
	if cid != "" and GameData.CONTRACTS.has(cid):
		var c: Dictionary = GameData.CONTRACTS[cid]
		save_state.add_gold(int(c["reward_gold"]))
		var items: Dictionary = c["reward_items"]
		for id in items.keys():
			save_state.add_item(id, int(items[id]))
		var done: Array = save_state.data.get("contracts_done", [])
		done.append(cid)
		save_state.data["contracts_done"] = done
		save_state.data["active_contract"] = ""
		save_state.data["divination_used"] = false
		reward_text = "\n\nHadiah: %d emas + %s" % [int(c["reward_gold"]), _items_text(items)]
	# Tahap 3 (Seer): dungeon selesai sebagai Seer = pencernaan +10%.
	if int(save_state.data.get("sequence", 9)) == 9:
		_add_digestion(DIGEST_SEER_DUNGEON, "Seer: dungeon selesai — prinsip Seer.")
	var loot_text := _loot_text()
	_sync_combat_to_state()
	save_state.save()
	end_title.text = "MENANG"
	end_text.text = ("Semua musuh gugur. Kabut pun surut — untuk malam ini.\n"
		+ "Kontrak selesai." + reward_text
		+ ("\n" + loot_text if loot_text != "" else ""))
	end_button.text = "Kembali ke Desa"
	_log("MENANG! Semua musuh gugur." + reward_text)
	end_panel.visible = true
	_update_hud()
	board.queue_redraw()


func _lose(kind: String) -> void:
	phase = "over"
	end_reason = kind
	# Kalah: HP pulih 50% saat kembali ke desa, Madness tetap.
	_sync_combat_to_state()
	save_state.data["hp"] = int(int(save_state.data.get("max_hp", PLAYER_MAX_HP)) * LOSE_HP_RESTORE_FRAC)
	# Tahap 3: kalah karena HP 0 — 25% satu anchor acak yang tersisa hilang.
	# Anchor hilang: Madness +10 langsung (di save), batas aman −10/anchor.
	var anchor_msg := ""
	if kind == "hp":
		var anchors: Array = save_state.data.get("anchors", [])
		var alive: Array = []
		for a in anchors:
			if not bool(a.get("lost", false)):
				alive.append(a)
		if not alive.is_empty() and randf() < ANCHOR_LOSS_CHANCE:
			var lost_one: Dictionary = alive[randi() % alive.size()]
			lost_one["lost"] = true
			save_state.data["madness"] = mini(
				int(save_state.data.get("madness", 0)) + ANCHOR_LOSS_MADNESS,
				PLAYER_MAX_MADNESS)
			var remaining := 0
			for a in anchors:
				if not bool(a.get("lost", false)):
					remaining += 1
			anchor_msg = ("\n\nANCHOR HILANG: %s! Kemanusiaanmu terkikis — "
				+ "Madness +10, batas aman kini %d.") % [
				str(lost_one.get("name", "?")), _safe_madness_limit()]
			if remaining == 0:
				anchor_msg += ("\nSEMUA anchor hilang! Tidak ada lagi yang "
					+ "mengingatkanmu siapa dirimu. Jaga kewarasanmu — atau kau akan hilang selamanya.")
			_log("Anchor hilang: %s! Madness +10, batas aman kini %d." % [
				str(lost_one.get("name", "?")), _safe_madness_limit()])
	save_state.save()
	end_title.text = "KALAH"
	if kind == "madness":
		end_text.text = ("KEHILANGAN KENDALI — Kabut menelan pikiranmu.\n"
			+ "Kau mendengar bisikan yang tak seharusnya ada.\n"
			+ "Sang Seer... menjadi sesuatu yang lain.\n\n"
			+ "HP pulih 50% saat kembali ke desa. Madness tetap.")
		_log("KALAH — Madness penuh. Kau kehilangan kendali.")
	else:
		end_text.text = ("Sang Seer gugur di kegelapan dungeon.\n"
			+ "Kabut abu-abu menutup segalanya.\n\n"
			+ "HP pulih 50% saat kembali ke desa. Madness tetap." + anchor_msg)
		_log("KALAH — HP habis. Sang Seer gugur.")
	end_button.text = "Kembali ke Desa"
	end_panel.visible = true
	_update_hud()
	board.queue_redraw()


# Kembali ke desa dari panel akhir dungeon.
func _on_return_to_village() -> void:
	end_panel.visible = false
	show_screen("village")


# --- Progresi Tahap 3: acting + pencernaan, ritual, minum potion -----------
# Pencernaan 0–100% per Sequence saat ini (reset ke 0 tiap naik Sequence).
# Prinsip acting tiap Sequence (§4 dokumen):
#   Seer: Divinasi sebelum ekspedisi (+20%, maks 5x) / dungeon selesai (+10%).
#   Clown: akhiri giliran dengan HP <25% tanpa kabur (+34%/giliran).
#   Magician: pertarungan dimulai dengan persiapan (api/ilusi/boneka)
#     sebelum serangan pertama (+34%/pertarungan).
func _add_digestion(amount: int, reason: String) -> int:
	var cur := int(save_state.data.get("digestion", 0))
	if cur >= 100:
		return 0
	var gained := mini(amount, 100 - cur)
	save_state.data["digestion"] = cur + gained
	_log("Pencernaan +%d%% (%d%%): %s" % [gained, cur + gained, reason])
	return gained


func _acting_principle_text(seq: int) -> String:
	match seq:
		9:
			return "Seer: ramal sebelum ekspedisi (+20%%, maks 5x) / selesaikan dungeon (+10%%)."
		8:
			return "Clown: akhiri giliran dengan HP <25%% tanpa kabur (+34%%/giliran)."
		7:
			return "Magician: mulai pertarungan dengan persiapan sebelum serangan pertama (+34%%)."
	return "—"


# Seer: Divinasi dipakai sebelum ekspedisi. Dipanggil _on_divination()
# (1x per ekspedisi) dan langsung oleh autotest progresi (5x = 100%).
# Mengembalikan persen pencernaan yang didapat (0 kalau sudah penuh/maks).
func _on_divination_used() -> int:
	if int(save_state.data.get("sequence", 9)) != 9:
		return 0
	if int(save_state.data.get("digestion", 0)) >= 100:
		return 0
	var count := int(save_state.data.get("divination_count", 0))
	if count >= DIGEST_SEER_DIVINATION_MAX:
		return 0
	save_state.data["divination_count"] = count + 1
	return _add_digestion(DIGEST_SEER_DIVINATION,
		"Divinasi dipakai sebelum ekspedisi — prinsip Seer.")


# Clown: dipanggil tiap giliran pemain berakhir (_end_player_turn).
# Bertahan dengan HP <25% tanpa kabur = +34% (3 giliran ≈ 100%).
func _on_clown_turn_ended() -> int:
	if _player_sequence() != 8:
		return 0
	var max_hp := int(player.get("max_hp", PLAYER_MAX_HP))
	if int(player.get("hp", 0)) * 4 >= max_hp:
		return 0  # HP >= 25% — tidak dihitung
	return _add_digestion(DIGEST_CLOWN_TURN,
		"Clown: bertahan satu giliran dengan HP di bawah 25% tanpa kabur.")


# Tandai serangan pertama pertarungan ini (melee / Paper Dagger / Air Bullet).
# Kalau Magician sudah menyiapkan (prep_done), pencernaan +34%.
func _mark_first_attack() -> void:
	if attacked_this_combat:
		return
	attacked_this_combat = true
	_on_magician_first_attack()


func _on_magician_first_attack() -> void:
	if _player_sequence() != 7:
		return
	if not prep_done:
		return
	_add_digestion(DIGEST_MAGICIAN_PREP,
		"Magician: pertarungan dimulai dengan persiapan — prinsip Magician.")


# Ritual sederhana (§5 dokumen, v1): S9→S8 bunuh 1 Wraith, S8→S7 bunuh
# 1 Beyonder Liar — masing-masing dalam satu dungeon, sekali per kenaikan.
func _ritual_target_for(seq: int) -> String:
	match seq:
		9:
			return "wraith"
		8:
			return "beyonder_liar"
	return ""


func _ritual_done_for(seq: int) -> bool:
	var rd: Dictionary = save_state.data.get("ritual_done", {})
	return bool(rd.get(str(seq), false))


func _ritual_status_text(seq: int) -> String:
	if seq <= 7:
		return "Ritual: kau sudah Sequence 7 (Magician) — maks Fase 1."
	var rtype := _ritual_target_for(seq)
	var rname := str(GameData.ENEMY_TYPES[rtype]["name"]) if rtype != "" else "?"
	var done := _ritual_done_for(seq)
	return "Ritual %s→%s: %s — bunuh 1 %s dalam satu dungeon." % [
		_sequence_name(seq), _sequence_name(seq - 1),
		"SELESAI ✓" if done else "BELUM ✗", rname]


# Anchor (§6 dokumen): 3 anchor awal; tiap anchor hilang menurunkan batas
# aman Madness permanen −10. Batas aman hanya info + pemicu Madness +10
# saat anchor hilang (lihat _lose) — kalah tetap di Madness 100.
func _lost_anchor_count() -> int:
	var n := 0
	for a in save_state.data.get("anchors", []):
		if bool(a.get("lost", false)):
			n += 1
	return n


func _safe_madness_limit() -> int:
	return PLAYER_MAX_MADNESS - ANCHOR_SAFE_MADNESS * _lost_anchor_count()


func _anchor_status_text() -> String:
	var parts: Array[String] = []
	for a in save_state.data.get("anchors", []):
		var mark := "✗ hilang" if bool(a.get("lost", false)) else "✓"
		parts.append("%s %s" % [str(a.get("name", "?")), mark])
	return " · ".join(parts)


# --- Minum potion → naik Sequence ------------------------------------------
# Potion Sequence BERIKUTNYA: potion_s8 saat S9, potion_s7 saat S8.
func _next_potion_id() -> String:
	match int(save_state.data.get("sequence", 9)):
		9:
			return "potion_s8"
		8:
			return "potion_s7"
	return ""


# Tombol MINUM di layar brew. Syarat tampil jelas di panel brew; kalau
# pencernaan <100% atau ritual belum selesai, tombol tetap bisa ditekan
# tapi muncul panel konfirmasi peringatan dulu.
func _on_drink_button_pressed() -> void:
	var seq := int(save_state.data.get("sequence", 9))
	if seq <= 7:
		brew_msg.text = "Kau sudah Sequence 7 (Magician) — maks Fase 1."
		return
	var potion_id := _next_potion_id()
	if not save_state.has_item(potion_id, 1):
		brew_msg.text = "Kau belum punya %s — brew dulu di bengkel ini." % str(GameData.ITEMS[potion_id]["name"])
		return
	var dig := int(save_state.data.get("digestion", 0))
	var ritual_ok := _ritual_done_for(seq)
	if dig >= 100 and ritual_ok:
		_drink_potion("")
		return
	var warn := "Kau akan meminum %s sebelum siap:\n" % str(GameData.ITEMS[potion_id]["name"])
	if not ritual_ok:
		warn += "• Ritual BELUM selesai — minum sekarang OTOMATIS GAGAL (potion hangus, Madness +30).\n"
	if dig < 100:
		warn += "• Pencernaan baru %d%% — peluang GAGAL 50%% (potion hangus, Madness +30).\n" % dig
	warn += "\nMinum saja, atau batal dan siapkan dulu?"
	_show_popup("PERINGATAN — MINUM POTION", warn, "confirm_drink", "MINUM SAJA", "BATAL")


# Minum potion Sequence berikutnya. force_result ("success"/"fail"/"")
# hanya dipakai autotest — di game nyata hasil ditentukan syarat:
# ritual belum selesai = otomatis gagal; pencernaan <100% = 50% gagal;
# syarat terpenuhi = berhasil. Potion selalu hangus (berhasil/gagal).
# Berhasil: Sequence naik, max HP +5 & HP penuh, max SP +2 & SP penuh,
# Madness +20, digestion reset 0, ritual Sequence baru di-reset.
# Gagal: Madness +30. Madness 100 saat minum = kehilangan kendali.
func _drink_potion(force_result: String = "") -> void:
	var seq := int(save_state.data.get("sequence", 9))
	if seq <= 7:
		brew_msg.text = "Kau sudah Sequence 7 (Magician) — maks Fase 1."
		return
	var next_seq := seq - 1
	var potion_id := _next_potion_id()
	if not save_state.has_item(potion_id, 1):
		brew_msg.text = "Kau tidak punya %s." % str(GameData.ITEMS[potion_id]["name"])
		return
	var dig := int(save_state.data.get("digestion", 0))
	var ritual_ok := _ritual_done_for(seq)
	var result := ""
	if force_result != "":
		result = force_result
	elif not ritual_ok:
		result = "fail"
	elif dig < 100:
		result = "fail" if randf() < DRINK_FAIL_CHANCE else "success"
	else:
		result = "success"
	save_state.take_item(potion_id, 1)  # potion hangus — berhasil atau gagal
	if result == "success":
		save_state.data["sequence"] = next_seq
		var new_max_hp := int(save_state.data.get("max_hp", PLAYER_MAX_HP)) + SEQ_UP_HP
		var new_max_sp := int(save_state.data.get("max_sp", PLAYER_MAX_SP)) + SEQ_UP_SP
		save_state.data["max_hp"] = new_max_hp
		save_state.data["hp"] = new_max_hp
		save_state.data["max_sp"] = new_max_sp
		save_state.data["sp"] = new_max_sp
		var new_mad := mini(int(save_state.data.get("madness", 0)) + DRINK_MADNESS, PLAYER_MAX_MADNESS)
		save_state.data["madness"] = new_mad
		save_state.data["digestion"] = 0
		save_state.data["divination_count"] = 0
		var rd: Dictionary = save_state.data.get("ritual_done", {})
		rd.erase(str(next_seq))  # ritual Sequence baru mulai dari belum
		save_state.data["ritual_done"] = rd
		save_state.save()
		_refresh_brew()
		_log("NAIK SEQUENCE! Kau kini %s (Sequence %d)." % [_sequence_name(next_seq), next_seq])
		if new_mad >= PLAYER_MAX_MADNESS:
			_show_lose_control("Potion berhasil — kau kini %s — tapi Madness mencapai 100 di saat yang sama." % _sequence_name(next_seq))
			return
		var abilities_text := ""
		if next_seq == 8:
			abilities_text = "Ability baru: Paper Dagger (lempar belati kertas, 2 SP, butuh 1 kertas)."
		elif next_seq == 7:
			abilities_text = "Mantra baru: Air Bullet, Damage Transfer, Flaming Jump, Paper Figurine, Flame Controlling, Ilusi."
		brew_msg.text = "NAIK SEQUENCE! Kau kini %s (Sequence %d)." % [_sequence_name(next_seq), next_seq]
		_show_popup("NAIK SEQUENCE!",
			"Kau kini %s — Sequence %d!\n%s\nMax HP +%d (%d), Max SP +%d (%d), HP/SP penuh.\nMadness +%d (sekarang %d)." % [
				_sequence_name(next_seq), next_seq, abilities_text,
				SEQ_UP_HP, new_max_hp, SEQ_UP_SP, new_max_sp,
				DRINK_MADNESS, new_mad],
			"drink_success", "LANJUTKAN")
	else:
		var fail_mad := mini(int(save_state.data.get("madness", 0)) + DRINK_FAIL_MADNESS, PLAYER_MAX_MADNESS)
		save_state.data["madness"] = fail_mad
		save_state.save()
		_refresh_brew()
		_log("Minum potion GAGAL! Potion hangus. Madness +30.")
		if fail_mad >= PLAYER_MAX_MADNESS:
			_show_lose_control("Potion gagal — dan Madness mencapai 100.")
			return
		var reason := ""
		if not ritual_ok:
			reason = "Ritual belum selesai."
		elif dig < 100:
			reason = "Pencernaan baru %d%% (butuh 100%%)." % dig
		brew_msg.text = "Minum potion GAGAL! %s Potion hangus. Madness +30." % reason
		_show_popup("MINUM GAGAL",
			"Potion hangus — bahan harus dicari ulang.\n%s\nMadness +%d (sekarang %d)." % [
				reason, DRINK_FAIL_MADNESS, fail_mad],
			"drink_fail", "LANJUTKAN")


# --- Panel popup generik ----------------------------------------------------
func _show_popup(title: String, text: String, mode: String, primary_text: String, secondary_text: String = "") -> void:
	popup_mode = mode
	popup_title.text = title
	popup_text.text = text
	popup_primary.text = primary_text
	popup_secondary.visible = secondary_text != ""
	if secondary_text != "":
		popup_secondary.text = secondary_text
	popup_panel.visible = true


func _on_popup_primary() -> void:
	match popup_mode:
		"confirm_drink":
			popup_panel.visible = false
			_drink_potion("")
		"lose_control":
			popup_panel.visible = false
			_on_new_game()
		_:
			popup_panel.visible = false


func _on_popup_secondary() -> void:
	popup_panel.visible = false


# Madness 100 saat minum potion: kehilangan kendali — run berakhir.
# Satu-satunya jalan: mulai run baru.
func _show_lose_control(detail: String) -> void:
	_log("KEHILANGAN KENDALI — Madness 100. Run berakhir.")
	_show_popup("KEHILANGAN KENDALI",
		"%s\nKabut menelan pikiranmu — sang Beyonder menjadi sesuatu yang lain.\n\nRun ini berakhir." % detail,
		"lose_control", "MULAI RUN BARU")


# --- Helper teks -----------------------------------------------------------
func _sequence_name(seq: int) -> String:
	match seq:
		9:
			return "Seer"
		8:
			return "Clown"
		7:
			return "Magician"
	return "Sequence %d" % seq


func _madness_tier_name(m: int) -> String:
	for t in GameData.MADNESS_TIERS:
		if m >= int(t["min"]) and m <= int(t["max"]):
			return str(t["name"])
	return "Tenang"


func _items_text(items: Dictionary) -> String:
	var parts: Array[String] = []
	for id in items.keys():
		var nm := str(id)
		if GameData.ITEMS.has(id):
			nm = str(GameData.ITEMS[id]["name"])
		parts.append("%s x%d" % [nm, int(items[id])])
	return ", ".join(parts)

# --- Log & HUD dungeon -----------------------------------------------------
func _log(msg: String) -> void:
	log_lines.append(msg)
	if log_lines.size() > 5:
		log_lines.remove_at(0)
	if log_label != null:
		log_label.text = "\n".join(log_lines)


func _update_hud() -> void:
	if hp_bar == null:
		return
	var hp: int = int(player.get("hp", 0))
	var sp: int = int(player.get("sp", 0))
	var mad: int = int(player.get("madness", 0))
	var max_hp: int = int(player.get("max_hp", PLAYER_MAX_HP))
	var max_sp: int = int(player.get("max_sp", PLAYER_MAX_SP))
	hp_bar.value = 100.0 * maxi(hp, 0) / max_hp
	hp_label.text = "HP %d/%d" % [maxi(hp, 0), max_hp]
	sp_bar.value = 100.0 * sp / max_sp
	sp_label.text = "Spirituality %d/%d" % [sp, max_sp]
	mad_bar.value = 100.0 * mad / PLAYER_MAX_MADNESS
	mad_label.text = "Madness %d/%d (%s)" % [mad, PLAYER_MAX_MADNESS, _madness_tier_name(mad)]
	if mad_tier_label != null:
		var tier_descs := ["tanpa efek", "halusinasi muncul", "bisikan mengacaukan aksi",
			"kabut tebal · ability +5 Madness", "kehilangan kendali"]
		mad_tier_label.text = "%s — %s" % [_madness_tier_name(mad), tier_descs[_madness_tier_index(mad)]]
	if _has_body_control():
		turn_label.text = "Giliran %d · gerak x%d" % [turn, moves_left]
	else:
		turn_label.text = "Giliran %d" % turn
	buff_label.visible = spirit_buff
	spirit_button.disabled = phase != "player" or spirit_buff or sp < SPIRIT_COST
	wait_button.disabled = phase != "player"
	if enemy_status != null:
		if enemies.is_empty():
			enemy_status.text = "Musuh: — (semua gugur)"
		else:
			var parts: Array[String] = []
			for e in enemies:
				parts.append("%s HP %d/%d" % [e["name"], maxi(int(e["hp"]), 0), int(e["max_hp"])])
			enemy_status.text = "Musuh: " + "  ·  ".join(parts)
	# Intuisi Bahaya: posisi musuh yang bersebelahan (cincin merah di board.gd).
	danger_tiles.clear()
	for e in enemies:
		if adjacent(player["pos"], e["pos"]):
			danger_tiles.append(e["pos"])
	_update_ability_buttons()
	_update_passive_labels()
	_update_hallucination()


# Tombol ability: aktif/nonaktif + teks cooldown mengikuti state combat.
func _update_ability_buttons() -> void:
	for id in ability_buttons.keys():
		var b: Button = ability_buttons[id]
		var a: Dictionary = GameData.ABILITIES[id]
		var dis := phase != "player"
		var cd := int(cooldowns.get(id, 0))
		if cd > 0:
			dis = true
		if int(player.get("sp", 0)) < int(a["cost_sp"]):
			dis = true
		if bool(once_used.get(id, false)):
			dis = true
		match id:
			"paper_dagger":
				if _player_sequence() == 8 and not save_state.has_item("paper", 1):
					dis = true
				if _enemies_in_range(int(a["range"])).is_empty():
					dis = true
			"air_bullet":
				if _enemies_in_range(int(a["range"])).is_empty():
					dis = true
			"damage_transfer":
				if damage_transfer_active:
					dis = true
			"flaming_jump":
				if _flaming_jump_targets().is_empty():
					dis = true
			"paper_figurine_substitute":
				if figurine_active:
					dis = true
				if not save_state.has_item("paper_figurine", 1):
					dis = true
			"flame_controlling":
				pass  # selalu ada tile lantai dalam jangkauan 3
			"illusion":
				if illusion_tile.x >= 0:
					dis = true
				if _illusion_targets().is_empty():
					dis = true
		b.disabled = dis
		var base := "%s · %d SP" % [_ability_short_name(id), int(a["cost_sp"])]
		if cd > 0:
			base += " (CD %d)" % cd
		elif bool(once_used.get(id, false)):
			base += " (terpakai)"
		if b.text != base:
			b.text = base


func _ability_short_name(ability_id: String) -> String:
	match ability_id:
		"paper_dagger":
			return "Paper Dagger"
		"air_bullet":
			return "Air Bullet"
		"damage_transfer":
			return "Damage Transfer"
		"flaming_jump":
			return "Flaming Jump"
		"paper_figurine_substitute":
			return "Figurine"
		"flame_controlling":
			return "Flame Control"
		"illusion":
			return "Ilusi"
	return str(GameData.ABILITIES[ability_id]["name"])


# Label pasif + niat musuh (Intuisi Bahaya+) + petunjuk targeting.
func _update_passive_labels() -> void:
	if passive_label == null:
		return
	var seq := _player_sequence()
	var passives: Array[String] = []
	passives.append("Intuisi Bahaya: musuh yang akan menyerang ditandai cincin merah.")
	if seq <= 8:
		passives.append("Kontrol Tubuh: 2 gerak/giliran, +25% hindaran.")
		passives.append("Intuisi Bahaya+: niat musuh terdekat terlihat di bawah.")
	if seq <= 7:
		passives.append("Kertas Jadi Senjata: Paper Dagger tanpa kertas.")
		passives.append("Napas Air + Tulang Lunak: pasif situasional (tanpa efek combat di Fase 1).")
	passive_label.text = "Pasif — " + " ".join(passives)
	if intent_label == null:
		return
	if seq <= 8 and not enemies.is_empty():
		var near = null
		var best := 999
		for e in enemies:
			var dd := chebyshev(player["pos"], e["pos"])
			if dd < best:
				best = dd
				near = e
		if near != null:
			var intent := "akan bergerak mendekat"
			if adjacent(player["pos"], near["pos"]):
				intent = "akan menyerang"
			elif bool(near.get("slow", false)) and not bool(near.get("skip", false)):
				intent = "akan melayang perlahan"
			intent_label.text = "Intuisi Bahaya+: %s %s." % [str(near["name"]), intent]
		else:
			intent_label.text = ""
	else:
		intent_label.text = ""
	if targeting_label == null:
		return
	if targeting != "":
		targeting_label.visible = true
		targeting_label.text = _targeting_hint(targeting) + " (Tap tombol lagi untuk batal.)"
	else:
		targeting_label.visible = false


func _make_bar(fill_color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = 100
	b.value = 100
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.12)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func _make_stat_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.75, 0.75, 0.82))
	return l


func _make_button(text: String, font_size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	return b


func _make_big_button(text: String) -> Button:
	var b := _make_button(text, 18)
	b.custom_minimum_size = Vector2(0, 56)
	return b


func _make_label(text: String, size: int = 14,
		col: Color = Color(0.82, 0.82, 0.88), center: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.04, 0.07, 1.0)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	return style


func _popup_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.11, 0.97)
	style.border_color = Color(0.5, 0.5, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	return style


# Satu screen baru: PanelContainer sepenuh layar + VBox di dalamnya.
# Mengembalikan VBox untuk diisi konten.
func _new_screen(sname: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", _panel_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	hud.add_child(p)
	screens[sname] = p
	p.visible = false
	return v


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	_build_dungeon_hud()
	_build_title_screen()
	_build_village_screen()
	_build_shop_screen()
	_build_contracts_screen()
	_build_brew_screen()
	_build_sefirah_screen()
	_build_end_panel()
	_build_popup_panel()


# --- HUD dungeon (portrait) ------------------------------------------------
# Judul + giliran (y=8) | 3 kolom stat (y=40/60) | tier Madness (y=84)
# info kontrak (y=116/150) | Papan: BOARD_ORIGIN (24,210), 672x448, berakhir y=658.
# Log (y=672) | tombol aksi (y=800) | status musuh (y=880) | footer (y=936)
# Panel Ability (y=968..1268): tombol ability + label pasif/intent/targeting.
func _build_dungeon_hud() -> void:
	dungeon_hud = Control.new()
	dungeon_hud.name = "DungeonHUD"
	dungeon_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	dungeon_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dungeon_hud)

	dungeon_title = _make_label("KABUT ABU-ABU", 20, Color(0.85, 0.85, 0.92))
	dungeon_title.position = Vector2(16, 8)
	dungeon_title.size = Vector2(520, 28)
	dungeon_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(dungeon_title)

	turn_label = _make_label("Giliran 1", 16, Color(0.75, 0.75, 0.82))
	turn_label.position = Vector2(560, 12)
	turn_label.size = Vector2(144, 24)
	turn_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dungeon_hud.add_child(turn_label)

	# 3 kolom stat: x = 16 / 252 / 488, lebar 220.
	var cols := [
		["HP", 16, Color(0.75, 0.2, 0.2)],
		["Spirituality", 252, Color(0.25, 0.45, 0.85)],
		["Madness", 488, Color(0.6, 0.3, 0.75)],
	]
	var bars: Array[ProgressBar] = []
	for c in cols:
		var b := _make_bar(c[2])
		b.position = Vector2(int(c[1]), 60)
		b.size = Vector2(220, 18)
		dungeon_hud.add_child(b)
		bars.append(b)
	# Label stat (nilai HP/SP/Madness) — referensi disimpan untuk _update_hud.
	# Ukuran eksplisit: tanpa size, autowrap label tanpa wadah me-wrap teks
	# per karakter (cacat terlihat di screenshot dungeon pertama).
	hp_label = _make_stat_label("HP")
	hp_label.position = Vector2(16, 40)
	hp_label.size = Vector2(220, 24)
	hp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(hp_label)
	sp_label = _make_stat_label("Spirituality")
	sp_label.position = Vector2(252, 40)
	sp_label.size = Vector2(220, 24)
	sp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(sp_label)
	mad_label = _make_stat_label("Madness")
	mad_label.position = Vector2(488, 40)
	mad_label.size = Vector2(220, 24)
	mad_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(mad_label)
	hp_bar = bars[0]
	sp_bar = bars[1]
	mad_bar = bars[2]

	buff_label = _make_label("◉ Spirit Vision AKTIF — serangan berikutnya +3 damage",
		14, Color(0.95, 0.8, 0.3))
	buff_label.position = Vector2(16, 84)
	buff_label.size = Vector2(460, 24)
	buff_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	buff_label.visible = false
	dungeon_hud.add_child(buff_label)

	# Tier Madness di bawah bar Madness (kolom kanan, sejajar buff label).
	mad_tier_label = _make_label("", 13, Color(0.78, 0.6, 0.95))
	mad_tier_label.position = Vector2(488, 84)
	mad_tier_label.size = Vector2(220, 24)
	mad_tier_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(mad_tier_label)

	dungeon_info = _make_label("", 16, Color(0.75, 0.75, 0.82))
	dungeon_info.position = Vector2(16, 116)
	dungeon_info.size = Vector2(688, 28)
	dungeon_hud.add_child(dungeon_info)

	var hint := _make_label("Tap tile di sebelahmu untuk bergerak, tap musuh untuk menyerang.",
		14, Color(0.65, 0.65, 0.72))
	hint.position = Vector2(16, 148)
	hint.size = Vector2(688, 24)
	dungeon_hud.add_child(hint)

	log_label = _make_label("", 14, Color(0.65, 0.65, 0.72))
	log_label.position = Vector2(16, 672)
	log_label.size = Vector2(688, 108)
	dungeon_hud.add_child(log_label)

	# Tombol aksi (satu baris, tinggi 56 — ramah sentuh).
	var row := HBoxContainer.new()
	row.position = Vector2(16, 800)
	row.size = Vector2(688, 56)
	row.add_theme_constant_override("separation", 12)
	dungeon_hud.add_child(row)

	spirit_button = _make_button("Spirit Vision")
	spirit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spirit_button.size_flags_stretch_ratio = 2.0
	spirit_button.pressed.connect(_use_spirit_vision)
	row.add_child(spirit_button)

	wait_button = _make_button("Tunggu")
	wait_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wait_button.pressed.connect(_player_wait)
	row.add_child(wait_button)

	var flee_button := _make_button("Kabur")
	flee_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flee_button.pressed.connect(_flee_dungeon)
	row.add_child(flee_button)

	var restart_button := _make_button("Restart")
	restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_button.pressed.connect(start_game)
	row.add_child(restart_button)

	enemy_status = _make_label("Musuh: —", 14, Color(0.75, 0.75, 0.82))
	enemy_status.position = Vector2(16, 880)
	enemy_status.size = Vector2(688, 48)
	dungeon_hud.add_child(enemy_status)

	var foot := _make_label("Spirit Vision: 3 Spirituality, +10 Madness, serangan berikut +3 damage.",
		13, Color(0.55, 0.55, 0.62))
	foot.position = Vector2(16, 936)
	foot.size = Vector2(688, 24)
	dungeon_hud.add_child(foot)

	# Panel Ability (Tahap 2): ruang kosong di bawah footer (y=968..1268).
	# Tombol min. tinggi 48 px, font 15 — hanya ability sesuai Sequence
	# pemain saat ini (dan di bawahnya) yang dibuat di sini.
	ability_panel = VBoxContainer.new()
	ability_panel.position = Vector2(16, 968)
	ability_panel.size = Vector2(688, 300)
	ability_panel.add_theme_constant_override("separation", 6)
	dungeon_hud.add_child(ability_panel)

	ability_panel.add_child(_make_label("ABILITY", 13, Color(0.55, 0.55, 0.62)))
	ability_grid = GridContainer.new()
	ability_grid.columns = 3
	ability_grid.add_theme_constant_override("h_separation", 8)
	ability_grid.add_theme_constant_override("v_separation", 8)
	ability_panel.add_child(ability_grid)
	passive_label = _make_label("", 13, Color(0.68, 0.68, 0.76))
	passive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability_panel.add_child(passive_label)
	intent_label = _make_label("", 13, Color(0.95, 0.8, 0.3))
	ability_panel.add_child(intent_label)
	targeting_label = _make_label("", 14, Color(0.95, 0.8, 0.3))
	targeting_label.visible = false
	ability_panel.add_child(targeting_label)


# Bangun ulang tombol ability sesuai Sequence pemain saat ini.
# Dipanggil start_game() dan saat Sequence berubah (autotest).
func _rebuild_ability_buttons() -> void:
	for c in ability_grid.get_children():
		ability_grid.remove_child(c)
		c.queue_free()
	ability_buttons.clear()
	var order := ["paper_dagger", "air_bullet", "damage_transfer", "flaming_jump",
		"paper_figurine_substitute", "flame_controlling", "illusion"]
	for id in order:
		var a: Dictionary = GameData.ABILITIES[id]
		if int(a["sequence"]) < _player_sequence():
			continue  # Sequence pemain belum mencapai ability ini
		if bool(a.get("passive", false)):
			continue
		var b := _make_button("%s · %d SP" % [_ability_short_name(id), int(a["cost_sp"])], 15)
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_ability_button.bind(id))
		ability_grid.add_child(b)
		ability_buttons[id] = b
	_update_hud()


# --- Screen: Title ---------------------------------------------------------
func _build_title_screen() -> void:
	var v := _new_screen("title")

	var t := _make_label("KABUT ABU-ABU", 36, Color(0.9, 0.9, 0.95), true)
	v.add_child(t)
	v.add_child(_make_label("Fase 1 — Seer, Sequence 9 · Jalur Fool",
		16, Color(0.7, 0.7, 0.78), true))
	v.add_child(_make_label(
		"Tingen, Kerajaan Loen, 1349. Kau anggota baru Nighthawks — seorang Beyonder Sequence 9 Jalur Seer.\n"
		+ "Korban ditemukan dengan karakteristiknya hilang. Ada yang memanen Beyonder.\n\n"
		+ "Ambil kontrak, siapkan bekal, masuki dungeon. Kumpulkan bahan, brew potion, dan naik Sequence —\n"
		+ "sebelum kabut abu-abu menelan kewarasanmu.",
		15, Color(0.82, 0.82, 0.88), true))
	v.add_child(_make_label(
		"CARA MAIN\n"
		+ "• Desa Tingen: ambil kontrak, beli bekal di toko, brew potion.\n"
		+ "• Dungeon: tap tile di sebelahmu untuk bergerak, tap musuh untuk menyerang.\n"
		+ "• Spirit Vision (tombol): 3 Spirituality, +10 Madness, serangan berikut +3 damage.\n"
		+ "• Ability baru terbuka saat Sequence naik (Clown S8, Magician S7) — panel Ability di dungeon.\n"
		+ "• Divinasi di desa (1x per ekspedisi) meramal isi dungeon sebelum berangkat.\n"
		+ "• Menang: kalahkan semua musuh. Kalah: HP habis, atau Madness 100 (kehilangan kendali).\n"
		+ "• Sefirah Castle: istirahat (Madness -30), kunjungi Anchor (-15), simpan permainan.",
		14, Color(0.68, 0.68, 0.76), true))

	var start_button := _make_big_button("MULAI")
	start_button.pressed.connect(_on_new_game)
	v.add_child(start_button)

	continue_button = _make_big_button("LANJUTKAN")
	continue_button.pressed.connect(_on_continue)
	v.add_child(continue_button)

	title_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(title_msg)


# --- Screen: Village (Tingen) ----------------------------------------------
func _build_village_screen() -> void:
	var v := _new_screen("village")

	v.add_child(_make_label("TINGEN", 32, Color(0.9, 0.9, 0.95), true))
	v.add_child(_make_label("Desa — Kerajaan Loen, 1349",
		15, Color(0.7, 0.7, 0.78), true))

	village_stats = _make_label("", 16)
	v.add_child(village_stats)

	var b_contracts := _make_big_button("Papan Kontrak")
	b_contracts.pressed.connect(func() -> void: show_screen("contracts"))
	v.add_child(b_contracts)

	var b_shop := _make_big_button("Toko")
	b_shop.pressed.connect(func() -> void: show_screen("shop"))
	v.add_child(b_shop)

	var b_brew := _make_big_button("Bengkel Brew")
	b_brew.pressed.connect(func() -> void: show_screen("brew"))
	v.add_child(b_brew)

	var b_inn := _make_big_button("Penginapan — Tidur (Pulihkan HP/SP + Simpan)")
	b_inn.pressed.connect(_on_sleep_inn)
	v.add_child(b_inn)

	var b_sefirah := _make_big_button("Sefirah Castle")
	b_sefirah.pressed.connect(func() -> void: show_screen("sefirah"))
	v.add_child(b_sefirah)

	var b_div := _make_big_button("Divinasi — Ramal Ekspedisi (1x)")
	b_div.pressed.connect(_on_divination)
	v.add_child(b_div)

	var b_dungeon := _make_big_button("Berangkat: Dungeon")
	b_dungeon.pressed.connect(_on_start_dungeon)
	v.add_child(b_dungeon)

	village_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(village_msg)
	v.add_child(_make_label("Semua aksi lewat tombol / tap. Keyboard opsional.",
		13, Color(0.55, 0.55, 0.62), true))


# --- Screen: Shop ----------------------------------------------------------
func _build_shop_screen() -> void:
	var v := _new_screen("shop")
	v.add_child(_make_label("TOKO", 28, Color(0.9, 0.9, 0.95), true))
	shop_gold = _make_label("", 16, Color(0.95, 0.8, 0.3), true)
	v.add_child(shop_gold)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	shop_rows = VBoxContainer.new()
	shop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_rows.add_theme_constant_override("separation", 8)
	scroll.add_child(shop_rows)
	shop_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(shop_msg)
	var back := _make_big_button("Kembali ke Desa")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Screen: Contracts -----------------------------------------------------
func _build_contracts_screen() -> void:
	var v := _new_screen("contracts")
	v.add_child(_make_label("PAPAN KONTRAK", 28, Color(0.9, 0.9, 0.95), true))
	v.add_child(_make_label("Satu kontrak aktif dalam satu waktu. Mengambil kontrak baru menggantikan yang lama.",
		14, Color(0.7, 0.7, 0.78), true))
	contracts_rows = VBoxContainer.new()
	contracts_rows.add_theme_constant_override("separation", 16)
	v.add_child(contracts_rows)
	contracts_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(contracts_msg)
	var back := _make_big_button("Kembali ke Desa")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Screen: Brew ----------------------------------------------------------
func _build_brew_screen() -> void:
	var v := _new_screen("brew")
	v.add_child(_make_label("BENGKEL BREW", 28, Color(0.9, 0.9, 0.95), true))
	v.add_child(_make_label("Gabungkan bahan sesuai resep menjadi potion. Lalu minum potion untuk naik Sequence — kalau pencernaanmu 100% dan ritualmu selesai.",
		14, Color(0.7, 0.7, 0.78), true))
	brew_owned = _make_label("", 15, Color(0.95, 0.8, 0.3), true)
	v.add_child(brew_owned)
	# Tahap 3: panel progresi — pencernaan + ritual + minum potion.
	brew_digestion_label = _make_label("", 15, Color(0.82, 0.82, 0.88), true)
	v.add_child(brew_digestion_label)
	brew_ritual_label = _make_label("", 15, Color(0.82, 0.82, 0.88), true)
	v.add_child(brew_ritual_label)
	brew_drink_reqs = _make_label("", 14, Color(0.68, 0.68, 0.76), true)
	v.add_child(brew_drink_reqs)
	brew_drink_button = _make_big_button("MINUM POTION")
	brew_drink_button.pressed.connect(_on_drink_button_pressed)
	v.add_child(brew_drink_button)
	# Daftar resep bisa panjang — pakai ScrollContainer seperti toko,
	# supaya tombol MINUM + "Kembali ke Desa" tetap terlihat.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	brew_rows = VBoxContainer.new()
	brew_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brew_rows.add_theme_constant_override("separation", 16)
	scroll.add_child(brew_rows)
	brew_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(brew_msg)
	var back := _make_big_button("Kembali ke Desa")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Screen: Sefirah Castle -----------------------------------------------
func _build_sefirah_screen() -> void:
	var v := _new_screen("sefirah")
	v.add_child(_make_label("SEFIRAH CASTLE", 28, Color(0.9, 0.9, 0.95), true))
	v.add_child(_make_label(
		"Di atas kabut abu-abu, di antara bintang-bintang. Istana kuno yang hanya bisa kau masuki.\n"
		+ "Di sini kabut tidak bisa menyentuhmu — tempat istirahat dan save point.",
		15, Color(0.82, 0.82, 0.88), true))
	sefirah_stats = _make_label("", 16)
	v.add_child(sefirah_stats)

	rest_button = _make_big_button("Istirahat — 1 Malam (Madness -30, HP/SP Penuh)")
	rest_button.pressed.connect(_on_rest_sefirah)
	v.add_child(rest_button)

	var save_btn := _make_big_button("Simpan Permainan")
	save_btn.pressed.connect(_on_save_sefirah)
	v.add_child(save_btn)

	v.add_child(_make_label("Kunjungi Anchor (Madness -15, pilih satu per kunjungan):",
		15, Color(0.82, 0.82, 0.88), true))
	for a in GameData.ANCHORS:
		var ab := _make_big_button("Kunjungi: %s" % str(a["name"]))
		ab.pressed.connect(_on_visit_anchor.bind(str(a["id"])))
		sefirah_anchor_buttons.append(ab)
		v.add_child(ab)

	sefirah_msg = _make_label("", 14, Color(0.95, 0.8, 0.3), true)
	v.add_child(sefirah_msg)
	var back := _make_big_button("Kembali ke Desa")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Panel akhir dungeon (menang/kalah) ------------------------------------
func _build_end_panel() -> void:
	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.custom_minimum_size = Vector2(560, 0)
	end_panel.add_theme_stylebox_override("panel", _popup_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	end_panel.add_child(vbox)

	end_title = _make_label("", 32, Color(0.9, 0.9, 0.95), true)
	vbox.add_child(end_title)
	end_text = _make_label("", 15, Color(0.82, 0.82, 0.88), true)
	vbox.add_child(end_text)
	end_button = _make_big_button("Kembali ke Desa")
	end_button.pressed.connect(_on_return_to_village)
	vbox.add_child(end_button)

	end_panel.visible = false
	hud.add_child(end_panel)


# --- Panel popup generik (Tahap 3: konfirmasi minum / hasil / kehilangan kendali) ---
func _build_popup_panel() -> void:
	popup_panel = PanelContainer.new()
	popup_panel.set_anchors_preset(Control.PRESET_CENTER)
	popup_panel.custom_minimum_size = Vector2(560, 0)
	popup_panel.add_theme_stylebox_override("panel", _popup_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	popup_panel.add_child(vbox)

	popup_title = _make_label("", 26, Color(0.9, 0.9, 0.95), true)
	vbox.add_child(popup_title)
	popup_text = _make_label("", 15, Color(0.82, 0.82, 0.88), true)
	vbox.add_child(popup_text)
	popup_primary = _make_big_button("LANJUTKAN")
	popup_primary.pressed.connect(_on_popup_primary)
	vbox.add_child(popup_primary)
	popup_secondary = _make_big_button("BATAL")
	popup_secondary.pressed.connect(_on_popup_secondary)
	vbox.add_child(popup_secondary)

	popup_panel.visible = false
	hud.add_child(popup_panel)

# --- Mesin screen ----------------------------------------------------------
func show_screen(sname: String) -> void:
	screen = sname
	for k in screens.keys():
		screens[k].visible = (k == sname)
	dungeon_hud.visible = (sname == "dungeon")
	board.visible = (sname == "dungeon")
	if sname != "dungeon":
		end_panel.visible = false
	match sname:
		"title":
			continue_button.visible = GameState.save_exists()
			title_msg.text = ""
		"village":
			_refresh_village()
		"shop":
			_refresh_shop()
		"contracts":
			_refresh_contracts()
		"brew":
			_refresh_brew()
		"sefirah":
			# Kunjungan baru: jatah istirahat & anchor di-reset.
			save_state.data["sefirah_rest_used"] = false
			save_state.data["sefirah_anchors_used"] = []
			_refresh_sefirah()


# --- Aksi title / village --------------------------------------------------
func _on_new_game() -> void:
	popup_panel.visible = false
	save_state.new_game()
	save_state.save()
	show_screen("village")


func _on_continue() -> void:
	if save_state.load():
		show_screen("village")
	else:
		title_msg.text = "Tidak ada simpanan yang bisa dilanjutkan."


func _refresh_village() -> void:
	var d: Dictionary = save_state.data
	var cid: String = str(d.get("active_contract", ""))
	var cname := "— (belum ada)"
	if cid != "" and GameData.CONTRACTS.has(cid):
		cname = str(GameData.CONTRACTS[cid]["name"])
	village_stats.text = ("Emas: %d emas\n"
		+ "Sequence: %d — %s (Jalur %s)\n"
		+ "Madness: %d/100 (%s) · Batas aman: %d\n"
		+ "HP: %d/%d    Spirituality: %d/%d\n"
		+ "Kontrak aktif: %s\n"
		+ "Pencernaan potion: %d%% — %s\n"
		+ "Anchor: %s") % [
		int(d.get("gold", 0)),
		int(d.get("sequence", 9)), _sequence_name(int(d.get("sequence", 9))),
		str(d.get("pathway", "Seer")),
		int(d.get("madness", 0)), _madness_tier_name(int(d.get("madness", 0))),
		_safe_madness_limit(),
		int(d.get("hp", 0)), int(d.get("max_hp", PLAYER_MAX_HP)),
		int(d.get("sp", 0)), int(d.get("max_sp", PLAYER_MAX_SP)),
		cname, int(d.get("digestion", 0)),
		_acting_principle_text(int(d.get("sequence", 9))),
		_anchor_status_text()]
	village_msg.text = ""


func _on_sleep_inn() -> void:
	save_state.data["hp"] = int(save_state.data.get("max_hp", PLAYER_MAX_HP))
	save_state.data["sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP))
	save_state.save()
	_refresh_village()
	village_msg.text = "Kau tidur nyenyak di penginapan. HP & Spirituality pulih penuh. Permainan disimpan."


func _on_start_dungeon() -> void:
	var cid: String = str(save_state.data.get("active_contract", ""))
	if cid == "":
		village_msg.text = "Ambil kontrak dulu di Papan Kontrak."
		return
	start_game()


# Divinasi (Seer S9): ramal sebelum berangkat — reveal komposisi musuh +
# gambaran ruangan dungeon berikutnya. 1x per ekspedisi; kalau Madness
# >= 60 (tier Gangguan), 1 info musuh dalam ramalan BISA SALAH.
# Penyederhanaan Tahap 2: tidak ada biaya SP di desa (SP hanya ada di
# combat) — lihat README.
func _on_divination() -> void:
	var cid: String = str(save_state.data.get("active_contract", ""))
	if cid == "" or not GameData.CONTRACTS.has(cid):
		village_msg.text = "Ambil kontrak dulu di Papan Kontrak sebelum meramal."
		return
	if bool(save_state.data.get("divination_used", false)):
		village_msg.text = "Kau sudah meramal ekspedisi ini (1x per ekspedisi)."
		return
	save_state.data["divination_used"] = true
	save_state.save()
	village_msg.text = _divination_reveal(cid)
	# Tahap 3 (Seer): Divinasi dipakai = pencernaan +20% (maks 5x).
	var gained := _on_divination_used()
	if gained > 0:
		village_msg.text += "\nPencernaan +%d%% (%d%%) — prinsip Seer: ramal sebelum ekspedisi." % [
			gained, int(save_state.data.get("digestion", 0))]
		save_state.save()
	elif int(save_state.data.get("sequence", 9)) == 9:
		village_msg.text += "\nPencernaan tidak bertambah (sudah 100% atau sudah 5x meramal sebagai Seer)."


func _divination_reveal(contract_id: String) -> String:
	var c: Dictionary = GameData.CONTRACTS[contract_id]
	var comp: Array = c["enemies"]
	var names: Array[String] = []
	for et in comp:
		names.append(str(GameData.ENEMY_TYPES[str(et)]["name"]))
	# Madness >= 60: 1 info palsu — satu nama musuh diganti tipe lain.
	var mad := int(save_state.data.get("madness", 0))
	if mad >= 60 and not names.is_empty():
		var types: Array = GameData.ENEMY_TYPES.keys()
		var idx := randi() % names.size()
		var wrong := str(GameData.ENEMY_TYPES[str(types[randi() % types.size()])]["name"])
		var guard := 0
		while wrong == names[idx] and guard < 10:
			wrong = str(GameData.ENEMY_TYPES[str(types[randi() % types.size()])]["name"])
			guard += 1
		names[idx] = wrong
	var dtype := str(c.get("dungeon", "reruntuhan"))
	var place := "Reruntuhan berdinding batu, lorong sempit di tengah" if dtype == "reruntuhan" else "Jalan desa yang terbuka"
	return ("Ramalan: %s\n%s. Musuh di dalam: %s.\nDua obor menyala di dalam — api untuk Flaming Jump." % [
		str(c["name"]), place, ", ".join(names)])


# --- Aksi toko -------------------------------------------------------------
func _refresh_shop() -> void:
	shop_gold.text = "Emas: %d" % int(save_state.data.get("gold", 0))
	shop_msg.text = ""
	for c in shop_rows.get_children():
		shop_rows.remove_child(c)
		c.queue_free()
	for id in GameData.ITEMS.keys():
		var it: Dictionary = GameData.ITEMS[id]
		if int(it["buy"]) <= 0:
			continue  # tidak dijual di toko (loot / hasil brew)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := _make_label(str(it["name"]), 15)
		info.add_child(nm)
		var pr := _make_label("Beli: %d emas  ·  Jual: %d emas  ·  Punya: %d" % [
			int(it["buy"]), int(it["sell"]), save_state.get_item_count(id)],
			13, Color(0.68, 0.68, 0.76))
		info.add_child(pr)
		row.add_child(info)
		var buy_b := _make_button("BELI", 16)
		buy_b.custom_minimum_size = Vector2(84, 48)
		buy_b.pressed.connect(_buy_item.bind(id))
		row.add_child(buy_b)
		var sell_b := _make_button("JUAL", 16)
		sell_b.custom_minimum_size = Vector2(84, 48)
		sell_b.pressed.connect(_sell_item.bind(id))
		row.add_child(sell_b)
		shop_rows.add_child(row)


func _buy_item(item_id: String) -> void:
	var it: Dictionary = GameData.ITEMS[item_id]
	var price: int = int(it["buy"])
	if int(save_state.data.get("gold", 0)) < price:
		shop_msg.text = "Emas tidak cukup untuk membeli %s (%d emas)." % [str(it["name"]), price]
		return
	save_state.add_gold(-price)
	save_state.add_item(item_id, 1)
	_refresh_shop()
	shop_msg.text = "Membeli %s (%d emas)." % [str(it["name"]), price]


func _sell_item(item_id: String) -> void:
	var it: Dictionary = GameData.ITEMS[item_id]
	if not save_state.has_item(item_id, 1):
		shop_msg.text = "Kau tidak punya %s untuk dijual." % str(it["name"])
		return
	save_state.take_item(item_id, 1)
	save_state.add_gold(int(it["sell"]))
	_refresh_shop()
	shop_msg.text = "Menjual %s (+%d emas)." % [str(it["name"]), int(it["sell"])]


# --- Aksi kontrak ----------------------------------------------------------
func _refresh_contracts() -> void:
	contracts_msg.text = ""
	for c in contracts_rows.get_children():
		contracts_rows.remove_child(c)
		c.queue_free()
	var active: String = str(save_state.data.get("active_contract", ""))
	for id in GameData.CONTRACTS.keys():
		var ct: Dictionary = GameData.CONTRACTS[id]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(_make_label(str(ct["name"]), 18, Color(0.9, 0.9, 0.95)))
		box.add_child(_make_label(str(ct["desc"]), 14))
		box.add_child(_make_label("Hadiah: %d emas + %s" % [
			int(ct["reward_gold"]), _items_text(ct["reward_items"])],
			14, Color(0.95, 0.8, 0.3)))
		if id == active:
			var on := _make_big_button("AKTIF ✓ — Kontrak ini sedang kau jalankan")
			on.disabled = true
			box.add_child(on)
		else:
			var take := _make_big_button("AMBIL KONTRAK")
			take.pressed.connect(_take_contract.bind(id))
			box.add_child(take)
		contracts_rows.add_child(box)


func _take_contract(contract_id: String) -> void:
	save_state.data["active_contract"] = contract_id
	save_state.data["divination_used"] = false  # ekspedisi baru: boleh meramal lagi
	_refresh_contracts()
	contracts_msg.text = "Kontrak diambil: %s. Berangkat dari desa saat siap." % str(GameData.CONTRACTS[contract_id]["name"])


# --- Aksi brew -------------------------------------------------------------
# Jumlah bahan yang dimiliki — Karakteristik Beyonder dibaca dari
# data["characteristics"] (loot dungeon), bahan lain dari inventory.
# Dipakai _refresh_brew (tampilan ✓/✗) dan _brew_recipe.
func _ingredient_count(item_id: String) -> int:
	if str(item_id).begins_with("characteristic_"):
		var ch: Dictionary = save_state.data.get("characteristics", {})
		return int(ch.get(item_id, 0))
	return save_state.get_item_count(item_id)


func _refresh_brew() -> void:
	brew_msg.text = ""
	var owned_parts: Array[String] = []
	for pid in ["potion_s9", "potion_s8", "potion_s7"]:
		var n: int = save_state.get_item_count(pid)
		if n > 0:
			owned_parts.append("%s x%d" % [str(GameData.ITEMS[pid]["name"]), n])
	# Karakteristik Beyonder yang dimiliki juga tampil (bahan utama S8/S7).
	var ch_owned: Dictionary = save_state.data.get("characteristics", {})
	for cid in ch_owned.keys():
		if int(ch_owned[cid]) > 0:
			owned_parts.append("%s x%d" % [str(GameData.ITEMS[cid]["name"]), int(ch_owned[cid])])
	brew_owned.text = "Potion dimiliki: " + (", ".join(owned_parts) if not owned_parts.is_empty() else "—")
	# Tahap 3: panel progresi (pencernaan + ritual + syarat minum).
	var seq := int(save_state.data.get("sequence", 9))
	var dig := int(save_state.data.get("digestion", 0))
	brew_digestion_label.text = "Pencernaan: %d%% — prinsip: %s" % [dig, _acting_principle_text(seq)]
	brew_ritual_label.text = _ritual_status_text(seq)
	if seq <= 7:
		brew_drink_reqs.text = "Kau sudah Sequence 7 (Magician) — maks Fase 1."
		brew_drink_button.text = "SUDAH SEQUENCE 7 — MAKS FASE 1"
		brew_drink_button.disabled = true
	else:
		var potion_id := _next_potion_id()
		var has_potion := save_state.has_item(potion_id, 1)
		var ritual_ok := _ritual_done_for(seq)
		brew_drink_reqs.text = ("Syarat minum %s:\n(a) punya potion: %s · (b) pencernaan 100%%: %d%% %s · (c) ritual selesai: %s\n"
			+ "Minum sebelum siap: pencernaan <100%% = 50%% gagal; ritual belum = otomatis gagal. Gagal = potion hangus, Madness +30.") % [
			str(GameData.ITEMS[potion_id]["name"]),
			"✓" if has_potion else "✗ (brew dulu)",
			dig, "✓" if dig >= 100 else "✗",
			"✓" if ritual_ok else "✗"]
		brew_drink_button.text = "MINUM %s" % str(GameData.ITEMS[potion_id]["name"]).to_upper()
		brew_drink_button.disabled = not has_potion
	for c in brew_rows.get_children():
		brew_rows.remove_child(c)
		c.queue_free()
	for rid in GameData.RECIPES.keys():
		var r: Dictionary = GameData.RECIPES[rid]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(_make_label(str(r["name"]), 18, Color(0.9, 0.9, 0.95)))
		box.add_child(_make_label(str(r["desc"]), 13, Color(0.68, 0.68, 0.76)))
		var ings: Dictionary = r["ingredients"]
		var lines: Array[String] = []
		var complete := true
		for iid in ings.keys():
			var need: int = int(ings[iid])
			var have: int = _ingredient_count(iid)
			if have < need:
				complete = false
			var mark := "✓" if have >= need else "✗"
			lines.append("%s %s %d/%d" % [mark, str(GameData.ITEMS[iid]["name"]), have, need])
		box.add_child(_make_label("\n".join(lines), 14))
		var brew_b := _make_big_button("BREW")
		brew_b.disabled = not complete
		brew_b.pressed.connect(_brew_recipe.bind(rid))
		box.add_child(brew_b)
		brew_rows.add_child(box)


func _brew_recipe(recipe_id: String) -> void:
	var r: Dictionary = GameData.RECIPES[recipe_id]
	var ings: Dictionary = r["ingredients"]
	var missing: Array[String] = []
	for iid in ings.keys():
		if _ingredient_count(iid) < int(ings[iid]):
			missing.append(str(GameData.ITEMS[iid]["name"]))
	if not missing.is_empty():
		brew_msg.text = "Bahan kurang: " + ", ".join(missing) + "."
		return
	for iid in ings.keys():
		# Karakteristik Beyonder diambil dari data["characteristics"],
		# bahan lain dari inventory.
		if str(iid).begins_with("characteristic_"):
			var ch: Dictionary = save_state.data.get("characteristics", {})
			ch[iid] = int(ch.get(iid, 0)) - int(ings[iid])
			if int(ch[iid]) <= 0:
				ch.erase(iid)
			save_state.data["characteristics"] = ch
		else:
			save_state.take_item(iid, int(ings[iid]))
	save_state.add_item(str(r["result"]), 1)
	_refresh_brew()
	brew_msg.text = "Berhasil brew %s! Potion masuk ke inventory." % str(GameData.ITEMS[str(r["result"])]["name"])


# --- Aksi Sefirah Castle ---------------------------------------------------
func _refresh_sefirah() -> void:
	var d: Dictionary = save_state.data
	sefirah_stats.text = ("Madness: %d/100 (%s) · Batas aman: %d\nHP: %d/%d    Spirituality: %d/%d\nAnchor: %s") % [
		int(d.get("madness", 0)), _madness_tier_name(int(d.get("madness", 0))),
		_safe_madness_limit(),
		int(d.get("hp", 0)), int(d.get("max_hp", PLAYER_MAX_HP)),
		int(d.get("sp", 0)), int(d.get("max_sp", PLAYER_MAX_SP)),
		_anchor_status_text()]
	rest_button.disabled = bool(d.get("sefirah_rest_used", false))
	var used: Array = d.get("sefirah_anchors_used", [])
	var anchors: Array = d.get("anchors", [])
	for i in range(sefirah_anchor_buttons.size()):
		var aid: String = str(GameData.ANCHORS[i]["id"])
		var lost := false
		var aname := str(GameData.ANCHORS[i]["name"])
		for a in anchors:
			if str(a.get("id", "")) == aid and bool(a.get("lost", false)):
				lost = true
		sefirah_anchor_buttons[i].disabled = used.has(aid) or lost
		sefirah_anchor_buttons[i].text = "Kunjungi: %s (HILANG)" % aname if lost else "Kunjungi: %s" % aname


func _on_rest_sefirah() -> void:
	if bool(save_state.data.get("sefirah_rest_used", false)):
		sefirah_msg.text = "Kau sudah istirahat di kunjungan ini. Kembali ke desa dulu, lalu datang lagi."
		return
	save_state.data["madness"] = maxi(int(save_state.data.get("madness", 0)) - SEFIRAH_REST_MADNESS, 0)
	save_state.data["hp"] = int(save_state.data.get("max_hp", PLAYER_MAX_HP))
	save_state.data["sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP))
	save_state.data["sefirah_rest_used"] = true
	save_state.save()
	_refresh_sefirah()
	sefirah_msg.text = "Kau beristirahat semalam di Sefirah Castle. Madness -30, HP/SP pulih penuh. Permainan disimpan."


func _on_visit_anchor(anchor_id: String) -> void:
	var used: Array = save_state.data.get("sefirah_anchors_used", [])
	if used.has(anchor_id):
		sefirah_msg.text = "Anchor ini sudah kau kunjungi di kunjungan ini."
		return
	var aname := anchor_id
	var lost := false
	for a in save_state.data.get("anchors", []):
		if str(a.get("id", "")) == anchor_id:
			aname = str(a.get("name", anchor_id))
			lost = bool(a.get("lost", false))
	if lost:
		sefirah_msg.text = "%s sudah hilang — tidak ada lagi yang bisa kau kunjungi di sana." % aname
		return
	used.append(anchor_id)
	save_state.data["sefirah_anchors_used"] = used
	save_state.data["madness"] = maxi(int(save_state.data.get("madness", 0)) - SEFIRAH_ANCHOR_MADNESS, 0)
	_refresh_sefirah()
	sefirah_msg.text = "Kau mengingat %s. Hatimu tenang kembali. Madness -15." % aname


func _on_save_sefirah() -> void:
	if save_state.save():
		sefirah_msg.text = "Permainan disimpan di Sefirah Castle."
	else:
		sefirah_msg.text = "Gagal menyimpan permainan."


# --- Tes otomatis (headless) -----------------------------------------------
func _take_screenshot() -> void:
	save_state.new_game()
	if autotest_mode == "screenshot-village":
		show_screen("village")
	elif autotest_mode == "screenshot-shop":
		show_screen("shop")
	elif autotest_mode == "screenshot-contracts":
		show_screen("contracts")
	elif autotest_mode == "screenshot-brew":
		# Layar brew S9: pencernaan 100%, ritual S9->S8 selesai,
		# potion S8 sudah di-brew — tombol MINUM siap.
		save_state.data["digestion"] = 100
		var rd: Dictionary = {"9": true}
		save_state.data["ritual_done"] = rd
		var ings: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
		for iid in ings.keys():
			# Karakteristik ke data["characteristics"] (seperti hasil buru),
			# suplemen ke inventory — sesuai _brew_recipe.
			if str(iid).begins_with("characteristic_"):
				var ch: Dictionary = save_state.data.get("characteristics", {})
				ch[iid] = int(ch.get(iid, 0)) + int(ings[iid])
				save_state.data["characteristics"] = ch
			else:
				save_state.add_item(iid, int(ings[iid]))
		_brew_recipe("potion_s8")
		show_screen("brew")
	else:
		if autotest_mode == "screenshot-abilities":
			# Dungeon Magician S7 + Madness 35 (tier Gelisah + halusinasi)
			# untuk verifikasi visual panel Ability.
			save_state.data["sequence"] = 7
			save_state.add_item("paper", 3)
			save_state.add_item("paper_figurine", 1)
			save_state.data["madness"] = 35
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		if autotest_mode == "screenshot-abilities":
			var foe = enemies[0]
			var spot := _find_free_tile_near(1)
			if spot.x >= 0:
				foe["pos"] = spot  # musuh di sebelah pemain: cincin Intuisi Bahaya
			player["madness"] = 35
			_update_hud()
			board.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	var img := get_viewport().get_texture().get_image()
	var path := "/tmp/lotm-shot.png"
	if autotest_mode == "screenshot-village":
		path = "/tmp/lotm-shot-village.png"
	elif autotest_mode == "screenshot-abilities":
		path = "/tmp/lotm-shot-abilities.png"
	elif autotest_mode == "screenshot-brew":
		path = "/tmp/lotm-shot-brew.png"
	elif autotest_mode == "screenshot-shop":
		path = "/tmp/lotm-shot-shop.png"
	elif autotest_mode == "screenshot-contracts":
		path = "/tmp/lotm-shot-contracts.png"
	img.save_png(path)
	print("SCREENSHOT saved: " + path)
	get_tree().quit(0)


func _run_autotest() -> void:
	if autotest_mode == "autotest-progression":
		await _autotest_progression()
		return

	if autotest_mode == "autotest-progression-fail":
		await _autotest_progression_fail()
		return

	if autotest_mode == "autotest-shop":
		save_state.new_game()
		var gold_before: int = int(save_state.data["gold"])
		_buy_item("food")
		if int(save_state.data["gold"]) == gold_before - int(GameData.ITEMS["food"]["buy"]) \
				and save_state.get_item_count("food") == 1:
			print("AUTOTEST autotest-shop: PASS - beli 1 makanan, emas %d -> %d, food x1." % [gold_before, int(save_state.data["gold"])])
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-shop: FAIL - gold=%d food=%d (harap gold=%d food=1)." % [
				int(save_state.data["gold"]), save_state.get_item_count("food"),
				gold_before - int(GameData.ITEMS["food"]["buy"])])
			get_tree().quit(1)
		return

	if autotest_mode == "autotest-brew":
		save_state.new_game()
		var ings: Dictionary = GameData.RECIPES["potion_s9"]["ingredients"]
		for iid in ings.keys():
			save_state.add_item(iid, int(ings[iid]))
		_brew_recipe("potion_s9")
		if save_state.get_item_count("potion_s9") == 1 \
				and save_state.get_item_count("lavos_blood") == 0 \
				and save_state.get_item_count("star_crystal") == 0:
			print("AUTOTEST autotest-brew: PASS - brew potion S9, potion masuk inventory, bahan terpakai.")
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-brew: FAIL - potion_s9=%d lavos_blood=%d star_crystal=%d." % [
				save_state.get_item_count("potion_s9"),
				save_state.get_item_count("lavos_blood"),
				save_state.get_item_count("star_crystal")])
			get_tree().quit(1)
		return

	if autotest_mode == "autotest-abilities":
		save_state.new_game()
		save_state.data["sequence"] = 8
		save_state.add_item("paper", 3)
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		# --- Paper Dagger (Clown S8): musuh dalam jangkauan 3 ---
		var foe = enemies[0]
		var spot := _find_free_tile_near(3)
		if spot.x >= 0:
			foe["pos"] = spot
		var hp_before: int = int(foe["hp"])
		var paper_before: int = save_state.get_item_count("paper")
		_execute_paper_dagger(foe)
		await get_tree().process_frame
		var ok_dagger := int(foe["hp"]) == hp_before - int(GameData.ABILITIES["paper_dagger"]["damage"]) \
			and save_state.get_item_count("paper") == paper_before - 1
		# --- Air Bullet (Magician S7) ---
		save_state.data["sequence"] = 7
		player["sequence"] = 7
		player["sp"] = 10
		_rebuild_ability_buttons()
		var foe2 = null
		for e in enemies:
			foe2 = e
			break
		var ok_bullet := false
		if foe2 != null:
			var spot2 := _find_free_tile_near(4)
			if spot2.x >= 0:
				foe2["pos"] = spot2
			var hp2: int = int(foe2["hp"])
			_execute_air_bullet(foe2)
			await get_tree().process_frame
			ok_bullet = int(foe2["hp"]) == hp2 - int(GameData.ABILITIES["air_bullet"]["damage"])
		if ok_dagger and ok_bullet:
			print("AUTOTEST autotest-abilities: PASS - Paper Dagger -%d HP & kertas -1; Air Bullet -%d HP." % [
				int(GameData.ABILITIES["paper_dagger"]["damage"]),
				int(GameData.ABILITIES["air_bullet"]["damage"])])
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-abilities: FAIL - dagger=%s bullet=%s." % [str(ok_dagger), str(ok_bullet)])
			get_tree().quit(1)
		return

	if autotest_mode == "autotest-madness-tier":
		save_state.new_game()
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		# Tier Gelisah (30-59): halusinasi harus muncul + tercatat.
		player["madness"] = 35
		_update_hud()
		var hallu_ok := not hallucination.is_empty() and tier_effects_seen.has("hallucination")
		var tier1_ok := _madness_tier_name(35) == "Gelisah"
		# Tier Gangguan (60-89): nama tier benar + jalur bisikan dieksekusi.
		player["madness"] = 65
		_update_hud()
		var tier2_ok := _madness_tier_name(65) == "Gangguan"
		_do_whisper_hijack()
		await get_tree().process_frame
		var whisper_ok := tier_effects_seen.has("whisper")
		# Mainkan beberapa giliran tanpa crash.
		var guard2 := 0
		while phase != "over" and guard2 < 20:
			guard2 += 1
			if phase == "player":
				_autotest_act()
			await get_tree().process_frame
		var alive_ok := phase == "player" or phase == "over"
		if hallu_ok and tier1_ok and tier2_ok and whisper_ok and alive_ok:
			print("AUTOTEST autotest-madness-tier: PASS - Gelisah: halusinasi muncul; Gangguan: bisikan tereksekusi; %d giliran tanpa crash." % guard2)
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-madness-tier: FAIL - hallu=%s tier1=%s tier2=%s whisper=%s alive=%s." % [
				str(hallu_ok), str(tier1_ok), str(tier2_ok), str(whisper_ok), str(alive_ok)])
			get_tree().quit(1)
		return

	if autotest_mode == "autotest-loot":
		save_state.new_game()
		save_state.data["active_contract"] = "hunt_wraith"
		start_game()
		# Cari Beyonder Liar; jauhkan musuh lain ke tile terjauh.
		var liar = null
		for e in enemies:
			if str(e.get("type", "")) == "beyonder_liar":
				liar = e
		if liar == null:
			print("AUTOTEST autotest-loot: FAIL - kontrak hunt_wraith tidak punya Beyonder Liar.")
			get_tree().quit(1)
			return
		var far := Vector2i(10, 1)
		var best_d := -1
		for t in _reachable_floor_tiles(player["pos"]):
			if t == liar["pos"]:
				continue
			var dd := chebyshev(player["pos"], t)
			if dd > best_d:
				best_d = dd
				far = t
		for e in enemies:
			if e != liar:
				e["pos"] = far
		# Pertarungan scripted: teleport ke sebelah Beyonder Liar, serang.
		var guard3 := 0
		while int(liar["hp"]) > 0 and guard3 < 30:
			guard3 += 1
			if phase != "player":
				await get_tree().process_frame
				continue
			var adj := _free_adjacent_tiles(liar["pos"])
			if adj.is_empty():
				break
			player["pos"] = adj[0]
			_player_attack(liar)
			await get_tree().process_frame
		var loot_ok := loot_characteristics.has("characteristic_seer")
		_sync_combat_to_state()
		var ch: Dictionary = save_state.data.get("characteristics", {})
		var state_ok := int(ch.get("characteristic_seer", 0)) == 1
		if loot_ok and state_ok:
			print("AUTOTEST autotest-loot: PASS - Beyonder Liar gugur, 1 Karakteristik Beyonder Seer masuk state.")
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-loot: FAIL - liar_hp=%d loot=%s state=%s." % [int(liar["hp"]), str(loot_ok), str(state_ok)])
			get_tree().quit(1)
		return

	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if autotest_mode == "autotest-madness":
		player["madness"] = 90
		player["sp"] = 10
		_update_hud()
		_use_spirit_vision()
		await get_tree().process_frame
		if phase == "over" and player["madness"] >= PLAYER_MAX_MADNESS:
			print("AUTOTEST autotest-madness: PASS - kalah karena Madness penuh (losing control).")
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-madness: FAIL - phase=%s madness=%d" % [phase, player["madness"]])
			get_tree().quit(1)
		return

	var guard := 0
	while phase != "over" and guard < 400:
		guard += 1
		if phase == "player":
			_autotest_act()
		await get_tree().process_frame

	if phase == "over":
		if autotest_mode == "autotest":
			print("AUTOTEST autotest: PASS - permainan berakhir (%s) dalam %d giliran." % [end_reason, turn])
			get_tree().quit(0)
		elif autotest_mode == "autotest-lose":
			if player["hp"] <= 0:
				print("AUTOTEST autotest-lose: PASS - kalah karena HP 0 dalam %d giliran." % turn)
				get_tree().quit(0)
			else:
				print("AUTOTEST autotest-lose: FAIL - berakhir bukan karena HP (hp=%d madness=%d)." % [player["hp"], player["madness"]])
				get_tree().quit(1)
		else:
			print("AUTOTEST %s: FAIL - mode tidak dikenal, permainan berakhir (%s)." % [autotest_mode, end_reason])
			get_tree().quit(1)
	else:
		print("AUTOTEST %s: FAIL - tidak berakhir dalam %d langkah." % [autotest_mode, guard])
		get_tree().quit(1)


# Autotest: bunuh 1 musuh tipe tertentu lewat pertarungan scripted
# (teleport ke sebelah target, serang; pakai Spirit Vision kalau diminta
# dan SP/Madness memungkinkan). Mengembalikan dict target (atau null).
func _autotest_kill_target(target_type: String, use_spirit: bool) -> Variant:
	var target = null
	for e in enemies:
		if str(e.get("type", "")) == target_type:
			target = e
	if target == null:
		return null
	var guard := 0
	while int(target["hp"]) > 0 and guard < 40 and phase != "over":
		guard += 1
		if phase != "player":
			await get_tree().process_frame
			continue
		if use_spirit and not spirit_buff and int(player.get("sp", 0)) >= SPIRIT_COST \
				and int(player.get("madness", 0)) <= 60:
			_use_spirit_vision()
		var adj := _free_adjacent_tiles(target["pos"])
		if adj.is_empty():
			break
		player["pos"] = adj[0]
		_player_attack(target)
		await get_tree().process_frame
		await get_tree().process_frame
	return target


# --- Autotest progresi (Tahap 3) -------------------------------------------
# Alur LENGKAP S9 -> S8 -> S7 dengan fungsi game yang sebenarnya (bukan
# set Sequence langsung) — termasuk jalur permainan nyata: karakteristik
# didapat dari memburu Beyonder liar (kontrak hunt_clown / hunt_magician),
# suplemen dibeli di toko. Setup tes hanya emas awal + force minum potion.
func _autotest_progression() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	# Setup tes: emas untuk beli suplemen di toko (jalur permainan nyata).
	save_state.add_gold(200)

	# --- S9 -> S8: acting Seer dulu, ritual, lalu buru bahan potion ---
	# --- Acting Seer: 1x Divinasi sungguhan + 4x fungsi acting ---
	_take_contract("clear_ruins")
	_on_divination()
	for i in range(4):
		_on_divination_used()
	if int(save_state.data.get("digestion", 0)) != 100:
		fails.append("digestion Seer=%d (harap 100)" % int(save_state.data.get("digestion", 0)))
	if int(save_state.data.get("divination_count", 0)) != 5:
		fails.append("divination_count=%d (harap 5)" % int(save_state.data.get("divination_count", 0)))

	# --- Ritual S9->S8: bunuh Wraith lewat pertarungan scripted ---
	start_game()
	var wraith = null
	for e in enemies:
		if str(e.get("type", "")) == "wraith":
			wraith = e
	if wraith == null:
		fails.append("kontrak clear_ruins tidak punya Wraith")
	else:
		await _autotest_kill_target("wraith", false)
		if int(wraith["hp"]) > 0:
			fails.append("Wraith tidak gugur (hp=%d)" % int(wraith["hp"]))
		elif not _ritual_done_for(9):
			fails.append("ritual S9->S8 belum selesai setelah Wraith gugur")
	if phase != "over":
		_flee_dungeon()  # keluar dungeon, bawa loot pulang
	# Pulihkan HP/SP di penginapan (jalur nyata) sebelum berburu Clown —
	# HP yang tersisa dari pertarungan Wraith bisa tinggal sedikit.
	_on_sleep_inn()

	# --- Buru Beyonder Clown: bahan utama potion S8 dari permainan nyata ---
	_take_contract("hunt_clown")
	start_game()
	var clown = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_clown":
			clown = e
	if clown == null:
		fails.append("kontrak hunt_clown tidak punya Beyonder Clown")
	else:
		await _autotest_kill_target("beyonder_clown", true)
		if int(clown["hp"]) > 0:
			fails.append("Beyonder Clown tidak gugur (hp=%d)" % int(clown["hp"]))
	if phase != "over":
		_flee_dungeon()
	var ch8: Dictionary = save_state.data.get("characteristics", {})
	if int(ch8.get("characteristic_clown", 0)) != 1:
		fails.append("Karakteristik Beyonder Clown tidak masuk state (=%d)" % int(ch8.get("characteristic_clown", 0)))
	# Suplemen dibeli di toko (jalur nyata), lalu brew potion S8.
	_buy_item("purified_water")
	_buy_item("moon_powder")
	_buy_item("silver_ink")
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 1:
		fails.append("brew potion_s8 gagal (potion_s8=%d)" % save_state.get_item_count("potion_s8"))
	ch8 = save_state.data.get("characteristics", {})
	if int(ch8.get("characteristic_clown", 0)) != 0:
		fails.append("Karakteristik Beyonder Clown tidak terpakai saat brew (sisa %d)" % int(ch8.get("characteristic_clown", 0)))

	# --- Minum potion S8 (force success) -> Sequence 8 ---
	var mad_pre_s8 := int(save_state.data.get("madness", 0))
	_drink_potion("success")
	if int(save_state.data.get("sequence", 9)) != 8:
		fails.append("sequence=%d setelah minum potion_s8 (harap 8)" % int(save_state.data.get("sequence", 9)))
	if int(save_state.data.get("max_hp", 0)) != 25 or int(save_state.data.get("max_sp", 0)) != 12:
		fails.append("max_hp/max_sp setelah naik S8 = %d/%d (harap 25/12)" % [
			int(save_state.data.get("max_hp", 0)), int(save_state.data.get("max_sp", 0))])
	if save_state.get_item_count("potion_s8") != 0:
		fails.append("potion_s8 tidak hangus setelah diminum (sisa %d)" % save_state.get_item_count("potion_s8"))
	if int(save_state.data.get("digestion", 0)) != 0:
		fails.append("digestion tidak reset setelah naik Sequence (=%d)" % int(save_state.data.get("digestion", 0)))
	if int(save_state.data.get("madness", 0)) != mini(mad_pre_s8 + DRINK_MADNESS, PLAYER_MAX_MADNESS):
		fails.append("madness setelah minum potion_s8 = %d (harap %d = %d + 20)" % [
			int(save_state.data.get("madness", 0)), mini(mad_pre_s8 + DRINK_MADNESS, PLAYER_MAX_MADNESS), mad_pre_s8])

	# --- Paper Dagger tersedia di S8 ---
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if not ability_buttons.has("paper_dagger"):
		fails.append("Paper Dagger tidak tersedia di S8")

	# --- Istirahat di Sefirah Castle (jalur nyata): Madness -30, HP/SP penuh ---
	# Penting sebelum berburu Beyonder Magician: Madness yang dibiarkan
	# tinggi membuat bisikan tier Gangguan mengacaukan pertarungan.
	show_screen("sefirah")
	_on_rest_sefirah()

	# --- S8 -> S7: buru Beyonder Magician (bahan utama potion S7) ---
	_take_contract("hunt_magician")
	start_game()
	var mage = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_magician":
			mage = e
	if mage == null:
		fails.append("kontrak hunt_magician tidak punya Beyonder Magician")
	else:
		await _autotest_kill_target("beyonder_magician", true)
		if int(mage["hp"]) > 0:
			fails.append("Beyonder Magician tidak gugur (hp=%d)" % int(mage["hp"]))
	if phase != "over":
		_flee_dungeon()
	var ch7: Dictionary = save_state.data.get("characteristics", {})
	if int(ch7.get("characteristic_magician", 0)) != 1:
		fails.append("Karakteristik Beyonder Magician tidak masuk state (=%d)" % int(ch7.get("characteristic_magician", 0)))
	_buy_item("purified_water")
	_buy_item("dragon_blood_grass")
	_buy_item("phoenix_ash")
	_brew_recipe("potion_s7")
	if save_state.get_item_count("potion_s7") != 1:
		fails.append("brew potion_s7 gagal (potion_s7=%d)" % save_state.get_item_count("potion_s7"))
	ch7 = save_state.data.get("characteristics", {})
	if int(ch7.get("characteristic_magician", 0)) != 0:
		fails.append("Karakteristik Beyonder Magician tidak terpakai saat brew (sisa %d)" % int(ch7.get("characteristic_magician", 0)))

	# --- Acting Clown: 1 giliran NYATA HP rendah + fungsi acting sampai 100% ---
	save_state.data["active_contract"] = "hunt_wraith"
	start_game()
	player["hp"] = 4  # <25% dari max HP 25
	_park_enemies_far()
	var dig_pre_wait := int(save_state.data.get("digestion", 0))
	_player_wait()
	await get_tree().process_frame
	await get_tree().process_frame
	var dig_expect := mini(dig_pre_wait + DIGEST_CLOWN_TURN, 100)
	if int(save_state.data.get("digestion", 0)) != dig_expect:
		fails.append("digestion Clown setelah 1 giliran HP rendah = %d (harap %d)" % [
			int(save_state.data.get("digestion", 0)), dig_expect])
	var guard_c := 0
	while int(save_state.data.get("digestion", 0)) < 100 and guard_c < 5:
		guard_c += 1
		_on_clown_turn_ended()
	if int(save_state.data.get("digestion", 0)) != 100:
		fails.append("digestion Clown=%d (harap 100)" % int(save_state.data.get("digestion", 0)))

	# --- Ritual S8->S7: bunuh Beyonder Liar ---
	player["hp"] = int(player.get("max_hp", 25))
	var liar = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_liar":
			liar = e
	if liar == null:
		fails.append("kontrak hunt_wraith tidak punya Beyonder Liar")
	else:
		await _autotest_kill_target("beyonder_liar", true)
		if int(liar["hp"]) > 0:
			fails.append("Beyonder Liar tidak gugur (hp=%d)" % int(liar["hp"]))
		elif not _ritual_done_for(8):
			fails.append("ritual S8->S7 belum selesai setelah Beyonder Liar gugur")
	if phase != "over":
		_flee_dungeon()

	# --- Minum potion S7 (force success) -> Sequence 7 ---
	_drink_potion("success")
	if int(save_state.data.get("sequence", 9)) != 7:
		fails.append("sequence=%d setelah minum potion_s7 (harap 7)" % int(save_state.data.get("sequence", 9)))
	if int(save_state.data.get("max_hp", 0)) != 30 or int(save_state.data.get("max_sp", 0)) != 14:
		fails.append("max_hp/max_sp setelah naik S7 = %d/%d (harap 30/14)" % [
			int(save_state.data.get("max_hp", 0)), int(save_state.data.get("max_sp", 0))])

	# --- Air Bullet tersedia di S7 + acting Magician (persiapan dulu) ---
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if not ability_buttons.has("air_bullet"):
		fails.append("Air Bullet tidak tersedia di S7")
	else:
		player["madness"] = 0  # jaga tier Tenang: bisikan tidak boleh mengacaukan uji ini
		player["hp"] = int(player.get("max_hp", 30))
		player["sp"] = int(player.get("max_sp", 14))
		var dig_before := int(save_state.data.get("digestion", 0))
		var ft := Vector2i(-1, -1)
		for t in _flame_tiles_in_range():
			if t != player["pos"]:
				ft = t
				break
		if ft.x < 0:
			fails.append("tidak ada tile api untuk Flame Controlling")
		else:
			_execute_flame_controlling(ft)
			await get_tree().process_frame
			await get_tree().process_frame
			if phase != "player":
				var guard_p := 0
				while phase != "player" and guard_p < 30:
					guard_p += 1
					await get_tree().process_frame
			if phase != "player":
				fails.append("fase tidak kembali ke pemain setelah Flame Controlling (phase=%s)" % phase)
			elif enemies.is_empty():
				fails.append("tidak ada musuh untuk uji acting Magician")
			else:
				var foe2 = enemies[0]
				var spot := _free_adjacent_tiles(player["pos"])
				if spot.is_empty():
					fails.append("tidak ada tile kosong di sebelah pemain untuk uji acting Magician")
				else:
					foe2["pos"] = spot[0]
					_player_attack(foe2)
					await get_tree().process_frame
					if int(save_state.data.get("digestion", 0)) != dig_before + DIGEST_MAGICIAN_PREP:
						fails.append("digestion Magician=%d (harap %d setelah persiapan + serangan pertama)" % [
							int(save_state.data.get("digestion", 0)), dig_before + DIGEST_MAGICIAN_PREP])

	if fails.is_empty():
		print("AUTOTEST autotest-progression: PASS - S9->S8 (Divinasi 5x, ritual Wraith, buru Beyonder Clown -> karakteristik, beli suplemen, brew, minum, Paper Dagger) lalu S8->S7 (buru Beyonder Magician -> karakteristik, brew, Clown acting, ritual Beyonder Liar, minum, Air Bullet, acting Magician +34%).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-progression: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# Minum dengan force fail: potion hangus, Madness +30, Sequence tetap.
func _autotest_progression_fail() -> void:
	save_state.new_game()
	var ings8: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
	for iid in ings8.keys():
		# Setup tes: karakteristik ke data["characteristics"] (seperti
		# hasil buru sungguhan), suplemen ke inventory.
		if str(iid).begins_with("characteristic_"):
			var ch: Dictionary = save_state.data.get("characteristics", {})
			ch[iid] = int(ch.get(iid, 0)) + int(ings8[iid])
			save_state.data["characteristics"] = ch
		else:
			save_state.add_item(iid, int(ings8[iid]))
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 1:
		print("AUTOTEST autotest-progression-fail: FAIL - brew potion_s8 gagal (setup tes).")
		get_tree().quit(1)
		return
	_drink_potion("fail")
	var fails: Array[String] = []
	if save_state.get_item_count("potion_s8") != 0:
		fails.append("potion_s8 tidak hangus (sisa %d)" % save_state.get_item_count("potion_s8"))
	if int(save_state.data.get("madness", 0)) != DRINK_FAIL_MADNESS:
		fails.append("madness=%d (harap %d)" % [int(save_state.data.get("madness", 0)), DRINK_FAIL_MADNESS])
	if int(save_state.data.get("sequence", 9)) != 9:
		fails.append("sequence=%d (harap tetap 9)" % int(save_state.data.get("sequence", 9)))
	if fails.is_empty():
		print("AUTOTEST autotest-progression-fail: PASS - minum gagal (force fail): potion hangus, Madness +30, Sequence tetap 9.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-progression-fail: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# Autotest: pindahkan semua musuh ke tile lantai terjauh dari pemain.
func _park_enemies_far() -> void:
	for e in enemies:
		var best := Vector2i(-1, -1)
		var best_d := -1
		for t in _reachable_floor_tiles(player["pos"]):
			if is_occupied(t):
				continue
			var dd := chebyshev(player["pos"], t)
			if dd > best_d:
				best_d = dd
				best = t
		if best.x >= 0:
			e["pos"] = best


func _autotest_act() -> void:
	if autotest_mode == "autotest-lose":
		_player_wait()
		return
	var target = null
	var best := 999
	for e in enemies:
		var d := chebyshev(player["pos"], e["pos"])
		if d < best:
			best = d
			target = e
	if target == null:
		return
	if adjacent(player["pos"], target["pos"]):
		if player["sp"] >= SPIRIT_COST and not spirit_buff and player["madness"] <= 70:
			_use_spirit_vision()
		_player_attack(target)
		return
	if player["sp"] >= SPIRIT_COST and not spirit_buff and player["madness"] <= 60 and best <= 3:
		_use_spirit_vision()
	var step := _step_toward(player["pos"], target["pos"])
	if step != Vector2i.ZERO:
		_player_move(player["pos"] + step)
	else:
		_player_wait()
