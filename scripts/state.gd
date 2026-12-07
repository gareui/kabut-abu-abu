# GameState — state pemain Kabut Abu-Abu (Fase 1).
# ---------------------------------------------------------------------------
# RefCounted MURNI — TIDAK ada node/scene di file ini. Hanya data + logika
# simpan/muat. main.gd memegang satu instance dan memakai `data` sebagai
# sumber kebenaran di luar combat (emas, inventory, kontrak, Sequence,
# Madness, HP/SP di antara ekspedisi).
#
# Interface untuk Tahap 2/3:
#   var st := GameState.new()
#   st.new_game()            -> Dictionary (state awal, juga tersimpan di st.data)
#   st.save() -> bool        -> tulis user://kabut-abu-abu-save.json
#   st.load() -> bool        -> muat save ke st.data (false kalau tidak ada)
#   GameState.save_exists()  -> bool (static, untuk tombol LANJUTKAN)
#   st.add_gold(n)           -> tambah emas (n boleh negatif, tapi tidak
#                               boleh membuat emas < 0 — kembalikan false)
#   st.add_item(id, n)       -> tambah item ke inventory
#   st.has_item(id, n)       -> bool, apakah punya >= n
#   st.take_item(id, n)      -> bool, ambil n item kalau cukup (false kalau kurang)
#   st.get_item_count(id)    -> int
#
# Isi st.data (field yang dipakai Tahap 2/3 — JANGAN hapus/ubah nama):
#   hp, max_hp, sp, max_sp, madness, gold, sequence, pathway,
#   digestion (0-100, acting/pencernaan — diisi Tahap 3),
#   divination_count (0-5, jumlah Divinasi yang dihitung acting Seer — Tahap 3),
#   inventory: {item_id: jumlah},
#   anchors: [{id, name, desc, lost: bool}],
#   characteristics: {item_id: jumlah} (loot Beyonder — Tahap 2/3),
#   active_contract: "" | contract_id (GameData.CONTRACTS),
#   divination_used: bool (Divinasi 1x per ekspedisi — reset saat ambil
#     kontrak baru / kontrak selesai — Tahap 2),
#   sefirah_rest_used: bool (1x per kunjungan Sefirah Castle),
#   sefirah_anchors_used: [anchor_id, ...] (per kunjungan),
#   contracts_done: [contract_id, ...] (riwayat, untuk Tahap 2/3),
#   ritual_done: {sequence: bool} (ritual S9->S8, S8->S7 — Tahap 3).
# ---------------------------------------------------------------------------
class_name GameState
extends RefCounted

const SAVE_PATH := "user://kabut-abu-abu-save.json"

# Nilai awal new game (§4 dokumen: Seer S9 — HP 20, SP 10, Madness 0).
# Ronde A: new_game() tetap start Beyonder S9 (dipakai autotest lama +
# backfill save — lihat load()). Run baru yang SESUNGGUHNYA memakai
# new_game_human(weapon) lewat layar character creation (_on_new_game).
const START_HP := 20
const START_SP := 10
const START_GOLD := 50
const START_SEQUENCE := 9
# Ronde A — Human Start (DESIGN §1.3): manusia biasa, Sequence 10.
const HUMAN_SEQUENCE := 10
const HUMAN_MAX_HP := 16
const HUMAN_MAX_SP := 0
const SAVE_VERSION := 2

var data: Dictionary = {}


