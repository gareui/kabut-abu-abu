# GameStory — story quest data, Gray Fog Fase 4 (§1–§2 desain).
# ---------------------------------------------------------------------------
# Data STATIS saja (pola dialogue.gd): tidak ada state pemain di sini.
# Semua teks objective, standing, epilog, dan aturan ending diambil dari
# FASE-4-DESIGN.md — main.gd membaca file ini; tidak ada teks quest yang
# di-hardcode di main.gd.
#
# Story state hidup di GameState.data["story"] (lihat state.gd):
#   act, quest, harvested, surrendered, flags, choices, ending,
#   endings_seen, madness_penalty.
# ---------------------------------------------------------------------------
class_name GameStory

# Ending A butuh surrendered >= 2 dari 3 harvest pra-finale (§1.5/§2.1).
const ENDING_A_THRESHOLD := 2
# Ending B: Madness permanen +10 (§2.1) — sama dengan ANCHOR_LOSS_MADNESS.
const ENDING_B_MADNESS_PENALTY := 10
# Ending A: bonus emas gereja (§2.1) — ~2 kontrak tier atas.
const ENDING_A_GOLD := 200
# Hadiah quest bicara (§1.2–§1.3): Q1 = 20, Q3 = 30.
const QUEST_Q1_GOLD := 20
const QUEST_Q3_GOLD := 30
# Versi skema snapshot suspend-save (§4.3) — mismatch dibuang.
const SUSPEND_VERSION := 1

# Objective line per quest — satu label di village (§1.1).
const OBJECTIVES := {
	# Ronde A — Act 0 (Human Start): q0a Pandai Besi, q0b Ramuan Pertama.
	"q0a": "Story — Act 0: Your First Weapon — Talk to the Blacksmith.",
	"q0b": "Story — Act 0: Your First Potion — Brew the Seer potion (S9) at the Brew Workshop, then drink it.",
	"q1": "Story — Act 1: The Empty Rooms — Ask Sergeant Dunn, then Mara.",
	"q2": "Story — Act 1: The Empty Rooms — Investigate the Empty House (Contract Board).",
	"q3": "Story — Act 2: The Harvest — Ask Old Thom, then clear the sewers.",
	"q4": "Story — Act 2: The Harvest — Search the Drowned Chapel (Contract Board).",
	"q5": "Story — Act 2: The Harvest — Report to Sergeant Dunn, then Mara.",
	"q6": "Story — Act 3: The Ruins Beneath — Descend to the Backlund Ruins (Magician only).",
	"q7": "Story — Act 3: The Ruins Beneath — Hadapi Harvest Priest (Magician only).",
}

const ENDING_PENDING_LINE := "Story — The Harvest Priest is dead. Talk to Sergeant Dunn."
const ENDING_A_LINE := "Story — Complete. Ending A — The Church's Hound (Nighthawk — Official)."
const ENDING_B_LINE := "Story — Complete. Ending B — The Wild One."

# Standing thresholds (§1.5).
const STANDINGS := ["UNKNOWN", "WATCHED", "KNOWN", "TRUSTED"]

const STANDING_TEXT := {
	"UNKNOWN": "The church has no opinion of you yet.",
	"WATCHED": "You have brought back the harvest — and kept it. The church notices.",
	"KNOWN": "You returned one. The church knows your name.",
	"TRUSTED": "The church trusts you. That is worth more than gold in Backlund.",
}


# Standing dari jumlah yang diserahkan + yang dipanen (§1.5).
static func standing_for(surrendered: int, harvested: int) -> String:
	if surrendered >= 2:
		return "TRUSTED"
	if surrendered == 1:
		return "KNOWN"
	if harvested >= 2:
		return "WATCHED"
	return "UNKNOWN"


# Objective line untuk village, dari story state (§1.1).
static func objective_line(story: Dictionary) -> String:
	var ending := str(story.get("ending", ""))
	if ending == "A":
		return ENDING_A_LINE
	if ending == "B":
		return ENDING_B_LINE
	var flags: Dictionary = story.get("flags", {})
	if bool(flags.get("q7_won", false)):
		return ENDING_PENDING_LINE
	var quest := str(story.get("quest", "q1"))
	if OBJECTIVES.has(quest):
		return str(OBJECTIVES[quest])
	return "Story — Complete."


# Apakah Ending A tersedia (gate §2.1)?
static func ending_a_available(story: Dictionary) -> bool:
	return int(story.get("surrendered", 0)) >= ENDING_A_THRESHOLD


# Judul layar ending (§2.3).
const ENDING_TITLES := {
	"A": "ENDING A — THE CHURCH'S HOUND",
	"B": "ENDING B — THE WILD ONE",
}

# Epilog (§3.3) — teks final dari desain, ditulis apa adanya.
const EPILOGUES := {
	"A": "You lay the harvest on Dunn's desk — every characteristic, every stolen life, and the Harvest Priest's own. He counts them in silence, then stamps a paper you have never seen before.\n\nThe church restores what it can. Your anchors hold again — the people you love remember your name. In Backlund, a ritual is prepared for you, when you are ready, by the official path.\n\nYou are Raka Wijaya, Nighthawk of Tingen. The fog still comes at night. But now you do not face it alone.",
	"B": "You keep the harvest. The stolen power settles into you — one Sequence's worth of it, warm and whispering. You are stronger than you were. You will always be stronger than you were.\n\nAnd the whispers are louder now, and they do not stop. In Backlund, your name is written on a different list. In Tingen, Dunn looks the other way — for now.\n\nYou are Raka Wijaya, and you belong to no church. The fog still comes at night. It comes for you, now, a little faster.",
}

# Baris pre-fight Harvest Priest (§2.5) — popup "story_beat" sekali saat dungeon dimulai.
# Ronde D: boss kini Harvest Priest Mother S7 (Keputusan 9) — sabit
# hitam + jubah hijau-emas; namanya yang kanon, motif memanennya
# adaptasi cerita game (DESIGN §6.1).
const HARVESTER_LINE := "THE HARVEST PRIEST: 'Another one come to be gathered? The church sends children to do its reaping. Come, little Magician — the earth is hungry, and I have room for one more.'"

# Baris D13 Dunn (§3.2) — ditampilkan di teks popup pilihan ending, bukan sebagai dialog.
const DUNN_ENDING_LINE := "The Harvest Priest is dead. What will you do with the harvest, Raka?"
