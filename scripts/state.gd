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
const START_HP := 20
const START_SP := 10
const START_GOLD := 50
const START_SEQUENCE := 9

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
	}
	return data


func save() -> bool:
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
	# Lengkapi field yang mungkin belum ada di save lama (kompatibilitas).
	# PENTING: default diambil dari instance SEMENTARA — memanggil
	# new_game() di instance ini akan menimpa `data` dengan state baru
	# dan membuang isi save yang baru dibaca.
	var tmp := GameState.new()
	var defaults: Dictionary = tmp.new_game()
	for k in defaults.keys():
		if not data.has(k):
			data[k] = defaults[k]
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
