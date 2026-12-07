# GameDialogue — NPC dialogue data, Gray Fog Fase 3 (§5 desain).
# ---------------------------------------------------------------------------
# Data STATIS saja (pola data.gd): tidak ada state pemain di sini.
# Teks final dari desain §5.3 — dipakai APA ADANYA, termasuk hint acting
# Mara M3/M4/M5.
#
# Conditions ("when"): sebuah line hanya tampil bila kondisinya terpenuhi.
#   min_sequence N : pemain sudah mencapai Sequence N atau lebih tinggi
#                    (nomor Sequence <= N; 9 = terendah, 7 = tertinggi).
#   max_sequence N : pemain belum melewati Sequence N (nomor >= N).
#   digestion_lt N : digestion saat ini < N.
#   wounded        : pemain punya luka apa pun (level > 0).
#   bleeding       : ada bagian yang berdarah.
#   after_contract : contract id sudah selesai (contracts_done).
#   has_characteristic : characteristic id ada di data["characteristics"].
#   madness_gt / madness_lt : Madness > / < N.
#   anchor_lost    : anchor id itu sudah hilang (lost = true).
# Line tanpa "when" selalu tersedia. Urutan file = urutan tampil;
# panel [Next] berputar ke line matching berikutnya.
# Anchor lines (Lena/Bram) dipakai _on_visit_anchor via anchor_line().
# ---------------------------------------------------------------------------
class_name GameDialogue

const DIALOGUE := {
	"mara": {
		"name": "Mara", "role": "Innkeeper", "portrait": "res://sprites/npc/mara.png",
		"lines": [
			{"text": "You're bleeding on my floor, Raka. Sit. A bandage first, then a bed. The dead don't need either.",
				"when": {"wounded": true}},
			{"text": "Pressure on it. Not the wound — the cloth. And don't sleep like that. You'll wake up weaker, not stronger.",
				"when": {"bleeding": true}},
			{"text": "Clown, is it? Then listen. A clown doesn't get stronger by winning. He gets stronger by almost dying and laughing about it. End your fights with your heart barely beating — that's the acting.",
				"when": {"min_sequence": 8, "max_sequence": 8, "digestion_lt": 100}},
			{"text": "Magician now. Hmph. A magician's trick is that there is no trick — only preparation. Walk into every fight having already decided how it ends. That's the acting.",
				"when": {"min_sequence": 7, "max_sequence": 7, "digestion_lt": 100}},
			{"text": "A Seer sees. That's the whole of it. Use the Vision. Look at what the dark is hiding. Every time you look, the potion digests a little more.",
				"when": {"max_sequence": 9, "digestion_lt": 100}},
			{"text": "Your eyes are doing that thing again. Sleep here tonight, Raka. The Castle helps, but a bed and a locked door help more.",
				"when": {"madness_gt": 60}},
			{"text": "Rooms are clean, the soup is hot, and I don't ask what you bring home in your pockets. That's the deal.",
				"when": {}},
		],
	},
	"thom": {
		"name": "Old Thom", "role": "Shopkeeper", "portrait": "res://sprites/npc/thom.png",
		"lines": [
			{"text": "Bandages, eight gold. Cheap for a leg that still works. The sewers took three of my boys' legs last winter. Buy two.",
				"when": {"wounded": true}},
			{"text": "You cleared the rats? Good. They were nesting in the drains again. Something down there keeps feeding them.",
				"when": {"after_contract": "rat_infestation"}},
			{"text": "So it's true. The sewers. I told Dunn years ago — things go down there and don't come back up. Not all of them, anyway.",
				"when": {"after_contract": "clear_sewers"}},
			{"text": "I buy what you bring and I sell what you need. That's the whole shop. Don't haggle with me, haggle with the dungeon.",
				"when": {}},
			{"text": "Sedatives? Fifteen gold. For when the whispers get loud. Cheaper than a funeral, Raka.",
				"when": {}},
		],
	},
	"dunn": {
		"name": "Sergeant Dunn", "role": "Nighthawks", "portrait": "res://sprites/npc/dunn.png",
		"lines": [
			{"text": "Ritual first, potion second. You don't drink until you've killed a Wraith with your own hands. The Sequence demands a death. That's not cruelty — that's the rule.",
				"when": {"max_sequence": 9, "digestion_lt": 100}},
			{"text": "One Wraith dead. Good. The next step is worse. The Clown you need to kill is already half-dead — the Nighthawks broke him in the ambush at the north gate. Finish him. Take what's left of him.",
				"when": {"after_contract": "hunt_wraith"}},
			{"text": "The Clown's characteristic is in your pocket. Now the Magician. He's dying, Raka — losing control of his own power. Put him down before he takes a street with him.",
				"when": {"after_contract": "hunt_clown"}},
			{"text": "Three Beyonders vanished this month. No bodies, no struggle — just empty rooms and a smell like burnt candles. Something is harvesting characteristics. The Nighthawks are stretched thin. That's why we're paying you.",
				"when": {}},
			{"text": "Listen to me. If the whispers start answering back, you come to the Castle. Not the tavern, not the sewers. The Castle. Understood?",
				"when": {"madness_gt": 80}},
		],
	},
}

