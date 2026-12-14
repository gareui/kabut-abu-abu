# GameData — data STATIS Gray Fog (Fase 1).
# ---------------------------------------------------------------------------
# Hanya const — TIDAK ada state pemain di sini. Semua angka diambil dari
# RENCANA-PROGRESI-LOTM.md (§2, §4, §6, §7). Angka game (damage, biaya,
# jangkauan, cooldown) adalah angka desain contoh dari dokumen — bukan kanon
# — wajib di-tuning lewat playtest (lihat §11 dokumen).
#
# Interface untuk Tahap 2/3:
#   GameData.ITEMS[id]        -> {name, desc, buy, sell}
#     buy = 0  -> tidak dijual di toko (loot / hasil brew saja).
#   GameData.RECIPES[id]      -> {name, sequence, result, ingredients, desc}
#   GameData.CONTRACTS[id]    -> {name, desc, reward_gold, reward_items,
#                                  dungeon, enemies}
#   GameData.ABILITIES[id]    -> {name, sequence, cost_sp, range, cooldown,
#                                  damage, effect, limit, passive}
#   GameData.ANCHORS          -> Array[{id, name, desc}]
#   GameData.MADNESS_TIERS    -> Array[{min, max, name, effect}]
#   GameData.ENEMY_TYPES[id]  -> {name, hp, dmg, slow, drops, desc}
# ---------------------------------------------------------------------------
class_name GameData


# --- Item ------------------------------------------------------------------
# buy  = harga beli (emas). sell = harga jual (emas, ~setengah harga beli).
# buy = 0 -> tidak dijual di toko.
const ITEMS := {
	# --- Konsumsi (toko) ---
	"food": {"name": "Bread & Dried Meat", "desc": "Travel rations. Essential supplies before a dungeon.",
		"buy": 5, "sell": 2},
	"sedative": {"name": "Sedative", "desc": "Lowers Madness by 10 when used. (Use: Phase 3)",
		"buy": 15, "sell": 7},
	"bandage": {"name": "Bandage", "desc": "Dresses wounds. (Wound system: Phase 3)",
		"buy": 8, "sell": 4},
	"splint": {"name": "Splint", "desc": "Sets an arm/leg wound (lowers its level). Stoneshard-style treatment.",
		"buy": 12, "sell": 6},
	"healing_herb": {"name": "Healing Herb", "desc": "Chewed herb: +3 HP, Madness -3, eases a wound.",
		"buy": 10, "sell": 5},
	# --- Alat (toko) ---
	"paper": {"name": "Paper", "desc": "Needed for Paper Dagger (Clown S8): 1 paper per throw.",
		"buy": 3, "sell": 1},
	"paper_figurine": {"name": "Paper Doll", "desc": "Needed for Paper Figurine Substitute (Magician S7).",
		"buy": 12, "sell": 6},
	"torch": {"name": "Torch", "desc": "A source of flame — needed for Flaming Jump (Magician S7) on the destination tile.",
		"buy": 6, "sell": 3},
	# --- Amunisi (Ronde A — Human Start) ---
	"bullet": {"name": "Bullet", "desc": "One revolver / rifle round. Reload at the cost of 1 turn.",
		"buy": 2, "sell": 1},
	"arrow": {"name": "Arrow", "desc": "One hunting arrow for a bow. Silent, unlike a bullet.",
		"buy": 1, "sell": 0},
	# --- Bahan potion Seer S9 (kanon, §2 dokumen) ---
	"lavos_blood": {"name": "Lavos Squid Blood", "desc": "Main ingredient of the Seer S9 potion (canon: 10 ml).",
		"buy": 40, "sell": 20},
	"star_crystal": {"name": "Star Crystal", "desc": "Main ingredient of the Seer S9 potion (canon: 50 g).",
		"buy": 35, "sell": 17},
	"purified_water": {"name": "Purified Water", "desc": "Potion supplement (canon Seer S9: 100 ml).",
		"buy": 4, "sell": 2},
	"night_vanilla": {"name": "Night Vanilla", "desc": "Seer S9 potion supplement (canon: 13 drops).",
		"buy": 10, "sell": 5},
	"gold_mint": {"name": "Gold Mint Leaf", "desc": "Seer S9 potion supplement (canon: 7 leaves).",
		"buy": 8, "sell": 4},
	"poison_hemlock": {"name": "Poison Hemlock", "desc": "Seer S9 potion supplement (canon: 3 drops).",
		"buy": 12, "sell": 6},
	"dragon_blood_grass": {"name": "Dragon Blood Grass Powder", "desc": "Potion supplement (canon Seer S9: 9 g).",
		"buy": 15, "sell": 7},
	# --- Bahan potion S8/S7 (kanon, DESIGN §2.3–§2.4 — Ronde B) ---
	# Harga toko dari §2.4. Item lama Moon Powder / Silver Ink /
	# Phoenix Ash tetap ada di bawah (keluar dari resep, masih bisa dijual).
	"hornacis_crystal": {"name": "Hornacis Horn Crystal", "desc": "Main ingredient of the Clown S8 potion (canon: 1 mature crystal from a Hornacis Mountain Goat).",
		"buy": 45, "sell": 22},
	"human_rose": {"name": "Human-Faced Rose", "desc": "Main ingredient of the Clown S8 potion (canon: 1 complete human-faced rose).",
		"buy": 40, "sell": 20},
	"tornapple_juice": {"name": "Tornapple Juice", "desc": "Clown S8 potion supplement (canon: 5 drops).",
		"buy": 10, "sell": 5},
	"sunflower_powder": {"name": "Black-Rimmed Sunflower Powder", "desc": "Clown S8 potion supplement (canon: 7 g).",
		"buy": 12, "sell": 6},
	"golden_cloak_powder": {"name": "Golden Cloak Grass Powder", "desc": "Clown S8 potion supplement (canon: 10 g).",
		"buy": 12, "sell": 6},
	"mist_treant_root": {"name": "Mist Treant True Root", "desc": "Main ingredient of the Magician S7 potion (canon: 1 true root).",
		"buy": 60, "sell": 30},
	"panther_bone_fluid": {"name": "Dark Panther Bone Fluid", "desc": "Main ingredient of the Magician S7 potion (canon: all spinal fluid of a Dark Patterned Black Panther).",
		"buy": 60, "sell": 30},
	"mist_treant_juice": {"name": "Mist Treant Juice", "desc": "Magician S7 potion supplement (canon: 30 ml).",
		"buy": 15, "sell": 7},
	"droplet_gem_powder": {"name": "Droplet Gem Powder", "desc": "Magician S7 potion supplement (canon: 3 g).",
		"buy": 14, "sell": 7},
	"fantasy_grass_oil": {"name": "Fantasy Grass Essential Oil", "desc": "Magician S7 potion supplement (canon: 4 drops).",
		"buy": 14, "sell": 7},
	# --- Bahan potion S8/S7 (TODO verifikasi kanon — lihat RECIPES) ---
	"moon_powder": {"name": "Moon Powder", "desc": "Potion supplement (S8 recipe — canon TBD).",
		"buy": 14, "sell": 7},
	"silver_ink": {"name": "Silver Ink", "desc": "Potion supplement (S8 recipe — canon TBD).",
		"buy": 10, "sell": 5},
	"phoenix_ash": {"name": "Phoenix Ash", "desc": "Potion supplement (S7 recipe — canon TBD).",
		"buy": 20, "sell": 10},
	# --- Karakteristik Beyonder (loot, §2 dokumen) ---
	# Satu karakteristik Sequence yang sama bisa menggantikan SEMUA bahan
	# utama potion — jalan pintas berburu Beyonder. (Pakai: Tahap 3.)
	"characteristic_seer": {"name": "Seer Beyonder Characteristic", "desc": "Condensed from a fallen Seer Beyonder. Replaces the S9 potion's main ingredients.",
		"buy": 150, "sell": 50},
	"characteristic_clown": {"name": "Clown Beyonder Characteristic", "desc": "Condensed from a fallen Clown Beyonder. Main ingredient of the S8 potion.",
		"buy": 220, "sell": 80},
	"characteristic_magician": {"name": "Magician Beyonder Characteristic", "desc": "Condensed from a fallen Magician Beyonder. Main ingredient of the S7 potion.",
		"buy": 320, "sell": 120},
	# Ronde B (§3.3, §6.1): Harvest Priest Characteristic — HANYA dari
	# boss Harvest Priest (Ronde D). Di Ronde B baru ada definisi item +
	# jalur segelnya (Benih Panen); boss drop-nya BUKAN bagian ronde ini.
	"characteristic_harvest_priest": {"name": "Harvest Priest Beyonder Characteristic", "desc": "Condensed from a fallen Harvest Priest (Mother S7). Seal it into the Benih Panen artifact — or sell it for 150 gold.",
		"buy": 0, "sell": 150},
	# Ronde D (§6.2): Mata Gargoyle — drop Bos Monster Stone Guardian
	# (kontrak elite). v1: bahan ritual/charm (ekspansi); jual 30 gold.
	"gargoyle_eyes": {"name": "Gargoyle Eyes", "desc": "A pair of gargoyle eyes — a ritual ingredient (for a later expansion; for now, sell them).",
		"buy": 0, "sell": 30},
	# --- Hasil brew (tidak dijual di toko) ---
	"potion_s9": {"name": "Seer Potion (S9)", "desc": "Sequence 9 Seer Pathway potion. Drink to become a Seer.",
		"buy": 0, "sell": 0},
	"potion_s8": {"name": "Clown Potion (S8)", "desc": "Sequence 8 Clown Pathway potion. Drink at the Brew Workshop to advance to Clown (requires 100% digestion + completed ritual).",
		"buy": 0, "sell": 0},
	"potion_s7": {"name": "Magician Potion (S7)", "desc": "Sequence 7 Magician Potion. Drink at the Brew Workshop to advance to Magician (requires 100% digestion + completed ritual).",
		"buy": 0, "sell": 0},
}


