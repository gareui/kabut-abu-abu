extends Control
## Stoneshard replica phase 17 — dungeon is its OWN interior space
## (Klein: "Dungeonnya buat jadi ruangan sendiri aja, pintu masuknya
## memang ada di open world tapi isinya ruangan berbeda, diisi hal
## hal dungeon lainnya"): entrances in the open world (Fog Cave mouth,
## Ruined House cellar hatch), separate interior rooms/corridors/doors/
## traps/chests/shrine/secret cache/boss chamber, state persisted.
## Phase 15 — living world (NPC wander/schedules,
## chickens, enemy respawn), varied contracts (hunt/clear/deliver/fetch),
## shop SELL + reputation prices, body-part wounds/bleeding/treatment,
## inn sleep + campfire rest, LOTM madness whispers/distortion, acting
## digestion in-world, Beyonder enemy abilities. Phase 14 — NPC chat varies (context + memory, no
## repeats), quest progress realtime with world/map markers, seamless
## Fog Cave dungeon interior. Phase 13 — menu lists scroll (touch drag + mouse
## wheel, visible scrollbar, clipped inside panel; Klein's shop list
## overflowed with Hunting Bow cut off and could not scroll). Phase 12
## icon-only HUD buttons; phase 11 HEAL/CALM pressable; phase 10 — combat markers fixed (drawn after vision), pathway skills directly usable, Sequence status in CHARACTER panel (not top HUD), plain non-button status, painted icons for all pathway+job skills, Swords/Axes/Bows job trees. Phase 9 — sway walk, clean big HUD, touch routing fix, truly empty slots, AP/SP rework (pathway innate from potion; SP = job-skill points). Phase 8 — Stoneshard-model pixel art + UI everywhere (phase 7: smooth camera). — inventory icons/no-overlap, empty customizable slots, SP/AP tabs.
## Seamless open world + Stoneshard menus (phase 3).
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
const DW := 44 # dungeon interior size (separate space, phase 17)
const DH := 30

var player_tile := Vector2i(32, 24)
var cam := Vector2.ZERO
var player_vis := Vector2.ZERO # smoothed visual center (px); logic stays on player_tile
var anim_t := 0.0
var hover_tile := Vector2i(-1, -1)
var demo_hover := Vector2i(-1, -1)
var path: Array = []
var dest_tile := Vector2i(-1, -1)
var step_timer := 0.0
var day := 1
var clock_min := 9 * 60
var log_lines: Array = ["Chicken is spotted.", "Tingen is spotted."]
var quest := "Act 1: Ask Dunn, then Mara."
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
var dialog_line := ""
var last_contract := "\u0001"
var in_dungeon := false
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
var cooldowns := {} # skill id -> turns remaining
var targeting := -1 # skill slot index awaiting target tap, -1 none
var illusion_tile := Vector2i(-1,-1)
var illusion_turns := 0
var figurine_ward := false
var transfer_ward := false
var fire_tiles := {} # tile -> turns remaining
var tex := {}
var combat := false
var combat_banner_t := 0.0
var floaters: Array = [] # {tile,text,t,col}
var player_lunge := Vector2.ZERO
var lunge_t := 0.0
var press_pos := Vector2.ZERO
var press_active := false
var press_dragged := false
var last_touch_msec := 0
var last_touch_pos := Vector2.ZERO
var selected_skill := "spirit_vision"
var inv_selected := -1 # inventory cell selected for tap-to-move
var char_tab := "inventory" # inventory | attributes (AP) | skills (SP)
var skill_tab := "pathway" # pathway | jobs
var selected_job := "marksman_1"
var press_on_ui := false
var utility_flash := "" # last utility button tapped (pressed feedback)
var utility_flash_t := 0.0
var utility_label := "" # brief name flash on tap (icon-only buttons, phase 12)
var utility_label_t := 0.0
var player_facing := 1.0
var combat_dest_tile := Vector2i(-1,-1) # last combat step tile, marker persists
var target_enemy_tile := Vector2i(-1,-1) # tapped enemy, marker persists in combat
var selected_tree := "marksman"
# Phase 13 scroll state: per-list offset, view registry rebuilt every
# draw, active clip rect for button registration, drag-scroll tracking.
var menu_scroll := {} # key -> offset px
var scroll_views: Array = [] # {key,rect,max,axis,content}
var scroll_maxes := {} # key -> max offset (from last draw)
var clip_rect := Rect2() # empty = no clipping
var chickens: Array = [] # {tile,vis,home} ambient farm animals (phase 15)
var respawn_queue: Array = [] # {name,tile,hp,dmg,col,gold,item,turns}
var shop_tab := "buy" # buy | sell (phase 15)
var whisper_idx := 0
var map_w := MW # current space size (overworld or dungeon interior)
var map_h := MH
var overworld_state := {} # snapshot while inside the dungeon
var dungeon_rooms: Array = [] # {rect,label}
var dungeon_doors := {} # tile -> {open,kind} kind: door|secret
var dungeon_traps := {} # tile -> sprung bool
var dungeon_torches: Array = []
var dungeon_props: Array = [] # {tile,kind,label} stairs/ladder/shrine/crate...
var dungeon_shrine_used := false
var dungeon_entrance := "" # cave | cellar (how we came in)
var press_scroll_key := ""
var press_scroll_axis := "y"
var drag_last_pos := Vector2.ZERO

# Skills gated by Sequence (potion advancement) + skill-tree unlock.
# Equipped into slots 1..0 by player; locked skills show requirement.
const SKILLS := [
	{"id":"spirit_vision","seq":9,"desc":"Reveal wraiths and spirits around you.","name":"Spirit Vision","short":"Spirit","sp":3,"cd":0,"range":0,"icon":"res://sprites/icons/skill_spirit_vision.png"},
	{"id":"air_bullet","seq":7,"desc":"Magician air bullet. 8 damage, range 4.","name":"Air Bullet","short":"Air Bullet","sp":3,"cd":2,"range":4,"icon":"res://sprites/icons/skill_air_bullet.png"},
	{"id":"paper_dagger","seq":8,"desc":"Throw a paper dagger. 6 damage, range 3.","name":"Paper Dagger","short":"Paper Dag.","sp":2,"cd":1,"range":3,"icon":"res://sprites/icons/skill_paper_dagger.png"},
	{"id":"flame_controlling","seq":7,"desc":"Ignite a tile for 3 turns.","name":"Flame Controlling","short":"Flame","sp":2,"cd":2,"range":3,"icon":"res://sprites/icons/skill_flame_controlling.png"},
	{"id":"illusion","seq":7,"desc":"Create an illusion decoy for 2 turns.","name":"Illusion","short":"Illusion","sp":3,"cd":4,"range":3,"icon":"res://sprites/icons/skill_illusion.png"},
	{"id":"paper_figurine","seq":7,"desc":"A paper figurine takes the next blow.","name":"Paper Figurine","short":"Figurine","sp":4,"cd":6,"range":0,"icon":"res://sprites/icons/skill_paper_figurine.png"},
	{"id":"damage_transfer","seq":7,"desc":"Shift a fatal wound; survive at 1 HP.","name":"Damage Transfer","short":"Dmg Trans.","sp":5,"cd":8,"range":0,"icon":"res://sprites/icons/skill_damage_transfer.png"},
	{"id":"flaming_jump","seq":7,"desc":"Teleport through flame, range 5.","name":"Flaming Jump","short":"Flame Jump","sp":4,"cd":3,"range":5,"icon":"res://sprites/icons/skill_flaming_jump.png"},
	{"id":"divination","seq":9,"desc":"Sense the nearest danger.","name":"Divination","short":"Divination","sp":2,"cd":10,"range":0,"icon":"res://sprites/icons/skill_divination.png"},
	{"id":"paper_weapons","seq":7,"desc":"Paper weapons hit all adjacent enemies for 4.","name":"Paper as Weapons","short":"Paper Wpn","sp":2,"cd":3,"range":1,"icon":"res://sprites/icons/skill_paper_weapons.png"},
]

# Job skills (Stoneshard weapon/job trees): learned by spending SP
# (Skill Points). Pathway skills above are INNATE from the potion /
# Sequence — AP/SP never gate them. Pathway level scales with the
# character's Spirituality pool + Sequence (see _pathway_level).
const JOB_TREES := [
	{"id":"marksman","name":"MARKSMAN","desc":"Shooting: revolver & rifle","nodes":[
		{"id":"marksman_1","name":"Deadeye","desc":"+1 gun damage."},
		{"id":"marksman_2","name":"Long Shot","desc":"+1 gun range."},
		{"id":"marksman_3","name":"Steady Hand","desc":"+2 more gun damage."}]},
	{"id":"daggers","name":"DAGGERS","desc":"Knife & dagger fighting","nodes":[
		{"id":"daggers_1","name":"Quick Stab","desc":"+1 knife/dagger damage."},
		{"id":"daggers_2","name":"Vein Cut","desc":"+1 more knife/dagger damage."},
		{"id":"daggers_3","name":"Assassin","desc":"+2 more knife/dagger damage."}]},
	{"id":"swords","name":"SWORDS","desc":"Sword & sabre fighting","nodes":[
		{"id":"swords_1","name":"Fencer","desc":"+1 sword damage."},
		{"id":"swords_2","name":"Parry","desc":"Enemy hits deal 1 less damage."},
		{"id":"swords_3","name":"Riposte","desc":"+2 more sword damage; sword crits hit harder."}]},
	{"id":"axes","name":"AXES","desc":"Axe & hatchet fighting","nodes":[
		{"id":"axes_1","name":"Chopper","desc":"+1 axe damage."},
		{"id":"axes_2","name":"Split","desc":"+1 more axe damage."},
		{"id":"axes_3","name":"Executioner","desc":"+2 more axe damage; axe crits hit harder."}]},
	{"id":"bows","name":"BOWS","desc":"Bow & arrow hunting","nodes":[
		{"id":"bows_1","name":"Archer","desc":"+1 bow damage."},
		{"id":"bows_2","name":"Far Sight","desc":"+1 bow range."},
		{"id":"bows_3","name":"Eagle Eye","desc":"+2 more bow damage; bow crits hit harder."}]},
	{"id":"staves","name":"STAVES","desc":"Staff & spirituality focus","nodes":[
		{"id":"staves_1","name":"Focus","desc":"+2 max Spirituality."},
		{"id":"staves_2","name":"Channeling","desc":"Pathway skills +1 damage."},
		{"id":"staves_3","name":"Deep Well","desc":"+3 more max Spirituality."}]},
	{"id":"survival","name":"SURVIVAL","desc":"Endure the fog","nodes":[
		{"id":"survival_1","name":"Hardy","desc":"Hunger/thirst/fatigue rise half as fast."},
		{"id":"survival_2","name":"Keen Eyes","desc":"+1 vision radius."},
		{"id":"survival_3","name":"Second Wind","desc":"Resting/eating restores more; +10 morale."}]},
]

# Phase 18 (Klein): every potion ingredient must be buyable here —
# previously only purified_water/night_vanilla were listed, so the
# other Seer supplements existed in data but nowhere in the world.
const SHOP_ITEMS := ["food","bandage","splint","healing_herb","sedative","paper","torch","bullet","arrow",
	"purified_water","night_vanilla","gold_mint","poison_hemlock","dragon_blood_grass",
	"lavos_blood","star_crystal","characteristic_seer",
	"tornapple_juice","sunflower_powder","golden_cloak_powder","hornacis_crystal","human_rose","characteristic_clown",
	"mist_treant_juice","droplet_gem_powder","fantasy_grass_oil","mist_treant_root","panther_bone_fluid","characteristic_magician"]
const WHISPERS := ["...Raka... do not answer...", "The fog is counting your steps.", "A voice recites a Sequence that does not exist.", "Someone behind you is breathing in your rhythm.", "The moon has too many eyes tonight.", "Do not look at the door that was not there."]
const NPC_LINES := {
	"mara": ["The fog took another one last night, Raka. Their characteristic was gone — harvested, like the others.",
		"You look like you slept in your coat again. Sit a moment; the fog can wait one breath.",
		"The church bells sounded wrong at dawn — half a note flat. Nobody else noticed.",
		"If you find a name scratched on a door east of here, do not read it aloud.",
		"People ask me if Tingen is safe. I tell them: safer with you walking its roads."],
	"dunn": ["Sergeant Dunn. Keep your revolver loaded and your wits sharper. The roads east are not safe anymore.",
		"Report, Raka. Short version first — then the version you would tell Mara.",
		"Brigands used to fear the uniform. Now they fear whatever walks in the fog more.",
		"Check your cartridges before you leave. I will not write 'ran dry' on another report.",
		"Tingen holds because ordinary people refuse to run. Remember that out there."],
	"thom": ["Thom at your service. If the fog whispers your name, walk the other way and tell me first.",
		"I catalogued three new kinds of silence this week. The third one catalogued me back.",
		"Tea? No? A Seer who refuses tea is either in a hurry or already haunted.",
		"The old road stones point somewhere, Raka. Not to a place — to a when.",
		"Bring me anything that glows, hums, or remembers. In that order of worry."],
	"lena": ["Brother! You came back. Promise me you will not follow the gray fog alone.",
		"I baked too much again. Take some — heroes in stories never pack lunch, and look at them.",
		"Your coat is torn. Again. One day I will sew a bell into it so I can hear you coming home.",
		"When the fog is thin I can see the fields shining. That is my favourite Tingen.",
		"Tell me one ordinary thing from your day. Ordinary is precious now."],
	"bram": ["Old friend. The camp east of the fields has gone quiet — too quiet, if you ask me.",
		"Remember when our biggest problem was the miller's dog? I miss that dog. I miss that problem.",
		"I sharpened your spare knife. Do not ask where I found a whetstone at midnight.",
		"If the fog ever takes my voice, listen for my laugh instead. It is louder.",
		"East fields, west road, same old Tingen. You keep it that way, eh?"],
	"blacksmith": ["Steel remembers every hand that held it. Yours looks tired. Let me see that weapon.",
		"A blade tells you how its owner fights. Yours says: careful, then suddenly not.",
		"Fog rust eats iron from the inside. Oil your gear, Raka, or the fog will season it.",
		"I forged a horseshoe for luck. The horse refused it. Smart horse.",
		"Bring me good steel and I will make it honest steel. That is the whole sermon."],
}

func _ready() -> void:
	rng.seed = 1349
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	for n in ["grass_a","grass_b","dirt","field_soil","wheat","cave_floor","rock_wall",
			"stone_wall","tree","bush","rock","wall_plaster","wall_timber","roof_shingle",
			"door","window","window_lit","tent","board","corpse","fire","stalagmite","fence","barrel","crate"]:
		tex[n] = load("res://sprites/world/%s.png" % n)
	for sk in SKILLS:
		tex["icon_"+str(sk["id"])] = load(str(sk["icon"]))
	for tree in JOB_TREES:
		for node in tree["nodes"]:
			tex["job_"+str(node["id"])] = load("res://sprites/icons/job_%s.png" % str(node["id"]))
	for npc_id in ["mara","dunn","thom","lena","bram","blacksmith"]:
		tex["npc_"+npc_id] = load("res://sprites/npc/%s.png" % npc_id)
	for iid in GameData.ITEMS.keys():
		var ipath := "res://sprites/icons/item_%s.png" % str(iid)
		if ResourceLoader.exists(ipath): tex["item_"+str(iid)] = load(ipath)
	tex["item_gold"] = load("res://sprites/icons/item_gold.png")
	for uid2 in ["bag","book","skill","heal","calm","title"]:
		tex["ui_"+uid2] = load("res://sprites/icons/ui_%s.png" % uid2)
	for wid in GameData.WEAPONS.keys():
		var wicon := str((GameData.WEAPONS[wid] as Dictionary).get("icon",""))
		if wicon != "" and ResourceLoader.exists(wicon): tex["weapon_"+str(wid)] = load(wicon)
	tex["player"] = load("res://sprites/player/seer_idle.png")
	tex["enemy_brigand"] = load("res://sprites/enemy/brigand_idle.png")
	tex["enemy_wraith"] = load("res://sprites/enemy/wraith_idle.png")
	tex["enemy_rogue_seer"] = load("res://sprites/enemy/rogue_seer_idle.png")
	tex["enemy_stone_guardian"] = load("res://sprites/enemy/stone_guardian_idle.png")
	tex["enemy_wolf"] = load("res://sprites/enemy/dark_panther_idle.png")
	tex["enemy_lavos_squid"] = load("res://sprites/enemy/wraith_idle.png")
	tex["enemy_harvest_priest"] = load("res://sprites/enemy/rogue_seer_idle.png")
	_build_map()
	_center_cam()


func _ensure_skill_state() -> void:
	var d := _data()
	if d.is_empty(): return
	if not d.has("learned_skills"):
		# Phase 16 (Klein): a human who has not drunk the Seer potion
		# has NO pathway skills. _sync_pathway grants Seq 9 skills
		# only once actually Beyonder.
		d["learned_skills"] = []
	if not d.has("equipped_skills"):
		# Phase 6 (Klein): slots start EMPTY so the player customizes placement.
		d["equipped_skills"] = ["", "", "", "", "", "", "", "", "", ""]
	if not d.has("slots_custom_v6"):
		# One-time: clear pre-assigned skill slots + equipped weapon so
		# placement is fully player-chosen; learned skills/weapons are kept.
		d["equipped_skills"] = ["", "", "", "", "", "", "", "", "", ""]
		d["weapon"] = ""
		d["slots_custom_v6"] = true
	if not d.has("attributes"):
		d["attributes"] = {"strength":10,"agility":10,"perception":10,"vitality":10,"willpower":10}
	if not d.has("inventory_order"):
		d["inventory_order"] = []
	if not d.has("job_skills"):
		d["job_skills"] = []
	if not d.has("job_sp_earned"):
		d["job_sp_earned"] = 0
	_sync_pathway()
	var eq: Array = d["equipped_skills"]
	while eq.size() < 10: eq.append("")
	d["equipped_skills"] = eq

func _is_beyonder() -> bool:
	# Phase 16: Beyonder = drank a potion. Human start is Sequence 10
	# / phase "human"; missing sequence must NOT default to Seer 9.
	var d := _data()
	if d.is_empty(): return false
	return str(d.get("phase", "")) != "human" and int(d.get("sequence", 10)) <= 9

func _learned() -> Array:
	_ensure_skill_state()
	return _data().get("learned_skills", [])

func _equipped() -> Array:
	_ensure_skill_state()
	return _data().get("equipped_skills", [])

func _skill_index(id: String) -> int:
	for i in range(SKILLS.size()):
		if str(SKILLS[i]["id"]) == id: return i
	return -1

func _slot_skill_index(slot: int) -> int:
	var eq := _equipped()
	if slot < 0 or slot >= eq.size(): return -1
	return _skill_index(str(eq[slot]))

func _skill_unlocked(sk: Dictionary) -> bool:
	return _is_beyonder() and _skill_eligible(sk) and _learned().has(str(sk["id"]))

func _skill_eligible(sk: Dictionary) -> bool:
	return _is_beyonder() and int(_data().get("sequence", 10)) <= int(sk["seq"])

func _sync_pathway() -> void:
	# Pathway skills are innate from the potion: every skill of your
	# Sequence (and above) is automatically learned. No AP/SP cost.
	var d := _data()
	if d.is_empty(): return
	var seq := int(d.get("sequence", 10))
	var learned: Array = []
	if _is_beyonder():
		for sk in SKILLS:
			if seq <= int(sk["seq"]):
				learned.append(str(sk["id"]))
	d["learned_skills"] = learned
	# Prune equipped slots that are no longer (or not yet) granted —
	# e.g. a human save that wrongly carried Seq 9 skills (phase 16).
	if d.has("equipped_skills"):
		var eq: Array = d["equipped_skills"]
		for j in range(eq.size()):
			if str(eq[j]) != "" and not learned.has(str(eq[j])):
				eq[j] = ""
		d["equipped_skills"] = eq

func _pathway_level() -> int:
	# Pathway skill level grows with the character: Sequence advances
	# and a bigger Spirituality (SP) pool raise it.
	var d := _data()
	var seq := int(d.get("sequence", 9))
	return 1 + maxi(0, 9 - seq) + int(d.get("max_sp", 10)) / 10

func _pathway_bonus() -> int:
	# Bonus damage for pathway attack skills (Air Bullet base 8 kept,
	# never nerfed — level only adds). Staves Channeling adds +1.
	var b := maxi(0, _pathway_level() - 1)
	if _job_has("staves_2"): b += 1
	return b

func _job_has(id: String) -> bool:
	_ensure_job_state()
	return (_data().get("job_skills", []) as Array).has(id)

func _ensure_job_state() -> void:
	var d := _data()
	if d.is_empty(): return
	if not d.has("job_skills"): d["job_skills"] = []
	if not d.has("job_sp_earned"): d["job_sp_earned"] = 0

func _job_sp_available() -> int:
	# SP (Skill Points) for job trees: 2 at start, +2 per Sequence
	# advance, +1 per contract and every 3 kills (job_sp_earned).
	_ensure_job_state()
	var d := _data()
	var seq := int(d.get("sequence", 9))
	var granted := 2 + 2 * maxi(0, 9 - seq) + int(d.get("job_sp_earned", 0))
	return granted - (d.get("job_skills", []) as Array).size()

func _job_node(id: String) -> Dictionary:
	for tree in JOB_TREES:
		var nodes: Array = tree["nodes"]
		for i in range(nodes.size()):
			if str(nodes[i]["id"]) == id:
				return {"tree": tree, "node": nodes[i], "tier": i}
	return {}

func _potion_name(seq: int) -> String:
	return {9: "Seer potion", 8: "Clown potion", 7: "Magician potion"}.get(seq, "potion")

func _attr(id: String) -> int:
	_ensure_skill_state()
	return int((_data().get("attributes", {}) as Dictionary).get(id, 10))

func _ap_available() -> int:
	# AP (attribute points): 5 granted at Sequence 9, +5 per Sequence
	# advance via potion (S8, S7). Spent = points raised above base 10.
	var seq := int(_data().get("sequence", 9))
	var granted := 5 + 5 * maxi(0, 9 - seq)
	var spent := 0
	for id in ["strength","agility","perception","vitality","willpower"]:
		spent += maxi(0, _attr(id) - 10)
	return granted - spent

func _inv_order() -> Array:
	# Player-arranged inventory layout: 24 cells, "" = empty cell.
	_ensure_skill_state()
	var d := _data()
	var inv: Dictionary = d.get("inventory", {})
	var order: Array = d.get("inventory_order", [])
	while order.size() < 24: order.append("")
	order = order.slice(0, 24)
	for i in range(24):
		if str(order[i]) != "" and not inv.has(str(order[i])): order[i] = ""
	for iid in inv.keys():
		if not order.has(str(iid)):
			var slot := order.find("")
			if slot >= 0: order[slot] = str(iid)
	d["inventory_order"] = order
	return order

func _item_icon(iid: String) -> Texture2D:
	return tex.get("item_"+iid)

func _fit_text(font: Font, text: String, max_w: float, fs: int) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w: return text
	var t := text
	while t.length() > 1 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		t = t.substr(0, t.length()-1)
	return t + "…"

func _floater(t: Vector2i, text: String, col: Color) -> void:
	floaters.append({"tile": t, "text": text, "t": 1.1, "col": col})

func _update_combat() -> void:
	var was := combat
	combat = false
	for e in enemies:
		var dist := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
		if dist <= 7:
			combat = true
			e["spotted"] = true
	if combat and not was:
		combat_banner_t = 2.2
		path = []; pending_action = ""
		# Phase 10: tile/enemy markers must NOT vanish in combat —
		# keep the destination marker and mark the nearest challenger.
		if dest_tile.x >= 0: combat_dest_tile = dest_tile
		var bd := 999
		for e in enemies:
			var dd := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
			if dd < bd: bd = dd; target_enemy_tile = e["tile"]
		_log("COMBAT! An enemy challenges you — 1 step per turn.")
	elif was and not combat:
		combat_dest_tile = Vector2i(-1,-1)
		target_enemy_tile = Vector2i(-1,-1)
		_log("Combat over.")


# --- Phase 14: realtime quest state + markers + NPC memory ---
func _contract_id() -> String:
	return str(_data().get("active_contract", ""))

func _contract_name() -> String:
	var cid := _contract_id()
	if cid != "" and GameData.CONTRACTS.has(cid):
		return str((GameData.CONTRACTS[cid] as Dictionary).get("name", cid))
	return cid

func _quest_ready() -> bool:
	return _contract_id() != "" and bool(_data().get("contract_ready", false))

func _contract_kind() -> String:
	# Phase 15: contracts are no longer all "kill 2 foes". The kind is
	# derived from the contract itself: hunt one named foe, clear an
	# area (2 foes), deliver goods to a place, or fetch a specific item.
	var cid := _contract_id()
	if cid == "deliver_goods": return "deliver"
	if cid in ["investigate_empty_house", "search_drowned_chapel"]: return "fetch"
	if cid.begins_with("hunt_") or cid in ["face_the_harvester", "stone_guardian_elite"]: return "hunt"
	return "clear"

func _quest_total() -> int:
	return 2 if _contract_kind() == "clear" else 1

func _quest_target_name() -> String:
	var cid := _contract_id()
	if "wraith" in cid: return "Wraith"
	if "guardian" in cid or "elite" in cid: return "Stone Guardian"
	if "lavos" in cid: return "Lavos Squid"
	if "harvester" in cid: return "Harvest Priest"
	if "mistwood" in cid: return "Fog Wolf"
	return "Rogue Seer" # clown / magician / rogue seer: wild Beyonder

func _quest_target_label() -> String:
	var cid := _contract_id()
	if "clown" in cid: return "Wounded Clown (wild Beyonder)"
	if "magician" in cid: return "Dying Magician (wild Beyonder)"
	return _quest_target_name()