func new_game() -> Dictionary:
	var anchors: Array = []
	for a in GameData.ANCHORS:
		anchors.append({"id": a["id"], "name": a["name"],
			"desc": a["desc"], "lost": false})
	data = {
		"hp": START_HP,
		"max_hp": START_HP,
		"sp": START_SP,
		"max_sp": START_SP,
		"madness": 0,
		"gold": START_GOLD,
		"sequence": START_SEQUENCE,
		"pathway": "Seer",
		"digestion": 0,
		"divination_count": 0,
		"inventory": {},
		"anchors": anchors,
		"characteristics": {},
		"active_contract": "",
		"divination_used": false,
		"sefirah_rest_used": false,
		"sefirah_anchors_used": [],
		"contracts_done": [],
		"ritual_done": {},
		# Fase 2: preferensi mute, karakteristik warisan run sebelumnya,
		# dan jumlah run yang hilang karena losing control.
		"muted": false,
		"inherited_characteristic": "",
		"runs_lost": 0,
		# Fase 3: volume musik/SFX (0.0-1.0, default 1.0 = loudness lama).
		"music_volume": 1.0,
		"sfx_volume": 1.0,
		# Fase 3: wound system (§1 desain) — 4 bagian tubuh, level 0/1/2,
		# bleeding + infected; "seq" = urutan luka terakhir (tie-break
		# bandage: bagian terparah, seri -> yang paling baru).
		"wounds": {
			"head": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"torso": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"arm": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"leg": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
		},
		"wound_seq": 0,
		# Fase 4: story state (§1.1 desain) — quest chain Acts 1-3 +
		# endings. Backfill save lama: act 1 / quest "q1", semua counter 0.
		"story": {
			"act": 1,
			"quest": "q1",
			"harvested": 0,
			"surrendered": 0,
			"flags": {},
			"choices": {},
			"ending": "",
			"endings_seen": [],
			"madness_penalty": 0,
		},
		# Fase 4: suspend-save (§4.3 desain) — snapshot dungeon yang
		# ditinggal di tengah jalan; null = tidak ada ekspedisi tertunda.
		"suspended_dungeon": null,
		# Fase 4: kontrak aktif sudah pernah dimasuki? (§5.1 — confirm
		# ambil kontrak baru hanya bila kontrak aktif berprogres).
		"active_contract_started": false,
		# Ronde A — Human Start (DESIGN §7.2, save v2):
		#   save_version: 2. Save tanpa field ini = v1 -> migrasi di load().
		#   phase: "human" (Act 0) | "beyonder" (Act 1+).
		#   human_done: Act 0 selesai (sudah minum potion S9).
		#   weapon: senjata permanen yang dipakai (GameData.WEAPONS).
		#   weapons_owned: semua senjata yang dimiliki.
		#   ammo: peluru di dalam magasin senjata saat ini.
		#   fear: Ketakutan 0-100 — meter yang SAMA dengan Madness, nama
		#     berbeda selama fase manusia (disinkronkan ke madness di save()).
		"save_version": SAVE_VERSION,
		"phase": "beyonder",
		"human_done": true,
		"weapon": "belati_tua",
		"weapons_owned": ["belati_tua"],
		"ammo": 0,
		"fear": 0,
		# Ronde B — Sealed Artifact + Charms + nama registrasi (DESIGN
		# §3.2–§3.6). Backfill otomatis: load() mengisi field yang belum
		# ada dari default new_game() ini, jadi save v1/v2 lama tetap
		# bisa dimuat tanpa reset.
		#   artifacts: [{id, reg, grade}] — artifact yang dimiliki
		#     (reg = nomor registrasi acak, mis. "3-0417").
		#   artifact_equipped: reg artifact yang dipakai ("" = tidak ada).
		#   used_registrations: nomor registrasi yang sudah dipakai di
		#     run ini (tidak dipakai lagi di run yang sama).
		#   charms: [{id, made}] — charm yang dimiliki; made = nilai
		#     "expeditions" saat dibuat (kedaluwarsa setelah 3 ekspedisi).
		#   expeditions: jumlah keberangkatan ke dungeon di run ini.
		#   phobias: [{id, until}] — Fobia Revolver Maut, aktif selama
		#     expeditions <= until (ekspedisi berikutnya setelah didapat).
		#   weapon_before_maut: senjata sebelum Revolver Maut dipakai
		#     (dikembalikan saat artifact dilepas/dimurnikan).
		"artifacts": [],
		"artifact_equipped": "",
		"used_registrations": [],
		"charms": [],
		"expeditions": 0,
		"phobias": [],
		"weapon_before_maut": "",
	}
	return data