# --- Senjata permanen (Ronde A — Human Start, DESIGN §1.2–§1.3) ---------
# weapon id -> {name, dmg, range, mag, reload_turns, noise_radius,
#   move_bonus, move_penalty, parry_chance, parry_reduction,
#   silver_vs_spirit, desc, buy, sell, icon}
#   mag = 0 -> tidak pakai amunisi. noise_radius = 0 -> diam.
#   buy = 0 -> tidak dijual di toko (senjata awal / warisan migrasi).
#   sell = harga jual (setengah harga beli, atau nilai tetap bila buy = 0).
#   silver_vs_spirit: +dmg vs Roh (Wraith) — ATURAN GAME, bukan kanon
#   (DESIGN §10B: perak vs hantu = trope umum, bukan fakta LOTM).
#   Kapak Perang move_penalty -1: berat — manusia biasa (1 gerakan)
#   tidak bisa bergerak sambil memakainya; berguna setelah Body Control.
const WEAPONS := {
	"revolver": {"name": "Revolver", "dmg": 6, "range": 4, "mag": 6,
		"reload_turns": 1, "noise_radius": 3, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Nighthawk revolver. 6 damage, range 4. 1 bullet per shot (2 gold each), reload = 1 turn. LOUD: a shot draws enemies within 3 tiles.",
		"buy": 0, "sell": 15, "icon": "res://sprites/icons/weapon_revolver.png"},
	"hunting_knife": {"name": "Hunting Knife", "dmg": 4, "range": 1, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 1, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Light hunting knife. 4 damage, range 1. Silent, no ammo, +1 tile of movement per turn.",
		"buy": 0, "sell": 10, "icon": "res://sprites/icons/weapon_hunting_knife.png"},
	"military_sword": {"name": "Military Sword", "dmg": 5, "range": 1, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.25, "parry_reduction": 2, "silver_vs_spirit": 0,
		"desc": "Military sabre. 5 damage, range 1. Parry: 25% chance to reduce a melee hit by 2 damage.",
		"buy": 0, "sell": 12, "icon": "res://sprites/icons/weapon_military_sword.png"},
	"belati_tua": {"name": "Old Dagger", "dmg": 5, "range": 1, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "The old dagger every Beyonder starts with — the same 5 damage as the basic attack before Round A. Silent.",
		"buy": 0, "sell": 5, "icon": "res://sprites/icons/weapon_old_dagger.png"},
	"revolver_bermutu": {"name": "Fine Revolver", "dmg": 7, "range": 4, "mag": 6,
		"reload_turns": 1, "noise_radius": 3, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "A well-made revolver. 7 damage, range 4. Same ammo and reload as the standard revolver. LOUD.",
		"buy": 40, "sell": 20, "icon": "res://sprites/icons/weapon_revolver_fine.png"},
	"pisau_perak": {"name": "Silver Knife", "dmg": 5, "range": 1, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 2,
		"desc": "Silver-edged knife. 5 damage, range 1. +2 damage vs Spirits (Wraith) — a GAME rule, not LOTM canon.",
		"buy": 40, "sell": 20, "icon": "res://sprites/icons/weapon_silver_knife.png"},
	"senapan": {"name": "Long Rifle", "dmg": 8, "range": 5, "mag": 1,
		"reload_turns": 2, "noise_radius": 3, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Long-barrel rifle. 8 damage, range 5. Single shot — reload takes 2 turns. LOUD.",
		"buy": 120, "sell": 60, "icon": "res://sprites/icons/weapon_rifle.png"},
	"busur_pemburu": {"name": "Hunting Bow", "dmg": 5, "range": 5, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Hunting bow. 5 damage, range 5, 1 arrow per shot. Silent.",
		"buy": 50, "sell": 25, "icon": "res://sprites/icons/weapon_hunting_bow.png"},
	"kapak_perang": {"name": "War Axe", "dmg": 6, "range": 1, "mag": 0,
		"reload_turns": 0, "noise_radius": 0, "move_bonus": 0, "move_penalty": 1,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Heavy war axe. 6 damage, range 1. −1 movement per turn (too heavy to move freely with).",
		"buy": 60, "sell": 30, "icon": "res://sprites/icons/weapon_war_axe.png"},
	# Ronde B (§3.3): Revolver Maut — Sealed Artifact Grade 2 dari
	# Magician Characteristic. BUKAN senjata toko: hanya didapat lewat
	# Forge; menggantikan revolver biasa di slot senjata (tetap butuh
	# peluru). _refresh_shop melewatinya (lihat main.gd).
	"revolver_maut": {"name": "Revolver Maut", "dmg": 6, "range": 4, "mag": 6,
		"reload_turns": 1, "noise_radius": 3, "move_bonus": 0, "move_penalty": 0,
		"parry_chance": 0.0, "parry_reduction": 0, "silver_vs_spirit": 0,
		"desc": "Sealed Artifact 2-XXX — a black-iron revolver. First attack each battle +4 damage and pierces armor. Negative: Random Phobia after each battle it is used in.",
		"buy": 0, "sell": 0, "icon": "res://sprites/icons/artifact_revolver_maut.png"},
}