func _fetch_item() -> String:
	return "characteristic_seer" if _contract_id() == "investigate_empty_house" else "gargoyle_eyes"

func _quest_progress() -> int:
	var kind := _contract_kind()
	if kind == "fetch":
		var base := int(_data().get("contract_fetch_base", 0))
		return clampi(_item_count(_fetch_item()) - base, 0, 1)
	if kind == "deliver":
		return 1 if _quest_ready() else 0
	return clampi(int(_data().get("contract_kills_world", contract_kills)), 0, _quest_total())

func _check_quest_item() -> void:
	# Fetch contracts complete the moment the item is in the bag
	# (counted from accept time, so an old item does not auto-complete).
	if _contract_id() == "" or _quest_ready(): return
	if _contract_kind() == "fetch" and _quest_progress() >= 1:
		_data()["contract_ready"] = true
		_log("Quest item secured — return to the Contract Board (gold marker).")
		place_banner = "Quest Complete — Turn In"; banner_t = 3.0

func _quest_objective() -> Dictionary:
	if _contract_id() == "": return {}
	if _quest_ready():
		return {"tile": Vector2i(35,25), "place": "Contract Board"}
	var cid := _contract_id()
	if _contract_kind() == "deliver":
		return {"tile": Vector2i(68,34), "place": "Bandit Camp road"}
	if _contract_kind() == "fetch":
		if cid == "investigate_empty_house":
			return {"tile": Vector2i(81,11), "place": "Ruined House"}
		# Phase 17: marker points at the dungeon ENTRANCE while outside,
		# at the objective itself once inside the separate interior.
		return {"tile": Vector2i(38,21), "place": "Dungeon - Guardian Chamber"} if in_dungeon else {"tile": Vector2i(75,51), "place": "Fog Cave entrance (dungeon)"}
	if cid.contains("sewer") or cid.contains("rat") or cid.contains("wraith") or cid.contains("magician") or cid.contains("clown") or cid.contains("guardian") or cid.contains("elite") or cid.contains("harvester") or cid.contains("lavos") or cid.contains("rogue") or cid.contains("mistwood") or cid.contains("descend"):
		if not in_dungeon:
			return {"tile": Vector2i(75,51), "place": "Fog Cave entrance (dungeon)"}
		if cid.contains("guardian") or cid.contains("elite") or cid.contains("descend"):
			return {"tile": Vector2i(38,21), "place": "Dungeon - Guardian Chamber"}
		if cid.contains("harvester"):
			return {"tile": Vector2i(35,24), "place": "Dungeon - Guardian Chamber"}
		if cid.contains("lavos"):
			return {"tile": Vector2i(27,25), "place": "Dungeon - Flooded Room"}
		if cid.contains("rogue") or cid.contains("magician") or cid.contains("clown"):
			return {"tile": Vector2i(29,6), "place": "Dungeon - Barracks"}
		if cid.contains("mistwood"):
			return {"tile": Vector2i(18,12), "place": "Dungeon - Central Hall"}
		return {"tile": Vector2i(18,5), "place": "Dungeon - Shrine Room"}
	if cid.contains("ruin") or cid.contains("house"):
		return {"tile": Vector2i(81,11), "place": "Ruined House"}
	return {"tile": Vector2i(66,32), "place": "Bandit Camp"}

func _quest_target_tile() -> Vector2i:
	var obj := _quest_objective()
	if obj.is_empty(): return Vector2i(-1,-1)
	if _quest_ready(): return obj["tile"]
	if _contract_kind() in ["deliver", "fetch"]: return obj["tile"]
	var best := Vector2i(-1,-1); var bd := 9999
	for e in enemies:
		if _contract_kind() == "hunt" and str(e["name"]) != _quest_target_name(): continue
		var dd := absi(e["tile"].x - obj["tile"].x) + absi(e["tile"].y - obj["tile"].y)
		if dd < bd: bd = dd; best = e["tile"]
	return best if best.x >= 0 else obj["tile"]

func _quest_text() -> String:
	if _contract_id() == "": return quest
	if _quest_ready():
		return "Contract ready: return to the Contract Board!"
	var obj := _quest_objective()
	match _contract_kind():
		"hunt": return "%s — hunt the %s at %s (%d/1)" % [_contract_name(), _quest_target_label(), str(obj.get("place","")), _quest_progress()]
		"deliver": return "%s — deliver the crate to %s" % [_contract_name(), str(obj.get("place",""))]
		"fetch":
			var iname := _fetch_item()
			if GameData.ITEMS.has(iname): iname = str((GameData.ITEMS[iname] as Dictionary)["name"])
			return "%s — fetch: %s (%d/1)" % [_contract_name(), iname, _quest_progress()]
		_: return "%s — clear foes %d/2 at %s" % [_contract_name(), _quest_progress(), str(obj.get("place",""))]

func _check_contract_change() -> void:
	var cid := _contract_id()
	if last_contract == "\u0001":
		last_contract = cid
		contract_kills = _quest_progress()
		return
	if cid != last_contract:
		var was := last_contract
		last_contract = cid
		if cid != "" and cid != was:
			var d := _data()
			if not bool(d.get("contract_ready", false)):
				d["contract_kills_world"] = 0; contract_kills = 0
				d["contract_fetch_base"] = _item_count(_fetch_item())
			_log("Quest accepted: %s — follow the gold marker." % _contract_name())
			_log(_quest_text())
			if _contract_kind() == "deliver": _log("The crate is strapped to your back. Do not drop it in the fog.")
			place_banner = "Quest Accepted"; banner_t = 2.5

func _npc_line(id: String) -> String:
	var d := _data()
	var counts: Dictionary = d.get("npc_talk_count", {})
	var lasts: Dictionary = d.get("npc_last_line", {})
	var n := int(counts.get(id, 0))
	var pool: Array = (NPC_LINES.get(id, ["..."]) as Array).duplicate()
	# Context first: quest state / time of day get their own lines,
	# still rotated through memory so they never repeat back-to-back.
	var ctx: Array = []
	if _quest_ready():
		ctx.append("Word travels fast — the board is waiting on you, Raka. Go claim what you earned.")
	elif _contract_id() != "":
		ctx.append("Still on %s? %d of %d done. The gold marker will point you true." % [_contract_name(), _quest_progress(), _quest_total()])
	if not _is_day():
		ctx.append("Out after dark again? The fog is bolder at night. Walk where the lamps can see you.")
	if n == 0 and not pool.is_empty():
		ctx.push_front(str(pool[0]))
	var candidates: Array = ctx + pool
	var last := str(lasts.get(id, ""))
	var pick := ""
	for i in range(candidates.size()):
		var cand := str(candidates[(n + i) % candidates.size()])
		if cand != last:
			pick = cand; break
	if pick == "": pick = str(candidates[0])
	counts[id] = n + 1; lasts[id] = pick
	d["npc_talk_count"] = counts; d["npc_last_line"] = lasts
	return pick

# --- Phase 15: reputation, wounds, acting, respawn, world life, rest ---
func _rep() -> Dictionary:
	var d := _data()
	if not d.has("reputation"):
		var done_n := (d.get("contracts_done", []) as Array).size()
		d["reputation"] = {"nighthawks": done_n * 5, "tingen": done_n * 5, "church": 0}
	return d["reputation"]

func _rep_value(id: String) -> int:
	return int(_rep().get(id, 0))

func _rep_rank(v: int) -> String:
	if v >= 60: return "Honoured"
	if v >= 35: return "Trusted"
	if v >= 15: return "Friendly"
	if v >= 5: return "Known"
	if v <= -20: return "Hostile"
	return "Neutral"

func _buy_price(base: int) -> int:
	# Tingen reputation: up to -15% buy prices.
	var disc := clampf(float(_rep_value("tingen")) * 0.003, 0.0, 0.15)
	return maxi(1, int(round(float(base) * (1.0 - disc))))

func _sell_price(base: int) -> int:
	# Reputation: up to +15% sell prices.
	var bonus := clampf(float(_rep_value("tingen")) * 0.003, 0.0, 0.15)
	return maxi(0, int(round(float(base) * (1.0 + bonus))))

func _wounds() -> Dictionary:
	var d := _data()
	if not d.has("wounds"):
		d["wounds"] = {"head": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"torso": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"arm": {"level": 0, "bleeding": false, "infected": false, "seq": 0},
			"leg": {"level": 0, "bleeding": false, "infected": false, "seq": 0}}
	return d["wounds"]

func _pain() -> int:
	var p := 0
	for part in _wounds().keys():
		p += int((_wounds()[part] as Dictionary).get("level", 0))
	return p

func _bleeding_parts() -> Array:
	var out: Array = []
	for part in _wounds().keys():
		if bool((_wounds()[part] as Dictionary).get("bleeding", false)): out.append(str(part))
	return out

func _wound_text() -> String:
	var bits: Array = []
	for part in ["head", "torso", "arm", "leg"]:
		var w: Dictionary = _wounds().get(part, {})
		var lv := int(w.get("level", 0))
		if lv > 0 or bool(w.get("bleeding", false)):
			bits.append("%s wound Lv%d%s" % [part.capitalize(), lv, " BLEEDING" if bool(w.get("bleeding", false)) else ""])
	return "No wounds" if bits.is_empty() else ", ".join(bits)

func _inflict_wound(dmg: int, source: String) -> void:
	# Body-part wounds (Stoneshard): strong hits wound a part and may
	# open bleeding. Leg = slower, arm Lv2 = weaker, head = dimmer
	# vision, bleeding drains HP until bandaged.
	if dmg < 3 or rng.randf() > 0.42: return
	var roll := rng.randf()
	var part := "torso" if roll < 0.40 else ("leg" if roll < 0.65 else ("arm" if roll < 0.90 else "head"))
	var w: Dictionary = _wounds()[part]
	w["level"] = mini(2, int(w.get("level", 0)) + 1)
	var bleed_chance := 0.45 if dmg >= 4 else 0.20
	if source == "Brigand": bleed_chance += 0.15 # dirty blades
	if rng.randf() < bleed_chance: w["bleeding"] = true
	_wounds()[part] = w
	_log("Wound! Your %s is hurt (Lv%d)%s — bandage/splint/herb or rest." % [part, int(w["level"]), " and BLEEDING" if bool(w["bleeding"]) else ""])
	_floater(player_tile, "WOUND", Color(1.0, 0.45, 0.35))

func _treat_wounds(kind: String) -> String:
	# Returns what was treated ("" = nothing to treat).
	var parts := _bleeding_parts()
	if kind == "bandage" and not parts.is_empty():
		for part in parts:
			var w: Dictionary = _wounds()[part]; w["bleeding"] = false; _wounds()[part] = w
		return "bleeding stopped (%s)" % ", ".join(parts)
	var worst := ""; var worst_lv := 0
	for part in ["leg", "arm", "torso", "head"]:
		if kind == "splint" and part not in ["leg", "arm"]: continue
		var lv := int((_wounds()[part] as Dictionary).get("level", 0))
		if lv > worst_lv: worst_lv = lv; worst = part
	if worst != "":
		var w2: Dictionary = _wounds()[worst]
		w2["level"] = worst_lv - 1
		if kind == "healing_herb": w2["infected"] = false
		_wounds()[worst] = w2
		return "%s wound eased to Lv%d" % [worst, worst_lv - 1]
	return ""

func _acting(amount: int, why: String) -> void:
	# LOTM acting method: behaving as your Sequence digests the potion.
	var d := _data()
	if d.is_empty() or int(d.get("sequence", 10)) > 9: return
	var before := int(d.get("digestion", 0))
	if before >= 100: return
	d["digestion"] = mini(100, before + amount)
	_log("Acting: %s. Digestion %d%% -> %d%%." % [why, before, int(d["digestion"])])

func _madness() -> int:
	return int(_data().get("madness", 0))

func _schedule_respawn(e: Dictionary) -> void:
	# The wilds refill: a slain foe's kin return to its haunt later.
	respawn_queue.append({"name": str(e["name"]), "tile": e.get("home", e["tile"]),
		"hp": int(e["max_hp"]), "dmg": int(e["dmg"]), "col": e["col"],
		"gold": int(e["gold"]), "item": str(e["item"]), "turns": 140})

func _tick_respawn(steps: int = 1) -> void:
	for r in respawn_queue.duplicate():
		r["turns"] = int(r["turns"]) - steps
		if int(r["turns"]) > 0: continue
		var t: Vector2i = r["tile"]
		var dist := absi(t.x - player_tile.x) + absi(t.y - player_tile.y)
		if dist <= 8 or not _enemy_at(t).is_empty():
			r["turns"] = 20 # never pop in on top of the player
			continue
		respawn_queue.erase(r)
		_spawn_enemy(str(r["name"]), t, int(r["hp"]), int(r["dmg"]), r["col"], int(r["gold"]), str(r["item"]))
		_log("The fog stirs — something has returned to the wilds.")

func _on_enemy_killed(e: Dictionary) -> void:
	# Shared kill bookkeeping: respawn, quest progress by kind, acting.
	# Phase 17: dungeon foes do NOT respawn — the interior state is
	# persisted, so a cleared room stays cleared.
	if in_dungeon:
		_persist_dungeon()
	else:
		_schedule_respawn(e)
	if str(e["name"]) == "Rogue Seer":
		_acting(15, "you faced a wild Beyonder")
	var d := _data()
	if str(d.get("active_contract", "")) == "" or bool(d.get("contract_ready", false)): return
	var kind := _contract_kind()
	if kind == "hunt" and str(e["name"]) != _quest_target_name():
		_log("Quest: that was not the %s you hunt." % _quest_target_name())
		return
	if kind in ["deliver", "fetch"]: return
	contract_kills = _quest_progress() + 1
	d["contract_kills_world"] = contract_kills
	if contract_kills >= _quest_total():
		d["contract_ready"] = true
		_log("Quest objective complete %d/%d — return to the Contract Board (gold marker)." % [contract_kills, _quest_total()])
		place_banner = "Quest Complete — Turn In"; banner_t = 3.0
	else:
		_log("Quest progress: %d/%d." % [contract_kills, _quest_total()])

func _tick_world_life() -> void:
	# NPCs stroll around their post by day and return home at night;
	# chickens peck around the village/fields and scatter from you.
	# Only far from the player / out of combat, so taps stay reliable.
	if combat or menu != "": return
	if steps_taken % 9 == 0:
		for n in npcs:
			var t: Vector2i = n["tile"]
			if absi(t.x - player_tile.x) + absi(t.y - player_tile.y) <= 7: continue
			var home: Vector2i = n.get("home", t)
			var dest: Vector2i = home if not _is_day() else t + [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)][rng.randi_range(0, 3)]
			if dest == t: continue
			if absi(dest.x - home.x) + absi(dest.y - home.y) > 3: continue
			if blocked.has(dest) and dest != home: continue
			if dest == player_tile or not _enemy_at(dest).is_empty(): continue
			blocked.erase(t); blocked[dest] = true
			n["tile"] = dest
			for poi in pois:
				if str(poi["id"]) == str(n["id"]): poi["rect"] = Rect2i(dest, Vector2i(1, 1))
	if steps_taken % 4 == 0:
		for c in chickens:
			var t2: Vector2i = c["tile"]
			var pd := absi(t2.x - player_tile.x) + absi(t2.y - player_tile.y)
			var dir: Vector2i = [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)][rng.randi_range(0, 3)]
			if pd <= 2: # scatter away from Raka
				dir = Vector2i(signi(t2.x - player_tile.x), signi(t2.y - player_tile.y))
				if dir == Vector2i.ZERO: dir = Vector2i(1, 0)
			var dest2 := t2 + dir
			if blocked.has(dest2) or dest2 == player_tile: continue
			if absi(dest2.x - (c["home"] as Vector2i).x) + absi(dest2.y - (c["home"] as Vector2i).y) > 6: continue
			c["tile"] = dest2

func _advance_clock(minutes: int) -> void:
	clock_min += minutes
	while clock_min >= 24 * 60:
		clock_min -= 24 * 60; day += 1
	_tick_respawn(minutes / 2)

func _sleep_at_inn() -> void:
	var d := _data()
	if combat:
		_log("You cannot sleep in combat!"); return
	var cost := 8
	if game == null or game.get("save_state") == null or not game.save_state.add_gold(-cost):
		_log("Inn bed costs %d gold — you cannot afford it." % cost); return
	menu = ""
	var to_morning := (7 * 60 - clock_min + 24 * 60) % (24 * 60)
	if to_morning < 240: to_morning += 24 * 60 # a real night's sleep
	_advance_clock(to_morning)
	for part in _wounds().keys():
		var w: Dictionary = _wounds()[part]
		w["bleeding"] = false
		if not bool(w.get("infected", false)): w["level"] = maxi(0, int(w.get("level", 0)) - 1)
		_wounds()[part] = w
	d["hp"] = int(d.get("max_hp", 20)); d["sp"] = int(d.get("max_sp", 10))
	d["madness"] = maxi(0, _madness() - 8)
	fatigue = 0; hunger = mini(100, hunger + 25); thirst = mini(100, thirst + 30)
	morale = mini(100, morale + 10)
	for n in npcs: # everyone is home in the morning
		blocked.erase(n["tile"]); n["tile"] = n.get("home", n["tile"]); blocked[n["tile"]] = true
		for poi in pois:
			if str(poi["id"]) == str(n["id"]): poi["rect"] = Rect2i(n["tile"], Vector2i(1, 1))
	place_banner = "Day %d — Tingen" % day; banner_t = 3.0
	_log("You sleep at the Inn (-%d gold). HP/SP full, wounds eased, Madness -8. You wake hungry on Day %d." % [cost, day])
	if game != null and game.get("save_state") != null: game.save_state.save()

func _rest_campfire() -> void:
	var d := _data()
	if combat:
		_log("You cannot rest in combat!"); return
	menu = ""
	_advance_clock(240)
	var heal := maxi(2, int(d.get("max_hp", 20)) * 2 / 5)
	d["hp"] = mini(int(d.get("max_hp", 20)), int(d.get("hp", 20)) + heal)
	d["sp"] = mini(int(d.get("max_sp", 10)), int(d.get("sp", 10)) + 4)
	fatigue = maxi(0, fatigue - 55); hunger = mini(100, hunger + 15); thirst = mini(100, thirst + 18)
	if _is_day():
		d["madness"] = maxi(0, _madness() - 3)
		_log("You rest by the campfire 4 hours. +%d HP, fatigue eases, mind steadies." % heal)
	else:
		d["madness"] = mini(100, _madness() + 5)
		_log("You rest by the campfire 4 hours. +%d HP — but the night fog whispers. Madness +5." % heal)
	if game != null and game.get("save_state") != null: game.save_state.save()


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
	# Phase 17: the dungeon is its OWN interior space. In the open
	# world there is only the entrance: a rock massif SE with the Fog
	# Cave mouth in its west face. Tapping it transitions inside.
	for x in range(75, 95):
		for y in range(43, 61):
			blocked[Vector2i(x,y)] = true # rock massif (dungeon is inside, elsewhere)
	blocked[Vector2i(83,11)] = true # Ruined House cellar hatch (2nd entrance)
	# Bandit camp clearing east fields
	for p in [Vector2i(66,32),Vector2i(67,32),Vector2i(66,33)]:
		blocked[p] = true # tents/crates
	# Forest clusters everywhere outside village/fields/cave/roads
	for i in range(700):
		var t := Vector2i(rng.randi_range(1, MW-2), rng.randi_range(1, MH-2))
		if _on_road(t) or blocked.has(t) or fields.has(t): continue
		if t.x >= 74 and t.y >= 42: continue # keep the cave mouth clearing open
		if ruin.has_point(t): continue
		var d := absi(t.x-32) + absi(t.y-23)
		if d < 10 and rng.randf() < 0.88: continue
		if t.x > 52 and t.y > 10 and t.y < 24 and rng.randf() < 0.8: continue # fields open
		trees[t] = rng.randf()
		blocked[t] = true
	var names := [["Mara","mara",Vector2i(30,23)],["Dunn","dunn",Vector2i(34,22)],["Thom","thom",Vector2i(28,26)],
		["Lena","lena",Vector2i(39,24)],["Bram","bram",Vector2i(43,27)],["Blacksmith","blacksmith",Vector2i(22,25)]]
	for n in names:
		npcs.append({"tile": n[2], "home": n[2], "vis": _tile_center(n[2]), "name": n[0], "id": n[1]})
		blocked[n[2]] = true
		pois.append({"id": n[1], "label": n[0], "rect": Rect2i(n[2], Vector2i(1,1))})
	var funcs := [["inn","Inn",0],["shop","Shop",1],["brew","Brew",2],["forge","Forge",3],
		["altar","Altar",4],["sefirah","Sefirah Castle",5],["divination","Divination",6]]
	for f in funcs:
		pois.append({"id": f[0], "label": f[1], "rect": houses[f[2]]})
	pois.append({"id": "contracts", "label": "Contract Board", "rect": Rect2i(35,25,1,1)})
	blocked[Vector2i(35,25)] = true
	pois.append({"id": "ruin", "label": "Ruined House", "rect": Rect2i(81,13,1,1)})
	pois.append({"id": "cellar", "label": "Cellar Hatch (dungeon)", "rect": Rect2i(83,11,1,1)})
	pois.append({"id": "cave", "label": "Fog Cave (dungeon entrance)", "rect": Rect2i(75,51,1,2)})
	pois.append({"id": "camp", "label": "Bandit Camp", "rect": Rect2i(66,32,2,2)})
	pois.append({"id": "campfire", "label": "Campfire (rest)", "rect": Rect2i(68,33,1,1)})
	chickens.clear(); respawn_queue.clear()
	for ct in [Vector2i(29,25), Vector2i(37,25), Vector2i(41,26), Vector2i(58,18), Vector2i(63,20), Vector2i(27,21)]:
		chickens.append({"tile": ct, "home": ct, "vis": _tile_center(ct)})
	# Roaming enemies in the seamless world (scaled by sequence loosely)
	var seq := int(_data().get("sequence", 9))
	var bonus := maxi(0, 9 - seq) * 4
	_spawn_enemy("Brigand", Vector2i(64,30), 14+bonus, 3, Color(0.55,0.25,0.20), 12, "bandage")
	_spawn_enemy("Brigand", Vector2i(69,35), 14+bonus, 3, Color(0.55,0.25,0.20), 9, "food")
	_spawn_enemy("Fog Wolf", Vector2i(58,40), 10+bonus, 2, Color(0.35,0.35,0.42), 0, "food")
	_spawn_enemy("Rogue Seer", Vector2i(81,10), 18+bonus, 4, Color(0.30,0.22,0.45), 35, "characteristic_seer")
	# Phase 17: Wraith / Stone Guardian / Lavos / Harvest Priest now
	# live INSIDE the separate dungeon interior (see _build_dungeon).

func _spawn_enemy(nm: String, t: Vector2i, hp: int, dmg: int, col: Color, gold: int, item: String) -> void:
	enemies.append({"tile": t, "vis": _tile_center(t), "home": t, "hp": hp, "max_hp": hp, "dmg": dmg,
		"name": nm, "col": col, "gold": gold, "item": item, "spotted": false, "ability_cd": 0})


# --- Phase 17: dungeon as its own interior space -------------------
# Entrances live in the open world (Fog Cave mouth SE, Ruined House
# cellar hatch NE); the interior is a SEPARATE map of rooms/corridors
# (Stoneshard dungeon style) swapped in/out with the overworld state
# snapshotted, so the world outside is exactly as you left it.
# Interior dynamic state (foes, chests, doors, traps, shrine) is
# persisted in save data: cleared rooms stay cleared between delves.
func _snapshot_space() -> Dictionary:
	return {"player_tile": player_tile, "map_w": map_w, "map_h": map_h,
		"blocked": blocked.duplicate(true), "trees": trees.duplicate(true),
		"fields": fields.duplicate(true), "cave_floor": cave_floor.duplicate(true),
		"houses": houses.duplicate(true), "ruins": ruins.duplicate(true),
		"npcs": npcs.duplicate(true), "pois": pois.duplicate(true),
		"enemies": enemies.duplicate(true), "corpses": corpses.duplicate(true),
		"chickens": chickens.duplicate(true), "respawn_queue": respawn_queue.duplicate(true),
		"fire_tiles": fire_tiles.duplicate(true)}

func _restore_space(snap: Dictionary) -> void:
	player_tile = snap["player_tile"]; map_w = int(snap["map_w"]); map_h = int(snap["map_h"])
	blocked = snap["blocked"]; trees = snap["trees"]; fields = snap["fields"]
	cave_floor = snap["cave_floor"]; houses = snap["houses"]; ruins = snap["ruins"]
	npcs = snap["npcs"]; pois = snap["pois"]; enemies = snap["enemies"]
	corpses = snap["corpses"]; chickens = snap["chickens"]
	respawn_queue = snap["respawn_queue"]; fire_tiles = snap["fire_tiles"]

func _enter_dungeon(entrance: String) -> void:
	if in_dungeon: return
	if combat:
		_log("In combat — finish the fight or flee first.")
		return
	overworld_state = _snapshot_space()
	dungeon_entrance = entrance
	_build_dungeon()
	in_dungeon = true
	# Spawn just inside the entrance you used.
	player_tile = Vector2i(4, 15) if entrance == "cave" else Vector2i(14, 25)
	path = []; dest_tile = Vector2i(-1, -1); pending_action = ""; menu = ""; targeting = -1
	place_banner = "Fog Cave — Dungeon"; banner_t = 3.0
	_log("You descend into the dungeon. Open archways join the rooms; a cracked wall may hide a cache. Stairs/ladder lead back out.")
	_center_cam()
	queue_redraw()