# Anchor lines (Sefirah Castle "Visit Anchor"): key = anchor id di
# GameData.ANCHORS ("adik" = Lena si adik, "sahabat" = Bram si teman).
const ANCHOR_LINES := {
	"adik": {
		"name": "Lena",
		"line": "Raka! You came home! ...You look tired. Are you eating? Promise me you're eating.",
		"lost_line": "(She doesn't recognize you. She smiles politely at a stranger in her brother's coat.)",
	},
	"sahabat": {
		"name": "Bram",
		"line": "Still on the night shift? One day you'll tell me what you actually guard down there. One day.",
		"lost_line": "(He waves at you like a neighbor. He has forgotten your name.)",
	},
}


# Semua line NPC yang kondisinya cocok dengan `data` (GameState.data),
# dalam urutan file. Panel menampilkan [0] dulu; [Next] berputar.
static func matching_lines(npc_id: String, data: Dictionary) -> Array:
	var out: Array = []
	if not DIALOGUE.has(npc_id):
		return out
	var npc: Dictionary = DIALOGUE[npc_id]
	for line in npc["lines"]:
		var when: Dictionary = line.get("when", {})
		if _line_matches(when, data):
			out.append(str(line["text"]))
	return out


# Satu line kondisi cocok? Dipakai matching_lines + autotest.
static func _line_matches(when: Dictionary, data: Dictionary) -> bool:
	if when.has("min_sequence"):
		if int(data.get("sequence", 9)) > int(when["min_sequence"]):
			return false
	if when.has("max_sequence"):
		if int(data.get("sequence", 9)) < int(when["max_sequence"]):
			return false
	if when.has("digestion_lt"):
		if int(data.get("digestion", 0)) >= int(when["digestion_lt"]):
			return false
	if when.has("madness_gt"):
		if int(data.get("madness", 0)) <= int(when["madness_gt"]):
			return false
	if when.has("madness_lt"):
		if int(data.get("madness", 0)) >= int(when["madness_lt"]):
			return false
	if bool(when.get("wounded", false)):
		if not _has_wound(data):
			return false
	if bool(when.get("bleeding", false)):
		if not _has_bleeding(data):
			return false
	if when.has("after_contract"):
		var done: Array = data.get("contracts_done", [])
		if not done.has(str(when["after_contract"])):
			return false
	if when.has("has_characteristic"):
		var ch: Dictionary = data.get("characteristics", {})
		if int(ch.get(str(when["has_characteristic"]), 0)) <= 0:
			return false
	if when.has("anchor_lost"):
		var lost := false
		for a in data.get("anchors", []):
			if str(a.get("id", "")) == str(when["anchor_lost"]) and bool(a.get("lost", false)):
				lost = true
		if not lost:
			return false
	return true


static func _has_wound(data: Dictionary) -> bool:
	var wounds: Dictionary = data.get("wounds", {})
	for part in wounds.keys():
		if int(wounds[part].get("level", 0)) > 0:
			return true
	return false


static func _has_bleeding(data: Dictionary) -> bool:
	var wounds: Dictionary = data.get("wounds", {})
	for part in wounds.keys():
		if bool(wounds[part].get("bleeding", false)):
			return true
	return false


# Line anchor untuk _on_visit_anchor: line normal, atau lost_line
# kalau anchor itu sudah hilang.
static func anchor_line(anchor_id: String, lost: bool) -> String:
	if not ANCHOR_LINES.has(anchor_id):
		return ""
	var a: Dictionary = ANCHOR_LINES[anchor_id]
	return str(a["lost_line"]) if lost else str(a["line"])


static func anchor_name(anchor_id: String) -> String:
	if not ANCHOR_LINES.has(anchor_id):
		return anchor_id
	return str(ANCHOR_LINES[anchor_id]["name"])