# Phase 18: where each potion ingredient can be found (shown on the
# Brew screen for missing ingredients). Every ingredient is sold in
# the Tingen Shop; most also come from quest rewards / dungeon loot.
const INGREDIENT_SOURCES := {
	"purified_water": "Shop (4g) · quest reward",
	"night_vanilla": "Shop (10g) · quest reward · dungeon shrine offering",
	"gold_mint": "Shop (8g) · quest reward · dungeon storage chest",
	"poison_hemlock": "Shop (12g) · quest reward",
	"dragon_blood_grass": "Shop (15g) · quest reward · dungeon secret cache",
	"lavos_blood": "Shop (40g) · quest reward · Lavos Squid drop",
	"star_crystal": "Shop (35g) · quest reward · Guardian hoard",
	"characteristic_seer": "Shop (150g) · quest reward · Rogue Seer drop",
	"tornapple_juice": "Shop (10g) · quest reward",
	"sunflower_powder": "Shop (12g) · quest reward",
	"golden_cloak_powder": "Shop (12g)",
	"hornacis_crystal": "Shop (45g)",
	"human_rose": "Shop (40g)",
	"characteristic_clown": "Shop (220g) · wounded Clown hunt",
	"mist_treant_juice": "Shop (15g) · quest reward",
	"droplet_gem_powder": "Shop (14g)",
	"fantasy_grass_oil": "Shop (14g) · quest reward",
	"mist_treant_root": "Shop (60g)",
	"panther_bone_fluid": "Shop (60g)",
	"characteristic_magician": "Shop (320g) · dying Magician hunt",
}

# --- Resep potion ----------------------------------------------------------
# ingredients: {item_id: jumlah}. 1 unit = 1 takaran resep di game
# (jumlah kanon sebenarnya ditulis di deskripsi tiap bahan / di bawah).
const RECIPES := {
	"potion_s9": {
		"name": "Seer Potion — Sequence 9",
		"sequence": 9,
		"result": "potion_s9",
		"desc": "CANON recipe (§2 of the design doc): main 10 ml Lavos Squid blood + 50 g Star Crystal; supplements 100 ml Purified Water, 13 drops Night Vanilla, 7 Gold Mint leaves, 3 drops Poison Hemlock, 9 g Dragon Blood Grass Powder.",
		"ingredients": {
			"lavos_blood": 1, "star_crystal": 1, "purified_water": 1,
			"night_vanilla": 1, "gold_mint": 1, "poison_hemlock": 1,
			"dragon_blood_grass": 1,
		},
		# Ronde A (§2.1): jalur KARAKTERISTIK untuk S9 — 1 Seer Beyonder
		# Characteristic menggantikan SEMUA bahan utama; suplemen tetap
		# wajib di kedua jalur. "mains" = bahan utama jalur bahan,
		# "supplements" = suplemen wajib (sama di kedua jalur).
		"alt_main": {"characteristic_seer": 1},
		"mains": {"lavos_blood": 1, "star_crystal": 1},
		"supplements": {"purified_water": 1, "night_vanilla": 1,
			"gold_mint": 1, "poison_hemlock": 1, "dragon_blood_grass": 1},
	},
	"potion_s8": {
		"name": "Clown Potion — Sequence 8",
		"sequence": 8,
		"result": "potion_s8",
		# Ronde B (§2.3): resep KANON, dua jalur. Jalur Bahan: Kristal
		# Tanduk Hornacis + Human-Faced Rose. Jalur Karakteristik: 1
		# Clown Characteristic. Suplemen wajib di kedua jalur.
		# "ingredients" = jalur karakteristik lengkap (kompatibilitas:
		# autotest lama + screenshot-brew/popup membacanya).
		"desc": "CANON recipe (§2 of the design doc): main 1 Hornacis Horn Crystal + 1 Human-Faced Rose, OR 1 Clown Beyonder Characteristic; supplements 80 ml Purified Water, 5 drops Tornapple Juice, 7 g Black-Rimmed Sunflower Powder, 10 g Golden Cloak Grass Powder, 3 drops Poison Hemlock.",
		"ingredients": {
			"characteristic_clown": 1, "purified_water": 1,
			"tornapple_juice": 1, "sunflower_powder": 1,
			"golden_cloak_powder": 1, "poison_hemlock": 1,
		},
		"alt_main": {"characteristic_clown": 1},
		"mains": {"hornacis_crystal": 1, "human_rose": 1},
		"supplements": {"purified_water": 1, "tornapple_juice": 1,
			"sunflower_powder": 1, "golden_cloak_powder": 1,
			"poison_hemlock": 1},
	},
	"potion_s7": {
		"name": "Magician Potion — Sequence 7",
		"sequence": 7,
		"result": "potion_s7",
		# Ronde B (§2.3): resep KANON, dua jalur. Jalur Bahan: Akar
		# Sejati Mist Treant + Cairan Tulang Dark Panther. Jalur
		# Karakteristik: 1 Magician Characteristic. Suplemen wajib di
		# kedua jalur.
		"desc": "CANON recipe (§2 of the design doc): main 1 Mist Treant True Root + Dark Panther Bone Fluid, OR 1 Magician Beyonder Characteristic; supplements 60 ml Purified Water, 30 ml Mist Treant Juice, 3 g Droplet Gem Powder, 4 drops Fantasy Grass Essential Oil.",
		"ingredients": {
			"characteristic_magician": 1, "purified_water": 1,
			"mist_treant_juice": 1, "droplet_gem_powder": 1,
			"fantasy_grass_oil": 1,
		},
		"alt_main": {"characteristic_magician": 1},
		"mains": {"mist_treant_root": 1, "panther_bone_fluid": 1},
		"supplements": {"purified_water": 1, "mist_treant_juice": 1,
			"droplet_gem_powder": 1, "fantasy_grass_oil": 1},
	},
}