func _exit_dungeon(via: String, silent := false) -> void:
	if not in_dungeon: return
	_persist_dungeon()
	_restore_space(overworld_state)
	overworld_state = {}
	in_dungeon = false
	# Step out at the entrance matching the exit you used.
	player_tile = Vector2i(74, 51) if via != "cellar" else Vector2i(82, 11)
	path = []; dest_tile = Vector2i(-1, -1); pending_action = ""; menu = ""; targeting = -1
	combat = false
	if not silent:
		place_banner = "Tingen Wilds"; banner_t = 2.5
		_log("You climb out of the dungeon, back under the open sky.")
	_center_cam()
	queue_redraw()

func _open_door(t: Vector2i) -> void:
	if not dungeon_doors.has(t): return
	var kind := str((dungeon_doors[t] as Dictionary)["kind"])
	# A doorway is two tiles wide; opening one side opens both.
	for dt in dungeon_doors.keys():
		if absi(dt.x - t.x) + absi(dt.y - t.y) <= 1:
			(dungeon_doors[dt] as Dictionary)["open"] = true
			blocked.erase(dt)
	place_banner = "Secret Cache" if kind == "secret" else ""
	banner_t = 2.0 if kind == "secret" else banner_t
	_log("A cracked wall swings open — a secret cache!")
	_persist_dungeon()
	queue_redraw()

func _carve(r: Rect2i) -> void:
	for x in range(r.position.x, r.position.x + r.size.x):
		for y in range(r.position.y, r.position.y + r.size.y):
			cave_floor[Vector2i(x, y)] = true

func _build_dungeon() -> void:
	blocked.clear(); trees.clear(); fields.clear(); cave_floor.clear()
	houses.clear(); ruins.clear(); npcs.clear(); pois.clear(); enemies.clear(); corpses.clear()
	chickens.clear(); respawn_queue.clear(); fire_tiles.clear()
	dungeon_doors.clear(); dungeon_traps.clear(); dungeon_torches.clear(); dungeon_props.clear()
	map_w = DW; map_h = DH
	dungeon_rooms = [
		{"rect": Rect2i(2,12,7,7), "label": "Entrance Hall"},
		{"rect": Rect2i(12,10,9,11), "label": "Central Hall"},
		{"rect": Rect2i(12,2,8,6), "label": "Shrine Room"},
		{"rect": Rect2i(12,23,8,5), "label": "Storage"},
		{"rect": Rect2i(24,12,7,7), "label": "East Hall"},
		{"rect": Rect2i(24,4,8,8), "label": "Barracks"},
		{"rect": Rect2i(34,3,7,6), "label": "Secret Cache"},
		{"rect": Rect2i(24,22,6,6), "label": "Flooded Room"},
		{"rect": Rect2i(33,17,9,10), "label": "Guardian Chamber"}]
	for room in dungeon_rooms:
		_carve(room["rect"])
	# Corridors joining the rooms.
	for c in [Rect2i(9,14,3,2), Rect2i(15,8,2,2), Rect2i(15,21,2,2),
			Rect2i(21,14,3,2), Rect2i(32,6,2,2), Rect2i(26,19,2,3),
			Rect2i(29,19,4,3), Rect2i(20,24,4,2)]:
		_carve(c)
	# Everything not carved is solid rock.
	for x in range(DW):
		for y in range(DH):
			if not cave_floor.has(Vector2i(x, y)):
				blocked[Vector2i(x, y)] = true
	# Phase 18 (Klein): NO interior dungeon doors — they could not be
	# opened reliably and doors in a cave dungeon felt wrong. Room
	# passages are open archways (drawn, never blocked). Only the
	# secret cracked wall remains a discoverable blocker.
	for spec in [[[Vector2i(33,6), Vector2i(33,7)], "secret"]]:
		for dt in spec[0]:
			dungeon_doors[dt] = {"open": false, "kind": str(spec[1])}
			blocked[dt] = true
	# Spike traps in corridors (spring once).
	for tt in [Vector2i(22,14), Vector2i(31,20), Vector2i(15,21), Vector2i(16,9), Vector2i(32,6)]:
		dungeon_traps[tt] = false
	# Torches (light + dungeon feel).
	dungeon_torches = [Vector2i(3,13), Vector2i(8,17), Vector2i(13,11), Vector2i(19,19),
		Vector2i(13,3), Vector2i(25,13), Vector2i(34,18), Vector2i(40,18), Vector2i(25,5), Vector2i(13,24)]
	# Props: exits, shrine, crates/barrels/stalagmites (blocked).
	dungeon_props = [
		{"tile": Vector2i(3,15), "kind": "stairs", "label": "Stairs up (exit)"},
		{"tile": Vector2i(13,24), "kind": "ladder", "label": "Ladder up (exit)"},
		{"tile": Vector2i(16,3), "kind": "shrine", "label": "Evernight Shrine"},
		{"tile": Vector2i(18,26), "kind": "crate", "label": ""},
		{"tile": Vector2i(13,27), "kind": "barrel", "label": ""},
		{"tile": Vector2i(25,5), "kind": "crate", "label": ""},
		{"tile": Vector2i(30,10), "kind": "barrel", "label": ""},
		{"tile": Vector2i(14,17), "kind": "stalagmite", "label": ""},
		{"tile": Vector2i(36,25), "kind": "stalagmite", "label": ""},
		{"tile": Vector2i(28,23), "kind": "stalagmite", "label": ""}]
	for prop in dungeon_props:
		blocked[prop["tile"]] = true
	pois.append({"id": "dungeon_exit_cave", "label": "Stairs up (exit dungeon)", "rect": Rect2i(3,15,1,1)})
	pois.append({"id": "dungeon_exit_cellar", "label": "Ladder up (exit dungeon)", "rect": Rect2i(13,24,1,1)})
	pois.append({"id": "dungeon_shrine", "label": "Evernight Shrine", "rect": Rect2i(16,3,1,1)})
	# Dynamic state: persisted between delves if present, else seeded.
	var saved: Dictionary = _data().get("dungeon_fog_cave", {})
	if saved.is_empty():
		var seq := int(_data().get("sequence", 9))
		var bonus := maxi(0, 9 - seq) * 4
		_spawn_enemy("Fog Wolf", Vector2i(18,12), 10+bonus, 2, Color(0.35,0.35,0.42), 0, "food")
		_spawn_enemy("Wraith", Vector2i(18,5), 16+bonus, 4, Color(0.55,0.65,0.75), 20, "sedative")
		_spawn_enemy("Brigand", Vector2i(17,24), 14+bonus, 3, Color(0.55,0.25,0.20), 12, "bandage")
		_spawn_enemy("Rogue Seer", Vector2i(29,6), 18+bonus, 4, Color(0.30,0.22,0.45), 35, "characteristic_seer")
		_spawn_enemy("Brigand", Vector2i(25,9), 14+bonus, 3, Color(0.55,0.25,0.20), 9, "food")
		_spawn_enemy("Fog Wolf", Vector2i(28,16), 10+bonus, 2, Color(0.35,0.35,0.42), 0, "food")
		_spawn_enemy("Lavos Squid", Vector2i(27,25), 16+bonus, 4, Color(0.30,0.45,0.55), 18, "lavos_blood")
		_spawn_enemy("Stone Guardian", Vector2i(38,21), 26+bonus, 5, Color(0.42,0.42,0.40), 40, "gargoyle_eyes")
		_spawn_enemy("Harvest Priest", Vector2i(35,24), 30+bonus, 5, Color(0.45,0.30,0.15), 60, "characteristic_harvest_priest")
		corpses.append({"tile": Vector2i(18,27), "name": "Storage Chest", "gold": 25, "item": "gold_mint"})
		corpses.append({"tile": Vector2i(39,4), "name": "Secret Cache", "gold": 80, "item": "dragon_blood_grass"})
		corpses.append({"tile": Vector2i(40,25), "name": "Guardian Hoard", "gold": 60, "item": "star_crystal"})
		corpses.append({"tile": Vector2i(13,3), "name": "Shrine Offering", "gold": 10, "item": "night_vanilla"})
		dungeon_shrine_used = false
		_persist_dungeon()
	else:
		_load_dungeon_state(saved)

func _persist_dungeon() -> void:
	# JSON-safe snapshot of the interior's dynamic state.
	var d := _data()
	if d.is_empty() or not in_dungeon and dungeon_rooms.is_empty(): return
	var es: Array = []
	for e in enemies:
		es.append({"name": str(e["name"]), "tile": [e["tile"].x, e["tile"].y],
			"home": [(e.get("home", e["tile"]) as Vector2i).x, (e.get("home", e["tile"]) as Vector2i).y],
			"hp": int(e["hp"]), "max_hp": int(e["max_hp"]), "dmg": int(e["dmg"]),
			"gold": int(e["gold"]), "item": str(e["item"]),
			"col": (e["col"] as Color).to_html()})
	var cs: Array = []
	for c in corpses:
		cs.append({"tile": [c["tile"].x, c["tile"].y], "name": str(c["name"]),
			"gold": int(c["gold"]), "item": str(c["item"])})
	var doors_open: Array = []
	for dt in dungeon_doors.keys():
		if bool((dungeon_doors[dt] as Dictionary)["open"]):
			doors_open.append([dt.x, dt.y])
	var traps_sprung: Array = []
	for tt in dungeon_traps.keys():
		if bool(dungeon_traps[tt]):
			traps_sprung.append([tt.x, tt.y])
	d["dungeon_fog_cave"] = {"enemies": es, "corpses": cs, "doors_open": doors_open,
		"traps_sprung": traps_sprung, "shrine_used": dungeon_shrine_used}

func _load_dungeon_state(saved: Dictionary) -> void:
	for e in saved.get("enemies", []):
		var t := Vector2i(int(e["tile"][0]), int(e["tile"][1]))
		_spawn_enemy(str(e["name"]), t, int(e["hp"]), int(e["dmg"]),
			Color.html(str(e.get("col", "ffffff"))), int(e["gold"]), str(e["item"]))
		enemies[-1]["max_hp"] = int(e["max_hp"])
		enemies[-1]["home"] = Vector2i(int(e["home"][0]), int(e["home"][1]))
	for c in saved.get("corpses", []):
		corpses.append({"tile": Vector2i(int(c["tile"][0]), int(c["tile"][1])),
			"name": str(c["name"]), "gold": int(c["gold"]), "item": str(c["item"])})
	for dt in saved.get("doors_open", []):
		var t2 := Vector2i(int(dt[0]), int(dt[1]))
		if dungeon_doors.has(t2):
			(dungeon_doors[t2] as Dictionary)["open"] = true
			blocked.erase(t2)
	for tt in saved.get("traps_sprung", []):
		dungeon_traps[Vector2i(int(tt[0]), int(tt[1]))] = true
	dungeon_shrine_used = bool(saved.get("shrine_used", false))

func _on_road(t: Vector2i) -> bool:
	if in_dungeon: return false
	if t.y in [23,24] and t.x >= 4 and t.x < 76: return true
	if t.x in [32,33] and t.y >= 4 and t.y < MH-4: return true
	if t.y == 34 and t.x >= 12 and t.x <= 68: return true
	if t.x == 12 and t.y >= 24 and t.y <= 34: return true
	if t.x == 68 and t.y >= 24 and t.y <= 51: return true # road south to cave
	if t.y in [51,52] and t.x >= 68 and t.x <= 75: return true
	if t.x == 81 and t.y >= 13 and t.y <= 23: return true # path to ruin
	return false

func _tile_center(t: Vector2i) -> Vector2:
	return Vector2(t) * TILE + Vector2(TILE, TILE) * 0.5

func _step_interval() -> float:
	var base := maxf(0.09, 0.16 - 0.008 * maxi(0, _attr("agility") - 10))
	if fatigue >= 85: base *= 1.5 # exhaustion slows movement
	if int((_wounds().get("leg", {}) as Dictionary).get("level", 0)) >= 1: base *= 1.35 # leg wound limp
	if _pain() >= 4: base *= 1.15 # pain
	return base

func _cam_target() -> Vector2:
	var c := player_vis - size * 0.5
	c.x = clampf(c.x, 0, maxf(0.0, map_w*TILE - size.x))
	c.y = clampf(c.y, 0, maxf(0.0, map_h*TILE - size.y))
	return c

func _cam_px() -> Vector2:
	# Whole-pixel camera for drawing: NEAREST pixel art stays crisp
	# (no subpixel shimmer) while motion still advances every frame.
	return cam.round()

# Instant snap: only for entry / respawn / teleport, never per step.
func _center_cam() -> void:
	player_vis = _tile_center(player_tile)
	cam = _cam_target()

func _smooth_motion(delta: float) -> void:
	# Visuals glide tile-to-tile at constant speed (one tile per step
	# interval); turn logic on tiles is unchanged. Camera follows the
	# gliding player with frame-rate-independent exponential damping,
	# so direction changes ease instead of snapping 48px per step.
	var speed := TILE / _step_interval()
	var to_target := _tile_center(player_tile) - player_vis
	if absf(to_target.x) > 2.0:
		player_facing = signf(to_target.x)
	player_vis = player_vis.move_toward(_tile_center(player_tile), speed * delta)
	for e in enemies:
		if not e.has("vis"): e["vis"] = _tile_center(e["tile"])
		e["vis"] = (e["vis"] as Vector2).move_toward(_tile_center(e["tile"]), speed * delta)
	for n in npcs:
		if not n.has("vis"): n["vis"] = _tile_center(n["tile"])
		n["vis"] = (n["vis"] as Vector2).move_toward(_tile_center(n["tile"]), speed * 0.55 * delta)
	for c in chickens:
		if not c.has("vis"): c["vis"] = _tile_center(c["tile"])
		c["vis"] = (c["vis"] as Vector2).move_toward(_tile_center(c["tile"]), speed * 0.8 * delta)
	var target := _cam_target()
	if cam.distance_to(target) > TILE * 4.0:
		cam = target # teleport/respawn-scale jump: don't pan across map
	else:
		cam = cam.lerp(target, 1.0 - exp(-10.0 * delta))

func _process(delta: float) -> void:
	if not visible: return
	if banner_t > 0 and not combat: banner_t -= delta
	if combat_banner_t > 0: combat_banner_t -= delta
	if utility_flash_t > 0: utility_flash_t -= delta
	if utility_label_t > 0: utility_label_t -= delta
	anim_t += delta
	_check_contract_change()
	if lunge_t > 0:
		lunge_t -= delta
		if lunge_t <= 0: player_lunge = Vector2.ZERO
	for f in floaters.duplicate():
		f["t"] = float(f["t"]) - delta
		if float(f["t"]) <= 0: floaters.erase(f)
	for e in enemies:
		if float(e.get("flash", 0.0)) > 0: e["flash"] = float(e["flash"]) - delta
	if menu == "" and not path.is_empty():
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = _step_interval()
			_step(path.pop_front())
	_smooth_motion(delta)
	queue_redraw()

func _tick_turn() -> void:
	for k in cooldowns.keys():
		if int(cooldowns[k]) > 0: cooldowns[k] = int(cooldowns[k]) - 1
	if illusion_turns > 0:
		illusion_turns -= 1
		if illusion_turns <= 0:
			illusion_tile = Vector2i(-1,-1)
			_log("Your illusion fades.")
	for ft in fire_tiles.keys():
		fire_tiles[ft] = int(fire_tiles[ft]) - 1
		var fe := _enemy_at(ft)
		if not fe.is_empty():
			fe["hp"] = int(fe["hp"]) - 3
			_log("%s burns for 3." % str(fe["name"]))
			if int(fe["hp"]) <= 0:
				enemies.erase(fe); kills += 1
				corpses.append({"tile": ft, "name": fe["name"], "gold": fe["gold"], "item": fe["item"]})
				_log("%s burns to death. Tap the corpse to loot." % str(fe["name"]))
				_on_enemy_killed(fe)
		if int(fire_tiles[ft]) <= 0: fire_tiles.erase(ft)

func _step(t: Vector2i) -> void:
	player_tile = t
	if in_dungeon and dungeon_traps.has(t) and not bool(dungeon_traps[t]):
		# Spike trap (Stoneshard dungeon): springs once, then spent.
		dungeon_traps[t] = true
		var td := _data()
		if not td.is_empty(): td["hp"] = maxi(1, int(td.get("hp", 20)) - 3)
		_floater(t, "-3 TRAP!", Color(1.0, 0.45, 0.30))
		_log("Spike trap! Rusty spikes tear your leg. (-3 HP)")
		_inflict_wound(3, "spike trap")
		_persist_dungeon()
	if combat: combat_dest_tile = t
	_tick_turn()
	steps_taken += 1
	clock_min += 2
	if steps_taken % 25 == 0:
		var slow := 1 if _job_has("survival_1") else 2
		hunger = mini(100, hunger+slow); thirst = mini(100, thirst+slow+1); fatigue = mini(100, fatigue+slow)
		# Survival consequences (Stoneshard-like): starving hurts,
		# dehydration drains Spirituality, exhaustion slows you (step
		# interval). Warnings appear in the log once per threshold.
		var dd := _data()
		if hunger >= 90 and not dd.is_empty():
			dd["hp"] = maxi(1, int(dd.get("hp",20)) - 1)
			_log("You are starving! Eat something. (-1 HP)")
		elif hunger >= 70:
			_log("You are hungry — eat soon.")
		if thirst >= 90 and not dd.is_empty():
			dd["sp"] = maxi(0, int(dd.get("sp",10)) - 1)
			_log("Dehydrated! Drink water. (-1 Spirituality)")
		elif thirst >= 70:
			_log("You are thirsty — drink soon.")
		if fatigue >= 85:
			_log("Exhausted — you move slower. Rest at the Inn.")
	if steps_taken % 6 == 0 and not combat:
		var dd2 := _data()
		if not dd2.is_empty():
			dd2["sp"] = mini(int(dd2.get("max_sp",10)), int(dd2.get("sp",10)) + 1)
	if clock_min >= 24*60:
		clock_min -= 24*60; day += 1
		_log("Morning breaks over Tingen.")
	# Phase 15: bleeding drains, madness whispers, deliver/fetch checks,
	# NPCs/chickens live, slain foes eventually return to their haunts.
	if steps_taken % 10 == 0 and not _bleeding_parts().is_empty():
		var bd := _data()
		if not bd.is_empty():
			bd["hp"] = maxi(1, int(bd.get("hp", 20)) - _bleeding_parts().size())
			_log("You are BLEEDING (%s) — bandage it! (-%d HP)" % [", ".join(_bleeding_parts()), _bleeding_parts().size()])
	if _madness() >= 30 and steps_taken % (18 if _madness() < 50 else 9) == 0:
		_log("Whisper: " + WHISPERS[whisper_idx % WHISPERS.size()]); whisper_idx += 1
	if _madness() >= 90 and steps_taken % 25 == 0:
		var md := _data()
		if not md.is_empty(): md["sp"] = maxi(0, int(md.get("sp", 10)) - 1)
		_log("Your spirituality frays at the edge of losing control. (-1 SP, take a sedative!)")
	if _contract_kind() == "deliver" and _contract_id() != "" and not _quest_ready():
		var obj := _quest_objective()
		if absi(player_tile.x - (obj["tile"] as Vector2i).x) + absi(player_tile.y - (obj["tile"] as Vector2i).y) <= 1:
			_data()["contract_ready"] = true
			_log("Crate delivered! Return to the Contract Board (gold marker).")
			place_banner = "Quest Complete — Turn In"; banner_t = 3.0
	_check_quest_item()
	_tick_world_life()
	_tick_respawn()
	_enemy_turn()
	if path.is_empty():
		dest_tile = Vector2i(-1,-1)
		if pending_action != "":
			var a := pending_action; pending_action = ""
			_arrive(a)

func _arrive(id: String) -> void:
	if id == "contracts" and _quest_ready():
		var d := _data()
		var done_cid := _contract_id()
		var reward := 60
		if GameData.CONTRACTS.has(_contract_id()):
			reward = int((GameData.CONTRACTS[_contract_id()] as Dictionary).get("reward_gold", 60))
		if game != null and game.get("save_state") != null:
			game.save_state.add_gold(reward)
		var done: Array = d.get("contracts_done", [])
		done.append(_contract_id()); d["contracts_done"] = done
		d["active_contract"] = ""; d["contract_ready"] = false
		d["contract_kills_world"] = 0; contract_kills = 0
		d["job_sp_earned"] = int(d.get("job_sp_earned", 0)) + 1
		var reward_items: Dictionary = {}
		if GameData.CONTRACTS.has(done_cid):
			reward_items = (GameData.CONTRACTS[done_cid] as Dictionary).get("reward_items", {})
		for iid in reward_items.keys():
			if game != null and game.get("save_state") != null:
				game.save_state.add_item(str(iid), int(reward_items[iid]))
		var rep := _rep()
		rep["nighthawks"] = int(rep.get("nighthawks", 0)) + 5
		rep["tingen"] = int(rep.get("tingen", 0)) + 5
		d["reputation"] = rep
		last_contract = ""
		_log("Contract turned in! +%d gold, +1 SP, reputation +5 (Nighthawks/Tingen)." % reward)
		_acting(10, "you worked as a Beyonder for hire")
		place_banner = "Contract Complete"; banner_t = 3.0
	elif id == "shop":
		menu = "shop"; shop_tab = "buy"; menu_scroll["shop"] = 0.0; _log("You enter the shop. Buy or Sell (reputation moves prices).")
	elif id == "inn":
		menu = "inn"; _log("The Inn: a bed, a locked door, no fog inside.")
	elif id == "campfire":
		menu = "campfire"; _log("A campfire. Resting here is free — and exposed.")
	elif id in ["mara","dunn","thom","lena","bram","blacksmith"]:
		_open_dialog(id)
	elif id in ["cave", "cellar"]:
		_enter_dungeon(id)
	elif id.begins_with("dungeon_exit_"):
		_exit_dungeon(id.trim_prefix("dungeon_exit_"))
	elif id == "dungeon_shrine":
		if dungeon_shrine_used:
			_log("The Evernight shrine is quiet now. Its blessing is spent.")
		else:
			dungeon_shrine_used = true
			var sd := _data()
			if not sd.is_empty():
				sd["hp"] = mini(int(sd.get("max_hp", 20)), int(sd.get("hp", 20)) + 6)
				sd["madness"] = maxi(0, _madness() - 10)
			place_banner = "Evernight Shrine"; banner_t = 2.5
			_log("You pray at the Evernight shrine. +6 HP, Madness -10. (Once per delve.)")
			_persist_dungeon()
	elif id.begins_with("door_"):
		var parts := id.trim_prefix("door_").split(",")
		_open_door(Vector2i(int(parts[0]), int(parts[1])))
	elif id in ["ruin","camp"]:
		place_banner = {"ruin":"Ruined House","camp":"Bandit Camp"}[id]
		banner_t = 3.0
		_log("You arrive: %s." % place_banner)
	else:
		action.emit(id)

func _open_dialog(id: String) -> void:
	for n in npcs:
		if str(n["id"]) == id: dialog_npc = n
	dialog_line = _npc_line(id)
	menu_scroll["dialog"] = 0.0
	menu = "dialog"

func _enemy_at(t: Vector2i) -> Dictionary:
	for e in enemies:
		if e["tile"] == t: return e
	return {}

func _enemy_turn() -> void:
	var d := _data()
	_update_combat()
	for e in enemies:
		var et: Vector2i = e["tile"]
		var dist := absi(et.x-player_tile.x) + absi(et.y-player_tile.y)
		if dist > 11:
			e["spotted"] = false
			continue
		if not e["spotted"]:
			e["spotted"] = true
			_log("%s is spotted." % str(e["name"]))
		if illusion_turns > 0 and illusion_tile.x >= 0:
			var idist := absi(et.x-illusion_tile.x) + absi(et.y-illusion_tile.y)
			if idist <= 1:
				illusion_turns = 0; illusion_tile = Vector2i(-1,-1)
				_log("%s strikes your illusion — it vanishes!" % str(e["name"]))
				continue
			var ibest := et; var ibd := idist
			for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var n2: Vector2i = et + dir
				if blocked.has(n2) or n2 == player_tile or not _enemy_at(n2).is_empty(): continue
				var nd2 := absi(n2.x-illusion_tile.x) + absi(n2.y-illusion_tile.y)
				if nd2 < ibd: ibd = nd2; ibest = n2
			e["tile"] = ibest
			continue
		# Phase 15 Beyonder/beast abilities (not just melee):
		if int(e.get("ability_cd", 0)) > 0: e["ability_cd"] = int(e["ability_cd"]) - 1
		if str(e["name"]) == "Rogue Seer" and dist >= 2 and dist <= 4 and int(e.get("ability_cd", 0)) <= 0:
			e["ability_cd"] = 3
			var pdmg := 3
			if not d.is_empty(): d["hp"] = maxi(0, int(d.get("hp", 20)) - pdmg)
			_floater(player_tile, "-%d" % pdmg, Color(0.85, 0.65, 1.0))
			_log("Rogue Seer throws a Paper Dagger at you for %d!" % pdmg)
			_inflict_wound(pdmg, "Rogue Seer")
			continue
		if str(e["name"]) == "Fog Wolf" and dist == 2 and int(e.get("ability_cd", 0)) <= 0:
			e["ability_cd"] = 2
			var wdmg := int(e["dmg"]) + 1
			if not d.is_empty(): d["hp"] = maxi(0, int(d.get("hp", 20)) - wdmg)
			_floater(player_tile, "-%d" % wdmg, Color(1.0, 0.35, 0.30))
			_log("Fog Wolf lunges and bites you for %d!" % wdmg)
			_inflict_wound(wdmg, "Fog Wolf")
			continue
		if dist <= 1:
			var dmg := int(e["dmg"])
			if str(e["name"]) == "Stone Guardian" and int(e.get("ability_cd", 0)) <= 0:
				e["ability_cd"] = 3; dmg += 2
				_log("Stone Guardian SLAMS the ground!")
			if _job_has("swords_2"): dmg = maxi(1, dmg - 1) # Swords: Parry
			if figurine_ward:
				figurine_ward = false
				_log("Your paper figurine takes the blow and tears apart!")
				continue
			if not d.is_empty() and int(d.get("hp",20)) - dmg <= 0 and transfer_ward:
				transfer_ward = false
				d["hp"] = 1
				_log("Damage Transfer shifts the fatal wound — you survive at 1 HP!")
				continue
			if not d.is_empty():
				d["hp"] = maxi(0, int(d.get("hp",20)) - dmg)
				if int(d["hp"]) <= 0:
					_log("You collapse in the fog...")
					d["hp"] = maxi(1, int(d.get("max_hp",20)) / 2)
					d["madness"] = mini(100, int(d.get("madness",0)) + 15)
					if in_dungeon: _exit_dungeon(dungeon_entrance, true)
					player_tile = Vector2i(32,24); path = []
					place_banner = "Tingen"; banner_t = 3.0
					_log("You wake in Tingen. Madness +15.")
					_center_cam()
			_floater(player_tile, "-%d" % dmg, Color(1.0,0.35,0.30))
			_log("%s hits you for %d." % [str(e["name"]), dmg])
			if str(e["name"]) == "Wraith" and not d.is_empty():
				d["madness"] = mini(100, int(d.get("madness", 0)) + 2)
				_log("The Wraith's chill gnaws your mind. Madness +2.")
			_inflict_wound(dmg, str(e["name"]))
			continue
		var best := et; var bd := dist
		for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n: Vector2i = et + dir
			if blocked.has(n) or n == player_tile or not _enemy_at(n).is_empty(): continue
			var nd := absi(n.x-player_tile.x) + absi(n.y-player_tile.y)
			if nd < bd: bd = nd; best = n
		e["tile"] = best
	_update_combat()

