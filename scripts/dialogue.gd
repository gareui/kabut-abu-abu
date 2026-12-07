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
#   story_quest    : quest cerita saat ini persis id ini (Fase 4).
#   story_act      : act cerita saat ini (Fase 4).
#   story_ending   : ending yang sudah diambil ("A"/"B"; "" = belum — Fase 4).
#   story_surrendered_gte / _lt : story.surrendered >= / < N (Fase 4).
#   story_harvested_gte : story.harvested >= N (Fase 4).
# Line tanpa "when" selalu tersedia. Urutan file = urutan tampil;
# panel [Next] berputar ke line matching berikutnya.
# Anchor lines (Lena/Bram) dipakai _on_visit_anchor via anchor_line().
# ---------------------------------------------------------------------------
class_name GameDialogue

const DIALOGUE := {
	"mara": {
		"name": "Mara", "role": "Innkeeper", "portrait": "res://sprites/npc/mara.png",
		"lines": [
			# Fase 4: story lines (§3.2) — spesifik dulu, umum belakangan.
			{"text": "A tenant's room, emptied overnight. His boots still by the door. Whatever took him didn't want his boots, Raka.",
				"when": {"story_quest": "q1"}},
			{"text": "The church burns wild Beyonders, Raka. Not with fire — with paperwork and cells and quiet. If you keep what you find... know what you're choosing.",
				"when": {"story_quest": "q5"}},
			{"text": "Your eyes are doing that thing again — and now it's worse. Sleep here tonight. Whatever you are now, you still need a bed.",
				"when": {"story_ending": "B"}},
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
	# Ronde A — Act 0 (Human Start): Pandai Besi desa, pemberi Q0a.
	"blacksmith": {
		"name": "Blacksmith", "role": "Blacksmith", "portrait": "res://sprites/npc/blacksmith.png",
		"lines": [
			{"text": "First weapon's yours already, Raka — I saw you pick it. A good blade, or a good gun, is worth more than a prayer down there. Here's 10 gold for the road — buy bullets, or bandages. Don't buy both with the same coin.",
				"when": {"story_quest": "q0a"}},
			{"text": "A revolver? Loud. Everything within three tiles hears it — and comes to look. A knife is quiet, and a sword can turn a blade aside. Pick your poison, Raka.",
				"when": {}},
			{"text": "Silver bites spirits, or so the old wives say. A silver knife hurts a Wraith more than steel does. Don't ask me why — I just forge them.",
				"when": {}},
			{"text": "You want a better weapon, come back with gold. A fine revolver, a long rifle, a war axe — heavy as sin, that one. You won't be running anywhere with it.",
				"when": {}},
		],
	},
	"thom": {
		"name": "Old Thom", "role": "Shopkeeper", "portrait": "res://sprites/npc/thom.png",
		"lines": [
			# Fase 4: story lines (§3.2).
			{"text": "A man buying candles in bulk. Dozens. Said he liked the smell. Nobody likes the smell of burnt candles that much, Raka.",
				"when": {"story_quest": "q3"}},
			{"text": "A Nighthawk, official! Drinks are on the house tonight. Well — one drink. I'm still a shopkeeper.",
				"when": {"story_ending": "A"}},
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
			# Fase 4: story lines (§3.2) — spesifik dulu, umum belakangan.
			# D11/D12 (ending) di depan D8 (standing) supaya setelah ending
			# yang tampil pertama adalah baris ending, bukan baris standing.
			{"text": "Three empty rooms, Raka. No bodies, no struggle — just a smell like burnt candles. The Nighthawks are stretched thin. Look around. Ask Mara — she hears everything in this town.",
				"when": {"story_quest": "q1"}},
			{"text": "You found one. Still warm. Whoever took it didn't want the body — they wanted what was inside it.",
				"when": {"story_quest": "q3"}},
			{"text": "Nighthawk. Official, this time. Backlund has your name on a list — the good list. Don't make me regret vouching for you.",
				"when": {"story_ending": "A"}},
			{"text": "The church in Backlund wants your head. In Tingen, we still need you. Don't make me regret this.",
				"when": {"story_ending": "B"}},
			{"text": "The church trusts you, Raka. Two characteristics returned, no questions asked. That's worth more than gold in Backlund.",
				"when": {"story_surrendered_gte": 2}},
			{"text": "You've brought back what you found? No? ...The church notices what you keep, Raka. Remember that.",
				"when": {"story_quest": "q5", "story_surrendered_lt": 2}},
			{"text": "The man we're hunting is a wild Magician. He gathers characteristics the way other men gather coin — to force an advancement the church would never grant him. When you find him, Raka — decide what you are before you decide what he is.",
				"when": {"story_quest": "q5"}},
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
# Fase 4: baris ending (L3/L4/B3/B4, §3.2) — lookup: lost_line >
# ending line > normal line.
const ANCHOR_LINES := {
	"adik": {
		"name": "Lena",
		"line": "Raka! You came home! ...You look tired. Are you eating? Promise me you're eating.",
		"lost_line": "(She doesn't recognize you. She smiles politely at a stranger in her brother's coat.)",
		"ending_a": "You look different. Taller, somehow. Is it over now, Raka? Can you stay home for a while?",
		"ending_b": "Raka... you're scaring me a little. Your eyes. Promise me you're still you.",
	},
	"sahabat": {
		"name": "Bram",
		"line": "Still on the night shift? One day you'll tell me what you actually guard down there. One day.",
		"lost_line": "(He waves at you like a neighbor. He has forgotten your name.)",
		"ending_a": "A Nighthawk! Official! I always knew the night shift was something real.",
		"ending_b": "You came back wrong, didn't you? I can tell. ...You're still my friend. Just — be careful.",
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
	# Fase 4: kondisi story (data["story"] — backfill save lama = q1).
	var story: Dictionary = data.get("story", {})
	if when.has("story_quest"):
		if str(story.get("quest", "")) != str(when["story_quest"]):
			return false
	if when.has("story_act"):
		if int(story.get("act", 0)) != int(when["story_act"]):
			return false
	if when.has("story_ending"):
		if str(story.get("ending", "")) != str(when["story_ending"]):
			return false
	if when.has("story_surrendered_gte"):
		if int(story.get("surrendered", 0)) < int(when["story_surrendered_gte"]):
			return false
	if when.has("story_surrendered_lt"):
		if int(story.get("surrendered", 0)) >= int(when["story_surrendered_lt"]):
			return false
	if when.has("story_harvested_gte"):
		if int(story.get("harvested", 0)) < int(when["story_harvested_gte"]):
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


# Line anchor untuk _on_visit_anchor: lost_line > ending line > normal.
# `data` opsional (GameState.data) — tanpa data, baris ending tidak tampil.
static func anchor_line(anchor_id: String, lost: bool, data: Dictionary = {}) -> String:
	if not ANCHOR_LINES.has(anchor_id):
		return ""
	var a: Dictionary = ANCHOR_LINES[anchor_id]
	if lost:
		return str(a["lost_line"])
	var ending := str((data.get("story", {}) as Dictionary).get("ending", ""))
	if ending == "A" and a.has("ending_a"):
		return str(a["ending_a"])
	if ending == "B" and a.has("ending_b"):
		return str(a["ending_b"])
	return str(a["line"])


static func anchor_name(anchor_id: String) -> String:
	if not ANCHOR_LINES.has(anchor_id):
		return anchor_id
	return str(ANCHOR_LINES[anchor_id]["name"])