# --- Kontrak (7 tipe, §5 dokumen + 2 kontrak buru Tahap 3 + 1 kontrak infestasi Fase 2 + 1 kontrak selokan Fase 3) ---
# dungeon: tipe dungeon yang dibuka kontrak ini (generator: Tahap 2).
# enemies: komposisi musuh dungeon (tipe dari ENEMY_TYPES; spawn: Tahap 2).
# Kontrak buru Tahap 3 (hunt_clown / hunt_magician) memberi hadiah suplemen
# resep S8/S7; bahan utamanya (karakteristik) didapat dari membunuh
# Beyonder yang terluka/sekarat itu sendiri — inilah jalur progresi S9->S8->S7.
# Aturan lore: musuh Beyonder liar selalu se-Sequence dengan pemain (lihat
# _scaled_liar_type di main.gd); karakteristik Sequence yang lebih tinggi
# hanya pernah datang dari Beyonder yang terluka/sekarat, bukan duel adil.
# Ronde C (DESIGN §4.2): kontrak "hunt_mistwood" — 3 musuh baru
# (Kambing Hornacis, Mist Treant, Dark Panther) di Backlund Ruins;
# hadiahnya bahan suplemen S7 + emas (bahan utama mereka = drop 50%).
const CONTRACTS := {
	"clear_ruins": {
		"name": "Clear the Ruins",
		"desc": "Nighthawks: the ruins beneath Backlund are full of Brigands and a Wraith. Clear them all.",
		"reward_gold": 40,
		"reward_items": {"lavos_blood": 1, "star_crystal": 1, "dragon_blood_grass": 1, "purified_water": 1},
		"dungeon": "reruntuhan",
		"enemies": ["brigand", "brigand", "wraith"],
	},
	"hunt_wraith": {
		"name": "Hunt the Wraith",
		"desc": "Nighthawks: a Wraith haunts the old tunnels, and a wild Beyonder was seen there — a rogue of your own Sequence, gone mad. Seal the Wraith — and bring back whatever condenses from the rogue.",
		"reward_gold": 60,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "reruntuhan",
		"enemies": ["wraith", "beyonder_liar"],
	},
	"deliver_goods": {
		"name": "Deliver Goods to the Next Village",
		"desc": "Machinery Hivemind: deliver a crate of equipment to the next village. The road is unsafe — Brigands lurk, and a Lavos Squid guards the way home.",
		"reward_gold": 30,
		"reward_items": {"paper": 2, "torch": 1, "night_vanilla": 1, "gold_mint": 1},
		"dungeon": "jalan_desa",
		"enemies": ["brigand", "brigand", "lavos_squid"],
	},
	"hunt_clown": {
		"name": "Hunt the Wounded Clown",
		"desc": "Nighthawks: a Clown Beyonder, gravely wounded after a clash with the Nighthawks and half-mad, hides in the ruins, guarded by a Wraith. He is a shadow of a healthy Sequence 8 — that is why a Seer can finish him. His characteristic is the main ingredient of the Clown S8 potion.",
		"reward_gold": 80,
		"reward_items": {"tornapple_juice": 1, "sunflower_powder": 1},
		"dungeon": "reruntuhan",
		"enemies": ["beyonder_clown", "wraith"],
	},
	"hunt_magician": {
		"name": "Hunt the Dying Magician",
		"desc": "Nighthawks: a Magician Beyonder, dying and on the edge of losing control, rules the lower ruins, guarded by a Wraith. Hunt him — his characteristic is the main ingredient of the Magician S7 potion. For Clowns only.",
		"reward_gold": 100,
		"reward_items": {"mist_treant_juice": 1, "fantasy_grass_oil": 1},
		"dungeon": "reruntuhan",
		"enemies": ["beyonder_magician", "wraith"],
	},
	# Fase 2: kontrak infestasi — musuh baru rat + stone_guardian.
	"rat_infestation": {
		"name": "Rat Infestation",
		"desc": "Nighthawks: rats have infested the ruins, and a Stone Guardian stirs among them. Clear them out.",
		"reward_gold": 35,
		"reward_items": {"food": 2, "poison_hemlock": 1},
		"dungeon": "reruntuhan",
		"enemies": ["rat", "rat", "stone_guardian"],
	},
	# Fase 3: kontrak selokan — dungeon baru "selokan" (Flooded Sewers).
	# Rat = vermin selokan, Squid = air, Wraith = yang tenggelam mati.
	"clear_sewers": {
		"name": "Clear the Sewers",
		"desc": "Nighthawks: something in the sewers is taking Beyonders. Find it. Kill it. The Nighthawks will pay.",
		"reward_gold": 50,
		"reward_items": {"star_crystal": 1},
		"dungeon": "selokan",
		"enemies": ["rat", "lavos_squid", "wraith"],
	},
	# Ronde A — Act 0 (Human Start, DESIGN §1.5): 3 kontrak baru.
	# "rat_nest": tutorial combat manusia. "hunt_lavos": buka setelah 1
	# kontrak selesai (Jalur Bahan S9). "hunt_rogue_seer": buka setelah 2
	# kontrak selesai (Jalur Karakteristik S9). Pembukaan dihitung dari
	# contracts_done — lihat _contract_locked_reason di main.gd.
	"rat_nest": {
		"name": "Clear the Rat Nest",
		"desc": "Nighthawks: rats nest in the ruins, and a Brigand uses them as cover. Clear them out — your first real fight.",
		"reward_gold": 20,
		"reward_items": {"food": 2},
		"dungeon": "reruntuhan",
		"enemies": ["rat", "rat", "brigand"],
	},
	"hunt_lavos": {
		"name": "Hunt the Lavos Squid",
		"desc": "Nighthawks: a Lavos Squid haunts the flooded sewers. Its blood is the main ingredient of the Seer potion — bring it back.",
		"reward_gold": 25,
		"reward_items": {"lavos_blood": 1, "gold_mint": 1, "purified_water": 1},
		"dungeon": "selokan",
		"enemies": ["lavos_squid", "rat"],
	},
	"hunt_rogue_seer": {
		"name": "Hunt the Wild Beyonder",
		"desc": "Nighthawks: a Rogue Seer hides in the ruins — a wild Beyonder, gone mad. Dangerous, but his characteristic is the Seer potion itself. A revolver and bandages are advised.",
		"reward_gold": 50,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "reruntuhan",
		"enemies": ["beyonder_liar", "rat"],
	},
	# Fase 4: kontrak cerita (§1.2–§1.4 desain) — hanya tampil saat quest-nya
	# aktif (field "story"; lihat _refresh_contracts). Hadiah karakteristik
	# di-scale ke Sequence pemain (lihat _scaled_contract_reward_items).
	"investigate_empty_house": {
		"name": "Investigate the Empty House",
		"desc": "Nighthawks: a tenant vanished overnight — boots still by the door, a smell like burnt candles. Search the empty house. (Story — Act 1)",
		"reward_gold": 40,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "reruntuhan",
		"enemies": ["brigand", "wraith", "beyonder_liar"],
		"story": "q2",
	},
	"search_drowned_chapel": {
		"name": "Search the Drowned Chapel",
		"desc": "Nighthawks: the trail leads down — a chapel drowned with the sewers, where the Collector keeps his cache. (Story — Act 2)",
		"reward_gold": 60,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "selokan",
		"enemies": ["rat", "lavos_squid", "wraith", "beyonder_liar"],
		"story": "q4",
	},
	"descend_backlund_ruins": {
		"name": "Descend to the Backlund Ruins",
		"desc": "Nighthawks: the ruins beneath Backlund — the darkest place in the game. The way down is guarded. For Magicians only. (Story — Act 3)",
		"reward_gold": 100,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "backlund_ruins",
		# Fase 4 balance lever (§1.4 desain): komposisi awal 3 musuh
		# (Guardian + Wraith + Rogue Magician, 72 HP) 0/10 menang di arena
		# S7 — Wraith dibuang (54 HP), tanpa stat baru / nerf pemain.
		"enemies": ["stone_guardian", "beyonder_liar_s7"],
		"story": "q6",
	},
	"face_the_harvester": {
		"name": "Hadapi Harvest Priest",
		"desc": "A wild Harvest Priest of the Mother pathway gathers Beyonder characteristics the way other men gather coin — for a ritual no church would bless. He is Sequence 7, like you, but he heals, he roots, and his scythe harvests. End it. (Story — Act 3)",
		"reward_gold": 120,
		"reward_items": {},
		"dungeon": "backlund_ruins",
		"enemies": ["harvester", "wraith"],
		"story": "q7",
	},
	# Ronde D (DESIGN §6.2): kontrak elite Bos Monster — Stone Guardian
	# sebagai Six-Winged Gargoyle (Bos Monster, bukan guardian biasa).
	# Butuh Sequence 8+ (gate di _contract_gate_seq); guardian di sini
	# adalah BOSS (boss=true di start_game): "Patung Hidup" + drop Mata
	# Gargoyle. Guardian biasa (rat_infestation) TIDAK berubah.
	"stone_guardian_elite": {
		"name": "Bersihkan Penjaga Batu",
		"desc": "Nighthawks: a Stone Guardian stirs beneath the ruins — older and meaner than the ones in the rat nests. It sleeps like a statue and wakes hungry. Only a Clown or better should take this. For Sequence 8+.",
		"reward_gold": 60,
		"reward_items": {},
		"dungeon": "reruntuhan",
		"enemies": ["stone_guardian", "brigand", "brigand"],
	},
	# Ronde C (DESIGN §4.2): perburuan 3 musuh baru di Backlund Ruins —
	# Kambing Hornacis (bahan utama S8), Mist Treant + Dark Panther
	# (bahan utama S7). Butuh Sequence 8+ (gate di _contract_gate_seq):
	# bahan-bahan ini baru relevan setelah pemain jadi Clown.
	"hunt_mistwood": {
		"name": "Hunt the Mistwood Beasts",
		"desc": "Nighthawks: strange beasts stir in the mistwood beneath Backlund — a horned goat, a walking tree, a shadow-panther. Their parts are potion ingredients. Hunt them. For Clowns and above.",
		"reward_gold": 60,
		"reward_items": {"mist_treant_juice": 1},
		"dungeon": "backlund_ruins",
		"enemies": ["hornacis_goat", "mist_treant", "dark_panther"],
	},
}