func _attack(e: Dictionary, dmg: int, how: String) -> void:
	e["hp"] = int(e["hp"]) - dmg
	e["flash"] = 0.35
	player_lunge = Vector2(e["tile"] - player_tile).normalized() * 14.0
	lunge_t = 0.22
	_floater(e["tile"], "-%d" % dmg, Color(1.0,0.85,0.35))
	_log("You hit %s for %d (%s)." % [str(e["name"]), dmg, how])
	clock_min += 2
	if int(e["hp"]) <= 0:
		enemies.erase(e)
		kills += 1
		if kills % 3 == 0:
			var kd := _data()
			kd["job_sp_earned"] = int(kd.get("job_sp_earned", 0)) + 1
			_log("+1 SP (Skill Point) — spend it on job skills (SKILL).")
		corpses.append({"tile": e["tile"], "name": e["name"], "gold": e["gold"], "item": e["item"]})
		_log("%s dies. Tap the corpse to loot." % str(e["name"]))
		morale = mini(100, morale + 3)
		_on_enemy_killed(e)
	_enemy_turn()
	_update_combat()

func _weapon_kind(w: String) -> String:
	if w in ["revolver","revolver_bermutu","senapan","revolver_maut"]: return "gun"
	if w in ["hunting_knife","belati_tua","pisau_perak"]: return "dagger"
	if w in ["military_sword"]: return "sword"
	if w in ["kapak_perang"]: return "axe"
	if w in ["busur_pemburu"]: return "bow"
	return "melee"

func _weapon_range() -> int:
	var w := str(_data().get("weapon",""))
	if w == "" or not GameData.WEAPONS.has(w): return 1
	var r := int((GameData.WEAPONS[w] as Dictionary).get("range", 1))
	if _weapon_kind(w) == "gun" and _job_has("marksman_2"): r += 1
	if _weapon_kind(w) == "bow" and _job_has("bows_2"): r += 1
	return r

func _weapon_dmg() -> int:
	var d := _data()
	var w := str(d.get("weapon",""))
	var bonus := maxi(0, (_attr("strength") - 10) / 3) # AP: +1 dmg per 3 STR
	if int((_wounds().get("arm", {}) as Dictionary).get("level", 0)) >= 2: bonus -= 1 # severe arm wound
	if w == "": return 2 + bonus # bare fists when unequipped
	var base := 5
	if GameData.WEAPONS.has(w):
		base = int((GameData.WEAPONS[w] as Dictionary).get("dmg", 5))
	# Job skills (SP): Marksman / Daggers raise their weapon damage.
	if _weapon_kind(w) == "gun":
		if _job_has("marksman_1"): bonus += 1
		if _job_has("marksman_3"): bonus += 2
	elif _weapon_kind(w) == "dagger":
		if _job_has("daggers_1"): bonus += 1
		if _job_has("daggers_2"): bonus += 1
		if _job_has("daggers_3"): bonus += 2
	elif _weapon_kind(w) == "sword":
		if _job_has("swords_1"): bonus += 1
		if _job_has("swords_3"): bonus += 2
	elif _weapon_kind(w) == "axe":
		if _job_has("axes_1"): bonus += 1
		if _job_has("axes_2"): bonus += 1
		if _job_has("axes_3"): bonus += 2
	elif _weapon_kind(w) == "bow":
		if _job_has("bows_1"): bonus += 1
		if _job_has("bows_3"): bonus += 2
	return base + bonus

func _weapon_crit_bonus() -> int:
	# Tier-3 job crits (Swords/Axes/Bows): 15% chance, +50% damage.
	var kind := _weapon_kind(str(_data().get("weapon","")))
	var tier3: String = {"sword":"swords_3","axe":"axes_3","bow":"bows_3"}.get(kind, "")
	if tier3 != "" and _job_has(tier3) and rng.randf() < 0.15:
		return maxi(1, _weapon_dmg() / 2)
	return 0

func _log(s: String) -> void:
	if log_lines.is_empty() or log_lines[-1] != s:
		log_lines.append(s)
		if log_lines.size() > 5: log_lines.pop_front()

func _bfs(from: Vector2i, to: Vector2i) -> Array:
	if to == from or blocked.has(to): return []
	if to.x < 0 or to.y < 0 or to.x >= map_w or to.y >= map_h: return []
	var prev := {from: from}
	var q: Array = [from]
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		if cur == to: break
		for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),
				Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]:
			var n: Vector2i = cur + dir
			if prev.has(n) or blocked.has(n): continue
			if not _enemy_at(n).is_empty(): continue # foes are attacked, not walked onto
			if n.x < 0 or n.y < 0 or n.x >= map_w or n.y >= map_h: continue
			# No diagonal corner-cutting: a closed door / wall corner
			# cannot be slipped past diagonally (phase 17 dungeon).
			if dir.x != 0 and dir.y != 0 and (blocked.has(cur + Vector2i(dir.x, 0)) or blocked.has(cur + Vector2i(0, dir.y))): continue
			prev[n] = cur; q.append(n)
	if not prev.has(to): return []
	var out: Array = []
	var c := to
	while c != from:
		out.push_front(c); c = prev[c]
	return out

func _screen_to_tile(p: Vector2) -> Vector2i:
	var w := p + _cam_px()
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

func _hud_fw() -> float: return 880.0
func _hud_fx() -> float: return (size.x - _hud_fw()) / 2.0
func _hud_fy() -> float: return size.y - 136.0

func _utility_at(pos: Vector2) -> String:
	var fx := _hud_fx(); var fy := _hud_fy()
	var ids := ["inventory","journal","skilltree","bandage","sedative","title"]
	var idx := 0
	for sx in [fx-96, fx+_hud_fw()+24]:
		for i in range(3):
			if Rect2(sx, fy+2+i*46, 72, 42).has_point(pos): return ids[idx]
			idx += 1
	return ""

func _skill_at(pos: Vector2) -> int:
	var fx := _hud_fx(); var fy := _hud_fy()
	var slot := 80.0; var gap := (_hud_fw() - slot*10)/9
	for i in range(10):
		if Rect2(fx + i*(slot+gap), fy+44, slot, 76).has_point(pos): return i
	return -1

func _is_ui_pos(pos: Vector2) -> bool:
	# Anything that is not a world tile: menus, HUD frame, buttons.
	if menu != "": return true
	if _skill_at(pos) >= 0: return true
	if _utility_at(pos) != "": return true
	for r in _hud_rects():
		if (r as Rect2).has_point(pos): return true
	return false

func _skill_ready(i: int) -> bool:
	var sk: Dictionary = SKILLS[i]
	if int(cooldowns.get(str(sk["id"]), 0)) > 0:
		_log("%s ready in %d turns." % [str(sk["name"]), int(cooldowns[sk["id"]])])
		return false
	if int(_data().get("sp", 0)) < int(sk["sp"]):
		_log("%s needs %d Spirituality." % [str(sk["name"]), int(sk["sp"])])
		return false
	return true

func _pay_skill(i: int) -> void:
	var sk: Dictionary = SKILLS[i]
	var d := _data()
	d["sp"] = int(d.get("sp",0)) - int(sk["sp"])
	if int(sk["cd"]) > 0: cooldowns[str(sk["id"])] = int(sk["cd"])

func _use_skill(slot: int) -> void:
	var i := _slot_skill_index(slot)
	if i < 0:
		_log("Empty slot — open SKILL and equip a pathway skill there.")
		return
	_use_skill_index(i)

# Phase 10 (Klein): every skill granted by the potion can be used
# DIRECTLY — from its slot, or straight from the Pathway screen
# (USE NOW), no extra unlock/equip step required to cast it.
func _use_skill_index(i: int) -> void:
	var sk: Dictionary = SKILLS[i]
	if not _skill_unlocked(sk):
		_log("%s comes with the %s (Sequence %d) — drink that potion first." % [str(sk["name"]), _potion_name(int(sk["seq"])), int(sk["seq"])])
		return
	var d := _data()
	if targeting == i:
		targeting = -1
		_log("Targeting cancelled.")
		return
	if not _skill_ready(i): return
	match str(sk["id"]):
		"spirit_vision":
			_pay_skill(i)
			spirit_vision = not spirit_vision
			_log("Spirit Vision %s." % ("on — wraiths revealed" if spirit_vision else "off"))
		"paper_figurine":
			_pay_skill(i); figurine_ward = true
			_log("Paper Figurine ready — it will take the next blow for you.")
			_tick_turn(); _enemy_turn()
		"damage_transfer":
			_pay_skill(i); transfer_ward = true
			_log("Damage Transfer ready — a fatal wound will be shifted.")
			_tick_turn(); _enemy_turn()
		"divination":
			_pay_skill(i)
			var near := {}; var bd := 999
			for e in enemies:
				var dist := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
				if dist < bd: bd = dist; near = e
			if near.is_empty():
				_log("Divination: the fog is quiet. No danger near.")
			else:
				_log("Divination: %s lurks %d tiles away (HP %d)." % [str(near["name"]), bd, int(near["hp"])])
			_acting(10, "a Seer divines before danger")
			_tick_turn(); _enemy_turn()
		"paper_weapons":
			var hit := 0
			for e in enemies.duplicate():
				var dist := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
				if dist <= 1:
					hit += 1
					_attack(e, 4 + _pathway_bonus(), "Paper as Weapons")
			if hit == 0:
				_log("Paper as Weapons: no enemy beside you.")
			else:
				_pay_skill(i)
		_:
			targeting = i
			_log("%s: tap a target within %d tiles." % [str(sk["name"]), int(sk["range"])])

func _skill_target(t: Vector2i) -> void:
	var i := targeting
	targeting = -1
	var sk: Dictionary = SKILLS[i]
	var dist := absi(t.x-player_tile.x) + absi(t.y-player_tile.y)
	if dist > int(sk["range"]):
		_log("%s: out of range (%d)." % [str(sk["name"]), int(sk["range"])])
		return
	var e := _enemy_at(t)
	match str(sk["id"]):
		"air_bullet":
			if e.is_empty(): _log("Air Bullet: tap an enemy."); return
			_pay_skill(i); _attack(e, 8 + _pathway_bonus(), "Air Bullet") # base 8 dmg / 3 SP / range 4 / cd 2 — never nerfed, pathway level only adds
		"paper_dagger":
			if e.is_empty(): _log("Paper Dagger: tap an enemy."); return
			_pay_skill(i); _attack(e, 6 + _pathway_bonus(), "Paper Dagger")
		"flame_controlling":
			_pay_skill(i)
			fire_tiles[t] = 3
			_log("Flame Controlling: fire burns at that tile for 3 turns.")
			if not e.is_empty(): _attack(e, 3, "flames")
			else: _tick_turn(); _enemy_turn()
		"illusion":
			if blocked.has(t) or not e.is_empty(): _log("Illusion: tap a free tile."); return
			_pay_skill(i)
			illusion_tile = t; illusion_turns = 2
			_log("Illusion created — enemies will chase it for 2 turns.")
			_tick_turn(); _enemy_turn()
		"flaming_jump":
			if blocked.has(t) or not e.is_empty(): _log("Flaming Jump: tap a free tile."); return
			_pay_skill(i)
			fire_tiles[player_tile] = 2
			player_tile = t; path = []; dest_tile = Vector2i(-1,-1)
			_log("Flaming Jump! You step through fire.")
			_center_cam(); _tick_turn(); _enemy_turn()

func _use_selected_item() -> void:
	# Stoneshard-style: eat/drink/use consumables from the inventory.
	var d := _data()
	var order := _inv_order()
	if inv_selected < 0 or str(order[inv_selected]) == "": return
	var iid := str(order[inv_selected])
	var inv: Dictionary = d.get("inventory", {})
	if int(inv.get(iid, 0)) <= 0: return
	var bonus := 1.5 if _job_has("survival_3") else 1.0
	match iid:
		"food":
			hunger = maxi(0, hunger - int(45 * bonus)); fatigue = maxi(0, fatigue - 5)
			_log("You eat. Hunger eases.")
		"purified_water":
			thirst = maxi(0, thirst - int(50 * bonus))
			_log("You drink clean water.")
		"bandage":
			var treated := _treat_wounds("bandage")
			d["hp"] = mini(int(d.get("max_hp",20)), int(d.get("hp",20)) + int(6 * bonus))
			_log("Bandaged. HP restored%s." % ((" — " + treated) if treated != "" else ""))
		"splint":
			var treated2 := _treat_wounds("splint")
			if treated2 == "":
				_log("Splint: no arm/leg wound to set — kept."); return
			_log("Splint applied: %s." % treated2)
		"healing_herb":
			var treated3 := _treat_wounds("healing_herb")
			d["hp"] = mini(int(d.get("max_hp",20)), int(d.get("hp",20)) + 3)
			d["madness"] = maxi(0, int(d.get("madness",0)) - 3)
			_log("Healing herb chewed: +3 HP, Madness -3%s." % ((" — " + treated3) if treated3 != "" else ""))
		"sedative":
			d["madness"] = maxi(0, int(d.get("madness",0)) - 10)
			_log("Sedative taken. Your mind steadies.")
		_:
			_log("That cannot be used here.")
			return
	inv[iid] = int(inv[iid]) - 1
	if int(inv[iid]) <= 0: inv.erase(iid)
	d["inventory"] = inv
	_tick_turn(); _enemy_turn()

func _item_count(iid: String) -> int:
	var inv: Dictionary = _data().get("inventory", {})
	return int(inv.get(iid, 0))

# Phase 11 (Klein: "kanan bawah masih ada heal dan calm pdhal gabisa
# dipencet"): HEAL/CALM are real quick-use buttons handled HERE in the
# world so feedback lands in the world log the player actually sees
# (before, they emitted to main.gd whose log is on another screen, and
# HEAL also silently required wounds). Greyed when unusable, but a tap
# still explains why in the log. Using one takes a turn, like using the
# item from the inventory.
func _quick_item(iid: String) -> void:
	var d := _data()
	var inv: Dictionary = d.get("inventory", {})
	var bonus := 1.5 if _job_has("survival_3") else 1.0
	if iid == "bandage":
		if int(inv.get(iid, 0)) <= 0:
			_log("HEAL: no bandage in your bag. Buy one at the Shop."); return
		if int(d.get("hp", 0)) >= int(d.get("max_hp", 20)) and _bleeding_parts().is_empty() and _pain() == 0:
			_log("HEAL: HP full and no wounds — bandage kept."); return
		var treated := _treat_wounds("bandage")
		var healed: int = mini(int(d.get("max_hp", 20)) - int(d.get("hp", 0)), int(6 * bonus))
		d["hp"] = int(d.get("hp", 0)) + healed
		_log("HEAL: bandage used, +%d HP%s (%d left)." % [healed, (", " + treated) if treated != "" else "", int(inv[iid]) - 1])
	elif iid == "sedative":
		if int(inv.get(iid, 0)) <= 0:
			_log("CALM: no sedative in your bag. Buy one at the Shop."); return
		if int(d.get("madness", 0)) <= 0:
			_log("CALM: your mind is already calm — sedative kept."); return
		var calmed: int = mini(int(d.get("madness", 0)), 10)
		d["madness"] = int(d.get("madness", 0)) - calmed
		_log("CALM: sedative taken, Madness -%d (%d left)." % [calmed, int(inv[iid]) - 1])
	else:
		return
	inv[iid] = int(inv[iid]) - 1
	if int(inv[iid]) <= 0: inv.erase(iid)
	d["inventory"] = inv
	if game != null and game.get("save_state") != null: game.save_state.save()
	_tick_turn(); _enemy_turn()

# --- Phase 13: scrollable menu lists ---------------------------------
# Menus are hand-drawn, so scrolling is manual: each list declares a
# view rect + content size, draws rows shifted by the offset, then
# _scroll_end paints cover strips over the partial rows outside the
# view (clipping them inside the panel frame) and draws a scrollbar.
# Headers/close are drawn AFTER _scroll_end so they always stay visible.
# Buttons registered while a clip is active only respond inside the view.
func _scroll_begin(key: String, view: Rect2, content: float, axis := "y") -> float:
	var span := view.size.y if axis == "y" else view.size.x
	var max_off := maxf(0.0, content - span)
	var off := clampf(float(menu_scroll.get(key, 0.0)), 0.0, max_off)
	menu_scroll[key] = off
	scroll_maxes[key] = max_off
	scroll_views.append({"key": key, "rect": view, "max": max_off, "axis": axis, "content": content})
	clip_rect = view
	return off

func _scroll_end(key: String, view: Rect2, content: float, panel: Rect2,
		axis := "y", cover_pad := 64.0, cover_col := Color(0.08,0.07,0.10,1.0),
		frame_border := true) -> void:
	clip_rect = Rect2()
	var max_off := float(scroll_maxes.get(key, 0.0))
	var off := float(menu_scroll.get(key, 0.0))
	if cover_pad > 0.0:
		if axis == "y":
			var cx := view.position.x - 6.0
			var cw := view.size.x + 12.0
			var top_y := maxf(panel.position.y + 4.0, view.position.y - cover_pad)
			draw_rect(Rect2(cx, top_y, cw, view.position.y - top_y), cover_col)
			var bot_y := minf(panel.position.y + panel.size.y - 4.0, view.position.y + view.size.y + cover_pad)
			draw_rect(Rect2(cx, view.position.y + view.size.y, cw, bot_y - view.position.y - view.size.y), cover_col)
		else:
			var cy := view.position.y - 4.0
			var ch := view.size.y + 8.0
			var left_x := maxf(panel.position.x + 4.0, view.position.x - cover_pad)
			draw_rect(Rect2(left_x, cy, view.position.x - left_x, ch), cover_col)
			var right_x := minf(panel.position.x + panel.size.x - 4.0, view.position.x + view.size.x + cover_pad)
			draw_rect(Rect2(view.position.x + view.size.x, cy, right_x - view.position.x - view.size.x, ch), cover_col)
	if frame_border:
		draw_rect(panel, GOLD_LO, false, 4)
		draw_rect(panel.grow(-5), GOLD, false, 2)
		for c in [panel.position+Vector2(2,2), panel.position+Vector2(panel.size.x-2,2),
				panel.position+Vector2(2,panel.size.y-2), panel.position+Vector2(panel.size.x-2,panel.size.y-2)]:
			_diamond(c, 9, GOLD)
			_diamond(c, 4.5, GOLD_HI)
	if max_off <= 0.0:
		return
	# Visible scrollbar + thumb (drag anywhere in the list, or wheel).
	if axis == "y":
		var track := Rect2(view.position.x + view.size.x - 12.0, view.position.y + 4.0, 7.0, view.size.y - 8.0)
		draw_rect(track, Color(0.16,0.14,0.12,0.9))
		draw_rect(track, GOLD_LO, false, 1)
		var thumb_h := maxf(40.0, track.size.y * view.size.y / maxf(content, 1.0))
		var thumb_y := track.position.y + (track.size.y - thumb_h) * off / max_off
		draw_rect(Rect2(track.position.x + 1.0, thumb_y, 5.0, thumb_h), GOLD)
	else:
		var track2 := Rect2(view.position.x + 4.0, view.position.y + view.size.y - 9.0, view.size.x - 8.0, 6.0)
		draw_rect(track2, Color(0.16,0.14,0.12,0.9))
		draw_rect(track2, GOLD_LO, false, 1)
		var thumb_w := maxf(40.0, track2.size.x * view.size.x / maxf(content, 1.0))
		var thumb_x := track2.position.x + (track2.size.x - thumb_w) * off / max_off
		draw_rect(Rect2(thumb_x, track2.position.y + 1.0, thumb_w, 4.0), GOLD)

func _scroll_by(key: String, delta: float) -> void:
	var max_off := float(scroll_maxes.get(key, 100000.0))
	menu_scroll[key] = clampf(float(menu_scroll.get(key, 0.0)) + delta, 0.0, max_off)
	queue_redraw()

func _scroll_view_at(pos: Vector2) -> Dictionary:
	for v in scroll_views:
		if (v["rect"] as Rect2).has_point(pos):
			return v
	return {}

func _reg_btn(r: Rect2, id: String) -> bool:
	# Register a menu button, clipped to the active scroll view.
	# Returns false when fully outside the view (caller skips drawing).
	if clip_rect.size.x > 0.0:
		var hit := r.intersection(clip_rect)
		if hit.size.x < 8.0 or hit.size.y < 8.0:
			return false
		menu_buttons.append({"rect": hit, "id": id})
	else:
		menu_buttons.append({"rect": r, "id": id})
	return true

func _menu_tap(pos: Vector2) -> void:
	for b in menu_buttons:
		if (b["rect"] as Rect2).has_point(pos):
			_menu_action(str(b["id"]))
			return

func _npc_quest_offer() -> void:
	# Phase 16: NPC hands you the first contract you can actually take
	# (same gates as the board: human locks, Sequence gates, story,
	# done-count locks). Tracker + gold marker update immediately.
	var d := _data()
	if _contract_id() != "":
		dialog_line = "You already carry %s (%d/%d). Finish it, then come back — the gold marker points true." % [_contract_name(), _quest_progress(), _quest_total()]
		return
	var human_locked := ["hunt_wraith","hunt_clown","hunt_magician","face_the_harvester","clear_ruins","clear_sewers"]
	var done_n := (d.get("contracts_done", []) as Array).size()
	for cid in ["rat_nest","deliver_goods","rat_infestation","clear_ruins","hunt_wraith","hunt_lavos","clear_sewers","hunt_rogue_seer","hunt_clown","stone_guardian_elite","hunt_mistwood","hunt_magician"]:
		if not GameData.CONTRACTS.has(cid): continue
		var ct: Dictionary = GameData.CONTRACTS[cid]
		if str(ct.get("story","")) != "": continue
		if not _is_beyonder() and cid in human_locked: continue
		var gate := 8 if cid in ["hunt_magician","hunt_mistwood","stone_guardian_elite"] else 0
		if gate > 0 and int(d.get("sequence", 10)) > gate: continue
		if cid == "hunt_lavos" and done_n < 1: continue
		if cid == "hunt_rogue_seer" and done_n < 2: continue
		d["active_contract"] = cid
		d["active_contract_started"] = false
		d["contract_ready"] = false
		d["contract_kills_world"] = 0; contract_kills = 0
		d["contract_fetch_base"] = _item_count(_fetch_item())
		d["divination_used"] = false
		if game != null and game.get("save_state") != null: game.save_state.save()
		dialog_line = "Quest accepted: %s. Follow the gold marker — %s" % [str(ct["name"]), _quest_text()]
		place_banner = "Quest Accepted"; banner_t = 3.0
		_log(dialog_line)
		return
	dialog_line = "No contract I can hand you yet — become a Beyonder first, or check the Contract Board."