# Ronde A — run baru sebagai manusia biasa (DESIGN §1): HP 16, SP 0,
# tanpa characteristic, Ketakutan 0, senjata = pilihan character creation.
# Story mulai Act 0 quest q0a (Pandai Besi). Dipakai _begin_human_run.
func new_game_human(weapon_id: String) -> Dictionary:
	var d := new_game()
	d["sequence"] = HUMAN_SEQUENCE
	d["max_hp"] = HUMAN_MAX_HP
	d["hp"] = HUMAN_MAX_HP
	d["max_sp"] = HUMAN_MAX_SP
	d["sp"] = HUMAN_MAX_SP
	d["madness"] = 0
	d["fear"] = 0
	d["phase"] = "human"
	d["human_done"] = false
	var w := weapon_id if GameData.WEAPONS.has(weapon_id) else "revolver"
	d["weapon"] = w
	d["weapons_owned"] = [w]
	var mag := int((GameData.WEAPONS[w] as Dictionary).get("mag", 0))
	d["ammo"] = mag
	var st: Dictionary = d.get("story", {})
	st["act"] = 0
	st["quest"] = "q0a"
	d["story"] = st
	data = d
	return data


func save() -> bool:
	# Ronde A: Ketakutan dan Madness adalah SATU meter — "fear" di save
	# selalu sama dengan "madness" saat ini (nama saja yang berbeda di
	# fase manusia). Sinkron di sini supaya tidak ada jalur yang lupa.
	data["fear"] = int(data.get("madness", 0))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("GameState.save: tidak bisa menulis " + SAVE_PATH)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


func load() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		push_error("GameState.load: tidak bisa membaca " + SAVE_PATH)
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed == null or not (parsed is Dictionary):
		push_error("GameState.load: isi save rusak (bukan Dictionary).")
		return false
	data = parsed
	# Ronde A: catat dulu apakah save ini v1 — backfill di bawah akan
	# menambah save_version dari default, jadi ceknya harus sebelum itu.
	var had_version: bool = parsed.has("save_version")
	# Lengkapi field yang mungkin belum ada di save lama (kompatibilitas).
	# PENTING: default diambil dari instance SEMENTARA — memanggil
	# new_game() di instance ini akan menimpa `data` dengan state baru
	# dan membuang isi save yang baru dibaca.
	var tmp := GameState.new()
	var defaults: Dictionary = tmp.new_game()
	for k in defaults.keys():
		if not data.has(k):
			data[k] = defaults[k]
	# Ronde A — migrasi save v1 -> v2 (DESIGN §7.2): save tanpa
	# save_version dianggap v1 = pemain SUDAH Beyonder. Fase manusia
	# hanya untuk run baru; angka combat save lama TIDAK berubah
	# (Belati Tua dmg 5 = serangan dasar lama). Semua isi lain
	# (characteristics, inventaris, gold, quest, ending, ritual,
	# pencernaan) tidak disentuh.
	if not had_version:
		data["save_version"] = SAVE_VERSION
		data["phase"] = "beyonder"
		data["human_done"] = true
		if str(data.get("weapon", "")) == "":
			data["weapon"] = "belati_tua"
		var owned: Array = data.get("weapons_owned", [])
		if not owned.has(str(data.get("weapon", "belati_tua"))):
			owned.append(str(data.get("weapon", "belati_tua")))
		data["weapons_owned"] = owned
		data["fear"] = int(data.get("madness", 0))
		if not data.has("ammo"):
			data["ammo"] = 0
	return true


static func save_exists() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


# --- Emas & inventory -------------------------------------------------------
func add_gold(n: int) -> bool:
	var g: int = int(data.get("gold", 0)) + n
	if g < 0:
		return false
	data["gold"] = g
	return true


func add_item(item_id: String, n: int = 1) -> void:
	var inv: Dictionary = data.get("inventory", {})
	inv[item_id] = int(inv.get(item_id, 0)) + n
	if inv[item_id] <= 0:
		inv.erase(item_id)
	data["inventory"] = inv


func get_item_count(item_id: String) -> int:
	var inv: Dictionary = data.get("inventory", {})
	return int(inv.get(item_id, 0))


func has_item(item_id: String, n: int = 1) -> bool:
	return get_item_count(item_id) >= n


func take_item(item_id: String, n: int = 1) -> bool:
	if not has_item(item_id, n):
		return false
	add_item(item_id, -n)
	return true