# --- Ability S9–S7 (§4 dokumen) --------------------------------------------
# cost_sp: biaya Spirituality. range: jangkauan dalam tile (0 = diri sendiri).
# cooldown: giliran. damage: 0 = bukan serangan. passive: true = selalu aktif.
# limit: batasan pemakaian. Angka = contoh desain dari dokumen, bukan kanon.
const ABILITIES := {
	# --- Sequence 9 — Seer ---
	"spirit_vision": {
		"name": "Spirit Vision", "sequence": 9, "cost_sp": 3, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Mark all enemies and see their HP. Your next attack deals +3 damage.",
		"limit": "+10 Madness; free action (does not end your turn).",
	},
	"divination": {
		"name": "Divination", "sequence": 9, "cost_sp": 2, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Divine before an expedition: reveal the contents of 1 room / the contract outcome.",
		"limit": "1x per expedition; outside combat; can be wrong when Madness ≥ 60.",
	},
	"danger_intuition": {
		"name": "Danger Intuition", "sequence": 9, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Enemies about to attack are marked red 1 turn in advance.",
		"limit": "Does not work on hidden / anti-divination enemies.",
	},
	# --- Sequence 8 — Clown ---
	"paper_dagger": {
		"name": "Paper Dagger", "sequence": 8, "cost_sp": 2, "range": 3,
		"cooldown": 0, "damage": 6, "passive": false,
		"effect": "Throw a paper dagger (paper hardens like steel).",
		"limit": "Needs 1 paper per throw (item).",
	},
	"danger_intuition_plus": {
		"name": "Danger Intuition+", "sequence": 8, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "See 1 enemy's next action.",
		"limit": "Nearest enemy only.",
	},
	"body_control": {
		"name": "Body Control", "sequence": 8, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "+1 tile of movement per turn, +25% dodge.",
		"limit": "Does not add HP/damage.",
	},
	# --- Sequence 7 — Magician (9 mantra kanon; 6 aktif, 2 pasif) ---
	"air_bullet": {
		"name": "Air Bullet", "sequence": 7, "cost_sp": 3, "range": 4,
		"cooldown": 2, "damage": 8, "passive": false,
		"effect": "A shot of air as strong as a revolver bullet.",
		"limit": "The gunshot sound draws nearby enemies.",
	},
	"damage_transfer": {
		"name": "Damage Transfer", "sequence": 7, "cost_sp": 5, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Shift a fatal wound to another body part — cancel 1 fatal attack (1 HP remains).",
		"limit": "1x per battle; free action.",
	},
	"flaming_jump": {
		"name": "Flaming Jump", "sequence": 7, "cost_sp": 4, "range": 5,
		"cooldown": 3, "damage": 0, "passive": false,
		"effect": "Teleport through fire to another fire source.",
		"limit": "Needs fire/a torch on the destination tile.",
	},
	"paper_figurine_substitute": {
		"name": "Paper Figurine Substitute", "sequence": 7, "cost_sp": 4, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "A paper doll takes your place when attacked — the doll breaks after 1 attack.",
		"limit": "1x per battle; needs 1 paper doll (item).",
	},
	"flame_controlling": {
		"name": "Flame Controlling", "sequence": 7, "cost_sp": 2, "range": 3,
		"cooldown": 0, "damage": 3, "passive": false,
		"effect": "Light fire on 1 tile (3 damage/turn to anyone standing on it). Enemies that die while burning ignite the 3 closest enemies for 5 damage and set them burning (2 damage/turn, 2 turns).",
		"limit": "Fire hits enemies AND you.",
	},
	"illusion": {
		"name": "Illusion", "sequence": 7, "cost_sp": 3, "range": 3,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Create an illusion of yourself on a tile within 3 tiles. Enemies mistake it for you — they walk toward it and attack it instead of you; it vanishes after 1 attack.",
		"limit": "Lasts 2 turns. Only 1 illusion at a time.",
	},
	"water_breath_soft_bones": {
		"name": "Water Breath + Soft Bones", "sequence": 7, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Breathe underwater; slip through narrow gaps.",
		"limit": "Situational.",
	},
	"paper_as_weapons": {
		"name": "Paper as Weapons", "sequence": 7, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Paper Dagger evolved — turn paper into many weapons (staff, brick, and more).",
		"limit": "Needs paper (item).",
	},
	# Ronde B (§3.3): Thorn Snare — kekuatan Benih Panen (Sealed
	# Artifact dari Harvest Priest Characteristic). sequence 99 = BUKAN
	# ability Sequence: tidak pernah ditambahkan otomatis di
	# _rebuild_ability_buttons; hanya muncul bila artifact dipakai.
	"thorn_snare": {
		"name": "Thorn Snare", "sequence": 99, "cost_sp": 0, "range": 3,
		"cooldown": 0, "damage": 3, "passive": false,
		"effect": "Thorn roots erupt under 1 enemy within 3 tiles: 3 damage + the enemy cannot move for 1 turn.",
		"limit": "1x per battle (Benih Panen artifact).",
	},
}


# --- Sealed Artifact (Ronde B, DESIGN §3.2–§3.3) ---------------------------
# id -> {name, from (characteristic id), grade, desc, negative, icon}.
# "from" HARUS characteristic yang ada di GameData.ITEMS. Dua artifact
# dari characteristic_magician (topeng_pembohong / revolver_maut) — pemain
# memilih salah satu saat menyegel (1 characteristic = 1 artifact).
const ARTIFACTS := {
	"mata_kristal": {"name": "Mata Kristal", "from": "characteristic_seer", "grade": 3,
		"desc": "Spirit Sight (passive): hidden foes are visible within 4 tiles, no SP, and you see their HP.",
		"negative": "Spirit Lure: Wraiths hunt you first; +2 Madness each expedition (humans: Fear +4).",
		"icon": "res://sprites/icons/artifact_mata_kristal.png"},
	"belati_kertas": {"name": "Belati Kertas Abadi", "from": "characteristic_clown", "grade": 3,
		"desc": "Paper Dagger without paper (6 dmg, range 3, 2 SP) + +1 tile of movement per turn.",
		"negative": "Unstoppable Laughter: 10% chance of 1 random action at the start of each battle; +2 Madness each expedition.",
		"icon": "res://sprites/icons/artifact_belati_kertas.png"},
	"topeng_pembohong": {"name": "Topeng Pembohong", "from": "characteristic_magician", "grade": 2,
		"desc": "Flame Controlling (fire 3 dmg/turn x2, 2 SP, range 3) + Danger Intuition (see 1 enemy's next action).",
		"negative": "Overflowing Emotions: +5 Madness each battle; acting digestion −25% while worn.",
		"icon": "res://sprites/icons/artifact_topeng_pembohong.png"},
	"revolver_maut": {"name": "Revolver Maut", "from": "characteristic_magician", "grade": 2,
		"desc": "Replaces your revolver (still needs bullets). First attack each battle +4 damage and pierces armor.",
		"negative": "Random Phobia: after each battle it is used in, 25% chance of a Phobia for the next expedition.",
		"icon": "res://sprites/icons/artifact_revolver_maut.png"},
	"benih_panen": {"name": "Benih Panen", "from": "characteristic_harvest_priest", "grade": 2,
		"desc": "Thorn Snare (1x per battle): thorn roots under 1 enemy within 3 tiles — 3 damage + the enemy cannot move for 1 turn.",
		"negative": "Wild Growth: 15% chance at the start of each battle that you cannot move on the first turn.",
		"icon": "res://sprites/icons/artifact_benih_panen.png"},
}