func _menu_action(id: String) -> void:
	var d := _data()
	if id == "close":
		menu = ""
	elif id.begins_with("tab_"):
		journal_tab = id.trim_prefix("tab_")
	elif id.begins_with("shop_tab_"):
		shop_tab = id.trim_prefix("shop_tab_"); menu_scroll["shop"] = 0.0
	elif id == "inn_sleep":
		_sleep_at_inn()
	elif id == "inn_meal":
		if game != null and game.get("save_state") != null and game.save_state.add_gold(-5):
			hunger = 0; thirst = maxi(0, thirst - 40); morale = mini(100, morale + 5)
			d["hp"] = mini(int(d.get("max_hp",20)), int(d.get("hp",20)) + 3)
			_log("Hot meal at the Inn (-5 gold): hunger gone, +3 HP, morale up.")
		else:
			_log("Inn meal costs 5 gold — you cannot afford it.")
	elif id == "camp_rest":
		_rest_campfire()
	elif id.begins_with("sell_item_"):
		var sitem := id.trim_prefix("sell_item_")
		var sinv: Dictionary = d.get("inventory", {})
		if int(sinv.get(sitem, 0)) > 0 and GameData.ITEMS.has(sitem):
			var sprice := _sell_price(int((GameData.ITEMS[sitem] as Dictionary).get("sell", 0)))
			sinv[sitem] = int(sinv[sitem]) - 1
			if int(sinv[sitem]) <= 0: sinv.erase(sitem)
			d["inventory"] = sinv
			if game != null and game.get("save_state") != null: game.save_state.add_gold(sprice)
			_log("Sold %s for %d gold." % [str((GameData.ITEMS[sitem] as Dictionary)["name"]), sprice])
	elif id.begins_with("sell_weapon_"):
		var swid := id.trim_prefix("sell_weapon_")
		var sowned: Array = d.get("weapons_owned", [])
		if str(d.get("weapon", "")) == swid:
			_log("Unequip that weapon before selling it.")
		elif sowned.has(swid) and GameData.WEAPONS.has(swid):
			var swprice := _sell_price(int((GameData.WEAPONS[swid] as Dictionary).get("sell", 0)))
			sowned.erase(swid); d["weapons_owned"] = sowned
			if game != null and game.get("save_state") != null: game.save_state.add_gold(swprice)
			_log("Sold %s for %d gold." % [str((GameData.WEAPONS[swid] as Dictionary)["name"]), swprice])
	elif id.begins_with("buy_") and id != "buy_weapon_busur_pemburu":
		# (buy_weapon_busur_pemburu has its own branch below — the generic
		# buy_ prefix must not swallow it; phase 13 autotest caught this.)
		var item := id.trim_prefix("buy_")
		var price := _buy_price(int((GameData.ITEMS[item] as Dictionary).get("buy", 0)))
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
		if in_dungeon: _persist_dungeon()
		_check_quest_item()
	elif id == "dialog_talk":
		var nid := str(dialog_npc.get("id",""))
		menu = ""
		action.emit(nid)
	elif id == "dialog_trade":
		menu = "shop"; menu_scroll["shop"] = 0.0
	elif id == "dialog_quest":
		_npc_quest_offer()
	elif id == "dialog_leave":
		menu = ""
	elif id.begins_with("skill_sel_"):
		selected_skill = id.trim_prefix("skill_sel_")
	elif id == "skill_unlock":
		# Pathway skills are innate from the potion — nothing to buy.
		var idx := _skill_index(selected_skill)
		if idx >= 0:
			var sk: Dictionary = SKILLS[idx]
			if _skill_unlocked(sk):
				_log("%s is innate (pathway Lv %d) — equip it into a slot below." % [str(sk["name"]), _pathway_level()])
			else:
				_log("%s comes with the %s (Sequence %d). Advance Sequence to gain it." % [str(sk["name"]), _potion_name(int(sk["seq"])), int(sk["seq"])])
	elif id == "skill_use_now":
		var uidx := _skill_index(selected_skill)
		if uidx >= 0 and _skill_unlocked(SKILLS[uidx]):
			menu = ""
			_use_skill_index(uidx)
		elif uidx >= 0:
			_log("%s comes with the %s (Sequence %d) — drink that potion first." % [str(SKILLS[uidx]["name"]), _potion_name(int(SKILLS[uidx]["seq"])), int(SKILLS[uidx]["seq"])])
	elif id.begins_with("job_tree_"):
		selected_tree = id.trim_prefix("job_tree_")
		for tree in JOB_TREES:
			if str(tree["id"]) == selected_tree:
				selected_job = str(tree["nodes"][0]["id"])
	elif id == "buy_weapon_busur_pemburu":
		var owned_b: Array = d.get("weapons_owned", [])
		if owned_b.has("busur_pemburu"):
			_log("You already own a Hunting Bow.")
		elif game != null and game.get("save_state") != null and game.save_state.add_gold(-_buy_price(50)):
			owned_b.append("busur_pemburu"); d["weapons_owned"] = owned_b
			_log("Bought Hunting Bow for %d gold — equip it in BAG, arrows sold here." % _buy_price(50))
		else:
			_log("Not enough gold (Hunting Bow: %d)." % _buy_price(50))
	elif id.begins_with("skill_tab_"):
		skill_tab = id.trim_prefix("skill_tab_")
	elif id.begins_with("job_sel_"):
		selected_job = id.trim_prefix("job_sel_")
	elif id == "job_learn":
		var info := _job_node(selected_job)
		if not info.is_empty():
			var tier := int(info["tier"])
			var nodes: Array = (info["tree"] as Dictionary)["nodes"]
			if _job_has(selected_job):
				_log("Already learned.")
			elif tier > 0 and not _job_has(str(nodes[tier-1]["id"])):
				_log("Learn %s first (job trees go tier by tier)." % str(nodes[tier-1]["name"]))
			elif _job_sp_available() <= 0:
				_log("No SP left — earn SP from contracts, kills, and Sequence advances.")
			else:
				var js: Array = d.get("job_skills", [])
				js.append(selected_job)
				d["job_skills"] = js
				if selected_job == "staves_1":
					d["max_sp"] = int(d.get("max_sp",10)) + 2; d["sp"] = int(d.get("sp",10)) + 2
				elif selected_job == "staves_3":
					d["max_sp"] = int(d.get("max_sp",10)) + 3; d["sp"] = int(d.get("sp",10)) + 3
				elif selected_job == "survival_3":
					morale = mini(100, morale + 10)
				_log("Learned %s (%s). SP left: %d." % [str((info["node"] as Dictionary)["name"]), str((info["tree"] as Dictionary)["name"]), _job_sp_available()])
	elif id == "inv_use":
		_use_selected_item()
	elif id.begins_with("skill_equip_"):
		var slot := int(id.trim_prefix("skill_equip_"))
		if not _learned().has(selected_skill):
			_log("Learn the skill first, then equip it.")
		else:
			var eq: Array = _equipped()
			for j in range(eq.size()):
				if str(eq[j]) == selected_skill: eq[j] = ""
			eq[slot] = selected_skill
			d["equipped_skills"] = eq
			_log("%s equipped to slot %d." % [selected_skill.replace("_"," ").capitalize(), (slot+1)%10])
	elif id == "skill_unequip":
		var eq2: Array = _equipped()
		for j in range(eq2.size()):
			if str(eq2[j]) == selected_skill: eq2[j] = ""
		d["equipped_skills"] = eq2
		_log("Skill removed from slot.")
	elif id.begins_with("weapon_equip_"):
		var wid := id.trim_prefix("weapon_equip_")
		d["weapon"] = wid
		_log("Equipped %s (%d damage)." % [str((GameData.WEAPONS[wid] as Dictionary)["name"]), _weapon_dmg()])
	elif id.begins_with("char_tab_"):
		char_tab = id.trim_prefix("char_tab_")
		if char_tab == "skills": menu = "skilltree"
	elif id.begins_with("ap_spend_"):
		var aid := id.trim_prefix("ap_spend_")
		if _ap_available() <= 0:
			_log("No AP left — advance Sequence with a potion to gain +5 AP.")
		else:
			var attrs: Dictionary = d.get("attributes", {})
			attrs[aid] = int(attrs.get(aid, 10)) + 1
			d["attributes"] = attrs
			if aid == "vitality":
				d["max_hp"] = int(d.get("max_hp",20)) + 2
				d["hp"] = int(d.get("hp",20)) + 2
			elif aid == "willpower":
				d["max_sp"] = int(d.get("max_sp",10)) + 1
				d["sp"] = int(d.get("sp",10)) + 1
			_log("%s raised to %d. AP left: %d." % [aid.capitalize(), int(attrs[aid]), _ap_available()])
	elif id.begins_with("inv_cell_"):
		var cell := int(id.trim_prefix("inv_cell_"))
		var order := _inv_order()
		if inv_selected < 0:
			if str(order[cell]) != "": inv_selected = cell
		elif inv_selected == cell:
			inv_selected = -1
		else:
			var tmp = order[inv_selected]
			order[inv_selected] = order[cell]
			order[cell] = tmp
			d["inventory_order"] = order
			inv_selected = -1
			_log("Item moved.")
	elif id == "weapon_unequip":
		d["weapon"] = ""
		_log("Weapon unequipped — bare fists (2 damage).")

func _hud_rects() -> Array:
	var fx := _hud_fx(); var fy := _hud_fy()
	return [Rect2(8,6,520,64), Rect2(8,size.y-304,768,34),
		Rect2(8,size.y-268,400,112), Rect2(fx-112,fy-16,_hud_fw()+224,152),
		Rect2(size.x-330, size.y-206, 322, 34)] # plain status text zone (not a button)

func _tap(pos: Vector2) -> void:
	# Touch routing: menu open -> ONLY menu buttons respond, world never moves.
	if menu != "":
		_menu_tap(pos); return
	var sk := _skill_at(pos)
	if sk >= 0:
		_use_skill(sk); return
	var u := _utility_at(pos)
	if u != "":
		utility_flash = u; utility_flash_t = 0.35 # pressed feedback
		utility_label = {"inventory":"Bag","journal":"Journal","skilltree":"Skills","bandage":"Heal (bandage)","sedative":"Calm (sedative)","title":"Title"}.get(u, u)
		utility_label_t = 1.2 # name flash so icon-only stays understandable
	if u == "inventory": menu = "inventory"; return
	if u == "journal": menu = "journal"; return
	if u == "skilltree": menu = "skilltree"; return
	if u == "bandage" or u == "sedative": _quick_item(u); return
	if u != "":
		action.emit(u); return
	for r in _hud_rects():
		if (r as Rect2).has_point(pos): return
	var t := _screen_to_tile(pos)
	if targeting >= 0:
		_skill_target(t); return
	var e := _enemy_at(t)
	if not e.is_empty():
		target_enemy_tile = t # marker persists through combat (phase 10)
		var dist := absi(t.x-player_tile.x) + absi(t.y-player_tile.y)
		if dist <= _weapon_range():
			# Guns/bows shoot at range (Stoneshard-like), consuming ammo.
			var wid := str(_data().get("weapon",""))
			var ammo := ""
			if _weapon_kind(wid) == "gun" and dist > 1: ammo = "bullet"
			if _weapon_kind(wid) == "bow" and dist > 1: ammo = "arrow"
			if ammo != "":
				var inv2: Dictionary = _data().get("inventory", {})
				if int(inv2.get(ammo, 0)) <= 0:
					_log("No %ss! Buy them at the Shop." % ammo)
					return
				inv2[ammo] = int(inv2[ammo]) - 1
				if int(inv2[ammo]) <= 0: inv2.erase(ammo)
				_data()["inventory"] = inv2
			path = []
			var crit := _weapon_crit_bonus()
			if crit > 0: _floater(t, "CRIT!", Color(1.0, 0.45, 0.30))
			_attack(e, _weapon_dmg() + crit, "weapon" if dist <= 1 else "shot")
		else:
			# walk adjacent then stop (combat positioning)
			var best: Array = []
			for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var p := _bfs(player_tile, t+dir)
				if not p.is_empty() and (best.is_empty() or p.size() < best.size()): best = p
			if not best.is_empty():
				if combat:
					path = [best[0]]; dest_tile = best[0]
				else:
					path = best; dest_tile = best[-1]
				step_timer = 0.0; pending_action = ""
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
	if in_dungeon and dungeon_doors.has(t) and not bool((dungeon_doors[t] as Dictionary)["open"]):
		if combat:
			_log("In combat — finish the fight or flee first.")
			return
		var ddist := absi(t.x-player_tile.x) + absi(t.y-player_tile.y)
		if ddist <= 1:
			_open_door(t)
		else:
			# Walk up to the door, then open it on arrival.
			var dbest: Array = []
			for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var dp := _bfs(player_tile, t+dir)
				if not dp.is_empty() and (dbest.is_empty() or dp.size() < dbest.size()): dbest = dp
			if not dbest.is_empty():
				path = dbest; dest_tile = dbest[-1]; step_timer = 0.0
				pending_action = "door_%d,%d" % [t.x, t.y]
				_log("Walking to the cracked wall.")
		return
	var poi := _poi_at(t)
	if not poi.is_empty():
		if combat:
			_log("In combat — finish the fight or flee first.")
			return
		_walk_to_poi(poi); return
	pending_action = ""
	var p := _bfs(player_tile, t)
	if not p.is_empty():
		if combat:
			# Combat mode: exactly one tile per turn, then enemies act.
			path = [p[0]]; dest_tile = p[0]
		else:
			path = p; dest_tile = t
		step_timer = 0.0

func _gui_input(event: InputEvent) -> void:
	# Touch routing (phase 9 fix): the path pointer NEVER follows the
	# finger and NEVER appears over UI. Hover preview is mouse-only and
	# only over world tiles with no menu open. A tap only counts when
	# press and release are in the same zone (UI vs world): pressing a
	# menu/HUD button can never move the character, and pressing the
	# world then releasing over UI does nothing. Mouse events after a
	# real touch are ignored (emulate_mouse_from_touch is also off in
	# project settings, so one finger tap fires exactly once).
	if event is InputEventMouseMotion:
		if menu == "" and not _is_ui_pos(event.position):
			hover_tile = _screen_to_tile(event.position)
		else:
			hover_tile = Vector2i(-1, -1)
		if press_active and event.position.distance_to(press_pos) > 24.0:
			press_dragged = true
	if event is InputEventScreenDrag:
		hover_tile = Vector2i(-1, -1) # finger drag: no path preview
		# Phase 13: drag inside a menu list scrolls it (mouse drags also
		# arrive here via emulate_touch_from_mouse, one code path). Past
		# the threshold the gesture is a scroll, never a tap, and the
		# character/path pointer never move while a menu is open.
		if press_active and menu != "" and press_scroll_key != "":
			if event.position.distance_to(press_pos) > 12.0:
				press_dragged = true
			if press_dragged:
				var delta: Vector2 = event.position - drag_last_pos
				_scroll_by(press_scroll_key, -(delta.y if press_scroll_axis == "y" else delta.x))
			drag_last_pos = event.position
		elif press_active and event.position.distance_to(press_pos) > 24.0:
			press_dragged = true
	if event is InputEventScreenTouch:
		hover_tile = Vector2i(-1, -1) # touch never shows hover path
		if event.pressed:
			press_pos = event.position; press_active = true; press_dragged = false
			press_on_ui = _is_ui_pos(event.position)
			drag_last_pos = event.position
			press_scroll_key = ""
			if menu != "":
				var sv := _scroll_view_at(event.position)
				if not sv.is_empty():
					press_scroll_key = str(sv["key"])
					press_scroll_axis = str(sv["axis"])
		else:
			last_touch_msec = Time.get_ticks_msec(); last_touch_pos = event.position
			if press_active and not press_dragged and event.position.distance_to(press_pos) <= 24.0 \
					and press_on_ui == _is_ui_pos(event.position):
				_tap(event.position)
			press_active = false
	if event is InputEventMouseButton and event.pressed and menu != "" \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Mouse wheel scrolls the list under the cursor (or the first
		# scrollable list); never moves the character.
		var sv2 := _scroll_view_at(event.position)
		if sv2.is_empty():
			for v in scroll_views:
				if float(v["max"]) > 0.0:
					sv2 = v; break
		if not sv2.is_empty():
			var step := 56.0 * maxf(event.factor, 1.0)
			_scroll_by(str(sv2["key"]), step if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -step)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Ignore any mouse event synthesized from a recent touch.
		if Time.get_ticks_msec() - last_touch_msec < 2000:
			return
		if event.pressed:
			press_pos = event.position; press_active = true; press_dragged = false
			press_on_ui = _is_ui_pos(event.position)
			drag_last_pos = event.position
			press_scroll_key = ""
			if menu != "":
				var sv3 := _scroll_view_at(event.position)
				if not sv3.is_empty():
					press_scroll_key = str(sv3["key"])
					press_scroll_axis = str(sv3["axis"])
		else:
			if press_active and not press_dragged and event.position.distance_to(press_pos) <= 24.0 \
					and press_on_ui == _is_ui_pos(event.position):
				_tap(event.position)
			press_active = false
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if menu != "": menu = ""
			elif targeting >= 0: targeting = -1
			else: action.emit("title")
		if menu != "" and event.keycode in [KEY_PAGEDOWN, KEY_PAGEUP, KEY_DOWN, KEY_UP]:
			for v in scroll_views:
				if float(v["max"]) > 0.0:
					var kstep := 240.0 if event.keycode in [KEY_PAGEDOWN, KEY_PAGEUP] else 56.0
					_scroll_by(str(v["key"]), kstep if event.keycode in [KEY_PAGEDOWN, KEY_DOWN] else -kstep)
					break
		if menu == "":
			if event.keycode == KEY_I: menu = "inventory"
			if event.keycode == KEY_J: menu = "journal"
			if event.keycode == KEY_K: menu = "skilltree"
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				_use_skill(event.keycode - KEY_1)
			if event.keycode == KEY_0:
				_use_skill(9)
			if event.keycode == KEY_N:
				clock_min = 22*60 if _is_day() else 9*60
				_log("Night falls over Tingen." if not _is_day() else "Morning breaks.")

func _is_day() -> bool:
	return clock_min >= 6*60 and clock_min < 19*60

func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(Vector2(t)*TILE - _cam_px(), Vector2(TILE,TILE))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02,0.02,0.03))
	var night := not _is_day()
	var in_cave := in_dungeon
	var radius := (7.0 if in_cave else (9.0 if night else 13.0)) + 0.4 * maxi(0, _attr("perception") - 10) + (1.0 if _job_has("survival_2") else 0.0)
	if int((_wounds().get("head", {}) as Dictionary).get("level", 0)) >= 1: radius -= 1.0 # head wound
	if _madness() >= 70: radius -= 2.0 # madness closes the world in
	elif _madness() >= 50: radius -= 1.0
	var x0 := maxi(0, int(cam.x/TILE)-1); var x1 := mini(map_w-1, int((cam.x+size.x)/TILE)+1)
	var y0 := maxi(0, int(cam.y/TILE)-1); var y1 := mini(map_h-1, int((cam.y+size.y)/TILE)+1)
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var t := Vector2i(x,y); var r := _tile_rect(t)
			var h := float((x*73856093 ^ y*19349663) % 100) / 100.0
			var gname := "grass_a" if h < 0.5 else "grass_b"
			if _on_road(t): gname = "dirt"
			if fields.has(t): gname = "field_soil"
			if cave_floor.has(t): gname = "cave_floor"
			var mod := Color(0.62,0.52,0.78) if (night and not in_dungeon) else Color.WHITE
			draw_texture_rect(tex[gname], r, false, mod)
			if fields.has(t):
				draw_texture_rect(tex["wheat"], r, false, mod)
			elif h > 0.93 and not _on_road(t) and not in_dungeon:
				draw_texture_rect(tex["bush"], Rect2(r.position+Vector2(2,14), Vector2(44,33)), false, mod)
			elif h < 0.04 and not _on_road(t) and not in_dungeon:
				draw_texture_rect(tex["rock"], Rect2(r.position+Vector2(4,18), Vector2(40,30)), false, mod)
	# Houses: pixel-art shingle roofs, timber walls, doors, windows
	for hrect in houses:
		var r := Rect2(Vector2(hrect.position)*TILE - _cam_px(), Vector2(hrect.size)*TILE)
		if not r.intersects(Rect2(Vector2.ZERO,size)): continue
		var mod := Color(0.66,0.56,0.82) if night else Color.WHITE
		for hx in range(hrect.size.x):
			for hy in range(hrect.size.y):
				var tr := _tile_rect(hrect.position + Vector2i(hx,hy))
				if hy < hrect.size.y - 1:
					draw_texture_rect(tex["roof_shingle"], tr, false, mod)
				else:
					draw_texture_rect(tex["wall_timber" if hx in [0, hrect.size.x-1] else "wall_plaster"], tr, false, mod)
		var door_t: Vector2i = hrect.position + Vector2i(hrect.size.x/2, hrect.size.y-1)
		draw_texture_rect(tex["door"], _tile_rect(door_t), false, mod)
		for wx in [1, hrect.size.x-2]:
			var wt: Vector2i = hrect.position + Vector2i(wx, hrect.size.y-1)
			draw_texture_rect(tex["window_lit" if night else "window"], _tile_rect(wt), false, Color.WHITE)
			if night:
				draw_circle(_tile_rect(wt).get_center(), 34, Color(1.0,0.72,0.30,0.13))
		# Stoneshard-model house detail: ridge, eaves shadow, chimney+smoke,
		# stone foundation, doorstep, barrels/crate props by the wall.
		draw_rect(Rect2(r.position+Vector2(6,2), Vector2(r.size.x-12,5)), Color(0.30,0.16,0.12))
		draw_rect(Rect2(r.position+Vector2(6,2), Vector2(r.size.x-12,2)), Color(0.52,0.30,0.22))
		var eave_y: float = r.position.y + (hrect.size.y-1)*TILE
		draw_rect(Rect2(Vector2(r.position.x-4, eave_y-5), Vector2(r.size.x+8,7)), Color(0,0,0,0.38))
		draw_rect(Rect2(Vector2(r.position.x-2, r.position.y+r.size.y-7), Vector2(r.size.x+4,7)), Color(0.36,0.34,0.32))
		draw_rect(Rect2(Vector2(r.position.x-2, r.position.y+r.size.y-7), Vector2(r.size.x+4,2)), Color(0.52,0.50,0.47))
		var chim := r.position + Vector2(r.size.x-58, -16)
		draw_rect(Rect2(chim, Vector2(22,34)), Color(0.48,0.34,0.30))
		draw_rect(Rect2(chim+Vector2(-3,-5), Vector2(28,7)), Color(0.36,0.36,0.38))
		for si in range(3):
			var sp := chim + Vector2(8+si*5, -16-si*13)
			draw_circle(sp, 6.0+si*2.5, Color(0.85,0.85,0.88,0.30-si*0.08))
		var step := _tile_rect(door_t)
		draw_rect(Rect2(step.position+Vector2(4,TILE-3), Vector2(TILE-8,7)), Color(0.45,0.43,0.40))
		draw_texture_rect(tex["barrel"], Rect2(r.position+Vector2(6, r.size.y-34), Vector2(26,34)), false, mod)
		draw_texture_rect(tex["crate"], Rect2(r.position+Vector2(r.size.x-34, r.size.y-30), Vector2(30,30)), false, mod)
	if in_dungeon:
		# Phase 17 dungeon interior: stone walls around carved rooms,
		# doors, spike traps, torches, props, room labels.
		for t in blocked.keys():
			var r := _tile_rect(t)
			if not r.intersects(Rect2(Vector2.ZERO,size)): continue
			if dungeon_doors.has(t) and not bool((dungeon_doors[t] as Dictionary)["open"]):
				if str((dungeon_doors[t] as Dictionary)["kind"]) == "secret":
					draw_texture_rect(tex["rock_wall"], r, false)
					draw_line(r.position+Vector2(10,6), r.position+Vector2(24,26), Color(0.05,0.05,0.06), 3)
					draw_line(r.position+Vector2(24,26), r.position+Vector2(16,42), Color(0.05,0.05,0.06), 3)
				else:
					draw_texture_rect(tex["door"], r, false)
					draw_rect(r.grow(-3), Color(0.85,0.70,0.35,0.55), false, 2)
			elif cave_floor.has(t):
				pass # prop on floor, drawn below
			else:
				draw_texture_rect(tex["rock_wall"], r, false)
		# Open archways where phase-17 doors stood: stone frame only,
		# never blocks movement or pathfinding.
		for at in [Vector2i(11,14),Vector2i(11,15),Vector2i(15,8),Vector2i(16,8),Vector2i(15,22),Vector2i(16,22),Vector2i(23,14),Vector2i(23,15),Vector2i(26,11),Vector2i(27,11),Vector2i(26,21),Vector2i(27,21),Vector2i(32,20),Vector2i(32,21),Vector2i(23,24),Vector2i(23,25)]:
			var ar := _tile_rect(at)
			if not ar.intersects(Rect2(Vector2.ZERO,size)): continue
			draw_rect(Rect2(ar.position, Vector2(ar.size.x,5)), Color(0.36,0.34,0.38))
			draw_rect(Rect2(ar.position+Vector2(0,ar.size.y-4), Vector2(ar.size.x,4)), Color(0.30,0.28,0.32,0.8))
			draw_rect(Rect2(ar.position, Vector2(4,ar.size.y)), Color(0.36,0.34,0.38,0.85))
			draw_rect(Rect2(ar.position+Vector2(ar.size.x-4,0), Vector2(4,ar.size.y)), Color(0.36,0.34,0.38,0.85))
		for tt in dungeon_traps.keys():
			var tr := _tile_rect(tt)
			if not tr.intersects(Rect2(Vector2.ZERO,size)): continue
			var sprung := bool(dungeon_traps[tt])
			for sx in range(4):
				var bx := tr.position.x + 7 + sx*11
				var tip_y := tr.position.y + (30 if sprung else 16)
				draw_colored_polygon(PackedVector2Array([Vector2(bx, tr.position.y+42), Vector2(bx+5, tip_y), Vector2(bx+10, tr.position.y+42)]),
					Color(0.55,0.30,0.22) if sprung else Color(0.75,0.78,0.82))
			if not sprung:
				draw_string(font, tr.position+Vector2(14,14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.75,0.35,0.9))
		for torch_t in dungeon_torches:
			var tc := _tile_rect(torch_t).get_center()
			draw_circle(tc, 52, Color(1.0,0.62,0.22,0.13))
			draw_texture_rect(tex["fire"], Rect2(tc+Vector2(-13,-30), Vector2(26,26)), false)
		for prop in dungeon_props:
			var pr := _tile_rect(prop["tile"])
			if not pr.intersects(Rect2(Vector2.ZERO,size)): continue
			match str(prop["kind"]):
				"stairs", "ladder":
					draw_rect(pr.grow(-4), Color(0.16,0.14,0.12))
					for si in range(4):
						draw_rect(Rect2(pr.position+Vector2(6, 8+si*9), Vector2(36,5)), Color(0.62,0.55,0.42))
					draw_string(font, pr.position+Vector2(-16,-8), "EXIT ↑" if str(prop["kind"]) == "stairs" else "EXIT ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.75,0.95,0.80))
				"shrine":
					draw_texture_rect(tex["stone_wall"], pr, false)
					draw_circle(pr.get_center()+Vector2(0,-8), 26, Color(0.55,0.45,0.95,0.25))
					_diamond(pr.get_center()+Vector2(0,-16), 11, Color(0.80,0.70,1.0))
					draw_string(font, pr.position+Vector2(-24,-34), "Shrine", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85,0.78,1.0))
				"crate": draw_texture_rect(tex["crate"], pr.grow(-5), false)
				"barrel": draw_texture_rect(tex["barrel"], pr.grow(-6), false)
				"stalagmite": draw_texture_rect(tex["stalagmite"], pr, false)
		for room in dungeon_rooms:
			var rr: Rect2i = room["rect"]
			if rr.has_point(player_tile):
				draw_string(font, Vector2(18, 142), "DUNGEON — %s" % str(room["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.92,0.88,0.76))
	else:
		# Overworld rock massif holding the Fog Cave entrance.
		for t in blocked.keys():
			if t.x >= 75 and t.x <= 94 and t.y >= 43 and t.y <= 60:
				var r := _tile_rect(t)
				if r.intersects(Rect2(Vector2.ZERO,size)):
					draw_texture_rect(tex["rock_wall"], r, false)
	for ruin in ruins:
		var r := Rect2(Vector2(ruin.position)*TILE - _cam_px(), Vector2(ruin.size)*TILE)
		if r.intersects(Rect2(Vector2.ZERO,size)):
			draw_rect(r, Color(0,0,0,0), false, 1)
			for t in blocked.keys():
				if ruin.has_point(t):
					draw_texture_rect(tex["stone_wall"], _tile_rect(t), false)
			draw_string(font, r.position+Vector2(40,-8), "Ruined House", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92,0.88,0.74))
	# Camp tents + cave mouth label (overworld only)
	var camp_r := _tile_rect(Vector2i(66,32)) if not in_dungeon else Rect2(Vector2(-999,-999), Vector2(1,1))
	draw_texture_rect(tex["tent"], Rect2(camp_r.position+Vector2(-12,-8), Vector2(120,90)), false)
	draw_texture_rect(tex["fire"], Rect2(camp_r.position+Vector2(96,34), Vector2(40,40)), false)
	draw_string(font, camp_r.position+Vector2(-6,68), "Bandit Camp", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96,0.85,0.70))
	var cf_r := _tile_rect(Vector2i(68,33)) if not in_dungeon else Rect2(Vector2(-999,-999), Vector2(1,1))
	draw_circle(cf_r.get_center(), 30, Color(1.0,0.62,0.22,0.20))
	draw_texture_rect(tex["fire"], Rect2(cf_r.position+Vector2(4,2), Vector2(40,40)), false)
	draw_string(font, cf_r.position+Vector2(-14,62), "Campfire: rest", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0,0.85,0.60))
	if not in_dungeon:
		var cave_r := _tile_rect(Vector2i(75,51))
		draw_circle(cave_r.get_center()+Vector2(10,24), 40, Color(0.02,0.02,0.04))
		draw_arc(cave_r.get_center()+Vector2(10,24), 40, PI*0.55, PI*1.55, 24, Color(0.62,0.56,0.46), 6)
		draw_string(font, cave_r.position+Vector2(-64,-12), "Fog Cave — DUNGEON ↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.90,0.92,0.98))
		var hatch_r := _tile_rect(Vector2i(83,11))
		draw_rect(hatch_r.grow(-5), Color(0.24,0.16,0.10))
		draw_rect(hatch_r.grow(-5), Color(0.70,0.58,0.38), false, 3)
		draw_line(hatch_r.position+Vector2(8,24), hatch_r.position+Vector2(40,24), Color(0.70,0.58,0.38), 3)
		draw_string(font, hatch_r.position+Vector2(-30,-8), "Cellar ↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92,0.88,0.74))
	# Fences along the field west edge (Stoneshard farm look)
	for fy in range(12, 22) if not in_dungeon else []:
		var fr := _tile_rect(Vector2i(55, fy))
		if fr.intersects(Rect2(Vector2.ZERO,size)):
			draw_texture_rect(tex["fence"], Rect2(fr.position+Vector2(0,10), Vector2(48,48)), false,
				Color(0.66,0.56,0.82) if night else Color.WHITE)
	# POI signs
	for poi in pois:
		var r: Rect2i = poi["rect"]
		if r.size.x <= 1: continue
		var sr := Rect2(Vector2(r.position)*TILE - _cam_px(), Vector2(r.size)*TILE)
		if not sr.intersects(Rect2(Vector2.ZERO,size)): continue
		var lbl := str(poi["label"])
		var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lp := sr.position + Vector2((sr.size.x-lw)/2, sr.size.y+18)
		draw_rect(Rect2(lp-Vector2(6,14), Vector2(lw+12,20)), Color(0.08,0.07,0.05,0.85))
		draw_string(font, lp, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.96,0.90,0.72))
	if not in_dungeon:
		var board_r := _tile_rect(Vector2i(35,25))
		draw_texture_rect(tex["board"], Rect2(board_r.position+Vector2(0,-4), Vector2(48,48)), false)
	var hpoi := _poi_at(hover_tile)
	if menu == "" and not hpoi.is_empty():
		var hr: Rect2i = hpoi["rect"]
		draw_rect(Rect2(Vector2(hr.position)*TILE-_cam_px(), Vector2(hr.size)*TILE).grow(2), Color(1.0,0.85,0.35,0.9), false, 3)
		var hint := "Tap: %s" % str(hpoi["label"])
		var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(Vector2((size.x-hw)/2-10, 56), Vector2(hw+20,28)), Color(0.05,0.05,0.08,0.9))
		draw_string(font, Vector2((size.x-hw)/2, 77), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.90,0.60))
	for t in trees.keys():
		var c := _tile_rect(t).get_center()
		if c.x < -60 or c.y < -60 or c.x > size.x+60 or c.y > size.y+60: continue
		var s: float = 0.85 + float(trees[t])*0.45
		var tmod := Color(0.60,0.52,0.80) if night else Color.WHITE
		_ellipse_shadow(c+Vector2(6,20), 34*s, 10*s)
		draw_texture_rect(tex["tree"], Rect2(c+Vector2(-44*s,-76*s), Vector2(88*s,118*s)), false, tmod)
	# Fire tiles + illusion
	for ft in fire_tiles.keys():
		draw_texture_rect(tex["fire"], _tile_rect(ft).grow(-4), false)
	if illusion_turns > 0 and illusion_tile.x >= 0:
		draw_texture_rect(tex["player"], Rect2(_tile_rect(illusion_tile).position+Vector2(-3,-42), Vector2(54,81)), false, Color(0.7,0.85,1.0,0.55))
	# Corpses + blood
	for c in corpses:
		var cc := _tile_rect(c["tile"]).get_center()
		draw_texture_rect(tex["corpse"], Rect2(cc+Vector2(-27,-8), Vector2(54,36)), false)
		draw_string(font, cc+Vector2(-24,-14), "LOOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0,0.88,0.55))
	# Dotted path + markers are drawn AFTER the vision darkness
	# (phase 10 fix) — see _draw_markers.
	for c in chickens:
		var cc2: Vector2 = c.get("vis", _tile_center(c["tile"])) - _cam_px()
		if cc2.x < -40 or cc2.y < -40 or cc2.x > size.x + 40 or cc2.y > size.y + 40: continue
		var bob := sin(anim_t * 6.0 + float((c["home"] as Vector2i).x)) * 2.0
		_ellipse_shadow(cc2 + Vector2(2, 12), 13, 5)
		draw_circle(cc2 + Vector2(0, bob), 11, Color(0.94, 0.92, 0.86)) # body
		draw_circle(cc2 + Vector2(9, -8 + bob), 6, Color(0.97, 0.95, 0.90)) # head
		draw_circle(cc2 + Vector2(9, -14 + bob), 3.5, Color(0.85, 0.20, 0.16)) # comb
		draw_colored_polygon(PackedVector2Array([cc2 + Vector2(14, -8 + bob), cc2 + Vector2(20, -6 + bob), cc2 + Vector2(14, -4 + bob)]), Color(0.95, 0.65, 0.20))
		draw_colored_polygon(PackedVector2Array([cc2 + Vector2(-10, -2 + bob), cc2 + Vector2(-18, -10 + bob), cc2 + Vector2(-8, 4 + bob)]), Color(0.82, 0.80, 0.74))
		draw_line(cc2 + Vector2(-3, 10), cc2 + Vector2(-3, 16), Color(0.95, 0.65, 0.20), 2)
		draw_line(cc2 + Vector2(4, 10), cc2 + Vector2(4, 16), Color(0.95, 0.65, 0.20), 2)
	if _madness() >= 50:
		# Hallucination: a figure that is not there (no enemy, no loot).
		var hdir: Vector2i = [Vector2i(4, -2), Vector2i(-5, 1), Vector2i(3, 3), Vector2i(-4, -3)][(steps_taken / 12) % 4]
		var ht: Vector2i = player_tile + hdir
		if not blocked.has(ht):
			var hc := _tile_rect(ht).get_center()
			draw_texture_rect(tex["player"], Rect2(hc + Vector2(-24, -66), Vector2(48, 72)), false, Color(0.65, 0.45, 0.85, 0.38))
			draw_string(font, hc + Vector2(-8, -74), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.85, 0.65, 1.0, 0.8))
	for n in npcs:
		var nvis: Vector2 = n.get("vis", _tile_center(n["tile"]))
		_draw_sprite_fig(nvis - _cam_px(), tex.get("npc_"+str(n["id"])), str(n["name"]))
	for e in enemies:
		var et: Vector2i = e["tile"]
		var evis: Vector2 = e.get("vis", _tile_center(et))
		var esc := evis - _cam_px()
		if str(e["name"]) == "Wraith" and not spirit_vision and absi(et.x-player_tile.x)+absi(et.y-player_tile.y) > 2:
			var cc := esc
			draw_string(font, cc+Vector2(-8,6), "❄", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75,0.85,1.0))
			continue
		var ekey := "enemy_" + str(e["name"]).to_lower().replace(" ","_")
		if ekey == "enemy_fog_wolf": ekey = "enemy_wolf"
		var e_moving := evis.distance_to(_tile_center(et)) > 1.0
		var e_facing := signf(_tile_center(et).x - evis.x) if absf(_tile_center(et).x - evis.x) > 2.0 else 1.0
		_draw_sprite_fig(esc, tex.get(ekey), str(e["name"]), e_moving, e_facing)
		var br := Rect2(esc+Vector2(-22,-66), Vector2(44,7))
		draw_rect(br, Color(0.15,0.05,0.05))
		draw_rect(Rect2(br.position, Vector2(44.0*clampf(float(e["hp"])/float(e["max_hp"]),0,1),7)), Color(0.80,0.16,0.16))
		draw_rect(br, Color(0.65,0.55,0.32), false, 1.5)
		if float(e.get("flash",0.0)) > 0:
			draw_circle(esc+Vector2(0,-22), 32, Color(1.0,0.30,0.25,0.45))
	var psc := player_vis - _cam_px()
	var p_moving := player_vis.distance_to(_tile_center(player_tile)) > 1.0
	var lunge_k := sin(clampf(lunge_t / 0.22, 0.0, 1.0) * PI) if lunge_t > 0.0 else 0.0
	_draw_sprite_fig(psc + player_lunge * lunge_k, tex.get("player"), "", p_moving, player_facing)
	if figurine_ward or transfer_ward:
		var pc := psc
		draw_arc(pc+Vector2(0,-20), 38, 0, TAU, 40, Color(1.0,0.85,0.40,0.9), 3)
	for f in floaters:
		var fc := _tile_rect(f["tile"]).get_center()
		var rise := (1.1 - float(f["t"])) * 34.0
		draw_string(font, fc+Vector2(-16,-82-rise), str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, f["col"])
	# Jagged vision
	for x in range(x0, x1+1):
		for y in range(y0, y1+1):
			var d := Vector2(x-player_tile.x, y-player_tile.y).length()
			if d > radius:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,1))
			elif d > radius-1.5:
				draw_rect(_tile_rect(Vector2i(x,y)), Color(0,0,0,0.45))
	if night and not in_dungeon:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.35,0.12,0.45,0.16))
	if _madness() >= 50:
		var pulse := 0.10 + 0.06 * sin(anim_t * 2.4) + (0.08 if _madness() >= 70 else 0.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.10, 0.55, pulse))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.15, 0.70, 0.55), false, 10)
	_draw_markers(font)
	_draw_hud(font)
	if menu != "":
		_draw_menu(font)