# Nomor registrasi kanon yang DIKECUALIKAN dari randomizer (§3.2): angka
# yang sudah dipakai artifact kanon yang dikenal — supaya artifact
# pemain tidak bentrok dengan yang sudah ada di novel.
const ARTIFACT_REG_EXCLUDED := {
	3: [217, 611, 625, 782, 1328],
	2: [37, 105, 111, 125, 166],
}

# Biaya Forge (§3.2): segel 25 gold, murnikan 10 gold.
const FORGE_SEAL_GOLD := 25
const FORGE_PURIFY_GOLD := 10


# --- Charms (Ronde B, DESIGN §3.6) ------------------------------------------
# id -> {name, deity, ingredient (1 bahan potion), gold, range,
#   target ("enemy" | "tile" | "none"), desc, mantra, icon}.
# Sekali pakai (terbakar), aksi GRATIS di dungeon, kedaluwarsa 3
# ekspedisi sejak dibuat. Gelombang 2 (Dream, Language Comprehension,
# Aquatic Affinity) BUKAN v1 — jangan ditambahkan di sini.
const CHARMS := {
	"charm_slumber": {"name": "Slumber Charm", "deity": "Evernight",
		"ingredient": "night_vanilla", "gold": 10, "range": 4, "target": "enemy",
		"desc": "Target enemy within 4 tiles sleeps for 2 turns (wakes when damaged). Bosses sleep only 1 turn.",
		"mantra": "You whisper a prayer to Evernight — the slumber charm burns to ash.",
		"icon": "res://sprites/icons/charm_slumber.png"},
	"charm_requiem": {"name": "Requiem Charm", "deity": "Evernight",
		"ingredient": "dragon_blood_grass", "gold": 12, "range": 3, "target": "none",
		"desc": "All Wraiths within 3 tiles become passive for 3 turns + your Madness −5. Against non-spirits only the Madness −5 applies.",
		"mantra": "You whisper a requiem to Evernight — the charm burns to ash, and the dead grow quiet.",
		"icon": "res://sprites/icons/charm_requiem.png"},
	"charm_flaring_sun": {"name": "Flaring Sun Charm", "deity": "Eternal Blazing Sun",
		"ingredient": "star_crystal", "gold": 15, "range": 4, "target": "enemy",
		"desc": "A pillar of pure light strikes 1 enemy within 4 tiles: 8 damage + burning for 2 turns.",
		"mantra": "You call upon the Eternal Blazing Sun — the charm burns to ash in a pillar of light.",
		"icon": "res://sprites/icons/charm_flaring_sun.png"},
	"charm_shriek": {"name": "Shriek Charm", "deity": "Chained",
		"ingredient": "tornapple_juice", "gold": 10, "range": 2, "target": "none",
		"desc": "An unseen sound wave sweeps all enemies within 2 tiles: 3 damage (pierces stone armor — sound passes through stone).",
		"mantra": "You whisper to the Chained — the charm burns to ash with a sound no ear should hear.",
		"icon": "res://sprites/icons/charm_shriek.png"},
	"charm_foulness": {"name": "Language of Foulness", "deity": "Hanged Man",
		"ingredient": "poison_hemlock", "gold": 10, "range": 3, "target": "enemy",
		"desc": "Target enemy within 3 tiles hears a terrible roar: it loses its next turn. Bosses only take −1 damage on their next turn.",
		"mantra": "You whisper to the Hanged Man — the charm burns to ash, and something roars back.",
		"icon": "res://sprites/icons/charm_foulness.png"},
	"charm_teleport": {"name": "Teleportation Charm", "deity": "Door",
		"ingredient": "droplet_gem_powder", "gold": 12, "range": 4, "target": "tile",
		"desc": "You step to any empty tile you can see within 4 tiles (a way out; it does not provoke attacks).",
		"mantra": "You whisper to the Door — the charm burns to ash, and the world folds around you.",
		"icon": "res://sprites/icons/charm_teleport.png"},
}

# Masa berlaku charm: kedaluwarsa setelah 3 ekspedisi sejak dibuat (§3.6.2).
const CHARM_LIFETIME_EXPEDITIONS := 3

# Fobia Revolver Maut (§3.3): id -> {name, desc, icon}.
const PHOBIAS := {
	"phobia_fire": {"name": "Fobia Api", "desc": "Cannot use Flame Controlling.",
		"icon": "res://sprites/icons/phobia_fire.png"},
	"phobia_dark": {"name": "Fobia Gelap", "desc": "−1 movement per turn (the whole dungeon is dark).",
		"icon": "res://sprites/icons/phobia_dark.png"},
	"phobia_blood": {"name": "Fobia Darah", "desc": "−1 damage while HP is below 50%.",
		"icon": "res://sprites/icons/phobia_blood.png"},
}


# --- Anchor (3 anchor awal, §6 dokumen) -------------------------------------
# Anchor = jangkar kemanusiaan, penurun Madness. Kalau satu anchor hilang,
# batas aman Madness turun permanen -10. (Kehilangan anchor: Tahap 3+.)
const ANCHORS := [
	{"id": "adik", "name": "Younger Sibling", "desc": "Your younger sibling in Tingen — the reason you endure and come home."},
	{"id": "sahabat", "name": "Childhood Friend", "desc": "A childhood friend — the only one who knows your secret."},
	{"id": "rumah", "name": "Childhood Home", "desc": "Your childhood home in Tingen — the place where you are still yourself."},
]


# --- Tingkat Madness (5 tingkat, §6 dokumen) --------------------------------
# Efek di kolom "effect" adalah DESAIN — implementasi efeknya tugas Tahap 2.
const MADNESS_TIERS := [
	{"min": 0, "max": 29, "name": "Calm", "effect": "No effect."},
	{"min": 30, "max": 59, "name": "Uneasy", "effect": "Mild hallucination: 1 false enemy appears, vanishes when attacked."},
	{"min": 60, "max": 89, "name": "Disturbed", "effect": "Whispers: Divination can be wrong, 10% random actions."},
	{"min": 90, "max": 99, "name": "Threshold", "effect": "Foggy screen, all abilities +5 Madness."},
	{"min": 100, "max": 100, "name": "Losing Control", "effect": "Defeat — the character becomes a monster, the run ends."},
]


# --- Tipe musuh -------------------------------------------------------------
# brigand & wraith: sudah diimplementasi di prototipe (main.gd / board.gd).
# beyonder_liar & lavos_squid: diimplementasi Tahap 2 (main.gd / board.gd).
# beyonder_liar_s8 & beyonder_liar_s7: rogue Beyonders of the player's own
# Sequence (lore rule — a low-Sequence Beyonder can never beat a higher one
# in a fair duel; see _scaled_liar_type in main.gd). beyonder_clown &
# beyonder_magician: diimplementasi Tahap 3 — NOT healthy wild Beyonders
# but a gravely wounded Clown / a dying Magician, which is why a lower
# Sequence can hunt them; sumber karakteristik potion S8/S7 — perilaku
# sama seperti beyonder_liar).
# rat & stone_guardian: musuh baru Fase 2 (kontrak rat_infestation).
# drops: item yang dijatuhkan (lihat _grant_loot di main.gd — emas loot +
# peluang 50% Kristal Bintang Wraith ditangani di sana, bukan dari dict ini).
# CATATAN: huruf peta + warna musuh TIDAK ada di dict ini — ditangani di
# main.gd / board.gd (huruf/warna rat "R" cokelat dan stone_guardian "G"
# abu-abu harus ditambahkan di sana oleh agen yang mengerjakan file itu).
const ENEMY_TYPES := {
	"brigand": {
		"name": "Brigand", "hp": 8, "dmg": 2, "slow": false,
		# Ronde C (DESIGN §4.1–§4.2): "kind" = tipe kanon musuh.
		# human | beast | sea | stone | plant | spirit | beyonder.
		# Dipakai trait (§4.2) + aturan interaksi tipe (§4.3, ATURAN
		# GAME — bukan klaim kanon) + ikon tipe di panel FOES.
		"kind": "human",
		"drops": {},
		"desc": "Human. Weak, fast — moves every turn. Falls → 5–10 gold.",
	},
	"wraith": {
		"name": "Wraith", "hp": 18, "dmg": 3, "slow": true,
		"kind": "spirit",
		"drops": {"star_crystal": 1},
		"desc": "A spirit. Strong, slow — moves every other enemy turn. Seeing it: +5 Madness. Falls → 10–15 gold + 50% Star Crystal.",
	},
	"beyonder_liar": {
		"name": "Rogue Seer", "hp": 12, "dmg": 3, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_seer": 1},
		"desc": "A rogue Sequence 9 (Seer) Beyonder — your own Sequence, gone rogue. Greedy like a Brigand — moves every turn. Falls → drops 1 Seer Beyonder Characteristic.",
	},
	# Lore rule: the rogue is always the player's own Sequence (scaled at
	# spawn in start_game) — a Sequence 8 rogue is a Rogue Clown, a
	# Sequence 7 rogue a Rogue Magician. Same stats as the matching tier.
	"beyonder_liar_s8": {
		"name": "Rogue Clown", "hp": 16, "dmg": 4, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_clown": 1},
		"desc": "A rogue Sequence 8 (Clown) Beyonder. Stronger than the S9 rogue — moves every turn. Falls → drops 1 Clown Beyonder Characteristic.",
	},
	"beyonder_liar_s7": {
		"name": "Rogue Magician", "hp": 24, "dmg": 6, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_magician": 1},
		"desc": "A rogue Sequence 7 (Magician) Beyonder. The toughest rogue — moves every turn. Falls → drops 1 Magician Beyonder Characteristic.",
	},
	# Tahap 3: Beyonder Sequence 8/7 yang TERLUKA / SEKARAT — bukan Beyonder
	# liar sehat (lihat aturan lore di _scaled_liar_type). SUMBER
	# Karakteristik Beyonder Clown/Magician (bahan utama potion S8/S7).
	# Tanpa mereka, potion S8/S7 tidak bisa di-brew di permainan nyata
	# (bahan tidak dijual di toko).
	"beyonder_clown": {
		"name": "Wounded Clown Beyonder", "hp": 16, "dmg": 4, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_clown": 1},
		"desc": "A Sequence 8 (Clown) Beyonder, gravely wounded after a clash with the Nighthawks, half-mad — a shadow of a healthy Sequence 8; that is why a Seer can finish him. Falls → drops 1 Clown Beyonder Characteristic.",
	},
	"beyonder_magician": {
		"name": "Dying Magician Beyonder", "hp": 24, "dmg": 6, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_magician": 1},
		"desc": "A Sequence 7 (Magician) Beyonder, dying and on the edge of losing control; that is why a Clown can hunt him. The toughest foe in Phase 1 — moves every turn. Falls → drops 1 Magician Beyonder Characteristic.",
	},
	"lavos_squid": {
		"name": "Lavos Squid", "hp": 10, "dmg": 2, "slow": true,
		"kind": "sea",
		"drops": {"lavos_blood": 1},
		"desc": "A dungeon monster — the source of Lavos Squid blood (main ingredient of the Seer S9 potion). Slow like a Wraith. Falls → 1 Lavos Squid Blood.",
	},
	# Fase 2: musuh baru untuk kontrak rat_infestation.
	"rat": {
		"name": "Sewer Rat", "hp": 4, "dmg": 1, "slow": false,
		"kind": "beast",
		"drops": {},
		"desc": "A sewer rat. Weak and quick — moves every turn. Falls → 2–4 gold.",
	},
	"stone_guardian": {
		"name": "Stone Guardian", "hp": 30, "dmg": 4, "slow": true,
		"kind": "stone",
		"drops": {},
		"desc": "An ancient stone guardian. Slow but hits hard — moves every other enemy turn. Falls → 15–20 gold.",
	},
	# Ronde D (DESIGN §6.1 — Keputusan 9 DIPUTUSKAN): Harvest Priest,
	# Bos Beyonder Mother S7 — PENGGANTI Harvester (Fool S7). HP 26 /
	# dmg dasar 5 (sabit) / SP 14 regen +2. Skill kanon Mother yang
	# diterjemahkan + dilemahkan ada di ENEMY_SKILLS (semua ditelegraph
	# 1 giliran). Drop: Harvest Priest Characteristic + 80 gold (lihat
	# _grant_loot). Magician Characteristic untuk potion S7 TETAP dari
	# Rogue Magician / Dying Magician — boss TIDAK lagi sumbernya.
	# Nama "Harvester" pensiun; ID internal musuh ("harvester") dan
	# kontrak ("face_the_harvester") TIDAK berubah (keamanan save).
	"harvester": {
		"name": "Harvest Priest", "hp": 26, "dmg": 5, "slow": false,
		"kind": "beyonder",
		"drops": {"characteristic_harvest_priest": 1},
		"desc": "A wild Harvest Priest (Mother S7) — a priest of the harvest who reaps Beyonder characteristics for a ritual no church would bless. He heals, he roots, and his black scythe harvests. Falls → 1 Harvest Priest Beyonder Characteristic + 80 gold.",
	},
	# Ronde C (DESIGN §4.2): 3 musuh baru — bahan utama potion S8/S7.
	# Kambing Hornacis (Binatang, HP 10/dmg 3): drop Kristal Tanduk
	# Hornacis 50% / daging (food). Mist Treant (Tumbuhan, HP 14/dmg 2,
	# lambat): drop Akar Sejati Mist Treant 50% / Jus Mist Treant.
	# Dark Panther (Binatang, HP 12/dmg 4, cepat): drop Cairan Tulang
	# Dark Panther 50%. Spawn: kontrak hunt_mistwood (Backlund Ruins).
	"hornacis_goat": {
		"name": "Hornacis Goat", "hp": 10, "dmg": 3, "slow": false,
		"kind": "beast",
		"drops": {"hornacis_crystal": 1},
		"desc": "A mountain goat of the Hornacis — its mature horn crystal is the main ingredient of the Clown S8 potion. Falls → 50% Hornacis Horn Crystal, otherwise meat (food).",
	},
	"mist_treant": {
		"name": "Mist Treant", "hp": 14, "dmg": 2, "slow": true,
		"kind": "plant",
		"drops": {"mist_treant_root": 1},
		"desc": "A living mist-tree. Its true root is the main ingredient of the Magician S7 potion. Slow, but its roots hold you fast. Falls → 50% Mist Treant True Root, otherwise Mist Treant Juice.",
	},
	"dark_panther": {
		"name": "Dark Panther", "hp": 12, "dmg": 4, "slow": false,
		"kind": "beast",
		"drops": {"panther_bone_fluid": 1},
		"desc": "A black panther with dark patterns — its spinal fluid is the main ingredient of the Magician S7 potion. A silent hunter: unseen beyond 3 tiles until it strikes. Falls → 50% Dark Panther Bone Fluid.",
	},
}


# --- SP musuh Beyonder (Ronde C, DESIGN §5.3) ------------------------------
# type -> [max SP, regen/turn]. Bila SP tidak cukup untuk skill -> musuh
# memakai serangan dasar. Non-Beyonder tidak punya SP (0/0).
const ENEMY_SP := {
	"beyonder_liar": [6, 1],
	"beyonder_liar_s8": [8, 1],
	"beyonder_liar_s7": [10, 2],
	"beyonder_clown": [4, 1],
	"beyonder_magician": [6, 1],
	"harvester": [14, 2],
}