func _combat_marker_tiles() -> Dictionary:
	# What the combat markers show (autotest + draw share this).
	var foes: Array = []
	if combat:
		for e in enemies:
			var dd := absi(e["tile"].x-player_tile.x) + absi(e["tile"].y-player_tile.y)
			if dd <= 11: foes.append(e["tile"])
	return {"dest": combat_dest_tile if combat else dest_tile,
		"target": target_enemy_tile, "foes": foes}

func _corner_brackets(r: Rect2, col: Color, arm := 14.0, wdt := 3.5) -> void:
	for c in [r.position, r.position+Vector2(r.size.x,0),
			r.position+Vector2(0,r.size.y), r.position+r.size]:
		var sx := 1.0 if c.x <= r.position.x + 1 else -1.0
		var sy := 1.0 if c.y <= r.position.y + 1 else -1.0
		draw_line(c, c+Vector2(arm*sx,0), col, wdt)
		draw_line(c, c+Vector2(0,arm*sy), col, wdt)

func _draw_markers(font: Font) -> void:
	# Phase 10 (Klein bug): "Saat combat mode penanda petak dan musuh
	# hilang" — markers were drawn BEFORE the jagged-vision darkness,
	# which blacked them out, and combat cleared the destination.
	# Now: path dots, destination tile, enemy markers + HP bars and
	# combat move tiles are drawn after vision/night, always visible.
	if menu != "": return
	var preview: Array = []
	var ht := demo_hover if demo_hover.x >= 0 else hover_tile
	if path.is_empty() and ht.x >= 0 and not combat:
		preview = _bfs(player_tile, ht)
	var dots: Array = path if not path.is_empty() else preview
	for i in range(dots.size()):
		draw_circle(_tile_rect(dots[i]).get_center(), 5.0, Color(1,1,1,0.95))
	# Combat: walkable adjacent tiles (1 step per turn) outlined.
	if combat:
		for dir in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var nt: Vector2i = player_tile + dir
			if blocked.has(nt) or not _enemy_at(nt).is_empty(): continue
			draw_rect(_tile_rect(nt).grow(-3), Color(1.0,0.85,0.40,0.55), false, 2)
	# Destination tile marker (persists in combat as combat_dest_tile).
	var marker := dest_tile
	if combat and combat_dest_tile.x >= 0: marker = combat_dest_tile
	elif marker.x < 0: marker = ht
	if marker.x >= 0 and not blocked.has(marker):
		_corner_brackets(_tile_rect(marker).grow(-4), Color(1,1,1,0.95))
		draw_circle(_tile_rect(marker).get_center(), 4.0, Color(1,1,1,0.9))
	# Enemy markers + HP bars (redrawn over darkness in combat).
	for e in enemies:
		var et: Vector2i = e["tile"]
		var dd := absi(et.x-player_tile.x) + absi(et.y-player_tile.y)
		if not combat and dd > 11: continue
		if str(e["name"]) == "Wraith" and not spirit_vision and dd > 2: continue
		var er := _tile_rect(et)
		if combat:
			var is_target := et == target_enemy_tile
			_corner_brackets(er.grow(-2), Color(1.0,0.30,0.22,1.0) if is_target else Color(1.0,0.55,0.35,0.8),
				16.0 if is_target else 11.0, 4.0 if is_target else 3.0)
			if is_target:
				_diamond(er.position+Vector2(er.size.x/2,-14), 8, Color(1.0,0.30,0.22))
		var evis: Vector2 = e.get("vis", _tile_center(et))
		var esc := evis - _cam_px()
		var br := Rect2(esc+Vector2(-22,-66), Vector2(44,7))
		draw_rect(br, Color(0.15,0.05,0.05))
		draw_rect(Rect2(br.position, Vector2(44.0*clampf(float(e["hp"])/float(e["max_hp"]),0,1),7)), Color(0.80,0.16,0.16))
		draw_rect(br, Color(0.65,0.55,0.32), false, 1.5)
	# Targeting: range tiles tinted so the tap target is obvious.
	if targeting >= 0:
		var rng2 := int(SKILLS[targeting]["range"])
		for dx in range(-rng2, rng2+1):
			for dy in range(-rng2, rng2+1):
				if absi(dx)+absi(dy) > rng2 or (dx == 0 and dy == 0): continue
				var tt := player_tile + Vector2i(dx,dy)
				if blocked.has(tt): continue
				draw_rect(_tile_rect(tt).grow(-6), Color(0.45,0.75,1.0,0.20))

	# Phase 14 quest marker: gold diamond over objective/enemy in
	# view; edge arrow + distance when off-screen. Drawn after vision.
	var qtile := _quest_target_tile()
	if qtile.x >= 0:
		var qdist := absi(qtile.x-player_tile.x) + absi(qtile.y-player_tile.y)
		var qpos := _tile_rect(qtile).get_center()
		var pulse := 1.0 + 0.18 * sin(anim_t * 5.0)
		if Rect2(Vector2(30,90), size-Vector2(60,260)).has_point(qpos):
			_diamond(qpos+Vector2(0,-86), 13*pulse, Color(1.0,0.82,0.30))
			draw_arc(qpos, 30*pulse, 0, TAU, 32, Color(1.0,0.82,0.30,0.9), 3)
			var ql := "QUEST %d" % qdist
			var qw := font.get_string_size(ql, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_rect(Rect2(qpos+Vector2(-qw/2-7,-122), Vector2(qw+14,26)), Color(0.08,0.06,0.03,0.92))
			draw_string(font, qpos+Vector2(-qw/2,-103), ql, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.90,0.55))
		else:
			var center := size * Vector2(0.5, 0.42)
			var dirv := (qpos - center).normalized()
			var edge := center + Vector2(dirv.x * (size.x/2-70), dirv.y * (size.y/2-150))
			edge.x = clampf(edge.x, 56, size.x-56); edge.y = clampf(edge.y, 110, size.y-210)
			var perp := Vector2(-dirv.y, dirv.x)
			draw_colored_polygon(PackedVector2Array([edge+dirv*26, edge-perp*16-dirv*10, edge+perp*16-dirv*10]), Color(1.0,0.82,0.30))
			var ql2 := "QUEST %d tiles" % qdist
			var qw2 := font.get_string_size(ql2, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			var lp := edge + Vector2(-qw2/2, 44)
			draw_rect(Rect2(lp-Vector2(8,22), Vector2(qw2+16,30)), Color(0.08,0.06,0.03,0.92))
			draw_string(font, lp, ql2, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0,0.90,0.55))

func _ellipse_shadow(c: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a)*rx, sin(a)*ry))
	draw_colored_polygon(pts, Color(0,0,0,0.35))

func _draw_sprite_fig(c0: Vector2, texture: Texture2D, label: String, moving := false, facing := 1.0) -> void:
	var c := c0.round() # whole pixels: crisp NEAREST, still per-frame motion
	_ellipse_shadow(c+Vector2(2,20), 22, 8)
	if texture != null:
		# Stoneshard-scale figure: ~1.7 tiles tall, feet on the tile.
		var sz := Vector2(54, 81)
		if texture.get_width() > texture.get_height(): # wolf quadruped
			sz = Vector2(66, 50)
		# Walk animation like Klein's Little Fog: sway/tilt left-right
		# (kanan-kiri) around the feet + flip by direction. No bob-only.
		var rot := sin(anim_t * 13.0) * 0.10 if moving else 0.0
		var sway_x := sin(anim_t * 13.0) * 3.0 if moving else 0.0
		draw_set_transform(c + Vector2(sway_x, 22), rot, Vector2(facing, 1.0))
		draw_texture_rect(texture, Rect2(Vector2(-sz.x/2, -sz.y), sz), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if label != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(c+Vector2(-w/2-7,-92), Vector2(w+14,24)), Color(0.04,0.04,0.07,0.82))
		draw_string(font, c+Vector2(-w/2, -75), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.97,0.94,0.84))

func _draw_figure(c: Vector2, col: Color, label: String) -> void:
	draw_circle(c+Vector2(0,14), 13, Color(0,0,0,0.35))
	draw_rect(Rect2(c+Vector2(-9,-6), Vector2(18,24)), col)
	draw_circle(c+Vector2(0,-14), 8, Color(0.92,0.76,0.60))
	draw_rect(Rect2(c+Vector2(-9,-22), Vector2(18,7)), Color(0.16,0.14,0.18))
	if label != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c+Vector2(-w/2, -30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95,0.92,0.82))

const GOLD := Color(0.72,0.58,0.33)
const GOLD_HI := Color(0.92,0.78,0.48)
const GOLD_LO := Color(0.42,0.34,0.20)

func _diamond(c: Vector2, rad: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-rad), c+Vector2(rad,0),
		c+Vector2(0,rad), c+Vector2(-rad,0)]), col)

func _panel(r: Rect2, fill: Color = Color(0.10,0.09,0.12)) -> void:
	# Inset Stoneshard panel: dark leather, bevel light top / shade bottom.
	draw_rect(r, fill)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(1,1,1,0.07))
	draw_rect(Rect2(r.position+Vector2(0,r.size.y-4), Vector2(r.size.x,4)), Color(0,0,0,0.35))
	draw_rect(r, GOLD_LO, false, 2)
	draw_rect(r.grow(-3), Color(0.30,0.25,0.16), false, 1)

func _frame(r: Rect2) -> void:
	# Ornate dark panel with double gold trim, corner diamonds, rivets, crest.
	draw_rect(r.grow(5), Color(0,0,0,0.55))
	draw_rect(r, Color(0.08,0.07,0.10,0.98))
	# subtle vertical wood/leather bands
	var bx := r.position.x + 14
	while bx < r.position.x + r.size.x - 10:
		draw_rect(Rect2(bx, r.position.y+4, 2, r.size.y-8), Color(1,1,1,0.025))
		bx += 34
	draw_rect(r, GOLD_LO, false, 4)
	draw_rect(r.grow(-5), GOLD, false, 2)
	draw_rect(r.grow(-9), Color(0.34,0.28,0.18), false, 1.5)
	for c in [r.position+Vector2(2,2), r.position+Vector2(r.size.x-2,2),
			r.position+Vector2(2,r.size.y-2), r.position+Vector2(r.size.x-2,r.size.y-2)]:
		_diamond(c, 9, GOLD)
		_diamond(c, 4.5, GOLD_HI)
	# rivets along top/bottom trim
	var rx := r.position.x + 42
	while rx < r.position.x + r.size.x - 30:
		draw_circle(Vector2(rx, r.position.y+2), 2.5, GOLD_HI)
		draw_circle(Vector2(rx, r.position.y+r.size.y-2), 2.5, GOLD_HI)
		rx += 64
	# center crest on top edge
	var crest := Vector2(r.position.x + r.size.x/2, r.position.y)
	_diamond(crest, 13, Color(0.16,0.13,0.10))
	_diamond(crest, 13, GOLD)
	draw_arc(crest, 13, 0, TAU, 4, GOLD_HI, 2)
	_diamond(crest, 6, Color(0.55,0.20,0.18))
	draw_circle(crest, 2.5, GOLD_HI)

func _btn(font: Font, r: Rect2, label: String, id: String, fs: int = 16, icon: Texture2D = null) -> void:
	if not _reg_btn(r, id):
		return # fully outside the scroll view: not drawn, not tappable
	var draw_r := r
	if clip_rect.size.x > 0.0:
		draw_r = r.intersection(clip_rect) # panel clipped at view edge
	_panel(draw_r, Color(0.14,0.12,0.16))
	draw_rect(Rect2(draw_r.position+Vector2(2,2), Vector2(draw_r.size.x-4, draw_r.size.y/2-2)), Color(1,1,1,0.05))
	var lx := r.position.x
	if icon != null:
		var isz := minf(r.size.y - 6, 34.0)
		var irect := Rect2(r.position+Vector2(5,(r.size.y-isz)/2), Vector2(isz,isz))
		if clip_rect.size.x <= 0.0 or clip_rect.encloses(irect):
			draw_texture_rect(icon, irect, false)
		lx += isz + 10
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var label_pos := Vector2(lx + (r.position.x + r.size.x - lx - w)/2, r.position.y + r.size.y/2+fs*0.36)
	if clip_rect.size.x <= 0.0 or clip_rect.has_point(label_pos + Vector2(w/2, -fs*0.36)):
		draw_string(font, label_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94,0.90,0.76))