# --- Skill musuh (Ronde C, DESIGN §5.2) -------------------------------------
# id -> {name, chance (0.0-1.0 per giliran), cooldown (giliran), sp_cost,
#   range (Chebyshev; 0 = diri sendiri), icon (telegraph), desc}.
# SEMUA skill ditelegraph 1 giliran sebelumnya (main.gd) + dilemahkan
# vs versi pemain (§5.1). Skill yang tidak ada di tabel ini tidak
# pernah dipakai musuh. "once" = 1x per pertarungan.
const ENEMY_SKILLS := {
	"sand_throw": {"name": "Lempar Pasir", "chance": 0.20, "cooldown": 3, "sp_cost": 0,
		"range": 2, "icon": "✋", "once": false,
		"desc": "The Brigand throws sand — your next attack has a 50% chance to miss (Blind 1 turn)."},
	"ink_spray": {"name": "Semprotan Tinta", "chance": 0.30, "cooldown": 3, "sp_cost": 0,
		"range": 0, "icon": "!", "once": false,
		"desc": "A 3x3 ink cloud for 2 turns: you miss 50% inside it, the squid dodges +25% inside it."},
	"tentacle_wrap": {"name": "Lilitan Tentakel", "chance": 0.25, "cooldown": 4, "sp_cost": 0,
		"range": 2, "icon": "!", "once": false,
		"desc": "Tentacles hold you for 1 turn (you can still attack) + 2 damage. Breaks if the squid takes 4+ damage that turn."},
	"petrify_gaze": {"name": "Tatapan Membatu", "chance": 0.25, "cooldown": 3, "sp_cost": 0,
		"range": 3, "icon": "👁", "once": false,
		"desc": "Petrified 1 turn: you cannot move and deal −1 damage. Break line of sight to avoid it."},
	"possess": {"name": "Rasuki", "chance": 0.15, "cooldown": 4, "sp_cost": 0,
		"range": 1, "icon": "!", "once": false,
		"desc": "You lose control for 1 turn + Madness +5. Spirit Vision breaks the attempt; stepping beyond 1 tile avoids it."},
	"wraith_shriek": {"name": "Jeritan Wraith", "chance": 0.20, "cooldown": 4, "sp_cost": 0,
		"range": 2, "icon": "🔊", "once": false,
		"desc": "Madness +4; if your Madness is 60+, you Panic for 1 turn."},
	"doom_forecast": {"name": "Ramalan Maut", "chance": 1.0, "cooldown": 3, "sp_cost": 0,
		"range": 1, "icon": "👁", "once": false,
		"desc": "The Seer's next attack always hits, +2 damage."},
	"paper_dagger_foe": {"name": "Belati Kertas", "chance": 1.0, "cooldown": 2, "sp_cost": 2,
		"range": 3, "icon": "!", "once": false,
		"desc": "A paper dagger flies at you: 4 damage (Wounded Clown: 3)."},
	"mad_laughter": {"name": "Tawa Gila", "chance": 1.0, "cooldown": 0, "sp_cost": 0,
		"range": 99, "icon": "!", "once": true,
		"desc": "Madness +5. Once per battle, when the Clown's HP falls below 50%."},
	"air_bullet_foe": {"name": "Air Bullet", "chance": 1.0, "cooldown": 2, "sp_cost": 3,
		"range": 4, "icon": "!", "once": false,
		"desc": "A blast of air: 4 damage (Dying Magician: 3)."},
	"flame_control_foe": {"name": "Kendali Api", "chance": 1.0, "cooldown": 3, "sp_cost": 2,
		"range": 3, "icon": "!", "once": false,
		"desc": "Fire on your tile: 2 damage/turn x 2 turns (Dying Magician: 1)."},
	"illusion_foe": {"name": "Ilusi", "chance": 1.0, "cooldown": 0, "sp_cost": 3,
		"range": 99, "icon": "!", "once": true,
		"desc": "A false Magician (HP 1) appears. Spirit Vision shows the real one."},
	"goat_charge": {"name": "Tandukan", "chance": 0.30, "cooldown": 3, "sp_cost": 0,
		"range": 2, "icon": "🐾", "once": false,
		"desc": "The goat charges 2 tiles in a straight line: 3 damage + you are pushed 1 tile."},
	"root_snare": {"name": "Akar Melilit", "chance": 0.25, "cooldown": 4, "sp_cost": 0,
		"range": 2, "icon": "!", "once": false,
		"desc": "Roots hold you for 2 turns (you can still attack)."},
	"shadow_pounce": {"name": "Terjangan Bayangan", "chance": 0.30, "cooldown": 3, "sp_cost": 0,
		"range": 3, "icon": "🐾", "once": false,
		"desc": "The panther leaps up to 3 tiles: 4 damage. It does not dodge while telegraphing."},
	# Ronde D (DESIGN §6.1): skill kanon Mother S7 Harvest Priest —
	# SEMUA dilemahkan + selalu ditelegraph 1 giliran (§5.1). Fase:
	# HP > 50% = thorn_bind + swarm_bite + healing_rain (+ healing);
	# HP < 50% = + soul_suture + Panen Strike tiap 3 giliran +
	# healing lebih sering (lihat _enemy_skill_list). harvest_strike
	# TIDAK ada di _enemy_skill_list — siklusnya diatur harvest_timer
	# di _enemy_act/_enemy_try_telegraph (telegraph 1 giliran sebelum
	# giliran ke-4 / ke-3); entri di sini supaya FOES menampilkan
	# namanya saat ditelegraph + _enemy_execute_telegraph mengenalinya.
	"thorn_bind": {"name": "Lilitan Duri", "chance": 1.0, "cooldown": 3, "sp_cost": 3,
		"range": 3, "icon": "!", "once": false,
		"desc": "Thorns snare your tile (range 3): 3 damage + you cannot move for 1 turn. Step off the marked tile to avoid it."},
	"swarm_bite": {"name": "Kawanan Serangga", "chance": 1.0, "cooldown": 2, "sp_cost": 2,
		"range": 3, "icon": "!", "once": false,
		"desc": "A swarm bites: 2 damage + your attacks deal −1 damage on your next turn."},
	"healing_rain": {"name": "Hujan Penyembuh", "chance": 1.0, "cooldown": 4, "sp_cost": 4,
		"range": 99, "icon": "!", "once": false,
		"desc": "Rain for 2 turns: the boss heals 3 HP/turn, and every fire tile goes out."},
	"healing": {"name": "Penyembuhan", "chance": 1.0, "cooldown": 4, "sp_cost": 3,
		"range": 99, "icon": "!", "once": false,
		"desc": "Green light gathers — the boss heals 6 HP."},
	"soul_suture": {"name": "Jahitan Jiwa", "chance": 1.0, "cooldown": 4, "sp_cost": 4,
		"range": 3, "icon": "!", "once": false,
		"desc": "A soul-stitch: 3 damage + Madness +4. Pierces the Paper Figurine (a soul attack) — Damage Transfer still stops it."},
	"harvest_strike": {"name": "Panen Strike", "chance": 1.0, "cooldown": 0, "sp_cost": 0,
		"range": 2, "icon": "!", "once": false,
		"desc": "The scythe harvests: 6 damage + the boss heals 4 HP + Madness +5. Paper Figurine blocks it fully — or step beyond 2 tiles."},
}


# --- Label tipe musuh (Ronde C, DESIGN §4.1) --------------------------------
# kind -> label pendek untuk panel FOES (teks, bukan ikon file — aman
# di font fallback). Ditampilkan sebagai "[Roh]" dst. di depan nama.
const ENEMY_KIND_LABELS := {
	"human": "Manusia",
	"beast": "Binatang",
	"sea": "Makhluk Laut",
	"stone": "Batu",
	"plant": "Tumbuhan",
	"spirit": "Roh",
	"beyonder": "Beyonder",
}