func _draw_menu(font: Font) -> void:
	menu_buttons.clear()
	scroll_views.clear()
	clip_rect = Rect2()
	draw_rect(Rect2(Vector2.ZERO,size), Color(0,0,0,0.55))
	var d := _data()
	if menu == "dialog":
		var r := Rect2(90, size.y-250, size.x-180, 190)
		_frame(r)
		var line := dialog_line if dialog_line != "" else "..."
		var words := line.split(" "); var lines: Array = []; var cur := ""
		for w in words:
			if font.get_string_size(cur + " " + w, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > r.size.x - 340:
				lines.append(cur); cur = w
			else:
				cur = (cur + " " + w).strip_edges()
		if cur != "": lines.append(cur)
		# Dialog text scrolls if it ever outgrows the box (phase 13).
		var dview := Rect2(r.position+Vector2(154,54), Vector2(r.size.x-308, 68))
		var doff := _scroll_begin("dialog", dview, lines.size() * 24.0)
		for li in range(lines.size()):
			var ly := dview.position.y + 20.0 + li*24 - doff
			if ly > dview.position.y - 6.0 and ly < dview.position.y + dview.size.y + 18.0:
				draw_string(font, Vector2(r.position.x+160, ly), str(lines[li]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.93,0.91,0.84))
		_scroll_end("dialog", dview, lines.size() * 24.0, r, "y", 26.0)
		_portrait(font, Rect2(r.position+Vector2(24,24), Vector2(110,140)), str(dialog_npc.get("name","?")), Color(0.65,0.55,0.40))
		_portrait(font, Rect2(r.position+Vector2(r.size.x-134,24), Vector2(110,140)), "Raka", Color(0.85,0.80,0.65))
		draw_string(font, r.position+Vector2(160,44), str(dialog_npc.get("name","")), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0,0.90,0.62))
		_btn(font, Rect2(r.position+Vector2(160,128), Vector2(190,42)), "1. Talk more", "dialog_talk")
		# Phase 16 (Klein): quest takeable from NPC too, not only board.
		if str(dialog_npc.get("id","")) in ["dunn","mara","thom","blacksmith"]:
			_btn(font, Rect2(r.position+Vector2(362,128), Vector2(220,42)), "2. Take a Quest", "dialog_quest")
		if str(dialog_npc.get("id","")) == "blacksmith":
			_btn(font, Rect2(r.position+Vector2(594,128), Vector2(160,42)), "3. Trade", "dialog_trade")
		_btn(font, Rect2(r.position+Vector2(766,128), Vector2(170,42)), "Leave", "dialog_leave")
		return
	var r := Rect2(70, 46, size.x-140, size.y-110)
	_frame(r)
	# Close is drawn LAST (after the branch) so scrolling content can
	# never cover it — always visible, always tappable (phase 13).
	if menu == "inventory":
		draw_string(font, r.position+Vector2(28,44), "CHARACTER & INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0,0.90,0.62))
		# Stoneshard-style separate tabs: Inventory / Attributes (AP) / Skills (SP)
		var ctabs := [["inventory","Inventory"],["attributes","Attributes · AP %d" % _ap_available()],["skills","Skills · SP %d" % _job_sp_available()]]
		for i in range(ctabs.size()):
			var tr := Rect2(r.position+Vector2(28+i*252, 56), Vector2(240,42))
			_btn(font, tr, ("▶ " if char_tab == ctabs[i][0] else "") + ctabs[i][1], "char_tab_"+ctabs[i][0], 17)
		if char_tab == "attributes":
			var attr_rows := [
				["strength","Strength","Weapon damage +1 per 3 points above 10"],
				["agility","Agility","Walk faster per point above 10"],
				["perception","Perception","Vision radius grows per point above 10"],
				["vitality","Vitality","Each point: +2 max HP (and heal 2)"],
				["willpower","Willpower","Each point: +1 max SP (Spirituality)"],
			]
			var aview := Rect2(r.position+Vector2(24,188), Vector2(r.size.x-48, r.size.y-212))
			var acontent := attr_rows.size() * 72.0
			var aoff := _scroll_begin("attributes", aview, acontent)
			var ay := aview.position.y - aoff
			for row in attr_rows:
				var rr := Rect2(r.position.x+36, ay, r.size.x-72, 62)
				if rr.intersects(aview):
					_panel(rr)
					draw_string(font, rr.position+Vector2(18,30), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.96,0.93,0.84))
					draw_string(font, rr.position+Vector2(18,52), str(row[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.80,0.78,0.70))
					draw_string(font, rr.position+Vector2(rr.size.x-230,42), str(_attr(str(row[0]))), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0,0.90,0.60))
				_btn(font, Rect2(rr.position+Vector2(rr.size.x-150,8), Vector2(130,46)), "+ 1 AP", "ap_spend_"+str(row[0]), 18)
				ay += 72
			_scroll_end("attributes", aview, acontent, r, "y", 72.0)
			draw_string(font, r.position+Vector2(36,140), "AP — Attribute Points: %d available" % _ap_available(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0,0.90,0.62))
			draw_string(font, r.position+Vector2(36,168), "Earn AP by advancing Sequence with a potion: +5 AP at S9, S8 and S7. Tap + to spend 1 AP.", HORIZONTAL_ALIGNMENT_LEFT, r.size.x-80, 16, Color(0.88,0.85,0.74))
		else:
			# Phase 10 layout like Klein's Stoneshard refs: CHARACTER
			# panel left (portrait, Sequence/pathway state, attributes,
			# body slots, HEALTH/PSYCHE/MALADIES), INVENTORY right.
			var lp := Rect2(r.position+Vector2(20,112), Vector2(438,478))
			var rp := Rect2(r.position+Vector2(472,112), Vector2(648,478))
			_panel(lp, Color(0.09,0.08,0.11,0.98))
			_panel(rp, Color(0.09,0.08,0.11,0.98))
			draw_string(font, lp.position+Vector2(18,32), "CHARACTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1.0,0.90,0.62))
			draw_string(font, rp.position+Vector2(18,32), "INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1.0,0.90,0.62))
			var gw := font.get_string_size("%d gold" % int(d.get("gold",0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(font, rp.position+Vector2(rp.size.x-18-gw,32), "%d gold" % int(d.get("gold",0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.55))
			# Portrait + identity + Sequence state (here, not top HUD)
			_portrait(font, Rect2(lp.position+Vector2(16,46), Vector2(104,132)), "Raka", Color(0.85,0.80,0.65))
			var ix := lp.position.x + 136
			draw_string(font, Vector2(ix, lp.position.y+72), "Raka", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.97,0.94,0.86))
			draw_string(font, Vector2(ix, lp.position.y+98), "%s Pathway" % str(d.get("pathway","Seer")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.90,0.86,0.74))
			draw_string(font, Vector2(ix, lp.position.y+124), "Sequence %s · Pathway Lv %d" % [str(d.get("sequence",9)), _pathway_level()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.58))
			draw_string(font, Vector2(ix, lp.position.y+150), "Digestion %d%% · AP %d · SP %d" % [int(d.get("digestion",0)), _ap_available(), _job_sp_available()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.86,0.84,0.76))
			var dig_r := Rect2(ix, lp.position.y+158, 195, 12)
			draw_rect(dig_r, Color(0.12,0.10,0.16))
			draw_rect(Rect2(dig_r.position, Vector2(dig_r.size.x * clampf(float(d.get("digestion",0))/100.0, 0, 1), 12)), Color(0.62,0.42,0.95))
			draw_rect(dig_r, GOLD_LO, false, 1.5)
			var act_hint: String = str({9: "Acting (Seer): divine, work contracts, face Beyonders.", 8: "Acting (Clown): smile through danger, never flee.", 7: "Acting (Magician): prepare, perform, vanish."}.get(int(d.get("sequence",9)), "Drink the Seer potion to begin acting."))
			draw_string(font, Vector2(lp.position.x+16, lp.position.y+188), _fit_text(font, act_hint, 410, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.82,0.78,0.92))
			# Attributes (Stoneshard CHARACTER list)
			var attr_names := [["STR","strength"],["AGI","agility"],["PER","perception"],["VIT","vitality"],["WIL","willpower"]]
			var ay2 := lp.position.y + 72
			for an in attr_names:
				draw_string(font, Vector2(lp.position.x+368, ay2), str(an[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.88,0.85,0.76))
				var av := str(_attr(str(an[1])))
				var avw := font.get_string_size(av, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				draw_string(font, Vector2(lp.position.x+420-avw, ay2), av, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.97,0.94,0.86))
				ay2 += 22
			# Body slots row (start empty; R.Hand shows equipped weapon)
			var wid_now := str(d.get("weapon",""))
			var slot_names := ["Head","Torso","R.Hand","L.Hand","Legs"]
			for si in range(5):
				var sr := Rect2(lp.position+Vector2(16+si*84, 196), Vector2(76,76))
				var slot_part: String = {"Head":"head","Torso":"torso","R.Hand":"arm","Legs":"leg"}.get(slot_names[si], "")
				var slot_w: Dictionary = _wounds().get(slot_part, {}) if slot_part != "" else {}
				_panel(sr, Color(0.30,0.12,0.10) if int(slot_w.get("level",0)) > 0 else Color(0.10,0.09,0.12))
				if int(slot_w.get("level",0)) > 0:
					draw_string(font, sr.position+Vector2(6,70), "Lv%d%s" % [int(slot_w["level"]), " BLEED" if bool(slot_w.get("bleeding",false)) else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0,0.55,0.45))
				var lw := font.get_string_size(slot_names[si], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(font, sr.position+Vector2((76-lw)/2,16), slot_names[si], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.90,0.86,0.72))
				if slot_names[si] == "R.Hand" and wid_now != "":
					var wtex: Texture2D = tex.get("weapon_"+wid_now)
					if wtex != null:
						draw_texture_rect(wtex, Rect2(sr.position+Vector2(18,24), Vector2(40,40)), false)
			if wid_now != "" and GameData.WEAPONS.has(wid_now):
				draw_string(font, lp.position+Vector2(16,292), "R.Hand: %s · %d dmg" % [str((GameData.WEAPONS[wid_now] as Dictionary)["name"]), _weapon_dmg()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0,0.88,0.55))
			else:
				draw_string(font, lp.position+Vector2(16,292), "R.Hand: (empty) · fists 2 dmg", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78,0.74,0.64))
			# HEALTH / PSYCHE / MALADIES (Stoneshard CHARACTER panel)
			var hy := lp.position.y + 326
			draw_string(font, Vector2(lp.position.x+16,hy), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.88,0.58)); hy += 24
			for line in ["HP %d/%d    Spirituality %d/%d" % [int(d.get("hp",20)), int(d.get("max_hp",20)), int(d.get("sp",10)), int(d.get("max_sp",10))],
					"Hunger %d%%    Thirst %d%%    Fatigue %d%%" % [hunger, thirst, fatigue]]:
				draw_string(font, Vector2(lp.position.x+16,hy), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.93,0.90,0.80)); hy += 23
			draw_string(font, Vector2(lp.position.x+16,hy), "PSYCHE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.88,0.58)); hy += 24
			draw_string(font, Vector2(lp.position.x+16,hy), "Morale %d%%    Madness %d" % [morale, int(d.get("madness",0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.93,0.90,0.80)); hy += 26
			var maladies: Array = []
			if hunger >= 70: maladies.append("Hungry")
			if thirst >= 70: maladies.append("Thirsty")
			if fatigue >= 85: maladies.append("Exhausted")
			if int(d.get("madness",0)) >= 50: maladies.append("Unstable mind")
			if _pain() > 0: maladies.append(_wound_text() + " (Pain %d)" % _pain())
			elif not _bleeding_parts().is_empty(): maladies.append("Bleeding: " + ", ".join(_bleeding_parts()))
			draw_string(font, Vector2(lp.position.x+16,hy), _fit_text(font, "MALADIES: " + ("No symptoms" if maladies.is_empty() else ", ".join(maladies)), 408, 16), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				Color(0.82,0.86,0.74) if maladies.is_empty() else Color(1.0,0.62,0.50))
			# INVENTORY grid 6x4, player-arranged (tap item, tap cell)
			var gx := rp.position.x + 16; var gy := rp.position.y + 48
			draw_string(font, Vector2(gx+150,gy-16), "Tap item, tap cell to move it", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.82,0.80,0.72))
			var inv: Dictionary = d.get("inventory", {})
			var order := _inv_order()
			for i in range(24):
				var cell := Rect2(gx + (i%6)*104, gy + (i/6)*82, 96, 74)
				menu_buttons.append({"rect": cell, "id": "inv_cell_"+str(i)})
				_panel(cell, Color(0.20,0.16,0.10) if inv_selected == i else Color(0.11,0.11,0.15))
				if inv_selected == i:
					draw_rect(cell, Color(1.0,0.85,0.35), false, 3)
				var iid := str(order[i])
				if iid != "" and inv.has(iid):
					var itex: Texture2D = _item_icon(iid)
					if itex != null:
						draw_texture_rect(itex, Rect2(cell.position+Vector2(8,6), Vector2(38,38)), false)
					var nm := iid
					if GameData.ITEMS.has(iid): nm = str((GameData.ITEMS[iid] as Dictionary)["name"])
					draw_string(font, cell.position+Vector2(6,64), _fit_text(font, nm, 62, 11), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.93,0.90,0.80))
					var cnt := "×%d" % int(inv[iid])
					var cw := font.get_string_size(cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
					draw_string(font, cell.position+Vector2(96-cw-6,22), cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0,0.88,0.55))
			var dy2 := gy + 4*82 + 22
			if inv_selected >= 0 and str(order[inv_selected]) != "":
				var sid := str(order[inv_selected])
				var snm := sid; var sdesc := ""
				if GameData.ITEMS.has(sid):
					snm = str((GameData.ITEMS[sid] as Dictionary)["name"])
					sdesc = str((GameData.ITEMS[sid] as Dictionary)["desc"])
				draw_string(font, Vector2(gx,dy2), _fit_text(font, snm, 400, 16), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0,0.90,0.62))
				draw_string(font, Vector2(gx,dy2+22), _fit_text(font, sdesc, 430, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.84,0.82,0.74))
				if sid in ["food","purified_water","bandage","sedative","splint","healing_herb"]:
					_btn(font, Rect2(gx+460, dy2-16, 150, 44), "Use / Eat", "inv_use", 17)
			# Weapons: tap to equip (icon + damage), unequip = fists.
			# Phase 13: the row scrolls sideways (drag / wheel) so every
			# owned weapon is reachable, not just the first three.
			var wy := rp.position.y + rp.size.y - 52
			var owned: Array = d.get("weapons_owned", [])
			var wcount := 0
			for wid in owned:
				if GameData.WEAPONS.has(str(wid)): wcount += 1
			var wview := Rect2(gx, wy, 468, 42)
			var wcontent := wcount * 156.0 - 8.0
			var woff := _scroll_begin("weapons", wview, wcontent, "x")
			var wx := gx - woff
			for wid in owned:
				if not GameData.WEAPONS.has(str(wid)): continue
				var wd: Dictionary = GameData.WEAPONS[str(wid)]
				_btn(font, Rect2(wx, wy, 148, 42), ("▶ " if wid_now == str(wid) else "") + "%s %d" % [_fit_text(font, str(wd["name"]), 78, 13), int(wd["dmg"])], "weapon_equip_"+str(wid), 13, tex.get("weapon_"+str(wid)))
				wx += 156
			_scroll_end("weapons", wview, wcontent, rp, "x", 0.0,
				Color(0.09,0.08,0.11,1.0), false)
			_btn(font, Rect2(gx+476, wy, 140, 42), "Unequip", "weapon_unequip", 15)
	elif menu == "journal":
		# Phase 13: journal text tabs scroll inside the panel (map fits).
		var jview := Rect2(r.position+Vector2(24,128), Vector2(r.size.x-48, r.size.y-152))
		var jcontent := 260.0
		var joff := 0.0
		if journal_tab != "map":
			joff = _scroll_begin("journal_"+journal_tab, jview, jcontent)
		var cy := jview.position.y + 32 - joff
		if journal_tab == "quests":
			var ac := str(d.get("active_contract",""))
			var qlines := [[_quest_text(),20,44],["Active contract: " + (ac if ac != "" else "none — take one at the Contract Board, hunt in the wilds."),18,38],["Progress: %d/%d (%s) · Objective: %s" % [_quest_progress(), _quest_total(), _contract_kind(), str(_quest_objective().get("place","—"))] if ac != "" else "Gold marker appears when a quest is active.",18,38],["Contracts done: %d" % (d.get("contracts_done",[]) as Array).size(),18,38]]
			for ql in qlines:
				if cy > jview.position.y - 10 and cy < jview.position.y + jview.size.y + 30:
					draw_string(font, Vector2(r.position.x+36,cy), str(ql[0]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x-80, int(ql[1]), Color(0.94,0.91,0.82))
				cy += int(ql[2])
		elif journal_tab == "map":
			var mr := Rect2(r.position+Vector2(60,140), Vector2(r.size.x-120, r.size.y-190))
			draw_rect(mr, Color(0.10,0.09,0.12) if in_dungeon else Color(0.14,0.20,0.12)); draw_rect(mr, Color(0.55,0.47,0.30), false, 2)
			var sc := Vector2(mr.size.x/map_w, mr.size.y/map_h)
			if in_dungeon:
				for room in dungeon_rooms:
					var rr2: Rect2i = room["rect"]
					draw_rect(Rect2(mr.position+Vector2(rr2.position)*sc, Vector2(rr2.size)*sc), Color(0.32,0.30,0.36))
					draw_rect(Rect2(mr.position+Vector2(rr2.position)*sc, Vector2(rr2.size)*sc), Color(0.65,0.58,0.42), false, 1.5)
			for h in houses:
				draw_rect(Rect2(mr.position+Vector2(h.position)*sc, Vector2(h.size)*sc), Color(0.55,0.30,0.20))
			for t in trees.keys():
				draw_circle(mr.position+(Vector2(t)+Vector2(0.5,0.5))*sc, 2.2, Color(0.12,0.32,0.14))
			for poi in pois:
				var pr: Rect2i = poi["rect"]
				draw_circle(mr.position+(Vector2(pr.position)+Vector2(0.5,0.5))*sc, 4, Color(1.0,0.85,0.40))
			draw_circle(mr.position+(Vector2(player_tile)+Vector2(0.5,0.5))*sc, 7, Color.WHITE)
			var qt := _quest_target_tile()
			if qt.x >= 0:
				var qp := mr.position + (Vector2(qt) + Vector2(0.5,0.5)) * sc
				var pp := mr.position + (Vector2(player_tile) + Vector2(0.5,0.5)) * sc
				var seg := 14
				for si in range(seg):
					if si % 2 == 0:
						draw_line(pp.lerp(qp, float(si)/seg), pp.lerp(qp, float(si+1)/seg), Color(1.0,0.82,0.30,0.8), 2.5)
				draw_arc(qp, 13, 0, TAU, 28, Color(1.0,0.82,0.30), 3)
				_diamond(qp, 9, Color(1.0,0.82,0.30))
				draw_string(font, qp+Vector2(-26,-20), "QUEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.88,0.45))
			draw_string(font, mr.position+Vector2(12,24), "DUNGEON interior — rooms · gold = quest · white dot = you" if in_dungeon else "Tingen · Fields · Ruined House · Bandit Camp · Fog Cave   (white dot = you)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95,0.92,0.82))
		elif journal_tab == "reputation":
			var reps := ["Nighthawks — %s (%d)" % [_rep_rank(_rep_value("nighthawks")), _rep_value("nighthawks")],
				"Tingen Village — %s (%d) · shop prices %s" % [_rep_rank(_rep_value("tingen")), _rep_value("tingen"), ("-%d%% buy / +%d%% sell" % [int(clampf(float(_rep_value("tingen"))*0.3,0,15)), int(clampf(float(_rep_value("tingen"))*0.3,0,15))]) if _rep_value("tingen") > 0 else "standard"],
				"Church of the Evernight — %s (%d)" % [_rep_rank(_rep_value("church")), _rep_value("church")],
				"Harvesters — Hostile",
				"Reputation grows +5 per contract turned in."]
			for s in reps:
				if cy > jview.position.y - 10 and cy < jview.position.y + jview.size.y + 30:
					draw_string(font, Vector2(r.position.x+36,cy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.93,0.90,0.80))
				cy += 42
		else:
			var sts := ["Day %d · %02d:%02d" % [day, clock_min/60, clock_min%60], "Steps taken: %d" % steps_taken, "Enemies slain: %d" % kills,
				"Digestion: %d%% · Pain: %d · %s" % [int(d.get("digestion",0)), _pain(), _wound_text()],
				"Gold: %d" % int(d.get("gold",0)), "Sequence: %s" % str(d.get("sequence",9)),
				"Madness: %d" % int(d.get("madness",0)), "Expeditions: %d" % int(d.get("expeditions",0))]
			for s in sts:
				if cy > jview.position.y - 10 and cy < jview.position.y + jview.size.y + 30:
					draw_string(font, Vector2(r.position.x+36,cy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.93,0.90,0.80))
				cy += 38
		if journal_tab != "map":
			_scroll_end("journal_"+journal_tab, jview, jcontent, r, "y", 44.0)
		draw_string(font, r.position+Vector2(28,48), "JOURNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		var tabs := [["quests","Quests"],["map","Map"],["reputation","Reputation"],["statistics","Statistics"]]
		for i in range(tabs.size()):
			var tr := Rect2(r.position+Vector2(28+i*190, 66), Vector2(178,44))
			_btn(font, tr, ("▶ " if journal_tab == tabs[i][0] else "") + tabs[i][1], "tab_"+tabs[i][0], 18)
	elif menu == "skilltree":
		# Two tabs (phase 9): PATHWAY skills are innate from the potion
		# (Sequence gates them, level scales with Spirituality); JOB
		# skills are bought with SP. Phase 13: lists scroll in-panel.
		if skill_tab == "jobs":
			# Left: job list (scrolls). Right: that job's tree (scrolls).
			var jview := Rect2(r.position+Vector2(20,108), Vector2(262, r.size.y-132))
			var jcontent := JOB_TREES.size() * 60.0
			var joff := _scroll_begin("joblist", jview, jcontent)
			var ty := jview.position.y - joff
			for tree in JOB_TREES:
				var learned_n := 0
				for node in tree["nodes"]:
					if _job_has(str(node["id"])): learned_n += 1
				_btn(font, Rect2(r.position.x+28, ty, 238, 52),
					("▶ " if selected_tree == str(tree["id"]) else "") + "%s  %d/3" % [str(tree["name"]), learned_n],
					"job_tree_"+str(tree["id"]), 17,
					tex.get("job_"+str(tree["nodes"][0]["id"])))
				ty += 60
			_scroll_end("joblist", jview, jcontent, r, "y", 60.0)
			var cur_tree: Dictionary = JOB_TREES[0]
			for tree in JOB_TREES:
				if str(tree["id"]) == selected_tree: cur_tree = tree
			var nx := r.position.x + 310
			var nview := Rect2(nx-8, r.position.y+150, 584, r.size.y-174)
			var nodes: Array = cur_tree["nodes"]
			var ncontent := nodes.size() * 110.0 + 64.0
			var noff := _scroll_begin("jobnodes", nview, ncontent)
			var ny := nview.position.y - noff
			for ni in range(nodes.size()):
				var node: Dictionary = nodes[ni]
				var nid := str(node["id"])
				var nr := Rect2(nx, ny, 560, 96)
				if nr.intersects(nview):
					if ni > 0:
						draw_line(Vector2(nx+48, ny-14), Vector2(nx+48, ny), GOLD, 4)
					_panel(nr, Color(0.20,0.16,0.10) if selected_job == nid else Color(0.11,0.11,0.15))
					if selected_job == nid:
						draw_rect(nr, Color(1.0,0.85,0.35), false, 2.5)
					var jtex: Texture2D = tex.get("job_"+nid)
					if jtex != null:
						draw_texture_rect(jtex, Rect2(nr.position+Vector2(12,12), Vector2(72,72)), false,
							Color.WHITE if _job_has(nid) else Color(0.72,0.72,0.72))
						draw_rect(Rect2(nr.position+Vector2(12,12), Vector2(72,72)), GOLD_LO, false, 2)
					draw_string(font, nr.position+Vector2(100,36), str(node["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.96,0.93,0.84))
					draw_string(font, nr.position+Vector2(100,62), _fit_text(font, str(node["desc"]), 440, 15), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.84,0.82,0.74))
					draw_string(font, nr.position+Vector2(100,84), "LEARNED ✓" if _job_has(nid) else "Cost: 1 SP · Tier %d" % (ni+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
						Color(0.62,0.90,0.62) if _job_has(nid) else Color(0.92,0.80,0.60))
				_reg_btn(nr, "job_sel_"+nid)
				ny += 110
			var jinfo := _job_node(selected_job)
			if not jinfo.is_empty() and not _job_has(selected_job):
				_btn(font, Rect2(nx, ny+2, 360, 52), "Learn %s (1 SP) · SP left %d" % [str((jinfo["node"] as Dictionary)["name"]), _job_sp_available()], "job_learn", 17,
					tex.get("job_"+selected_job))
			_scroll_end("jobnodes", nview, ncontent, r, "y", 110.0)
			draw_string(font, Vector2(nx, r.position.y+140), "%s — %s" % [str(cur_tree["name"]), str(cur_tree["desc"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0,0.88,0.58))
			draw_string(font, r.position+Vector2(28,92), "SP = Skill Points (contracts, every 3 kills, Sequence advances). Pick a job, tap a skill, Learn for 1 SP (tier by tier).", HORIZONTAL_ALIGNMENT_LEFT, r.size.x-170, 16, Color(0.90,0.87,0.76))
		else:
			# Pathway columns scroll above the description/equip area
			# (Sequence 7 column is taller than the space — phase 13).
			var dy := r.position.y + r.size.y - 118
			var pview := Rect2(r.position+Vector2(24,150), Vector2(r.size.x-48, dy - 8 - (r.position.y+150)))
			var tiers := [[9,"SEQUENCE 9 · SEER"],[8,"SEQUENCE 8 · CLOWN"],[7,"SEQUENCE 7 · MAGICIAN"]]
			var pcontent := 0.0
			for ti in range(tiers.size()):
				var cnt := 0
				for sk in SKILLS:
					if int(sk["seq"]) == int(tiers[ti][0]): cnt += 1
				pcontent = maxf(pcontent, cnt * 60.0)
			var poff := _scroll_begin("pathway", pview, pcontent)
			for ti in range(tiers.size()):
				var tx := r.position.x + 36 + ti * 368
				var ny := pview.position.y - poff
				for sk in SKILLS:
					if int(sk["seq"]) != int(tiers[ti][0]): continue
					var learned_now := _skill_unlocked(sk)
					var nr := Rect2(tx, ny, 340, 52)
					if nr.intersects(pview):
						_panel(nr, Color(0.20,0.16,0.10) if selected_skill == str(sk["id"]) else Color(0.11,0.11,0.15))
						if selected_skill == str(sk["id"]):
							draw_rect(nr, Color(1.0,0.85,0.35), false, 2.5)
						var itex2: Texture2D = tex.get("icon_"+str(sk["id"]))
						if itex2 != null:
							draw_texture_rect(itex2, Rect2(nr.position+Vector2(4,4), Vector2(44,44)), false, Color.WHITE if learned_now else Color(0.45,0.45,0.45))
							draw_rect(Rect2(nr.position+Vector2(4,4), Vector2(44,44)), GOLD_LO, false, 1.5)
						draw_string(font, nr.position+Vector2(56,24), str(sk["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.96,0.93,0.84))
						var state_txt := "INNATE · Lv %d" % _pathway_level() if learned_now else ("LOCKED — not a Beyonder yet" if not _is_beyonder() else "Needs Seq %d potion" % int(sk["seq"]))
						draw_string(font, nr.position+Vector2(54,44), "%d Spirituality · CD %d · %s" % [int(sk["sp"]), int(sk["cd"]), state_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.80,0.88,0.72) if learned_now else Color(0.92,0.78,0.62))
					_reg_btn(nr, "skill_sel_"+str(sk["id"]))
					ny += 60
			_scroll_end("pathway", pview, pcontent, r, "y", 60.0)
			draw_string(font, r.position+Vector2(28,92), ("Not a Beyonder yet — brew + drink the Seer potion (Brew house) to unlock. Job skills work now." if not _is_beyonder() else "Pathway skills come from the potion itself — Sequence %s · Digestion %d%%. No AP/SP cost; their level rises with your Spirituality. Slots start EMPTY: equip below." % [str(d.get("sequence",9)), int(d.get("digestion",0))]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x-170, 16, Color(0.90,0.87,0.76))
			for ti in range(tiers.size()):
				draw_string(font, Vector2(r.position.x + 36 + ti * 368, r.position.y+140), str(tiers[ti][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.58))
			if float(scroll_maxes.get("pathway", 0.0)) > 0.0:
				draw_string(font, Vector2(r.position.x + r.size.x - 190, r.position.y+140), "▼ drag / wheel", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85,0.80,0.64))
			var sidx2 := _skill_index(selected_skill)
			if sidx2 >= 0:
				var ssk: Dictionary = SKILLS[sidx2]
				draw_string(font, Vector2(r.position.x+36, dy), "%s — %s" % [str(ssk["name"]), str(ssk["desc"])], HORIZONTAL_ALIGNMENT_LEFT, r.size.x-72, 17, Color(0.95,0.92,0.84))
				if _skill_unlocked(ssk):
					# Directly usable (Klein): USE NOW casts it at once;
					# equipping to a slot is optional customization.
					_btn(font, Rect2(r.position.x+36, dy+14, 190, 46), "▶ USE NOW", "skill_use_now", 18, tex.get("icon_"+str(ssk["id"])))
					draw_string(font, Vector2(r.position.x+242, dy+44), "or equip to slot:", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.92,0.88,0.74))
					for si in range(10):
						_btn(font, Rect2(r.position.x+400+si*56, dy+14, 50, 46), str((si+1)%10), "skill_equip_"+str(si), 18)
					_btn(font, Rect2(r.position.x+972, dy+14, 130, 46), "Unequip", "skill_unequip", 16)
				else:
					draw_string(font, Vector2(r.position.x+36, dy+44), "Drink the %s to gain this skill automatically." % _potion_name(int(ssk["seq"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.92,0.80,0.62))
		draw_string(font, r.position+Vector2(28,48), "SKILLS", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0,0.90,0.62))
		_btn(font, Rect2(r.position+Vector2(190,14), Vector2(300,46)), ("▶ " if skill_tab == "pathway" else "") + "Pathway · Lv %d" % _pathway_level(), "skill_tab_pathway", 18)
		_btn(font, Rect2(r.position+Vector2(506,14), Vector2(340,46)), ("▶ " if skill_tab == "jobs" else "") + "Job Skills · SP %d" % _job_sp_available(), "skill_tab_jobs", 18)
	elif menu == "shop":
		# Phase 13 scroll + Phase 15 BUY/SELL tabs, reputation prices.
		var sview := Rect2(r.position+Vector2(24,128), Vector2(r.size.x-48, r.size.y-152))
		if shop_tab == "sell":
			var sell_rows: Array = []
			var sinv2: Dictionary = d.get("inventory", {})
			for iid2 in sinv2.keys():
				if GameData.ITEMS.has(str(iid2)) and int((GameData.ITEMS[str(iid2)] as Dictionary).get("sell",0)) > 0:
					sell_rows.append(["item", str(iid2)])
			for wid2 in d.get("weapons_owned", []):
				if GameData.WEAPONS.has(str(wid2)) and int((GameData.WEAPONS[str(wid2)] as Dictionary).get("sell",0)) > 0:
					sell_rows.append(["weapon", str(wid2)])
			var sell_content := maxf(62.0, sell_rows.size() * 62.0)
			var sell_off := _scroll_begin("shop", sview, sell_content)
			var sell_y := sview.position.y - sell_off
			if sell_rows.is_empty():
				draw_string(font, Vector2(r.position.x+36, sell_y+36), "Nothing to sell. Loot corpses and clear contracts first.", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.90,0.87,0.76))
			for row2 in sell_rows:
				var srow := Rect2(r.position.x+36, sell_y, r.size.x-420, 52)
				var is_w: bool = row2[0] == "weapon"
				var sdata: Dictionary = GameData.WEAPONS[row2[1]] if is_w else GameData.ITEMS[row2[1]]
				var sprice2 := _sell_price(int(sdata.get("sell",0)))
				if srow.intersects(sview):
					_panel(srow)
					var stex: Texture2D = tex.get("weapon_"+str(row2[1])) if is_w else _item_icon(str(row2[1]))
					if stex != null: draw_texture_rect(stex, Rect2(srow.position+Vector2(8,8), Vector2(36,36)), false)
					var cnt_txt := "" if is_w else "  x%d" % int(sinv2.get(row2[1],0))
					var eq_txt := " (equipped — unequip to sell)" if is_w and str(d.get("weapon","")) == str(row2[1]) else ""
					draw_string(font, srow.position+Vector2(54,24), str(sdata["name"]) + cnt_txt + eq_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.94,0.91,0.82))
					draw_string(font, srow.position+Vector2(54,44), _fit_text(font, str(sdata.get("desc","")), srow.size.x-190, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78,0.76,0.70))
					draw_string(font, srow.position+Vector2(srow.size.x-90,33), "%d g" % sprice2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.55))
				_btn(font, Rect2(srow.position+Vector2(srow.size.x+16,4), Vector2(110,44)), "Sell", ("sell_weapon_" if is_w else "sell_item_") + str(row2[1]))
				sell_y += 62
			_scroll_end("shop", sview, sell_content, r, "y", 62.0)
		else:
			var scontent := (SHOP_ITEMS.size() + 1) * 62.0
			var soff := _scroll_begin("shop", sview, scontent)
			var sy := sview.position.y - soff
			for item in SHOP_ITEMS:
				var it: Dictionary = GameData.ITEMS[item]
				var row := Rect2(r.position.x+36, sy, r.size.x-420, 52)
				if row.intersects(sview):
					_panel(row)
					var sitex: Texture2D = _item_icon(str(item))
					if sitex != null:
						draw_texture_rect(sitex, Rect2(row.position+Vector2(8,8), Vector2(36,36)), false)
					draw_string(font, row.position+Vector2(54,24), str(it["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.94,0.91,0.82))
					draw_string(font, row.position+Vector2(54,44), _fit_text(font, str(it["desc"]), row.size.x-190, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78,0.76,0.70))
					draw_string(font, row.position+Vector2(row.size.x-90,33), "%d g" % _buy_price(int(it["buy"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.55))
				_btn(font, Rect2(row.position+Vector2(row.size.x+16,4), Vector2(110,44)), "Buy", "buy_"+item)
				sy += 62
			var brow := Rect2(r.position.x+36, sy, r.size.x-420, 52)
			if brow.intersects(sview):
				_panel(brow)
				var btex: Texture2D = tex.get("weapon_busur_pemburu")
				if btex != null:
					draw_texture_rect(btex, Rect2(brow.position+Vector2(8,8), Vector2(36,36)), false)
				var bow_owned: bool = (d.get("weapons_owned", []) as Array).has("busur_pemburu")
				draw_string(font, brow.position+Vector2(54,24), "Hunting Bow" + (" (owned)" if bow_owned else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.94,0.91,0.82))
				draw_string(font, brow.position+Vector2(54,44), "5 damage, range 5, 1 arrow per shot. Silent.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78,0.76,0.70))
				draw_string(font, brow.position+Vector2(brow.size.x-90,33), "%d g" % _buy_price(50), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0,0.88,0.55))
			_btn(font, Rect2(brow.position+Vector2(brow.size.x+16,4), Vector2(110,44)), "Buy", "buy_weapon_busur_pemburu")
			_scroll_end("shop", sview, scontent, r, "y", 62.0)
		draw_string(font, r.position+Vector2(28,48), "SHOP", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		draw_string(font, r.position+Vector2(170,48), "Gold %d · Tingen %s (%d)" % [int(d.get("gold",0)), _rep_rank(_rep_value("tingen")), _rep_value("tingen")], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0,0.88,0.55))
		_btn(font, Rect2(r.position+Vector2(28,62), Vector2(220,48)), ("▶ " if shop_tab == "buy" else "") + "BUY", "shop_tab_buy", 20)
		_btn(font, Rect2(r.position+Vector2(262,62), Vector2(220,48)), ("▶ " if shop_tab == "sell" else "") + "SELL your loot", "shop_tab_sell", 20)
		if float(scroll_maxes.get("shop", 0.0)) > 0.0:
			draw_string(font, r.position+Vector2(500,92), "▼ drag / wheel to scroll", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85,0.80,0.64))
	elif menu in ["inn", "campfire"]:
		var is_inn := menu == "inn"
		draw_string(font, r.position+Vector2(28,52), "THE INN — Tingen" if is_inn else "CAMPFIRE — Bandit Camp road", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0,0.90,0.62))
		var lines := [
			"Day %d · %02d:%02d · HP %d/%d · Spirituality %d/%d · Madness %d" % [day, clock_min/60, clock_min%60, int(d.get("hp",20)), int(d.get("max_hp",20)), int(d.get("sp",10)), int(d.get("max_sp",10)), _madness()],
			"Hunger %d%% · Thirst %d%% · Fatigue %d%% · %s" % [hunger, thirst, fatigue, _wound_text()],
			"",
			"Sleep until morning (8 gold): HP/SP full, wounds ease 1 level," if is_inn else "Rest 4 hours (free): heal 40% HP, +4 Spirituality, fatigue -55.",
			"bleeding stops, Madness -8, fatigue gone — you wake hungry." if is_inn else "By day the mind steadies (-3 Madness); by night the fog whispers (+5).",
			"Enemies return to their haunts while you rest. The world does not wait."]
		var ly2 := r.position.y + 110
		for ln in lines:
			draw_string(font, Vector2(r.position.x+36, ly2), ln, HORIZONTAL_ALIGNMENT_LEFT, r.size.x-72, 20, Color(0.94,0.91,0.82))
			ly2 += 36
		_btn(font, Rect2(r.position+Vector2(36, ly2+16), Vector2(360,58)), "Sleep until morning · 8g" if is_inn else "Rest 4 hours", "inn_sleep" if is_inn else "camp_rest", 21)
		if is_inn:
			_btn(font, Rect2(r.position+Vector2(420, ly2+16), Vector2(300,58)), "Hot meal · 5g (hunger gone)", "inn_meal", 20)
			_btn(font, Rect2(r.position+Vector2(744, ly2+16), Vector2(200,58)), "Not yet", "close", 21)
		else:
			_btn(font, Rect2(r.position+Vector2(420, ly2+16), Vector2(220,58)), "Not yet", "close", 21)
	elif menu == "loot":
		draw_string(font, r.position+Vector2(28,48), "LOOT — %s" % str(loot_ref.get("name","")), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0,0.90,0.62))
		var gx := r.position.x + 60; var gy := r.position.y + 110
		var cells := [["gold", "%d gold" % int(loot_ref.get("gold",0))]]
		if str(loot_ref.get("item","")) != "":
			var iid := str(loot_ref["item"])
			cells.append([iid, str((GameData.ITEMS[iid] as Dictionary)["name"]) if GameData.ITEMS.has(iid) else iid])
		for i in range(8):
			var cell := Rect2(gx + (i%4)*150, gy + (i/4)*110, 138, 98)
			_panel(cell)
			if i < cells.size():
				var litex: Texture2D = _item_icon(str(cells[i][0]))
				if litex != null:
					draw_texture_rect(litex, Rect2(cell.position+Vector2(10,10), Vector2(44,44)), false)
				draw_string(font, cell.position+Vector2(10,80), _fit_text(font, str(cells[i][1]), 118, 15), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94,0.91,0.82))
		_btn(font, Rect2(r.position+Vector2(60,360), Vector2(220,52)), "Take All", "loot_take", 20)
	_btn(font, Rect2(r.position+Vector2(r.size.x-118,14), Vector2(96,40)), "Close ✕", "close")

func _portrait(font: Font, r: Rect2, nm: String, col: Color) -> void:
	_panel(r, Color(0.16,0.14,0.18))
	draw_rect(Rect2(r.position+Vector2(6,6), Vector2(r.size.x-12, r.size.y-34)), Color(0.22,0.20,0.24))
	var ptex: Texture2D = tex.get("player") if nm == "Raka" else tex.get("npc_"+nm.to_lower())
	if ptex != null:
		var ph := r.size.y - 36
		draw_texture_rect(ptex, Rect2(r.position+Vector2((r.size.x-ph*0.667)/2, 4), Vector2(ph*0.667, ph)), false)
	else:
		draw_circle(r.get_center()+Vector2(0,-22), 30, Color(0.92,0.76,0.60))
		draw_rect(Rect2(r.position+Vector2(18,92), Vector2(r.size.x-36,48)), col)
	var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2, r.size.y-6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95,0.92,0.82))

func _hint_text() -> String:
	# First-5-minutes guidance (Klein standard): always one clear next
	# step in big text, no external instructions needed.
	var d := _data()
	if combat: return "Tap an enemy to attack - tap a tile to step. HEAL button (right) uses a bandage."
	if in_dungeon: return "Dungeon: rooms join through open archways. Beware spike traps (!) and the Guardian. Cracked wall = secret. Stairs/ladder = exit."
	if not _bleeding_parts().is_empty(): return "You are BLEEDING - tap HEAL (bandage) now, or rest at the Inn."
	if int(d.get("hp", 20)) <= maxi(4, int(d.get("max_hp", 20)) / 4): return "HP low! HEAL with a bandage, eat, or sleep at the Inn (tap the Inn house)."
	if str(d.get("weapon", "")) == "": return "Start: tap BAG (bottom-left), tap a weapon to equip it. Then take a contract."
	if _contract_id() == "": return "Tap the Contract Board (village centre) and take a contract. Gold marker guides you."
	if _quest_ready(): return "Quest done - follow the gold marker back to the Contract Board for your reward."
	if hunger >= 70: return "Hungry - eat Bread from BAG, or buy food at the Shop."
	if thirst >= 70: return "Thirsty - drink Purified Water from BAG, or buy it at the Shop."
	if fatigue >= 85: return "Exhausted - sleep at the Inn or rest at a campfire."
	if _madness() >= 50: return "Madness high - CALM button (sedative), sleep, or visit Lena/Bram."
	return "Follow the gold marker. Tap a building/person to walk there; tap ground to walk."

func _draw_hud(font: Font) -> void:
	# Clean Stoneshard HUD, BIG for phone: quest top-left, one clear
	# status chip top-center, last 3 log lines, bars + slots bottom.
	# No small unclear glyphs/labels (phase 9 cleanup).
	var hp := 20; var maxhp := 20; var sp := 10; var maxsp := 10
	var d := _data()
	if not d.is_empty():
		hp = int(d.get("hp", hp)); maxhp = int(d.get("max_hp", maxhp))
		sp = int(d.get("sp", sp)); maxsp = int(d.get("max_sp", maxsp))
	# Quest (big, one panel)
	_panel(Rect2(8,6,520,64), Color(0.07,0.06,0.09,0.92))
	draw_string(font, Vector2(20,34), "QUEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.88,0.58))
	draw_string(font, Vector2(20,60), _fit_text(font, _quest_text(), 478, 20), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.97,0.94,0.84))
	# Onboarding / next-step hint chip (big, plain, always visible)
	var guide := _hint_text()
	var hint_w := minf(760.0, font.get_string_size(guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 28.0)
	_panel(Rect2(8, size.y - 304, hint_w, 34), Color(0.07,0.06,0.09,0.88))
	draw_string(font, Vector2(20, size.y - 281), _fit_text(font, guide, hint_w - 24, 17), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.92,0.95,0.82))
	# Phase 10 (Klein): Sequence/pathway status is NOT on the top
	# interface anymore — it lives in the CHARACTER panel (BAG).
	# Gold + survival warnings are plain text bottom-right (below),
	# not a chip and not button-shaped.
	if banner_t > 0:
		var w := font.get_string_size(place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		draw_string(font, Vector2((size.x-w)/2, 130), place_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.96,0.93,0.84, minf(1.0,banner_t)))
	if combat:
		draw_rect(Rect2(2,2,size.x-4,size.y-4), Color(0.85,0.20,0.16,0.85), false, 4)
		var ct := "COMBAT — tap tile: 1 step · tap enemy: attack"
		var cw := font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(Vector2((size.x-cw)/2-16, 56), Vector2(cw+32,40)), Color(0.28,0.05,0.05,0.94))
		draw_string(font, Vector2((size.x-cw)/2, 84), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0,0.90,0.78))
	if combat_banner_t > 0:
		var bw2 := font.get_string_size("COMBAT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		draw_string(font, Vector2((size.x-bw2)/2, 190), "COMBAT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(1.0,0.35,0.28, minf(1.0,combat_banner_t)))
	# Log: last 3 lines, big
	var ly := size.y - 238
	_panel(Rect2(8, ly-26, 400, 82), Color(0.07,0.06,0.09,0.88))
	for line in log_lines.slice(maxi(0, log_lines.size()-3)):
		draw_string(font, Vector2(18,ly), _fit_text(font, str(line), 380, 18), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.96,0.94,0.88))
		ly += 25
	var fw := _hud_fw(); var fx := _hud_fx(); var fy := _hud_fy()
	_frame(Rect2(fx-14,fy-12,fw+28,136))
	var bw := (fw-12)/2
	_bar(font, Rect2(fx,fy,bw,30), hp, maxhp, Color(0.72,0.14,0.14), "HP")
	_bar(font, Rect2(fx+bw+12,fy,bw,30), sp, maxsp, Color(0.16,0.38,0.78), "SPIRITUALITY")
	var slot := 80.0; var gap := (fw - slot*10)/9
	for i in range(10):
		var r := Rect2(fx + i*(slot+gap), fy+44, slot, 76)
		var sidx := _slot_skill_index(i)
		_panel(r, Color(0.10,0.10,0.14))
		if sidx < 0:
			# Truly empty slot (Klein): hollow frame only — no lock,
			# no "empty" text, no number, no placeholder.
			continue
		draw_string(font, r.position+Vector2(5,72), str((i+1)%10), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0,0.90,0.60))
		var sk: Dictionary = SKILLS[sidx]
		var cd := int(cooldowns.get(str(sk["id"]), 0))
		var afford := int(d.get("sp", 10)) >= int(sk["sp"])
		if targeting == sidx:
			draw_rect(r, Color(0.16,0.13,0.10))
			draw_rect(r, Color(1.0,0.85,0.35), false, 3)
		var itex: Texture2D = tex.get("icon_"+str(sk["id"]))
		if itex != null:
			draw_texture_rect(itex, Rect2(r.position+Vector2(18,0), Vector2(44,44)), false,
				Color(0.45,0.45,0.45) if (cd > 0 or not afford) else Color.WHITE)
		var nm := str(sk["short"])
		var nw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, r.position+Vector2((slot-nw)/2, 54), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.97,0.94,0.84))
		var sp_txt := "%d SP" % int(sk["sp"])
		var spw := font.get_string_size(sp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, r.position+Vector2(slot-spw-5, 72), sp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
			Color(0.55,0.75,1.0) if afford else Color(1.0,0.45,0.40))
		if cd > 0:
			draw_rect(r, Color(0,0,0,0.55))
			var cds := str(cd)
			var cdw := font.get_string_size(cds, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
			draw_string(font, r.position+Vector2((slot-cdw)/2, 50), cds, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE)
	if targeting >= 0:
		var tsk: Dictionary = SKILLS[targeting]
		var hint := "%s — tap a target (range %d)" % [str(tsk["name"]), int(tsk["range"])]
		var hw2 := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(Vector2((size.x-hw2)/2-14, size.y-176), Vector2(hw2+28,40)), Color(0.05,0.05,0.08,0.94))
		draw_string(font, Vector2((size.x-hw2)/2, size.y-148), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0,0.90,0.60))
	# Plain status text bottom-right: NOT a button, no panel/box —
	# just readable text with shadow (Klein: "jika bukan tombol
	# jangan buat seperti tombol").
	var plain := "%d gold" % int(d.get("gold",0))
	if hunger >= 70: plain += "   ·   HUNGRY"
	if thirst >= 70: plain += "   ·   THIRSTY"
	if fatigue >= 85: plain += "   ·   TIRED"
	if not _bleeding_parts().is_empty(): plain += "   ·   BLEEDING!"
	elif _pain() > 0: plain += "   ·   PAIN %d" % _pain()
	if _madness() >= 50: plain += "   ·   MADNESS %d" % _madness()
	var pw := font.get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var ppos := Vector2(size.x-14-pw, size.y-182)
	draw_string(font, ppos+Vector2(2,2), plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0,0,0,0.85))
	draw_string(font, ppos, plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
		Color(1.0,0.55,0.45) if (hunger >= 70 or thirst >= 70 or fatigue >= 85 or not _bleeding_parts().is_empty() or _madness() >= 50) else Color(0.97,0.90,0.72))
	# Icon-only buttons like Stoneshard HUD (phase 12, Klein): bag /
	# journal / skills left, heal / calm / title right. No text labels;
	# HEAL/CALM keep a small xN count badge; tap flashes the name
	# briefly above the frame so icons stay understandable.
	var uicons := ["bag","book","skill","heal","calm","title"]
	var uids := ["inventory","journal","skilltree","bandage","sedative","title"]
	var uidx := 0
	for sx in [fx-96, fx+fw+24]:
		for i in range(3):
			var r := Rect2(sx, fy+2+i*46, 72, 42)
			var uid: String = uids[uidx]
			var usable := true
			var badge := ""
			if uid == "bandage":
				badge = "x%d" % _item_count("bandage")
				usable = _item_count("bandage") > 0 and (int(d.get("hp",0)) < int(d.get("max_hp",20)) or not _bleeding_parts().is_empty() or _pain() > 0)
			elif uid == "sedative":
				badge = "x%d" % _item_count("sedative")
				usable = _item_count("sedative") > 0 and int(d.get("madness",0)) > 0
			var flashed := utility_flash == uid and utility_flash_t > 0.0
			draw_rect(r.grow(2), Color(0,0,0,0.45))
			_panel(r, Color(0.42,0.34,0.16,0.98) if flashed else (Color(0.17,0.14,0.20,0.98) if usable else Color(0.10,0.09,0.11,0.92)))
			var itex2: Texture2D = tex.get("ui_"+str(uicons[uidx]))
			if itex2 != null:
				draw_texture_rect(itex2, Rect2(r.position+Vector2(16,1), Vector2(40,40)), false,
					Color.WHITE if (usable or flashed) else Color(0.42,0.42,0.42))
			if usable or flashed:
				draw_rect(Rect2(r.position+Vector2(2,2), Vector2(r.size.x-4, r.size.y/2-2)), Color(1,1,1,0.09))
			draw_rect(r, Color(1.0,0.90,0.45) if flashed else (GOLD if usable else Color(0.45,0.40,0.30,0.8)), false, 3 if flashed else 2)
			if badge != "":
				var bw3 := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				var bpos := r.position+Vector2(72-bw3-4, 38)
				draw_string(font, bpos+Vector2(1,1), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0,0,0,0.9))
				draw_string(font, bpos, badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
					Color(0.97,0.93,0.80) if usable or flashed else Color(0.55,0.52,0.48))
			uidx += 1
	if utility_label_t > 0 and utility_label != "":
		var lw := font.get_string_size(utility_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_rect(Rect2(Vector2((size.x-lw)/2-14, fy-58), Vector2(lw+28,36)), Color(0.05,0.05,0.08,0.94))
		draw_string(font, Vector2((size.x-lw)/2, fy-33), utility_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0,0.90,0.60))

func _bar(font: Font, r: Rect2, v: int, mx: int, col: Color, label: String = "") -> void:
	draw_rect(r, Color(0.10,0.05,0.05))
	var f := clampf(float(v)/float(maxi(mx,1)), 0.0, 1.0)
	var fw2 := r.size.x * f
	draw_rect(Rect2(r.position, Vector2(fw2, r.size.y)), col)
	draw_rect(Rect2(r.position, Vector2(fw2, r.size.y*0.45)), Color(1,1,1,0.22)) # gloss
	draw_rect(Rect2(r.position+Vector2(0,r.size.y-5), Vector2(fw2,5)), Color(0,0,0,0.30))
	var seg := r.position.x + 24
	while seg < r.position.x + r.size.x - 4: # segment ticks
		draw_rect(Rect2(seg, r.position.y+2, 1.5, r.size.y-4), Color(0,0,0,0.35))
		seg += 24
	draw_rect(r, GOLD, false, 2)
	_diamond(r.position+Vector2(0, r.size.y/2), 6, GOLD)
	_diamond(r.position+Vector2(r.size.x, r.size.y/2), 6, GOLD)
	var s := "%s  %d/%d" % [label, v, mx]
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(font, r.position+Vector2((r.size.x-w)/2,22), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
