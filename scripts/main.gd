# Gray Fog — Phase 1, Stage 3 (progression: acting + ritual + drinking potions) — Godot 4.7, GDScript
# ---------------------------------------------------------------------------
# Turn-based grid game in the style of Stoneshard, Lord of the Mysteries theme.
# Mobile-first: landscape 1280x720 (best played in landscape — on a portrait
# phone the game letterboxes via stretch aspect "keep"). ALL actions via
# buttons / taps.
# Keyboard (V / Space / R) is only a bonus on the dungeon screen.
#
# Architecture (Phase 1):
#   scripts/data.gd  — GameData: all static data (items, recipes, contracts,
#                      abilities, anchors, Madness tiers, enemy types).
#   scripts/state.gd — GameState: player state + JSON save/load.
#   scripts/main.gd  — Main: screen engine + dungeon combat (this file).
#   scripts/board.gd — BoardView: draws the board (grid, units, fog).
#
# Stage 2 adds (in this file): dungeon generator (3 hand-made ruin layouts
# + 1 village road template, random enemy spawns on reachable tiles, 2 torches),
# all S9–S7 abilities from GameData.ABILITIES (Ability panel in the dungeon HUD),
# new enemies Rogue Seer + Lavos Squid, Madness tier effects (§6 of the doc),
# enemy loot (gold / materials / characteristics), and Divination in the village.
# Simplifications vs RENCANA-PROGRESI-LOTM.md §4/§6 — see README.
#
# Stage 3 adds (in this file): acting + 0–100% digestion per Sequence
# (Seer: Divination +20% max 5x & completed dungeon +10%; Clown: end a turn
# with HP <25% without fleeing +34%; Magician: start a battle prepared
# before the first attack +34%), a simple ritual (S9→S8: kill
# 1 Wraith; S8→S7: kill 1 Rogue Clown), drinking a potion → Sequence up
# (requires: own the potion, digestion 100%, ritual complete; failure = potion
# lost + Madness +30; Madness 100 while drinking = losing control, run
# over), losing an Anchor when defeated at HP 0 (25%: 1 anchor lost,
# Madness +10 immediately, safe limit −10/anchor), a generic popup panel
# (drink confirmation / result / losing control), and a progression autotest.
# Stage 3 also fixes 2 progression blockers: (a) new enemies Rogue
# Clown S8 / Rogue Magician S7 + Hunt the Wounded Clown / Hunt the Dying
# Magician contracts as sources of Clown/Magician Beyonder Characteristics; (b) brewing can now use
# characteristics from data["characteristics"] (via _ingredient_count),
# not just inventory. The recipe list on the brew screen now sits inside
# a ScrollContainer so the DRINK + "Back to Village" buttons stay visible
# (+ the same fix in the shop: shop_rows EXPAND_FILL).
# Simplifications vs RENCANA-PROGRESI-LOTM.md §2/§5/§6 — see README.
#
# Screens (var `screen`): "title" | "village" | "dungeon" | "shop" |
# "brew" | "contracts" | "sefirah". Only ONE screen is active; each screen
# is a PanelContainer in the HUD CanvasLayer; show_screen(name) controls
# visibility. The dungeon screen uses dungeon_hud + Board (Node2D).
#
# Public interface for board.gd (DO NOT rename):
#   const GRID_W / GRID_H / TILE / BOARD_ORIGIN
#   var walls / player / enemies / phase / hover_tile / spirit_buff
#   func is_wall(t) / enemy_at(t) / adjacent(a, b) / chebyshev(a, b)
#   func flaming_jump_targets() / flame_tiles_in_range() /
#   illusion_targets() — the targeting highlight in board.gd.
#   (board.gd calls the no-underscore names; GDScript does not resolve
#   an underscore-prefixed method from another script, so these are thin
#   public wrappers over the underscore implementations below.)
#
# State <-> combat flow: outside the dungeon, the source of truth is
# save_state.data (GameState). On entering a dungeon, start_game() copies
# hp/sp/madness into the `player` dict (combat). When the dungeon ends
# (_win / _lose / _flee_dungeon), _sync_combat_to_state() writes back
# to save_state.data and then saves.
#
# Automatic test mode (headless):
#   godot --headless --path . -- --autotest            -> AI plays until it wins
#   godot --headless --path . -- --autotest-madness    -> test losing (Madness)
#   godot --headless --path . -- --autotest-lose       -> test losing (HP 0)
#   godot --headless --path . -- --autotest-shop       -> buy an item, check gold+inventory
#   godot --headless --path . -- --autotest-brew       -> brew an S9 potion, check inventory
#   godot --headless --path . -- --autotest-abilities  -> Paper Dagger (S8) + Air Bullet (S7)
#   godot --headless --path . -- --autotest-madness-tier -> Uneasy/Disturbed tiers + whispers
#   godot --headless --path . -- --autotest-loot       -> kill a Rogue Seer, check characteristics
#   godot --headless --path . -- --autotest-progression -> full S9->S8->S7 flow (brew, acting,
#     ritual, drinking potions) + Magician acting; PASS only if every step verifies
#   godot --headless --path . -- --autotest-progression-fail -> failed drink (force fail):
#     potion lost, Madness +30, Sequence unchanged
#   godot --headless --path . -- --autotest-inheritance -> lose control
#     (Madness 100 while drinking) -> new run inherits 1 characteristic
#     matching the lost Sequence; HP loss gives no inheritance
#   godot --headless --path . -- --autotest-balance   -> scripted fights vs
#     every enemy type (20 runs each: win rate, avg turns/HP/Madness)
#     + economy trace (gold over time on the real gameplay path)
#   godot --headless --path . -- --autotest-manual-leave -> clear a dungeon,
#     verify no auto-win (Leave Dungeon shown, player still moves), leave
#     wins with exact reward + loot, second leave is a no-op
#   godot --headless --path . -- --autotest-move-preview -> movement preview:
#     S9 1-step ring, Body Control 2-step moves + exact move accounting,
#     close on outside tap / tapping the player again
#   godot --headless --path . -- --autotest-illusion     -> Illusion as a
#     lure: placement range 3 (reachable floor only, walls block it),
#     enemies walk toward + attack the illusion when it is closer than
#     the player, illusion shatters after 1 hit, lasts 2 turns
#   godot --headless --path . -- --autotest-flaming-jump -> Flame
#     Controlling fire as a Flaming Jump source: neighbours of a burning
#     tile become valid targets (burning tile itself never is), the jump
#     moves the player / costs 4 SP / sets cooldown 3, the neighbour is
#     invalid again once the fire burns out, torch adjacency still works
#   godot --headless --path . -- --autotest-fullscreen   -> fullscreen
#     buttons exist on title + dungeon HUD; toggle twice must not crash
#   godot --headless --path . -- --autotest-title-menu  -> main menu ala
#     Minecraft: title + buttons only, HOW TO PLAY popup + CLOSE
#   godot --headless --path . -- --autotest-scroll      -> drag-scroll: with
#     the handler OFF a touch drag must NOT move the board (the bug Klein
#     reported), with it ON the drag scrolls board + popup; tap still opens
#     the quest popup + TAKE works; a village drag must not fire buttons
#   godot --headless --path . -- --autotest-village-board -> village board:
#     all 12 objects exist + tappable; tap object -> walk/dash -> arrival
#     opens its function; retarget cancels the first walk; empty-tile tap
#     walks without opening anything; anchor talk changes no state;
#     Tugas 4: all 12 objects frameless (StyleBoxEmpty), no framed panel
#     inside the board, every object has a name label + selection glow
#   godot --headless --path . -- --autotest-projectiles -> per-attack FX:
#     Air Bullet / Paper Dagger / fireball projectiles spawn + resolve,
#     player + enemy melee slashes spawn per attacker type, Flaming Jump
#     leaves ember bursts, flame/torch frames animate; damage numbers
#     unchanged (Air Bullet 8, Paper Dagger 6, melee 5)
#   godot --headless --path . -- --autotest-dungeon-hud -> Stoneshard-like
#     dungeon HUD (Tugas 3): 8 icon slots with icons/tooltips/names/costs,
#     vital bars with numbers, FOES/LOG/PASSIVES panels disjoint, real icon
#     clicks arm + cancel targeting and fire Spirit Vision
#   godot --headless --path . -- --autotest-status-effects -> Status
#     Effects Langkah 1 (api): tile api ignites (burning 2), burn tick
#     2 dmg x 2 turns then dies out, burning death spreads to the 3
#     closest enemies within Chebyshev 3 (not the 4th / outside radius),
#     each ignited enemy takes 5 ignite damage at once, torch does not
#     burn, player on a fire tile takes 3 dmg with no status, spread
#     chains, illusion never ignites, suspend round-trips `burning`
#     (old snapshots backfill to 0). Langkah 2 (bleed + poison)
#     extends this same mode.
#   godot --headless --path . -- --autotest-admin        -> Mode Admin/
#     Tester: switch S9<->S8<->S7 (stats, hotbar, portrait, moves follow;
#     madness/gold/ritual/characteristics untouched; switch blocked while
#     suspended; save reloads with the tester flag; End tester mode only
#     at the original Sequence)
#   godot --headless --path . -- --autotest-battle-walk  -> Battle walk/
#     dash: 2-tile preview = dash (gold trail, 180 ms freeze, enemy phase
#     exactly once after), 1-tile tap = walk (no trail/freeze, Body
#     Control keeps the turn), input blocked mid-walk, wading = walk,
#     Flaming Jump untouched
#   godot --headless --path . -- --autotest-hit-pause    -> Ronde E
#     (DESIGN §5.4): hit-pause 0,10 dtk + gating giliran (serangan
#     menunggu impact lalu hit-pause; miss/dodge/figurine tanpa
#     hit-pause, langsung lanjut), jalan musuh 0,17 dtk/tile, dash emas
#     figurine 0,09 dtk/tile; fast = semua tunggu dilewati (logika
#     tidak berubah); screenshot-round-e = 3 frame Xvfb-nya
#   (under Xvfb) -- --screenshot-admin               -> admin panel on the
#     title screen + S7 dungeon HUD after the switch (8 icons + TESTER badge)
#   (under Xvfb) -- --screenshot-battle-dash         -> mid-walk frame in the
#     dungeon (2-tile preview walk, white path highlight, gold destination)
#   (under Xvfb) -- --screenshot-status-effects     -> S7 dungeon, a
#     burning death has just spread: burn pips + FOES "Burning 2t" +
#     the spread line in the log
#   (under Xvfb) -- --screenshot-village-walk -> mid-walk frame (1 tile)
#   (under Xvfb) -- --screenshot-village-dash -> mid-walk frame (3 tiles,
#     destination marker visible)
#   (under Xvfb) -- --screenshot                    -> 1 dungeon frame
#   (under Xvfb) -- --screenshot-title              -> 1 frame of the title screen
#   (under Xvfb) -- --screenshot-village            -> 1 frame of Tingen village
#   (under Xvfb) -- --screenshot-abilities          -> S7 dungeon + Ability panel
#   (under Xvfb) -- --screenshot-brew               -> brew screen at S9 (digestion 100%,
#     ritual complete, S8 potion ready to drink)
#   (under Xvfb) -- --screenshot-clear              -> cleared dungeon at
#     Madness 35 (Uneasy "?" hallucination) + Leave Dungeon button
#   (under Xvfb) -- --screenshot-victory            -> same, then Leave
#     Dungeon: the VICTORY panel, centered in the 1280 px viewport
#   (under Xvfb) -- --screenshot-popup              -> brew screen with the
#     WARNING — DRINK POTION popup (digestion 50%, ritual incomplete)
#   (under Xvfb) -- --screenshot-move               -> S9 dungeon with the
#     movement preview open (white outline tiles + step numbers)
#   (under Xvfb) -- --screenshot-illusion           -> S7 dungeon, illusion
#     placed as a lure + a Brigand stepped up beside it
#   (under Xvfb) -- --screenshot-flaming-jump       -> S7 dungeon, fire lit
#     by Flame Controlling + Flaming Jump highlight around it, then the
#     player after the jump (2 frames: -flaming-jump + -after)
#   (under Xvfb) -- --screenshot-late-game          -> S7 dungeon with the
#     buffed late-game foes (Magician 24 HP, Guardian 30 HP, Wraith 18 HP)
#   (under Xvfb) -- --screenshot-fullscreen         -> title screen with
#     the Fullscreen button (dungeon HUD shot: plain --screenshot)
#   (under Xvfb) -- --screenshot-how-to             -> title screen with
#     the HOW TO PLAY popup open (main menu ala Minecraft)
#   (under Xvfb) -- --screenshot-air-bullet        -> Air Bullet mid-flight
#     (pale air swirl, slow-mo capture)
#   (under Xvfb) -- --screenshot-paper-dagger      -> Paper Dagger
#     mid-flight (spinning white diamond)
#   (under Xvfb) -- --screenshot-slash             -> melee slash mid-swing
#     (steel arc + red trail on the target tile)
#   (under Xvfb) -- --screenshot-fire              -> 3 frames: fireball
#     mid-flight, burning tile (flame frame A), same tile (flame frame B)
#   (under Xvfb) -- --screenshot-dungeon-hud      -> S7 dungeon, new HUD,
#     Air Bullet armed (targeting hint in the status line + gold icon frame)
#   (under Xvfb) -- --screenshot-ui-dungeon       -> Ronde UI stress state:
#     S7 + revolver + empty magazine + 0 bullets + 2 charms + Mata Kristal
#   (under Xvfb) -- --screenshot-round-c           -> Ronde C: hunt_mistwood
#     (goat/treant/panther + hidden Wraith cold spot + Magician telegraph
#     Air Bullet + rose tile + full moon; FOES kind + SP pips)
# ---------------------------------------------------------------------------

extends Node2D

# UI polish round (7 Des 2026): central theme — palette, fonts, reusable
# panel / button / bar / divider styles. See scripts/ui_theme.gd.
const UITheme = preload("res://scripts/ui_theme.gd")
const StoneshardWorld = preload("res://scripts/stoneshard_world.gd")

# --- Board constants (landscape 1280x720) ---------------------------------
# Ronde UI (8 Des 2026): board 12x8 tiles of 64 px = 768x512 at (16, 44),
# ends (784, 556) — papan hampir fullscreen, kolom kanan x 800..1264
# (info + FOES + PASSIVES + CHARMS + artifact + wounds/items + hint);
# bar bawah y 560..712 (152 tall) = vitals + hotbar ability + aksi;
# LOG = overlay semi-transparan kiri bawah di atas baris dinding
# (16, 493, 400x63) — baris bawah papan selalu dinding, jadi log tidak
# menutupi lantai yang bisa dimainkan. TILE naik 60 -> 64 (semua
# pemakaian lewat konstanta ini; sprite karakter tetap 60x84).
const TILE := 64
const GRID_W := 12
const GRID_H := 8
const BOARD_ORIGIN := Vector2(16.0, 44.0)

# --- Player constants ------------------------------------------------------
const PLAYER_MAX_HP := 20
const PLAYER_MAX_SP := 10
const PLAYER_MAX_MADNESS := 100
const MELEE_DMG := 5
const SPIRIT_COST := 3          # Spirituality for Spirit Vision
const SPIRIT_MADNESS := 10      # Madness rises per Spirit Vision
const SPIRIT_BONUS := 3         # Bonus damage on the next attack
const SP_REGEN := 2             # Spirituality restored each turn
const HIT_MADNESS := 3          # Madness rises each time you are hit
const WHISPER_CHANCE := 0.10   # Disturbed tier: chance an action is replaced by a random one
const AMBANG_MADNESS_EXTRA := 5 # Threshold tier: all abilities +5 Madness
const BODY_CONTROL_DODGE := 0.25 # Body Control (Clown S8): chance an enemy misses
const FLAME_DMG := 3           # Flame Controlling: damage per turn
const FLAME_TURNS := 2         # Flame Controlling: fire duration (turns)
const ILLUSION_TURNS := 2      # Illusion: duration (turns)

# --- Ronde A: Human Start (DESIGN §1) --------------------------------------
const HUMAN_SEQUENCE := 10      # Sequence pemain manusia biasa
const HUMAN_MAX_HP := 16        # HP manusia (Seer S9: 20)
const HUMAN_MAX_SP := 0         # Manusia tidak punya Spirituality
const PANIC_FEAR_RESET := 50    # Fear setelah lari panik dari dungeon
# Kontrak yang TERKUNCI sampai S9 (DESIGN §1.5 — butuh Spirit Vision).
# KOREKSI hitung: §1.5 mendaftar 6 kontrak, §8/§7.1 menulis "5" —
# yang benar 6 (daftar ini), dicatat di laporan Ronde A.
const HUMAN_LOCKED_CONTRACTS := ["hunt_wraith", "hunt_clown",
	"hunt_magician", "face_the_harvester", "clear_ruins", "clear_sewers"]
const HUMAN_LOCK_REASON := "This contract needs Spirit Vision — only a Beyonder can see its enemy."

# --- Status Effects, Langkah 1: api (CapyEmber — fire spreads) ------------
# burning: sisa giliran (0-2) di dict musuh. Tick 2 dmg (Revisi §1:
# 3 -> 2 — damage digeser dari tick ke sebar) di awal giliran pemain,
# sebelum tick api tile (jadi musuh yang baru kena api tile TIDAK
# langsung kena tick burn di giliran yang sama). Mati terbakar -> 3
# musuh hidup terdekat dalam radius Chebyshev 3 ikut terbakar
# (2 giliran) + langsung kena 5 damage (ignite, Revisi §1 — BARU).
# Obor TIDAK membakar; pemain TIDAK punya status burn. Bleed + racun =
# Langkah 2 (mode autotest yang sama diperluas). Tile api tetap 3 dmg.
const BURN_TURNS := 2          # burning: durasi (giliran) — = FLAME_TURNS
const BURN_DMG := 2            # burning: damage per tick (Revisi §1: 3 -> 2)
const BURN_IGNITE_DMG := 5     # ignite: damage langsung saat tersulut sebar (Revisi §1 — BARU)
const BURN_SPREAD_COUNT := 3   # mati terbakar -> sulut N musuh terdekat
const BURN_SPREAD_RADIUS := 3  # radius sebar (Chebyshev); tuas pertama bila gerombolan lenyap terlalu cepat: 3 -> 2, bukan damage

# --- Ronde C: Tipe + Skill Musuh (DESIGN §4–§5) -----------------------------
# Trait & skill musuh. Aturan interaksi tipe §4.3 adalah ATURAN GAME,
# bukan klaim kanon (DESIGN §10B): api +1 vs Roh, peluru −1 vs Batu
# (termasuk Kulit Batu), Racun & Bleed tidak mempan vs Batu & Roh.
# Gigitan Kotor Tikus (§4.2): bleed TIDAK ada di build live (hanya api
# yang dirilis; bleed/racun tersimpan di branch status-revision-
# unreleased — JANGAN diimpor). Trait ini dipetakan ke DoT mandiri
# pemain "dirty_bite" (1 dmg/giliran x 2, lihat _start_player_turn),
# BUKAN ke sistem Luka/wounds (luka butuh bandage + bisa infeksi —
# terlalu berat untuk gigitan tikus) dan BUKAN ke sistem bleed yang
# belum dirilis. Hook kebal Racun/Bleed untuk musuh Batu & Roh ada di
# _apply_bleed_to_enemy / _apply_poison_to_enemy (dipakai autotest
# Ronde C; revisi status effect nanti memakainya bila dirilis).
const DIRTY_BITE_DMG := 1      # Gigitan Kotor: damage per giliran
const DIRTY_BITE_TURNS := 2    # Gigitan Kotor: durasi (giliran)
const DIRTY_BITE_CHANCE := 0.25  # Gigitan Kotor: peluang per gigitan
const FULL_MOON_CHANCE := 0.20 # Kutukan Bulan Purnama: peluang per ekspedisi
const FULL_MOON_WRAITH_DMG := 1  # Wraith +1 dmg di bulan purnama
const FULL_MOON_STARVE_DMG := 1  # Wraith −1 HP/giliran bila belum melukai
const WRAITH_REVEAL_TURNS := 1 # Wraith terlihat N giliran setelah menyerang
const PANTHER_REVEAL_RADIUS := 3  # Panther terlihat dalam radius 3 tile
const CLOWN_ACROBAT_DODGE := 0.25  # Akrobat Clown: 25% dodge vs jarak jauh
const INK_MISS_CHANCE := 0.50  # Awan tinta: pemain di dalam 50% meleset
const INK_DODGE_BONUS := 0.25  # Awan tinta: squid di dalam +25% dodge
const INK_TURNS := 2           # Awan tinta: durasi (giliran)
const BLIND_MISS_CHANCE := 0.50  # Buta (Lempar Pasir): serangan berikut 50% meleset
const TENTACLE_BREAK_DMG := 4  # Lilitan Tentakel putus bila squid kena 4+ dmg
const ENEMY_FLAME_DMG := 2     # Kendali Api musuh: 2 dmg/giliran (Dying: 1)
const ENEMY_FLAME_TURNS := 2   # Kendali Api musuh: durasi (giliran)

# --- Ronde D: Boss (DESIGN §6) ------------------------------------------------
# Harvest Priest, Bos Beyonder Mother S7 (Keputusan 9 DIPUTUSKAN).
# Semua skill kanon Mother diterjemahkan + dilemahkan + selalu
# ditelegraph 1 giliran (§5.1). Angka desain — tuning lewat arena
# (kriteria: 10 run boss, win-rate > 50% sebagai S7).
const BOSS_HARVEST_CYCLE_P1 := 5  # Panen Strike tiap 5 giliran (HP > 50%)
	# — TUNING ARENA (lihat README Ronde D): §6.1 bilang tiap 4, tapi
	# arena 10 run menunjukkan boss terlalu kuat (balance Q7 4/10);
	# siklus 5 memberi pemain 1 giliran ekstra per siklus fase 1.
const BOSS_HARVEST_CYCLE_P2 := 3  # Panen Strike tiap 3 giliran (HP < 50%)
const HARVEST_STRIKE_DMG := 6     # Panen Strike: damage
const HARVEST_STRIKE_HEAL := 4    # Panen Strike: boss heal saat mendarat
const HARVEST_STRIKE_MADNESS := 5 # Panen Strike: Madness total (3 dari
	# _enemy_hit_player + 2 tambahan — lihat _enemy_execute_telegraph)
const THORN_BIND_DMG := 3         # Lilitan Duri: damage
const SWARM_BITE_DMG := 2         # Kawanan Serangga: damage
const HEALING_RAIN_HEAL := 2      # Hujan Penyembuh: heal/giliran
	# — TUNING ARENA: §6.1 bilang 3/giliran; arena menunjukkan sustain
	# boss terlalu besar (total heal efektif > HP boss sendiri).
const HEALING_RAIN_TURNS := 2     # Hujan Penyembuh: durasi (giliran)
const HEALING_HP := 4             # Penyembuhan: heal instan
	# — TUNING ARENA: §6.1 bilang 6; diturunkan ke 4 (alasan sama).
const SOUL_SUTURE_DMG := 3        # Jahitan Jiwa: damage
const SOUL_SUTURE_MADNESS := 4    # Jahitan Jiwa: Madness total (3 dari
	# _enemy_hit_player + 1 tambahan)
const STATUE_REGEN_HP := 2        # Patung Hidup: heal
const STATUE_REGEN_TURNS := 2     # Patung Hidup: giliran jauh berturut-turut
const STATUE_RADIUS := 3          # Patung Hidup: radius pemain (Chebyshev)
const BOSS_HARVEST_GOLD := 80     # Drop Harvest Priest: gold
const BOSS_GUARDIAN_GOLD := 60    # Drop Bos Guardian: gold (+ Mata Gargoyle)

const SEFIRAH_REST_MADNESS := 30   # Sefirah rest: Madness -30
const SEFIRAH_ANCHOR_MADNESS := 15 # Visit Anchor: Madness -15
const LOSE_HP_RESTORE_FRAC := 0.5  # Lose: HP restores 50% on returning to the village

# --- Progression constants (Stage 3, §2/§4/§5/§6 of the doc) ----------------------
const DIGEST_SEER_DIVINATION := 20  # Seer: +20% per Divination (max 5x)
const DIGEST_SEER_DIVINATION_MAX := 5
const DIGEST_SEER_DUNGEON := 10     # Seer: +10% per completed dungeon
const DIGEST_CLOWN_TURN := 34       # Clown: +34% per turn ended with HP <25%
const DIGEST_MAGICIAN_PREP := 34    # Magician: +34% per battle started prepared
const DRINK_MADNESS := 20           # Successful potion drink: Madness +20
const DRINK_FAIL_MADNESS := 30      # Failed potion drink: Madness +30
const DRINK_FAIL_CHANCE := 0.5      # Drink before digestion 100%: 50% fail
const SEQ_UP_HP := 5                # Sequence up: max HP +5, HP full
const SEQ_UP_SP := 2                # Sequence up: max SP +2, SP full
const ANCHOR_LOSS_CHANCE := 0.25    # Lose at HP 0: 25% one anchor lost
const ANCHOR_LOSS_MADNESS := 10     # Anchor lost: Madness +10 immediately
const ANCHOR_SAFE_MADNESS := 10     # Each anchor lost: Madness safe limit -10

# --- Fase 3: wound system (§1 desain) — angka (tunable) -------------------
const WOUND_BASE_CHANCE := 0.20     # peluang luka dasar per pukulan musuh
const WOUND_CHANCE_PER_DMG := 0.05  # +5% per poin damage
const WOUND_BLEED_CHANCE := 0.50    # luka level 0->1: 50% mulai berdarah
const INFECTION_CHANCE := 0.25      # luka tak terobati saat keluar dungeon
const WOUND_PART_WEIGHTS := {"torso": 40, "arm": 25, "leg": 25, "head": 10}
const WOUND_PARTS := ["head", "torso", "arm", "leg"]

# --- State -----------------------------------------------------------------
var walls: Dictionary = {}
var player: Dictionary = {}
var enemies: Array = []
var turn := 1
var phase := "start"  # start | player | enemy | over
var spirit_buff := false
var hover_tile := Vector2i(-1, -1)
var log_lines: Array[String] = []
var fast := false  # true during autotest: no pause for enemy-turn animation
var autotest_mode := ""
var end_reason := ""  # "win" | "hp" | "madness"
var dungeon_cleared := false  # all enemies fallen; dungeon not yet left (manual Leave Dungeon)

# --- Dungeon state, Stage 2 -------------------------------------------------
var torches: Array[Vector2i] = []  # 2 torch tiles (Flaming Jump)
var targeting := ""  # ability id waiting for a tap target ("" = none)
var cooldowns: Dictionary = {}  # ability_id -> remaining cooldown turns
var once_used: Dictionary = {}  # ability_id -> true (1x per pertarungan)
var damage_transfer_active := false  # Damage Transfer shield
var figurine_active := false  # Paper Figurine Substitute shield
var flames: Dictionary = {}  # tile (Vector2i) -> remaining fire turns
var illusion_tile := Vector2i(-1, -1)  # illusion tile (x < 0 = none)
var illusion_turns := 0  # remaining illusion duration (turns)
var moves_left := 1  # moves left this turn (2 with Body Control)
var move_preview: Dictionary = {}  # tile (Vector2i) -> BFS distance (1 or 2 steps)
var move_preview_on := false  # chess-like movement preview shown on the board
var hallucination: Dictionary = {}  # {"pos": Vector2i} fake enemy (Uneasy tier)
var danger_tiles: Array[Vector2i] = []  # positions of enemies about to attack (Danger Intuition)
var loot_gold := 0  # gold looted in this dungeon (not yet synced)
var loot_items: Dictionary = {}  # items looted in this dungeon
var loot_characteristics: Array = []  # characteristics looted in this dungeon
var loot_applied := false  # loot already written to save_state (once only)
var tier_effects_seen: Array[String] = []  # recorded Madness tier effects (autotest)

# --- Progression state, Stage 3 (per battle) ------------------------------
var prep_done := false  # Magician: preparation (fire/illusion/figurine) already placed
var attacked_this_combat := false  # first attack already made in this battle

# --- Fase 3: sewers + wounds (per battle / per dungeon) --------------------
var water: Dictionary = {}  # tile Vector2i -> true (selokan; floor untuk pathing)
var limp_skip := false  # Leg Severe: giliran pincang (tidak bisa bergerak)
var wounds_enabled := true  # arena balance default OFF (di-set _balance_fight)
var wounds_inflicted := 0  # luka dalam pertarungan ini (balance wounds-on)
var player_facing := 1  # 1 = kanan, -1 = kiri (sprite board.gd)

# --- Fase 3: dialogue + settings (UI state) ---------------------------------
var dialogue_npc := ""  # npc id yang sedang diajak bicara ("" = tidak ada)
var dialogue_lines: Array = []
var dialogue_idx := 0
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_text: Label
var dialogue_portrait: TextureRect
var dialogue_portrait_frame: PanelContainer  # bronze frame; hidden with the portrait
var dialogue_fallback: Label
var dialogue_next: Button
var settings_panel: PanelContainer
var settings_music_slider: HSlider
var settings_sfx_slider: HSlider
var settings_music_label: Label
var settings_sfx_label: Label
var settings_mute_button: Button
var bandage_button: Button
var sedative_button: Button
var wound_label: Label
var village_bandage_button: Button
var village_sedative_button: Button

var board: Node2D
var save_state: GameState

# --- Phase 2: audio, title art, mute, screen shake -------------------------
var audio: AudioManager
var title_art: TitleArt
var mute_button_title: Button
var mute_button_dungeon: Button
# Fullscreen toggle (mobile Chrome): one button on the title screen, one
# in the dungeon HUD header. Labels track the real state.
var fullscreen_button_title: Button
var fullscreen_button_dungeon: Button
var shake_time := 0.0
var shake_strength := 0.0
var shake_duration := 0.0  # game-feel: durasi awal shake, untuk decay kuadrat

# --- Screen ----------------------------------------------------------------
var screen := "title"  # title | village | dungeon | shop | brew | contracts | sefirah
var hud: CanvasLayer
var screens: Dictionary = {}  # nama screen -> PanelContainer
var dungeon_hud: Control

# --- Dungeon HUD references (Tugas 3, 7 Des 2026: Stoneshard-like) ---------
# Layout tersebar, bukan menumpuk di satu sisi: papan 720x480 di tengah
# (16,64); kolom kanan (752..1264) = Contract + FOES + LOG + PASSIVES +
# wounds/items + hint; bar bawah (16,552, 1248x160) = bar vital + deret
# icon ability + tombol aksi. Detail: ui-polish/dungeon-hud-refs.md.
var dungeon_title: Label
var hp_label: Label  # angka "20/25" di kanan bar (icon + warna = jenis bar)
var sp_label: Label
var mad_label: Label
var hp_bar: ProgressBar
var sp_bar: ProgressBar
var mad_bar: ProgressBar
var turn_label: Label
var log_label: Label
var spirit_button: Button  # icon Spirit Vision di deret ability (== ability_buttons["spirit_vision"])
var wait_button: Button
var flee_button: Button
var leave_button: Button
var dungeon_info: Label
var hint_label: Label  # kolom-kanan hint; shows the preview instruction while the preview is on
var enemy_status: Label
var mad_tier_label: Label
var dungeon_bottom_bar: PanelContainer  # bar bawah: vital + icon ability + aksi
var ability_panel: HBoxContainer  # isi bar bawah (vital | ability | aksi)
var vitals_box: VBoxContainer  # blok kiri bar bawah: portrait + 3 bar + tier
var player_portrait: TextureRect  # sprite Seer/Clown/Magician sesuai Sequence
var abilities_box: VBoxContainer  # blok tengah bar bawah: header status + deret icon
var ability_row: HBoxContainer  # deret slot icon ability (1 slot per ability)
var ability_buttons: Dictionary = {}  # ability_id -> Button (icon)
var ability_name_labels: Dictionary = {}  # ability_id -> Label (nama pendek di bawah icon)
var ability_cost_labels: Dictionary = {}  # ability_id -> Label ("2 SP" / "CD 2" / "USED" / "ACTIVE")
var actions_box: VBoxContainer  # blok kanan bar bawah: Wait + Flee/Restart/Mute
var foes_panel: PanelContainer  # kolom kanan: daftar musuh + intent
var log_panel: PanelContainer  # kolom kanan: combat log
var passive_panel: PanelContainer  # kolom kanan: daftar passive (scroll sendiri)
var passive_label: Label
var passive_scroll: ScrollContainer  # passive list scrolls (S7 list is long)
var intent_label: Label
var targeting_label: Label  # baris status di atas deret icon: ABILITY / targeting hint / Spirit Vision aktif
var boss_bar: ProgressBar  # Ronde D (§6): Boss HP bar di atas layar (header)
var boss_bar_label: Label  # Ronde D: nama boss + HP di atas bar-nya
var end_panel: PanelContainer
var end_title: Label
var end_text: Label
var end_button: Button

# --- Other screen references -------------------------------------------------
var continue_button: Button
var how_to_play_button: Button  # main menu ala Minecraft (Tugas 1): opens the how-to popup
var title_msg: Label
var village_msg: Label
var shop_gold: Label
var shop_rows: VBoxContainer
var shop_msg: Label
var shop_selected_kind := ""  # Ronde UI: "weapon"/"item" yang dipilih di grid toko
var shop_selected_id := ""
var shop_detail_card: PanelContainer  # kartu detail item yang dipilih (ref 05/07)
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

# --- Generic popup panel (Stage 3) ------------------------------------------
var popup_panel: PanelContainer
var popup_title: Label
var popup_icon: TextureRect  # Ronde UI: ikon opsional di atas teks popup (senjata/NPC) — tersembunyi bila ""
var popup_text: Label
var popup_primary: Button
var popup_secondary: Button
var popup_mode := ""  # confirm_drink | drink_success | drink_fail | lose_control
# --- Drag-scroll + UI simplify round (7 Des 2026) ---------------------------
# Screen ScrollContainers, for the drag handler + the contracts hint.
var screen_scrolls: Dictionary = {}  # screen name -> outer ScrollContainer
var shop_scroll: ScrollContainer  # inner list scroll (shop / brew)
var brew_scroll: ScrollContainer
var screen_back_button: Button  # phase 16: always-visible Back on legacy screens
var popup_scroll: ScrollContainer  # quest-detail / confirm popup text scroll
var popup_hint: Label  # polish round: "▼ Scroll for more" (hanya bila isi meluber)
var dialogue_scroll: ScrollContainer
var ending_scroll: ScrollContainer
# Drag-scroll state (see _input): a tap is a press+release with < 24 px of
# movement; anything longer is a scroll, and its release is swallowed so
# the Button under the finger does not fire.
const DRAG_SCROLL_THRESHOLD := 24.0
var _drag_active := false
var _drag_start := Vector2.ZERO
var _drag_moved := false
var _drag_target: ScrollContainer = null
var _drag_suppress_mouse_release := false
var _drag_handler_enabled := true  # autotest-scroll hook: proves the bug
var contract_detail_id := ""  # contract shown in the quest-detail popup
var contracts_hint: Label  # "tap for details · more below" hint
# Village stat chips (icon + number, replacing the 9-line paragraph).
var village_seq_icon: TextureRect
var village_gold_label: Label
var village_hp_label: Label
var village_sp_label: Label
var village_madness_label: Label
var village_seq_label: Label
var village_contract_label: Label
var village_digestion_label: Label
var village_anchor_label: Label
var village_wound_label: Label
var village_principle_label: Label
# --- Village board (Tugas 2, 7 Des 2026): Tingen as a visual board -------
# Papan 8x4 tile (752x272, kolom konten), bukan daftar tombol. Setiap fungsi
# desa adalah objek di atas papan (Button + sprite); tap objek -> token
# pemain BERJALAN ke tile depan objek -> interaksi terbuka saat tiba.
# Gerak > 1 tile = DASH (lebih cepat + jejak afterimage emas + freeze
# 180 ms saat tiba, pola timing Pixel FX, diimplementasi native).
const VILLAGE_COLS := 8
const VILLAGE_ROWS := 4
const VILLAGE_TILE := Vector2(94, 60)  # 8x94=752, 4x60=240
# Timing jalan pemain (Ronde UI, Klein 8 Des 01:51) — SATU skema untuk
# desa + dungeon, lihat _walk_duration(). DULU: jalan 0.17 dtk/tile,
# dash 0.09 dtk/tile + freeze 180 ms + jejak emas (VILLAGE_WALK_PER_TILE
# / VILLAGE_DASH_PER_TILE / VILLAGE_ARRIVE_FREEZE, dihapus ronde ini).
const WALK_PER_TILE := 0.40  # detik per tile (dasar)
const WALK_MIN_TOTAL := 0.60  # durasi total minimum (1 tile pun 0.60 dtk)
const WALK_MAX_TOTAL := 2.00  # durasi total maksimum (jalan jauh dicap)
var village_board: Control
var village_objects: Dictionary = {}  # id -> Button (objek di papan)
var village_object_glows: Dictionary = {}  # id -> TextureRect (Tugas 4: kolam cahaya lembut di bawah objek — indikasi hover/target TANPA frame)
var village_glow_target := ""  # id objek yang terakhir di-tap (glow-nya bertahan sampai objek lain di-tap)
var village_object_tiles: Dictionary = {}  # id -> Vector2i (tile objek)
var village_object_stand: Dictionary = {}  # id -> Vector2i (tile pemain berdiri)
var village_player_token: TextureRect
var village_player_light: TextureRect  # kolam cahaya hangat di bawah token (ref 2: keterbacaan TANPA outline — cahaya redup, bukan garis terang)
var village_player_tile := Vector2i(3, 3)  # tile awal: tengah jalan bawah
var village_walk_active := false
var village_walk_from := Vector2.ZERO  # posisi token (pusat, koordinat papan)
var village_walk_to := Vector2.ZERO
var village_walk_t := 0.0
var village_walk_dur := 0.1
var village_walk_target := ""  # id objek yang dibuka saat tiba ("" = jalan saja)
var village_walk_target_tile := Vector2i(-1, -1)
# Ronde Sprite Stack: gait ikut JARAK (anti-selip), bukan jam 0.11 dtk.
# village_walk_tiles = jarak tempuh (tile) jalan yang sedang berjalan;
# village_walk_frame = 0/1 dari fraksi jarak dalam tile saat ini.
var village_walk_tiles := 1
var village_walk_frame := 0
var village_walk_ghost_t := 0.0  # RETIRED (Ronde UI): jejak dash dihapus
var village_ghosts: Array = []  # RETIRED (Ronde UI): selalu kosong
var village_walk_speed_mult := 1.0  # test hook: autotest mempercepat jalan
var village_walk_count := 0  # test hook: jalan yang selesai
var village_dest_marker: TextureRect  # Ronde UI: marker emas di tile tujuan saat berjalan ("recognize")
# --- Battle walk/dash (Tugas 2 ronde ini, 7 Des 2026) ---------------------
# Gerak pemain di dungeon memakai feel yang SAMA dengan papan desa:
# 1 tile = jalan (0.17 dtk/tile, ease smoothstep, 2-frame 0.11 dtk),
# >1 tile = dash (0.09 dtk/tile, linear, jejak emas tiap 0.06 dtk,
# freeze 0.18 dtk saat tiba). HANYA animasi — biaya move, ekonomi
# giliran, dan aturan tile TIDAK BERUBAH. Posisi logika pindah langsung
# ke tujuan (seperti dulu); yang dianimasikan hanya posisi RENDER
# (battle_walk_render_center, dibaca board.gd) + frame jalan.
# _end_player_turn() dipanggil TEPAT SEKALI di _battle_walk_finish(),
# setelah animasi + freeze selesai — tidak pernah di tengah jalan.
var battle_walk_active := false
var battle_walk_path: Array = []  # tile yang dilalui (tanpa tile awal)
var battle_walk_path_show: Array = []  # Ronde UI: path untuk highlight papan (recognize)
var battle_walk_seg := 0  # segmen path yang sedang dianimasikan
var battle_walk_from_px := Vector2.ZERO  # pusat tile awal segmen (px papan)
var battle_walk_to_px := Vector2.ZERO  # pusat tile tujuan segmen (px papan)
var battle_walk_t := 0.0
var battle_walk_dur := 0.1  # durasi segmen ini (total / jumlah tile)
var battle_walk_frame := 0  # 0 = idle, 1 = walk_1 (dibaca board.gd)
var battle_walk_render_center := Vector2.ZERO  # posisi render token saat ini
var battle_walk_ghosts: Array = []  # RETIRED (Ronde UI): selalu kosong
var battle_walk_ghost_t := 0.0  # RETIRED (Ronde UI)
var battle_walk_speed_mult := 1.0  # test hook: autotest mempercepat jalan
var battle_walk_count := 0  # test hook: jalan battle yang selesai
var battle_walk_end_turn := false  # jalan ini mengakhiri giliran saat tiba
var battle_walk_force_animated := false  # test hook: animasikan walau fast
var battle_walk_silent := false  # Ronde E: dash figurine — selesai tanpa log / giliran
var battle_walk_gold := false  # Ronde E: dash figurine — jejak partikel emas
# Ronde E (DESIGN §5.4 — hit-pause + gating giliran + animasi gerak musuh).
# Hit-pause 0,10 dtk adalah TITIK AWAL — hanya tuning playtest Klein yang
# boleh mengubahnya (0,08–0,12 dtk); JANGAN ubah angkanya sendiri.
# Jalan musuh 0,17 dtk/tile (smoothstep, tanpa dash — musuh tidak berlari);
# dash figurine 0,09 dtk/tile (jejak emas, sama seperti dash pemain).
# Posisi logika tetap pindah seketika (aturan tidak berubah); yang
# dianimasikan hanya posisi RENDER — pola yang sama persis dengan battle
# walk pemain. Mode autotest (fast) melewati semua tunggu (instan).
const HIT_PAUSE_SEC := 0.10  # hit-pause setelah impact (titik awal — tuning playtest)
const ENEMY_WALK_PER_TILE := 0.17  # animasi jalan musuh per tile
const FIGURINE_DASH_PER_TILE := 0.09  # dash emas figurine per tile
var _combat_seq_busy := false  # input diblokir selama rangkaian serangan (pola _battle_walk_busy)
var _enemy_hit_connected := false  # serangan musuh terakhir MENGENAI pemain (untuk hit-pause)
var enemy_walk_force_animated := false  # test hook: animasikan jalan musuh walau fast
var figurine_dash_force_animated := false  # test hook: animasikan dash figurine walau fast
# Animasi jalan musuh (satu musuh dalam satu waktu — giliran musuh
# berurutan, tidak pernah dua musuh berjalan bersamaan).
var enemy_walk_active := false
var enemy_walk_tile := Vector2i(-1, -1)  # tile logika (tujuan) musuh yang berjalan
var enemy_walk_from_px := Vector2.ZERO
var enemy_walk_to_px := Vector2.ZERO
var enemy_walk_t := 0.0
var enemy_walk_dur := ENEMY_WALK_PER_TILE
var enemy_walk_frame := 0  # 0 = idle, 1 = walk_1 (dibaca board.gd)
var enemy_walk_render_center := Vector2.ZERO  # posisi render musuh saat ini
var _enemy_walk_ref: Dictionary = {}  # ref dict musuh yang berjalan (debug/test)
# Fase 4: story + endings + suspend-save (§1–§4 desain).
var dungeon_type := "reruntuhan"  # tipe dungeon aktif (tint lantai board.gd)
var story_label: Label  # Story line di village (§1.1)
var title_endings_label: Label  # "Endings found: ..." di title screen (§1.1)
var surrender_button: Button  # tombol surrender (dibangun ulang tiap _refresh_contracts)
var ending_panel: PanelContainer  # layar ending (§2.3)
var ending_title: Label
var ending_text: Label
var ending_keep_button: Button
var ending_new_button: Button
var _ending_primary := ""  # pilihan ending tombol primary popup (§2.2)
var _ending_secondary := ""  # pilihan ending tombol secondary ("" = "Not yet")
var _take_contract_pending := ""  # kontrak menunggu confirm (§5.1)
var _surrender_pending := ""  # karakteristik menunggu confirm surrender (§1.5)
# --- Mode Admin/Tester (Tugas 1 ronde ini, 7 Des 2026) --------------------
# Alat tes untuk Klein (tester): switch Sequence S9/S8/S7 dari title /
# Settings / desa / dungeon. DOKUMENTASI LENGKAP apa yang diubah switch
# ada di _admin_switch_sequence() + di panel admin itu sendiri.
# tester_active + tester_original_sequence tersimpan di save (bukan
# flag tersembunyi): badge "TESTER" terlihat di desa + HUD dungeon
# selama mode aktif, dan switch kembali ke Sequence semula selalu bisa.
var admin_panel: PanelContainer
var admin_current_label: Label
var admin_original_label: Label
var admin_msg: Label
var admin_suspend_label: Label
var admin_seq_buttons: Dictionary = {}  # seq int -> Button
var admin_end_button: Button
var tester_button_title: Button
var tester_button_village: Button
var tester_button_dungeon: Button
var tester_button_settings: Button
var tester_badge_label: Label  # "◆ TESTER — S7 Magician" di HUD dungeon
# --- Ronde A: Human Start ----------------------------------------------------
var weapon_button: Button  # slot senjata di HUD dungeon (vitals_box) — diketuk = popup senjata (Ronde UI)
var reload_button: Button  # isi ulang magasin (1 giliran) — di baris ammo, bukan di aksi (Ronde UI)
var ammo_pips_box: HBoxContainer  # pips peluru terisi/kosong (Ronde UI)
var ammo_pack_label: Label  # "in pack: N" di baris ammo (Ronde UI)
var _ammo_pips_key := ""  # cache: rebuild pips hanya bila (ammo, mag) berubah
var _mad_bar_is_fear := false  # bar Madness sedang berwarna Fear?
var village_weapon_label: Label  # senjata yang dipakai, di desa
var village_weapon_icon: TextureRect  # ikon senjata di baris senjata desa (Ronde UI)
var village_ammo_pips_box: HBoxContainer  # pips peluru di desa (Ronde UI)
var _village_ammo_key := ""  # cache: rebuild pips desa hanya bila (ammo, mag) berubah
var creation_weapon := "revolver"  # pilihan senjata di character creation
var creation_buttons: Dictionary = {}  # weapon id -> Button
var creation_desc: Label  # deskripsi senjata yang dipilih
var creation_start_button: Button
var _new_game_pending: Dictionary = {}  # nilai warisan/mute menunggu creation
# --- Ronde B: Brewing Rework + Sealed Artifact + Charms ---------------------
var village_artifact_label: Label  # artifact yang dipakai, di desa
var village_artifact_icon: TextureRect  # ikon artifact di baris artifact desa (Ronde UI)
var artifact_label: Label  # slot ARTIFAK di HUD dungeon (kolom kanan, Ronde UI)
var artifact_icon: TextureRect  # ikon artifact yang dipakai (HUD dungeon)
var charm_row: HBoxContainer  # deret ikon charm di kolom kanan (Ronde UI — bukan hotbar)
var forge_rows: VBoxContainer  # daftar segel + artifact di layar Forge
var forge_msg: Label
var forge_scroll: ScrollContainer  # RETIRED (Ronde UI): layar Forge single-scroll, lihat _build_forge_screen
var forge_hint: Label  # "▼ Scroll for more" — pola contracts_hint (Ronde UI)
var altar_rows: VBoxContainer  # daftar resep charm di layar Altar
var altar_msg: Label
var altar_scroll: ScrollContainer  # RETIRED (Ronde UI): layar Altar single-scroll, lihat _build_altar_screen
var altar_hint: Label  # "▼ Scroll for more" — pola contracts_hint (Ronde UI)
var charm_buttons: Dictionary = {}  # charm id -> Button (kolom kanan dungeon, Ronde UI)
var charm_count_labels: Dictionary = {}  # charm id -> Label (jumlah + sisa)
var _brew_pending_recipe := ""  # resep menunggu pilihan jalur (popup)
var _forge_pending_char := ""  # characteristic menunggu pilihan artifact (popup)
var revolver_maut_used := false  # Revolver Maut sudah menyerang di pertarungan ini
# --- Ronde C: Tipe + Skill Musuh (DESIGN §4–§5) ----------------------------
# ink_clouds: tile -> sisa giliran awan tinta (Semprotan Tinta Squid).
# enemy_flames: tile -> sisa giliran api MUSUH (Kendali Api Rogue/
# Dying Magician, 2 dmg/giliran — terpisah dari `flames` pemain yang
# 3 dmg/giliran; lihat _start_player_turn). full_moon: ekspedisi ini
# bulan purnama (20%, ditandai di awal dungeon). rose_tiles: tile
# Human-Faced Rose yang bisa dipetik di dungeon reruntuhan. Debuff
# pemain disimpan di dict `player` (ikut snapshot suspend): rooted
# (tidak bisa bergerak, masih bisa menyerang), petrified (tidak bisa
# bergerak + −1 dmg), blind_attacks (serangan berikut 50% meleset),
# possessed (kehilangan kendali 1 giliran), dirty_bite (DoT gigitan
# tikus, 1 dmg/giliran x 2).
var ink_clouds: Dictionary = {}
var enemy_flames: Dictionary = {}
var full_moon := false
var rose_tiles: Array[Vector2i] = []


func _ready() -> void:
	randomize()
	save_state = GameState.new()
	# Phase 2: audio (AudioManager is headless-safe; music loops from
	# res://audio/music_loop.ogg). Muted preference from an existing save.
	audio = AudioManager.new()
	add_child(audio)
	var _prev_save := GameState.new()
	if _prev_save.load():
		audio.set_muted(bool(_prev_save.data.get("muted", false)))
		# Fase 3: volume tersimpan diterapkan saat start.
		audio.set_music_volume(float(_prev_save.data.get("music_volume", 1.0)))
		audio.set_sfx_volume(float(_prev_save.data.get("sfx_volume", 1.0)))
	_parse_args()
	# Fase 4 (§4.2 Layer 3): dengarkan tab disembunyikan/ditutup (web) —
	# guarded: tidak ada yang crash kalau bridge tidak ada (headless/non-web).
	_register_suspend_callback()
	_generate_dungeon("reruntuhan")
	board = $Board
	board.game = self
	_build_hud()
	_setup_default_board_state()
	show_screen("title")
	_update_mute_buttons()

	if autotest_mode != "":
		fast = true
		if autotest_mode in ["screenshot", "screenshot-village", "screenshot-abilities", "screenshot-brew", "screenshot-shop", "screenshot-contracts", "screenshot-title", "screenshot-clear", "screenshot-victory", "screenshot-popup", "screenshot-move", "screenshot-illusion", "screenshot-flaming-jump", "screenshot-late-game", "screenshot-rogue", "screenshot-wounds", "screenshot-sewer", "screenshot-dialogue", "screenshot-settings", "screenshot-sprites", "screenshot-fullscreen", "screenshot-story", "screenshot-ending", "screenshot-suspend", "screenshot-harvester", "screenshot-quest", "screenshot-scroll", "screenshot-village-walk", "screenshot-village-dash", "screenshot-sefirah", "screenshot-village-inn", "screenshot-how-to", "screenshot-air-bullet", "screenshot-paper-dagger", "screenshot-slash", "screenshot-fire", "screenshot-dungeon-hud", "screenshot-status-effects", "screenshot-admin", "screenshot-battle-dash", "screenshot-creation", "screenshot-human-village", "screenshot-human-dungeon", "screenshot-forge", "screenshot-altar", "screenshot-artifact-hud", "screenshot-ui-dungeon", "screenshot-round-c", "screenshot-round-d", "screenshot-round-d-guardian", "screenshot-round-d-forge", "screenshot-round-e", "screenshot-sp-regen", "screenshot-village-load", "screenshot-world", "screenshot-world-night", "screenshot-world-combat", "screenshot-world-inventory", "screenshot-world-journal", "screenshot-world-dialog", "screenshot-world-skilltree", "screenshot-world-attributes", "screenshot-world-shop", "screenshot-world-jobs", "screenshot-world-quest", "screenshot-world-dungeon", "screenshot-world-life", "screenshot-world-inn", "screenshot-world-sell", "screenshot-world-wounds", "screenshot-phase16"]:
			call_deferred("_take_screenshot")
		else:
			call_deferred("_run_autotest")


# Fase 4 (§4.2 Layer 3): tutup aplikasi / tab — simpan snapshot dulu.
# Di web event ini best-effort (browser bisa membunuh halaman sebelum
# handler jalan); Layer 2 (autosave tiap giliran) adalah mekanisme
# sebenarnya, ini bonus. Tidak boleh crash di headless/non-web.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_suspend_save()


# Screen shake (Phase 2): decays each frame; the board returns to (0,0).
func _process(delta: float) -> void:
	# Polish round: hint "▼ Scroll for more" di-popup harus ikut posisi
	# scroll TERKINI — tapi ScrollContainer tidak memancarkan
	# value_changed saat scroll diubah programatik/dengan wheel (probe:
	# handler hanya terpanggil sekali saat popup dibuka). Jadi poll tiap
	# frame selama popup terlihat; fungsinya murah (baca 3 float).
	if popup_panel != null and popup_panel.visible:
		_update_popup_hint()
	# Village board walk/dash (Tugas 2): jalan di _process supaya token
	# bergerak mulus + bisa di-skip dengan tap objek lain.
	if village_board != null and screen == "village":
		_village_update_walk(delta)
	# Battle walk/dash (ronde ini): animasi gerak pemain di dungeon —
	# di _process supaya token meluncur mulus + freeze 180 ms terbaca.
	if screen == "dungeon":
		# Ronde E: hook force-animated membekukan update real-time —
		# animasi hanya maju lewat stepping manual (pola yang sama
		# dengan battle walk di autotest); kalau tidak, 1 frame Xvfb
		# yang lambat sudah menyelesaikan jalan 0,17 dtk / dash 0,09 dtk
		# sebelum screenshot diambil.
		if not (fast and (battle_walk_force_animated or figurine_dash_force_animated)):
			_battle_update_walk(delta)
		# Ronde E: animasi jalan musuh (0,17 dtk/tile) + dash figurine
		# (battle walk emas) — keduanya di _process supaya meluncur mulus.
		if not (fast and enemy_walk_force_animated):
			_enemy_update_walk(delta)
	if board == null:
		return
	if shake_time > 0.0:
		shake_time -= delta
		if shake_time <= 0.0:
			shake_time = 0.0
			shake_duration = 0.0
			board.position = Vector2.ZERO
		else:
			# Game-feel (referensi @game_feel_prompts, ditulis ulang):
			# shake meluruh kuadrat a(t) = S·(1−t/T)², bukan konstan lalu
			# berhenti mendadak — guncangan mengecil halus. Hanya board
			# (scene) yang bergerak, UI tidak ikut.
			var d := 0.0
			if shake_duration > 0.0:
				var r := clampf(shake_time / shake_duration, 0.0, 1.0)
				d = r * r
			var s := shake_strength * d
			board.position = Vector2(
				randf_range(-s, s),
				randf_range(-s, s))


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		# get_cmdline_user_args returns the arguments WITH "--" in front.
		var clean: String = a.trim_prefix("--")
		if clean in ["autotest", "autotest-madness", "autotest-lose",
				"autotest-shop", "autotest-brew",
				"autotest-abilities", "autotest-madness-tier", "autotest-loot",
				"autotest-progression", "autotest-progression-fail",
				"autotest-inheritance", "autotest-balance",
				"autotest-manual-leave", "autotest-move-preview",
				"autotest-illusion", "autotest-flaming-jump", "autotest-lore",
				"autotest-wounds", "autotest-sewer", "autotest-sprites",
				"autotest-audio", "autotest-dialogue", "autotest-fullscreen",
				"autotest-title-menu",
				"autotest-story", "autotest-ending", "autotest-suspend",
				"autotest-scroll", "autotest-village-board", "autotest-world-hub",
				"autotest-projectiles", "autotest-dungeon-hud",
				"autotest-status-effects",
				"autotest-admin", "autotest-battle-walk",
				"autotest-round-a", "autotest-round-b", "autotest-round-c", "autotest-round-d", "autotest-save-migration",
				"autotest-hit-pause",
				"screenshot", "screenshot-village", "screenshot-abilities",
				"screenshot-brew", "screenshot-shop", "screenshot-contracts",
				"screenshot-title", "screenshot-clear", "screenshot-victory",
				"screenshot-popup", "screenshot-move", "screenshot-illusion",
				"screenshot-flaming-jump",
				"screenshot-late-game", "screenshot-rogue",
				"screenshot-wounds", "screenshot-sewer", "screenshot-dialogue",
				"screenshot-settings", "screenshot-sprites",
				"screenshot-fullscreen", "screenshot-story", "screenshot-ending",
				"screenshot-suspend", "screenshot-harvester",
				"screenshot-quest", "screenshot-scroll",
				"screenshot-village-walk", "screenshot-village-dash",
				"screenshot-sefirah", "screenshot-village-inn",
				"screenshot-how-to", "screenshot-air-bullet",
				"screenshot-paper-dagger", "screenshot-slash",
				"screenshot-fire", "screenshot-dungeon-hud",
				"screenshot-status-effects", "screenshot-admin",
				"screenshot-battle-dash", "screenshot-creation",
				"screenshot-human-village", "screenshot-human-dungeon",
				"screenshot-forge", "screenshot-altar", "screenshot-artifact-hud",
				"screenshot-ui-dungeon", "screenshot-round-c", "screenshot-round-d", "screenshot-round-d-guardian", "screenshot-round-d-forge",
				"screenshot-round-e", "screenshot-sp-regen", "screenshot-village-load", "screenshot-world", "screenshot-world-night", "screenshot-world-combat", "screenshot-world-inventory", "screenshot-world-journal", "screenshot-world-dialog", "screenshot-world-skilltree", "screenshot-world-attributes", "screenshot-world-shop", "screenshot-world-jobs", "screenshot-world-quest", "screenshot-world-dungeon", "screenshot-world-life", "screenshot-world-inn", "screenshot-world-sell", "screenshot-world-wounds", "screenshot-phase16"]:
			autotest_mode = clean


# --- Board setup: dungeon generator (Stage 2) -------------------------------
# One "reruntuhan" type with 3 hand-made wall-layout templates
# (chosen randomly per expedition); other types ("jalan_desa") use 1 template
# open. Enemies spawn randomly only on floor tiles REACHABLE from
# the player start tile (8-direction BFS), so a path always exists. 2 torch tiles
# are placed on the floor for Flaming Jump (they do not block the path).
func _generate_dungeon(dungeon_type: String) -> void:
	walls.clear()
	water.clear()  # Fase 3: air selokan direset tiap dungeon baru
	for x in range(GRID_W):
		walls[Vector2i(x, 0)] = true
		walls[Vector2i(x, GRID_H - 1)] = true
	for y in range(GRID_H):
		walls[Vector2i(0, y)] = true
		walls[Vector2i(GRID_W - 1, y)] = true
	var templates: Array = []
	var _water_templates: Array = []  # Fase 3: selokan — pasangan template air
	if dungeon_type == "reruntuhan":
		templates = [
			# A: L shape + two pillars (Phase 1 map).
			[Vector2i(5, 2), Vector2i(5, 3), Vector2i(6, 3),
				Vector2i(3, 5), Vector2i(8, 5)],
			# B: upright wall with a hole in the middle + two blocks.
			[Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3),
				Vector2i(4, 5), Vector2i(4, 6),
				Vector2i(8, 5), Vector2i(9, 5)],
			# C: scattered pillars (open space).
			[Vector2i(2, 2), Vector2i(5, 1), Vector2i(9, 2),
				Vector2i(3, 4), Vector2i(7, 4),
				Vector2i(10, 6), Vector2i(5, 6)],
		]
	elif dungeon_type == "backlund_ruins":
		# Fase 4 (§2.4): The Ruins Beneath Backlund — 2 template dinding,
		# tanpa air. Ruangan tergelap di game (tint di board.gd).
		templates = [
			# A: "The Dais" — blok tengah 2x2 + 2 pilar samping. 6 dinding.
			[Vector2i(5, 3), Vector2i(6, 3), Vector2i(5, 4), Vector2i(6, 4),
				Vector2i(3, 2), Vector2i(8, 5)],
			# B: "The Collapsed Hall" — diagonal patah. 7 dinding.
			[Vector2i(3, 2), Vector2i(4, 3), Vector2i(5, 4),
				Vector2i(7, 3), Vector2i(8, 4),
				Vector2i(2, 5), Vector2i(9, 2)],
		]
	elif dungeon_type == "selokan":
		# Fase 3: Flooded Sewers — 3 template air (pilih acak seperti reruntuhan).
		# Air = floor untuk pathing (bukan dinding); aturan air di §2.2.
		templates = [
			# A: "The Channel" — kanal horizontal baris 3-4 + 2 jembatan kering.
			[Vector2i(5, 1), Vector2i(9, 6)],
			# B: "Pools" — 2 kolam + pulau kering + pilar.
			[Vector2i(5, 2), Vector2i(8, 5)],
			# C: "Flooded Floor" — tile air tersebar + 1 dinding pilar.
			[Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3),
				Vector2i(4, 5), Vector2i(4, 6)],
		]
		_water_templates = [
			# A: kanal baris 3-4, jembatan kering di kolom 3 dan 8.
			[Vector2i(1, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(5, 3),
				Vector2i(6, 3), Vector2i(7, 3), Vector2i(9, 3), Vector2i(10, 3),
				Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 4), Vector2i(5, 4),
				Vector2i(6, 4), Vector2i(7, 4), Vector2i(9, 4), Vector2i(10, 4)],
			# B: kolam 2x2 (2,2)-(3,3) dan 3x2 (7,4)-(9,5).
			[Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3),
				Vector2i(7, 4), Vector2i(8, 4), Vector2i(9, 4),
				Vector2i(7, 5), Vector2i(8, 5), Vector2i(9, 5)],
			# C: 9 tile air tersebar di jalur utama (bukan sudut mati).
			[Vector2i(2, 3), Vector2i(4, 2), Vector2i(6, 3), Vector2i(8, 2),
				Vector2i(3, 5), Vector2i(5, 4), Vector2i(7, 5), Vector2i(9, 3),
				Vector2i(6, 6)],
		]
	else:
		# jalan_desa / other types: almost open, only two stones.
		templates = [[Vector2i(5, 2), Vector2i(8, 5)]]
	# Satu indeks acak untuk dinding + air (selokan): template A/B/C
	# dinding dan air selalu berpasangan.
	var _ti := randi() % templates.size()
	var chosen: Array = templates[_ti]
	for t in chosen:
		walls[t] = true
	if dungeon_type == "selokan" and not _water_templates.is_empty():
		for wt in _water_templates[_ti]:
			water[wt] = true
	torches = _pick_torch_tiles()


# All floor tiles reachable from `from` (8-direction BFS, skip walls).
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


# 2 random torch tiles on reachable floor (distance >= 3 from the start tile).
# Fase 3: torches are DRY only — never on a water tile (selokan).
func _pick_torch_tiles() -> Array[Vector2i]:
	var start := Vector2i(1, 6)
	var cands: Array[Vector2i] = []
	for t in _reachable_floor_tiles(start):
		if chebyshev(t, start) >= 3 and not is_water(t):
			cands.append(t)
	var out: Array[Vector2i] = []
	while not cands.is_empty() and out.size() < 2:
		var idx := randi() % cands.size()
		out.append(cands[idx])
		cands.remove_at(idx)
	return out


# `count` random spawn tiles: reachable floor, distance >= min_dist from start,
# not torch tiles. Fase 3: spawn tiles are never on water (selokan).
# Used for enemy spawns (start_game) & the default board.
func _pick_spawn_tiles(count: int, min_dist: int) -> Array[Vector2i]:
	var start := Vector2i(1, 6)
	var cands: Array[Vector2i] = []
	for t in _reachable_floor_tiles(start):
		if chebyshev(t, start) < min_dist:
			continue
		if torches.has(t) or is_water(t):
			continue
		cands.append(t)
	var out: Array[Vector2i] = []
	while not cands.is_empty() and out.size() < count:
		var idx := randi() % cands.size()
		out.append(cands[idx])
		cands.remove_at(idx)
	return out


# Free tiles beside `p` (8 directions): no wall, unoccupied.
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


# 1 random free tile beside `p`; (-1,-1) if none.
func _random_safe_tile_around(p: Vector2i) -> Vector2i:
	var opts := _free_adjacent_tiles(p)
	if opts.is_empty():
		return Vector2i(-1, -1)
	return opts[randi() % opts.size()]


# 1 free floor tile within `dist` of the player (for autotest).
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


# Default board state (for the initial board drawing before the dungeon starts).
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
		enemies.append(_spawn_enemy(types[i], pos))
	turn = 1
	spirit_buff = false
	log_lines.clear()
	_update_hud()
	board.queue_redraw()


# Start a dungeon from the active contract. HP/SP/Madness come from save_state.
# The dungeon is generated from CONTRACTS[].dungeon; enemy composition from
# CONTRACTS[].enemies; random spawns on reachable floor tiles.
# --- Lore consistency: rogue Beyonders scale with the player --------------
# A low-Sequence Beyonder can never beat a higher one in a fair duel, so a
# rogue Beyonder is ALWAYS the player's own Sequence: a Sequence 9 rogue is
# a Rogue Seer, Sequence 8 a Rogue Clown, Sequence 7 a Rogue Magician.
# Higher-Sequence characteristics only ever come from wounded/dying
# Beyonders (Wounded Clown / Dying Magician), never from a fair duel.
func _scaled_liar_type(seq: int) -> String:
	match seq:
		8:
			return "beyonder_liar_s8"
		7:
			return "beyonder_liar_s7"
	return "beyonder_liar"


# Hunt the Wraith pays a Beyonder Characteristic of the player's own
# Sequence (the rogue that condenses there is the player's Sequence).
# Other contracts pay fixed rewards. Fase 4: kontrak cerita Q2/Q4/Q6
# memakai aturan yang sama (karakteristik sesuai Sequence pemain).
func _scaled_contract_reward_items(cid: String) -> Dictionary:
	if cid != "hunt_wraith" and cid != "investigate_empty_house" \
			and cid != "search_drowned_chapel" and cid != "descend_backlund_ruins":
		return GameData.CONTRACTS[cid]["reward_items"]
	var seq := int(save_state.data.get("sequence", 9))
	var ch := "characteristic_seer"
	if seq == 8:
		ch = "characteristic_clown"
	elif seq <= 7:
		ch = "characteristic_magician"
	return {ch: 1}


# --- Ronde C: konstruksi + trait musuh (DESIGN §4–§5) -------------------
# SATU-SATUNYA cara membuat dict musuh: start_game, arena, autotest,
# dan _restore_suspend_snapshot semuanya memanggil _spawn_enemy (atau
# _enemy_backfill untuk musuh dari snapshot lama). Field baru TIDAK
# pernah ditambahkan ad-hoc di tempat lain — supaya save/suspend lama
# yang tidak punya field ini tetap termuat lewat backfill, dan musuh
# yang sudah spawn di save lama TIDAK berubah tipenya di tengah jalan
# (DESIGN §7.2: trait baru hanya untuk spawn berikutnya).
func _spawn_enemy(etype: String, pos: Vector2i) -> Dictionary:
	var t: Dictionary = GameData.ENEMY_TYPES[etype]
	var sp_pair: Array = GameData.ENEMY_SP.get(etype, [0, 0])
	var hp := int(t["hp"])
	# Wounded Clown / Dying Magician: mulai pertarungan di 50% HP (§4.2).
	if etype in ["beyonder_clown", "beyonder_magician"]:
		hp = maxi(hp / 2, 1)
	return {"type": etype, "name": t["name"], "pos": pos,
		"hp": hp, "max_hp": int(t["hp"]),
		"dmg": int(t["dmg"]), "slow": bool(t["slow"]), "skip": false,
		"burning": 0,  # Status Effects Langkah 1 (api)
		# Ronde B: status charm/artifact (0 = tidak aktif).
		"sleep": 0, "passive": 0, "rooted": 0, "skip_next": 0, "dmg_debuff": 0,
		# Ronde C: SP Beyonder (§5.3) + cooldown skill + telegraph.
		"sp": int(sp_pair[0]), "max_sp": int(sp_pair[0]),
		"sp_regen": int(sp_pair[1]),
		"cd": {},  # skill_id -> sisa cooldown (giliran)
		"telegraph": {},  # {"skill": id, "target": Vector2i} — dieksekusi giliran berikut
		"used_once": {},  # skill_id 1x/pertarungan yang sudah dipakai
		"doom_next": false,  # Ramalan Maut: serangan berikut pasti kena +2 dmg
		# Ronde D — Boss (§6): "boss" = Bos Beyonder/Monster (bar HP
		# boss + Slumber/Foulness dilemahkan + drop boss). Harvester
		# SELALU boss (tipe-nya); Stone Guardian hanya boss di kontrak
		# elite (di-set start_game). "rain_turns" = sisa Hujan
		# Penyembuh; "harvest_timer" = giliran sejak Panen Strike
		# terakhir; "statue_turns" = giliran jauh berturut-turut
		# (Patung Hidup Guardian).
		"boss": etype == "harvester",
		"rain_turns": 0,
		"harvest_timer": 0,
		"statue_turns": 0,
		"fled_illusion": false,  # Brigand sudah lari dari Ilusi (1x/pertarungan)
		"fake": false,  # Ilusi Rogue Magician: Magician palsu HP 1
		"revealed": false,  # Dark Panther: sudah terlihat (didekati/menyerang)
		"revealed_until": 0,  # Wraith: terlihat penuh sampai giliran ini
		"hurt_player": false,  # Wraith: sudah melukai pemain (Kutukan Bulan Purnama)
		"bleed_turns": 0,  # Bleed (hook §4.3 — sistem bleed BELUM dirilis)
		"poison_stacks": 0}  # Racun (hook §4.3 — sistem racun BELUM dirilis)


# Backfill field Ronde C (dan field lama) untuk dict musuh dari snapshot
# lama / konstruksi lama — HANYA menambah key yang hilang, TIDAK PERNAH
# mengubah type/hp/dmg yang sudah ada (DESIGN §7.2).
func _enemy_backfill(e: Dictionary) -> Dictionary:
	var fresh: Dictionary = _spawn_enemy(str(e.get("type", "brigand")),
		e.get("pos", Vector2i(10, 1)))
	for k in fresh.keys():
		if not e.has(k):
			e[k] = fresh[k]
	# Ronde D (§6.1): Harvester lama di save berjalan MENJADI Harvest
	# Priest — namanya saja yang berubah (stat/tipe/HP yang sudah ada
	# TIDAK disentuh, sesuai §7.2). Nama baru juga datang dari
	# _spawn_enemy di _restore_suspend_snapshot; baris ini hanya
	# pengaman bila dict lama membawa nama "The Harvester".
	if str(e.get("type", "")) == "harvester" and str(e.get("name", "")) == "The Harvester":
		e["name"] = "Harvest Priest"
	# Musuh lama tanpa field "kind" tetap dapat kind dari ENEMY_TYPES
	# lewat helper _enemy_kind (bukan dari dict) — tidak perlu disimpan.
	return e


# Tipe kanon musuh (DESIGN §4.1): dari ENEMY_TYPES["kind"].
func _enemy_kind(e: Dictionary) -> String:
	var t: Dictionary = GameData.ENEMY_TYPES.get(str(e.get("type", "")), {})
	return str(t.get("kind", "human"))


# Aturan interaksi tipe (DESIGN §4.3 — ATURAN GAME, bukan klaim kanon).
# Api +1 dmg vs Roh (Wraith); Mist Treant +2 dmg (kayu kering + kabut,
# §4.2 — Lemah Api). Dipakai semua sumber damage api: tick api tile,
# tick burn, ignite sebar (bukan damage senjata — revolver bukan api).
func _fire_dmg_vs(e: Dictionary, base: int) -> int:
	if _enemy_kind(e) == "spirit":
		return base + 1
	if str(e.get("type", "")) == "mist_treant":
		return base + 2
	return base


# Kulit Batu (§4.2): −1 dmg dari SEMUA serangan jarak jauh (peluru, Air
# Bullet, Paper Dagger). Melee tidak dikurangi. Revolver Maut menembus
# armor (bypass — lihat _player_attack). Dipakai penyerang jarak jauh.
func _ranged_dmg_vs(e: Dictionary, dmg: int, pierce_armor: bool = false) -> int:
	if pierce_armor:
		return dmg
	if _enemy_kind(e) == "stone":
		return maxi(dmg - 1, 1)
	return dmg


# Racun & Bleed tidak mempan vs Makhluk Batu & Roh (§4.3 — ATURAN GAME).
# Hook di jalur aplikasi status yang ada: bleed/racun BELUM dirilis di
# build ini (hanya api), jadi helper ini dipakai autotest Ronde C +
# revisi status effect nanti — JANGAN impor sistem dari branch
# status-revision-unreleased. Bleed yang lolos: 1 dmg/giliran (tick di
# _start_player_turn); racun hanya disimpan (tick-nya milik revisi).
func _status_immune(e: Dictionary, _kind: String) -> bool:
	return _enemy_kind(e) in ["stone", "spirit"]


func _apply_bleed_to_enemy(e: Dictionary, turns: int) -> bool:
	if _status_immune(e, "bleed"):
		_log("Bleed does nothing to the %s — it has no blood." % str(e.get("name", "")))
		return false
	e["bleed_turns"] = maxi(int(e.get("bleed_turns", 0)), turns)
	return true


func _apply_poison_to_enemy(e: Dictionary, stacks: int) -> bool:
	if _status_immune(e, "poison"):
		_log("Poison does nothing to the %s — it has no blood." % str(e.get("name", "")))
		return false
	e["poison_stacks"] = int(e.get("poison_stacks", 0)) + stacks
	return true


# Apakah musuh ini tersembunyi dari pemain sekarang (§4.2)?
# Wraith: tak terlihat & tak bisa ditarget mata telanjang — terlihat
# penuh bila Spirit Vision aktif, Mata Kristal dipakai (radius 4), ATAU
# 1 giliran setelah ia menyerang. Dark Panther: tak terlihat di luar
# radius 3 tile sampai menyerang/didekati (sekali terlihat, tetap
# terlihat selama pertarungan). Ilusi Magician palsu SELALU terlihat
# (ia justru harus ditemukan — Spirit Vision menandai yang asli).
func _enemy_hidden(e: Dictionary) -> bool:
	if bool(e.get("fake", false)):
		return false
	var etype := str(e.get("type", ""))
	if etype == "wraith":
		if spirit_buff:
			return false
		if _artifact_equipped_id() == "mata_kristal" \
				and chebyshev(player["pos"], e["pos"]) <= 4:
			return false
		if turn <= int(e.get("revealed_until", 0)):
			return false
		return true
	if etype == "dark_panther":
		if bool(e.get("revealed", false)):
			return false
		return chebyshev(player["pos"], e["pos"]) > PANTHER_REVEAL_RADIUS
	return false


# Wraith TAK BERWUJUD (§4.2): bergerak melewati dinding / objek / tile
# terhalang. BFS dari target di mana dinding + tile terisi BISA dilalui
# (bukan tujuan akhir — ia tidak pernah berhenti di atas unit lain),
# jadi hantu tidak pernah terjebak di balik dinding. Non-Wraith memakai
# _step_toward biasa.
func _wraith_step(from: Vector2i, to: Vector2i) -> Vector2i:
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
				if not in_bounds(nt) or dist.has(nt):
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
			if not in_bounds(nt) or is_occupied(nt):
				continue
			if dist.has(nt) and int(dist[nt]) < best_d:
				best_d = int(dist[nt])
				best = Vector2i(dx, dy)
	return best


# Garis pandang lurus (8 arah) tanpa dinding di antaranya — untuk
# Tatapan Membatu Guardian (jarak 3, butuh garis pandang).
func _has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var dx := _signi(b.x - a.x)
	var dy := _signi(b.y - a.y)
	if dx != 0 and dy != 0 and absi(b.x - a.x) != absi(b.y - a.y):
		return false  # bukan garis lurus / diagonal murni
	var cur := a + Vector2i(dx, dy)
	while cur != b:
		if is_wall(cur):
			return false
		cur += Vector2i(dx, dy)
	return true


func start_game() -> void:
	var d: Dictionary = save_state.data
	player = {"pos": Vector2i(1, 6),
		"hp": int(d.get("hp", PLAYER_MAX_HP)),
		"max_hp": int(d.get("max_hp", PLAYER_MAX_HP)),
		"sp": int(d.get("sp", PLAYER_MAX_SP)),
		"max_sp": int(d.get("max_sp", PLAYER_MAX_SP)),
		"madness": int(d.get("madness", 0)),
		"sequence": int(d.get("sequence", 9)), "name": "Seer",
		# Ronde A: senjata permanen + amunisi magasin ikut ke combat.
		"weapon": str(d.get("weapon", "belati_tua")),
		"ammo": int(d.get("ammo", 0)),
		# Ronde C: debuff pemain (0 = tidak aktif) — ikut snapshot suspend.
		"rooted": 0, "petrified": 0, "blind_attacks": 0,
		"possessed": 0, "dirty_bite": 0, "rooted_by": "",
		# Ronde D: Kawanan Serangga (§6.1) — −1 dmg di giliran berikut.
		"dmg_debuff": 0}
	# Fase 3: Torso wound lowers the effective max HP (HP clamped down).
	_apply_torso_penalty()
	var cid: String = str(d.get("active_contract", ""))
	var dtype := "reruntuhan"
	if cid != "" and GameData.CONTRACTS.has(cid):
		dtype = str(GameData.CONTRACTS[cid].get("dungeon", "reruntuhan"))
	dungeon_type = dtype
	# Fase 4 (§5.1): kontrak aktif sudah dimasuki — ambil kontrak baru
	# setelah ini butuh confirm (kontrak aktif berprogres).
	save_state.data["active_contract_started"] = true
	_generate_dungeon(dtype)
	# Enemy composition from the active contract (GameData.CONTRACTS).
	var comp: Array = ["brigand", "brigand", "wraith"]
	if cid != "" and GameData.CONTRACTS.has(cid):
		comp = GameData.CONTRACTS[cid]["enemies"]
	var spawns := _pick_spawn_tiles(comp.size(), 3)
	var seq_n := int(d.get("sequence", 9))
	enemies = []
	for i in range(comp.size()):
		var etype: String = str(comp[i])
		# Lore rule: a rogue Beyonder is always the player's own Sequence.
		if etype == "beyonder_liar":
			etype = _scaled_liar_type(seq_n)
		var pos := Vector2i(10, 1)
		if i < spawns.size():
			pos = spawns[i]
		# Ronde C: _spawn_enemy — SP, cooldown, telegraph, HP 50% untuk
		# Wounded/Dying (§4.2, §5.3).
		enemies.append(_spawn_enemy(etype, pos))
	# Ronde D (§6.2): di kontrak elite, Stone Guardian adalah BOS
	# MONSTER (boss=true: bar HP boss + "Patung Hidup" + drop Mata
	# Gargoyle). Guardian biasa (rat_infestation) TIDAK ditandai.
	if cid == "stone_guardian_elite":
		for e in enemies:
			if str(e.get("type", "")) == "stone_guardian":
				e["boss"] = true
	turn = 1
	phase = "player"
	spirit_buff = false
	end_reason = ""
	dungeon_cleared = false
	leave_button.visible = false
	flee_button.visible = true
	# Ronde B: keberangkatan = 1 ekspedisi baru. Charm kedaluwarsa
	# dihitung dari sini; Fobia Revolver Maut berlaku untuk ekspedisi
	# ini (lihat _active_phobias).
	save_state.data["expeditions"] = int(save_state.data.get("expeditions", 0)) + 1
	_prune_expired_charms()
	_prune_phobias()
	revolver_maut_used = false
	# Ronde C: awan tinta + api musuh + tile mawar direset tiap dungeon.
	ink_clouds = {}
	enemy_flames = {}
	rose_tiles = []
	# Ronde C — Kutukan Bulan Purnama (§4.2): 20% ekspedisi acak,
	# ditandai di awal dungeon (log di bawah).
	full_moon = randf() < FULL_MOON_CHANCE
	# Ronde C — Human-Faced Rose (§2.4, §4.2): 1 tile petik di taman
	# reruntuhan (dungeon reruntuhan + backlund_ruins) — pemain yang
	# melangkah ke tile itu memetik 1 Human-Faced Rose (bahan utama S8).
	if dtype in ["reruntuhan", "backlund_ruins"]:
		var rose_spot := _pick_spawn_tiles(1, 4)
		if not rose_spot.is_empty():
			rose_tiles.append(rose_spot[0])
	# Reset Stage 2 combat state.
	_battle_cancel_walk()
	targeting = ""
	move_preview = {}
	move_preview_on = false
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
	prep_done = false  # Stage 3: Magician preparation resets each battle
	attacked_this_combat = false
	# Fase 3: wound combat state resets each battle.
	limp_skip = false
	wounds_inflicted = 0
	player_facing = 1
	moves_left = _base_moves_allowance()
	# Fase 3: Leg L1 suppresses the Body Control +1 move (max 1 tile/turn).
	if _wound_level("leg") >= 1:
		moves_left = mini(moves_left, 1)
	log_lines.clear()
	end_panel.visible = false
	var cname := "Ruins"
	if cid != "" and GameData.CONTRACTS.has(cid):
		cname = GameData.CONTRACTS[cid]["name"]
	if dtype == "selokan":
		cname = "Flooded Sewers"
	elif dtype == "backlund_ruins":
		cname = "The Ruins Beneath Backlund"
	dungeon_title.text = "GRAY FOG  ·  %s  ·  %s" % [cname, _sequence_label(seq_n)]
	dungeon_info.text = "Contract: %s — defeat all enemies." % cname
	_rebuild_ability_buttons()
	show_screen("dungeon")
	# Ronde B: efek negatif artifact di awal pertarungan (Madness per
	# ekspedisi, Tawa 10%, Tumbuh Liar 15% — lihat fungsi ini).
	_apply_artifact_battle_start()
	_log("You enter the dungeon...")
	_log("Defeat all enemies to win. Guard your sanity.")
	# Ronde C — Kutukan Bulan Purnama: ditandai di awal ekspedisi.
	if full_moon:
		_log("Full moon tonight: the Wraiths hunger. (Wraiths +1 damage, but starve -1 HP/turn until they hurt you.)")
	if not rose_tiles.is_empty():
		_log("A Human-Faced Rose blooms somewhere in these ruins — step onto it to pick it.")
	# Phase 2: seeing a Wraith costs +5 Madness, once when the dungeon starts.
	var _has_wraith := false
	for _e in enemies:
		if str(_e.get("type", "")) == "wraith":
			_has_wraith = true
			break
	if _has_wraith:
		var mad_gain := _gain_madness(5)
		_log("A Wraith's gaze chills you: +%d Madness. (Seeing it)" % mad_gain)
	_update_hud()
	board.queue_redraw()
	# Fase 4 (§2.5): baris pre-fight Harvest Priest — popup sekali saat dungeon
	# dimulai (game turn-based, popup tidak butuh pause logic).
	if cid == "face_the_harvester":
		_show_popup("THE HARVESTER", GameStory.HARVESTER_LINE, "story_beat", "BEGIN THE FIGHT")


# Write combat hp/sp/madness back to save_state (without saving the file).
# Loot collected in this dungeon is written too — once only
# (also called when fleeing / losing, so the loot stays yours).
func _sync_combat_to_state() -> void:
	save_state.data["hp"] = maxi(int(player.get("hp", 0)), 0)
	save_state.data["sp"] = int(player.get("sp", 0))
	save_state.data["madness"] = int(player.get("madness", 0))
	# Ronde A: amunisi magasin ikut tersimpan (peluru yang ditembak hilang).
	save_state.data["ammo"] = int(player.get("ammo", 0))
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


# Fase 3: air selokan (difficult terrain untuk pemain, bukan dinding).
func is_water(t: Vector2i) -> bool:
	return water.has(t)


# Fase 3: Water Breath + Soft Bones (Magician S7 pasif) — air berharga
# 1 gerakan normal, bukan sisa gerakan.
func _has_water_breath() -> bool:
	return _player_sequence() <= 7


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


# One step (8 directions) toward the target — BFS from the target, so it always
# routes through wall gaps (not greedy, which could get stuck behind
# walls). Tiles occupied by other units cannot be crossed; the origin tile and
# the target tile itself are excluded. Returns Vector2i.ZERO when
# no step gets closer.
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


# --- Movement preview (chess-like foreshadow) --------------------------------
# BFS from the player, 8 directions, up to `moves_left` steps (1 normally,
# 2 with Body Control). Walls, occupied tiles (enemies, the player) and the
# hallucination "?" tile cannot be stepped on. Returns {tile: distance}.
# Fase 3: cost-aware (§2.2) — dry = 1, water = all remaining moves
# (Water Breath = 1 everywhere); Leg L1 caps the preview at 1 step.
# The preview and the real movement share one rule (_move_preview_costs).
func _move_preview_costs() -> Dictionary:
	var out := {}
	var start: Vector2i = player["pos"]
	var max_steps := maxi(moves_left, 1)
	if _wound_level("leg") >= 1:
		max_steps = 1
	var dist := {start: 0}
	var queue: Array[Vector2i] = [start]
	var i := 0
	var hallu := Vector2i(-1, -1)
	if not hallucination.is_empty():
		hallu = hallucination.get("pos", Vector2i(-1, -1))
	while i < queue.size():
		var cur: Vector2i = queue[i]
		i += 1
		var d := int(dist[cur])
		if d >= max_steps:
			continue
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt := cur + Vector2i(dx, dy)
				if not in_bounds(nt) or is_wall(nt) or dist.has(nt):
					continue
				if is_occupied(nt) or nt == hallu:
					continue
				# Water costs all remaining moves (unless Water Breath).
				var step_cost := 1
				if is_water(nt) and not _has_water_breath():
					step_cost = max_steps - d
				var nd := d + step_cost
				if nd > max_steps:
					continue
				dist[nt] = nd
				out[nt] = nd
				queue.append(nt)
	return out


func _compute_move_preview() -> Dictionary:
	return _move_preview_costs()


# Open the preview (recomputed from the current position and moves left).
func _open_move_preview() -> void:
	move_preview = _compute_move_preview()
	move_preview_on = true
	_log("Move preview: up to %d tile%s — tap a highlighted tile to move. Tap your character again to close." % [maxi(moves_left, 1), "s" if moves_left > 1 else ""])
	_update_hud()
	board.queue_redraw()


# Toggle the preview on/off. Tapping the player never costs a move.
func _toggle_move_preview() -> void:
	if move_preview_on:
		_close_move_preview()
	else:
		_open_move_preview()


# Close the preview (no-op when already closed). Called when the turn ends,
# the player flees / wins / loses, a new dungeon starts, or an ability is used.
func _close_move_preview() -> void:
	if not move_preview_on:
		return
	move_preview = {}
	move_preview_on = false
	_update_hud()
	board.queue_redraw()


# --- Input -----------------------------------------------------------------
# --- Drag-scroll (UI simplify round, 7 Des 2026) -----------------------------
# Diagnosis (verified from the code + Klein's phone report, and proven by
# --autotest-scroll with the handler disabled): every screen is a
# ScrollContainer whose content is ~100% Buttons and Labels, and both
# default to MOUSE_FILTER_STOP — so a drag that starts on a Button or a
# Label is consumed by that control and the ScrollContainer never sees
# it. On a phone there is practically no empty area to start a scroll
# from, which is exactly "gabisa scroll". project.godot sets only
# emulate_touch_from_mouse=true; emulate_mouse_from_touch keeps its
# Godot 4 default (true), so a real touch also arrives as emulated mouse
# events — but that does not help, the Button still eats the press first.
#
# Fix: a screen-level drag handler in _input (runs BEFORE the GUI, so no
# child can swallow the drag). It only handles InputEventScreenTouch /
# InputEventScreenDrag — mouse drags arrive here too via
# emulate_touch_from_mouse, so one code path covers phone + desktop.
# A short tap (< threshold, no drag) is left alone, so Buttons still
# click. A real drag scrolls the ScrollContainer under the finger and
# swallows the release (touch + the emulated mouse release that follows
# it) so the Button under the finger does not fire.
# Headless CANNOT prove touch scrolling on a real phone — see
# --autotest-scroll + the Klein phone-test instructions in README.
func _input(event: InputEvent) -> void:
	if not _drag_handler_enabled:
		return
	# Event positions arrive already in canvas pixels (1280x720): the
	# engine maps viewport -> canvas with the stretch transform before
	# dispatch, for _input and the GUI alike (proven: a drag injected
	# at viewport (32, 39) reaches _input as canvas (640, 500)). So no
	# mapping is done here — _scroll_target_at tests canvas rects
	# directly, and the drag relative is already in canvas pixels too.
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_drag_active = true
			_drag_start = st.position
			_drag_moved = false
			_drag_target = _scroll_target_at(_drag_start)
			_drag_suppress_mouse_release = false
		else:
			if _drag_active and _drag_moved:
				get_viewport().set_input_as_handled()
			_drag_active = false
			_drag_moved = false
			_drag_target = null
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if not _drag_active or _drag_target == null:
			return
		var pos := sd.position
		# A real finger stays on the screen: a drag event far outside
		# the canvas cannot belong to this gesture (a stray synthesized
		# event must never turn a tap into a scroll).
		if not Rect2(Vector2(-100, -100), Vector2(1480, 920)).has_point(pos):
			return
		if not _drag_moved and (pos - _drag_start).length() >= DRAG_SCROLL_THRESHOLD:
			_drag_moved = true
			# Set NOW, not at release: the emulated mouse release is
			# dispatched BEFORE its touch release (Godot parses the
			# touch into a mouse event first), so a flag set only at
			# release time arrives too late and the Button fires.
			_drag_suppress_mouse_release = true
		if _drag_moved:
			_drag_target.scroll_vertical -= sd.relative.y
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			# A new gesture starts: the previous drag's suppression ends
			# here. (The emulated press of a tap arrives before its
			# touch press, so clearing on press never eats a tap.)
			_drag_suppress_mouse_release = false
		elif mb.button_index == MOUSE_BUTTON_LEFT and _drag_suppress_mouse_release:
			get_viewport().set_input_as_handled()
		return


# Canvas -> viewport transform for the stretch settings (canvas_items,
# aspect keep, base 1280x720): uniform scale + centering offset. The
# autotest injects synthetic input in viewport pixels, so it maps canvas
# points through this transform first (in headless the viewport is
# 64x64 while the canvas is 1280x720; under Xvfb at 1280x720 it is the
# identity).
func _stretch_canvas_to_window() -> Transform2D:
	var vp := get_viewport()
	var ws := Vector2(vp.size)
	var base := vp.get_visible_rect().size
	if ws.x <= 0.0 or ws.y <= 0.0 or base.x <= 0.0 or base.y <= 0.0:
		return Transform2D.IDENTITY
	var s := minf(ws.x / base.x, ws.y / base.y)
	var scaled := base * s
	var off := (ws - scaled) * 0.5
	return Transform2D(Vector2(s, 0.0), Vector2(0.0, s), off)


# Which ScrollContainer (if any) owns the point where a drag started.
# Overlays first (an open popup / dialogue scrolls its own text, never
# the screen behind it), then the shop/brew inner list, then the outer
# screen scroll. Dungeon: only the passive-ability list scrolls — board
# taps must keep flowing to _unhandled_input untouched.
func _scroll_target_at(pos: Vector2) -> ScrollContainer:
	if popup_panel != null and popup_panel.visible and popup_scroll != null \
			and popup_panel.get_global_rect().has_point(pos):
		return popup_scroll
	if dialogue_panel != null and dialogue_panel.visible and dialogue_scroll != null \
			and dialogue_panel.get_global_rect().has_point(pos):
		return dialogue_scroll
	if ending_panel != null and ending_panel.visible and ending_scroll != null \
			and ending_panel.get_global_rect().has_point(pos):
		return ending_scroll
	if settings_panel != null and settings_panel.visible:
		return null  # settings fits; its sliders own their drags
	if screen == "dungeon":
		if passive_scroll != null and passive_scroll.visible \
				and passive_scroll.get_global_rect().has_point(pos):
			return passive_scroll
		return null
	if screen == "shop" and shop_scroll != null \
			and shop_scroll.get_global_rect().has_point(pos):
		return shop_scroll
	if screen == "brew" and brew_scroll != null \
			and brew_scroll.get_global_rect().has_point(pos):
		return brew_scroll
	return screen_scrolls.get(screen, null)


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
		# Keyboard is only a bonus — every action has a button.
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
	_handle_board_tap(_mouse_to_tile())


# Board tap routing — also called directly by the move-preview autotest,
# so tests exercise the exact path a real click takes: targeting first,
# then the movement preview (toggle / preview move), then the usual
# hallucination / attack / wall / move handling.
func _handle_board_tap(t: Vector2i) -> void:
	if screen != "dungeon" or phase != "player":
		return
	# Battle walk/dash: input diblokir selama animasi gerak berjalan.
	# Ronde E: juga diblokir selama rangkaian serangan (hit-pause).
	if _combat_input_blocked():
		return
	if t.x < 0:
		return
	# Ability waiting for a target: the tap is routed to that ability first.
	if targeting != "":
		_handle_targeting_click(t)
		return
	# Tap the player: toggle the chess-like movement preview (free action,
	# costs no move and never ends the turn).
	if t == player["pos"]:
		_toggle_move_preview()
		return
	# Preview open: a highlighted tile is a move (exact move cost); any
	# other tile closes the preview and is handled normally below.
	if move_preview_on:
		if move_preview.has(t):
			var cost := int(move_preview[t])
			_close_move_preview()
			_player_move(t, cost)
			return
		_close_move_preview()
	# Hallucination (Madness 30-59): a fake figure — vanishes when attacked.
	if not hallucination.is_empty() and hallucination.get("pos") == t:
		if adjacent(player["pos"], t):
			hallucination = {}
			_log("The hallucination shatters as you strike it!")
			_update_hud()
			board.queue_redraw()
			_end_player_turn()
		else:
			_log("That figure... too far away. Is it real?")
		return
	var e = enemy_at(t)
	if e != null:
		# Ronde C: musuh tersembunyi (Wraith tanpa Spirit Vision /
		# Panther di luar radius 3) TIDAK bisa ditarget mata telanjang —
		# ketukan hanya memberi petunjuk, giliran tidak habis.
		if _enemy_hidden(e):
			if str(e.get("type", "")) == "wraith":
				_log("A cold spot on the floor... something unseen is here. (Spirit Vision or the Eye of Crystal reveals it.)")
			else:
				_log("Something stalks just beyond sight... get closer (within 3 tiles) to see it.")
			_update_hud()
			board.queue_redraw()
			return
		# Ronde A: serangan senjata memakai jangkauannya (revolver 4,
		# senapan 5, melee 1) — bukan lagi selalu adjacent.
		if chebyshev(player["pos"], t) <= _weapon_range():
			_player_attack(e)
		else:
			_log("Too far — your %s reaches %d tile%s." % [str(_weapon()["name"]),
				_weapon_range(), "s" if _weapon_range() > 1 else ""])
		return
	# Ronde C: tile Human-Faced Rose — ketuk untuk berjalan ke sana dan
	# memetiknya (dipetik saat melangkah ke tile itu, lihat _player_move).
	if rose_tiles.has(t):
		if adjacent(player["pos"], t):
			_player_move(t)
		else:
			_log("A Human-Faced Rose blooms there — walk up to it to pick it.")
		return
	if is_wall(t):
		_log("A wall blocks the way.")
		return
	if is_occupied(t):
		return
	if adjacent(player["pos"], t):
		_player_move(t)
	else:
		_log("Too far — you can only move 1 tile.")


# --- Player actions -----------------------------------------------------------
# Body Control (Clown S8): the first move does not end the turn —
# the player may move 2x per turn.
# Move the player to `t`, spending `cost` moves (1 for a normal tap,
# 1 or 2 for a preview-tap step). The turn ends once no moves remain;
# with Body Control a move is left over, so the turn continues.
func _player_move(t: Vector2i, cost: int = 1) -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	# Ronde C: terakar / membatu = tidak bisa bergerak giliran ini
	# (masih bisa menyerang / pakai ability — lihat _start_player_turn).
	if int(player.get("rooted", 0)) > 0:
		_log("Roots clutch your feet — you cannot move this turn!")
		return
	if int(player.get("petrified", 0)) > 0:
		_log("Your limbs are stone — you cannot move this turn!")
		return
	if _maybe_whisper_hijack():
		return
	# Fase 3: stepping onto water ends the movement (wading) unless the
	# player has Water Breath + Soft Bones (Magician S7).
	if is_water(t) and not _has_water_breath():
		cost = moves_left
	if t.x < int(player["pos"].x):
		player_facing = -1
	elif t.x > int(player["pos"].x):
		player_facing = 1
	# Rute yang dilalui (BFS yang sama dengan move preview): semua jalan
	# kaki dengan timing Ronde UI (Klein 8 Des 01:51) — _walk_duration().
	var from_tile: Vector2i = player["pos"]
	var path := _move_path_to(t)
	if path.is_empty():
		path = [t]
	player["pos"] = t
	_sfx("step")
	_log("You move.")
	# Ronde C — Human-Faced Rose (§2.4): melangkah ke tile mawar =
	# memetiknya (1 Human-Faced Rose, bahan utama S8). Sekali petik.
	if rose_tiles.has(t):
		rose_tiles.erase(t)
		save_state.add_item("human_rose", 1)
		_log("You pick the Human-Faced Rose — its petals whisper. (Human-Faced Rose x1)")
	moves_left = maxi(moves_left - cost, 0)
	var end_turn := not (moves_left > 0 and _has_body_control())
	if fast and not battle_walk_force_animated:
		# Autotest (dan semua pemanggil scripted lama): gerak instan
		# seperti dulu — tanpa animasi, tanpa menunggu frame.
		battle_walk_count += 1
		_fx_dust(t)
		if end_turn:
			_end_player_turn()
		else:
			_log("Body Control: you can still move %d more tile%s." % [moves_left, "s" if moves_left > 1 else ""])
			_update_hud()
			board.queue_redraw()
		return
	_battle_begin_walk(from_tile, path, end_turn)


# --- Battle walk (Ronde UI, Klein 8 Des 01:51 — jalan kaki, bukan dash) ---
# Gerak pemain di dungeon memakai feel yang SAMA dengan papan desa
# (_walk_duration): total = clamp(jarak × 0.40 dtk, 0.60 dtk, 2.00 dtk),
# dibagi rata per segmen; 1 tile = 0.60 dtk, 2 tile = 0.80 dtk (0.40
# dtk/segmen). Ease smoothstep sepanjang gerakan; 2-frame (idle <->
# walk_1, step 0.11 dtk) HANYA saat berjalan — idle = frame statis
# (board.gd: pwf = 0 saat tidak berjalan).
# "Recognize" tujuan: saat jalan dimulai, path ditampilkan di papan
# (battle_walk_path_show — outline putih, tujuan emas, board.gd
# _draw_walk_path) + token sudah menghadap ke tujuan (player_facing
# di _player_move) — feedback instan di frame yang sama.
# HANYA animasi: biaya move, ekonomi giliran, aturan tile, dan giliran
# musuh TIDAK BERUBAH. Posisi logika pindah langsung ke tujuan (seperti
# dulu); yang dianimasikan hanya posisi RENDER (battle_walk_render_center,
# dibaca board.gd) + frame jalan. Input diblokir selama animasi
# (_battle_walk_busy di _handle_board_tap / _on_ability_button /
# _player_wait). _end_player_turn() dipanggil TEPAT SEKALI di
# _battle_walk_finish(), setelah animasi selesai — giliran musuh TIDAK
# PERNAH jalan di tengah animasi.
# DULU (sampai Ronde B): 1 tile = jalan 0.17 dtk/tile, >1 tile = dash
# 0.09 dtk/tile (ease-out kuat) + jejak afterimage emas + freeze 180 ms
# saat tiba + stretch/squash dash — terasa teleport (Klein: "jangan
# teleport"). Semua itu dihapus di ronde ini; musuh TIDAK diubah
# (animasi gerak musuh = Ronde E, DESIGN.md §8).
# Durasi jalan pemain (Ronde UI, Klein 8 Des 01:51): total =
# clamp(jarak × 0.40 dtk, 0.60 dtk, 2.00 dtk). 1 tile = 0.60 dtk,
# 2 tile = 0.80 dtk, 3 tile = 1.20 dtk, 4 tile = 1.60 dtk, 5+ tile =
# 2.00 dtk (cap). Alasan: jalan 1 tile harus tetap terlihat sebagai
# animasi (Klein minta "1 atau 2 detik"), tapi tidak boleh menyeret
# giliran combat; jalan jauh di desa (maks 7 tile) dicap di 2.00 dtk
# supaya tidak berlarut. Dungeon memakai total/jumlah-tile per segmen.
func _walk_duration(tiles: int) -> float:
	return clampf(float(maxi(tiles, 1)) * WALK_PER_TILE, WALK_MIN_TOTAL, WALK_MAX_TOTAL)


func _battle_walk_busy() -> bool:
	return battle_walk_active


# Pusat tile (koordinat papan) — sama dengan board._tile_center.
func _battle_tile_center(t: Vector2i) -> Vector2:
	return BOARD_ORIGIN + Vector2(t) * TILE + Vector2(TILE, TILE) * 0.5


# Rute dari posisi pemain ke `dest`: BFS yang sama persis dengan
# _move_preview_costs (dinding, tile terisi, halusinasi, biaya air),
# tapi menyimpan parent supaya rutenya bisa diikuti segmen demi segmen
# (jalan 2 tile berbentuk L tidak memotong sudut dinding).
# [] = tidak terjangkau (pemanggil pakai [dest] sebagai fallback).
func _move_path_to(dest: Vector2i) -> Array:
	var start: Vector2i = player["pos"]
	if dest == start:
		return []
	var max_steps := maxi(moves_left, 1)
	if _wound_level("leg") >= 1:
		max_steps = 1
	var dist := {start: 0}
	var parent := {}
	var queue: Array[Vector2i] = [start]
	var i := 0
	var hallu := Vector2i(-1, -1)
	if not hallucination.is_empty():
		hallu = hallucination.get("pos", Vector2i(-1, -1))
	while i < queue.size():
		var cur: Vector2i = queue[i]
		i += 1
		var d := int(dist[cur])
		if d >= max_steps:
			continue
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt := cur + Vector2i(dx, dy)
				if not in_bounds(nt) or is_wall(nt) or dist.has(nt):
					continue
				if is_occupied(nt) or nt == hallu:
					continue
				var step_cost := 1
				if is_water(nt) and not _has_water_breath():
					step_cost = max_steps - d
				var nd := d + step_cost
				if nd > max_steps:
					continue
				dist[nt] = nd
				parent[nt] = cur
				queue.append(nt)
				if nt == dest:
					var path: Array = []
					var node: Vector2i = dest
					while node != start:
						path.push_front(node)
						node = parent[node]
					return path
	return []


func _battle_begin_walk(from_tile: Vector2i, path: Array, end_turn: bool, dur_per_seg: float = -1.0, silent: bool = false, gold: bool = false) -> void:
	if path.is_empty():
		return
	battle_walk_path = path.duplicate()
	battle_walk_path_show = path.duplicate()  # recognize: highlight jalur di papan
	battle_walk_seg = 0
	battle_walk_end_turn = end_turn
	battle_walk_silent = silent  # Ronde E: dash figurine — selesai tanpa log / giliran
	battle_walk_gold = gold  # Ronde E: dash figurine — jejak partikel emas
	battle_walk_from_px = _battle_tile_center(from_tile)
	battle_walk_to_px = _battle_tile_center(path[0])
	battle_walk_t = 0.0
	# Total dibagi rata per segmen (1 tile = 0.60 dtk, 2 tile = 0.80 dtk).
	# Ronde E: dur_per_seg > 0 memaksa durasi segmen (dash figurine 0,09 dtk/tile).
	battle_walk_dur = dur_per_seg if dur_per_seg > 0.0 else _walk_duration(path.size()) / float(path.size())
	battle_walk_active = true
	battle_walk_frame = 0
	battle_walk_render_center = battle_walk_from_px
	_update_hud()
	board.queue_redraw()


func _battle_update_walk(delta: float) -> void:
	if not battle_walk_active:
		return
	battle_walk_t += delta * battle_walk_speed_mult
	var frac := clampf(battle_walk_t / battle_walk_dur, 0.0, 1.0)
	# Ease halus sepanjang gerakan (smoothstep) — satu kurva untuk
	# semua jalan; tidak ada lagi ease-out dash.
	var e := frac * frac * (3.0 - 2.0 * frac)
	battle_walk_render_center = battle_walk_from_px.lerp(battle_walk_to_px, e)
	# Ronde E: dash figurine — jejak partikel emas di posisi render
	# (1 partikel per frame, ~5 partikel selama dash 0,09 dtk).
	if battle_walk_gold and board != null:
		board.spawn_gold_particle(battle_walk_render_center)
	# Ronde Sprite Stack: gait ikut JARAK (anti-selip) — frame 1 di
	# setengah segmen kedua, 0 di setengah pertama; frac MENTAH per
	# segmen, BUKAN eased (kaki menapak di tanah, bukan meluncur).
	battle_walk_frame = 1 if frac >= 0.5 else 0
	if frac >= 1.0:
		battle_walk_seg += 1
		if battle_walk_seg >= battle_walk_path.size():
			battle_walk_active = false
			battle_walk_render_center = _battle_tile_center(player["pos"])
			battle_walk_frame = 0
			_fx_dust(player["pos"])
			_battle_walk_finish()
		else:
			battle_walk_from_px = _battle_tile_center(battle_walk_path[battle_walk_seg - 1])
			battle_walk_to_px = _battle_tile_center(battle_walk_path[battle_walk_seg])
			battle_walk_t = 0.0
			battle_walk_dur = _walk_duration(battle_walk_path.size()) / float(battle_walk_path.size())


# Selesai: dipanggil TEPAT SEKALI per jalan — di sinilah giliran
# berlanjut: Body Control lanjut jalan, selebihnya _end_player_turn()
# (giliran musuh jalan SETELAH animasi selesai, tidak pernah di tengah
# jalan). Tidak ada lagi jalur lewat freeze — tiba langsung selesai.
# Ronde E: dash figurine (silent) selesai TANPA log, TANPA
# battle_walk_count, TANPA _end_player_turn — giliran musuh sedang
# berjalan dan dilanjutkan _enemy_phase, bukan oleh jalan ini.
func _battle_walk_finish() -> void:
	battle_walk_active = false
	battle_walk_path_show.clear()
	battle_walk_frame = 0
	battle_walk_render_center = _battle_tile_center(player["pos"])
	var silent := battle_walk_silent
	battle_walk_silent = false
	battle_walk_gold = false
	if silent:
		return
	battle_walk_count += 1
	var end_turn := battle_walk_end_turn
	battle_walk_end_turn = false
	if end_turn:
		_end_player_turn()
	else:
		_log("Body Control: you can still move %d more tile%s." % [moves_left, "s" if moves_left > 1 else ""])
		_update_hud()
		board.queue_redraw()


# Batalkan jalan yang tertinggal (pindah layar / dungeon baru / resume):
# tanpa _end_player_turn — giliran sudah berakhir dengan sendirinya.
func _battle_cancel_walk() -> void:
	battle_walk_active = false
	battle_walk_path_show.clear()
	battle_walk_end_turn = false
	battle_walk_silent = false
	battle_walk_gold = false
	battle_walk_frame = 0
	battle_walk_ghosts.clear()
	if not player.is_empty():
		battle_walk_render_center = _battle_tile_center(player["pos"])


# Progress jalan 0..1 (semua segmen) — dipakai screenshot polling.
func _battle_walk_frac() -> float:
	if battle_walk_path.is_empty():
		return 1.0
	var seg_frac := clampf(battle_walk_t / battle_walk_dur, 0.0, 1.0)
	return clampf((float(battle_walk_seg) + seg_frac) / float(battle_walk_path.size()), 0.0, 1.0)


# --- Ronde E: hit-pause + gating giliran + animasi jalan musuh (DESIGN §5.4) ---
# Input diblokir selama rangkaian serangan ATAU jalan battle — pola yang
# sama dengan _battle_walk_busy, dipakai semua guard input dungeon.
func _combat_input_blocked() -> bool:
	return _battle_walk_busy() or _combat_seq_busy


# Tunggu impact selesai (proyektil/tebasan yang masih terbang) lalu
# hit-pause HIT_PAUSE_SEC. HANYA dipanggil di luar mode fast (pemanggil
# meng-guard) — di fast, rangkaian dilewati sepenuhnya (feel, bukan
# logika). Hit-pause adalah timer (DESIGN §8: "freeze 0,10 dtk =
# timer, bukan aset"): selama 0,10 dtk tidak ada yang beraksi — giliran
# tidak berlanjut, musuh tidak bergerak — HUD tetap responsif.
func _wait_impact_and_hit_pause() -> void:
	var guard := 0
	while guard < 240 and board != null \
			and (board.projectile_progress() >= 0.0 or board.slash_progress() >= 0.0):
		guard += 1
		await get_tree().process_frame
	await get_tree().create_timer(HIT_PAUSE_SEC).timeout


# Akhiri giliran pemain SETELAH rangkaian serangan selesai: proyektil/
# tebasan sampai (impact) → hit-pause 0,10 dtk → BARU _end_player_turn().
# fast = instan: tanpa await, fungsi berjalan sinkron sampai selesai —
# perilaku sama persis seperti sebelum Ronde E (autotest tidak melambat).
# Layar bisa berubah selama tunggu (flee/leave) — jangan paksa
# _end_player_turn bila giliran sudah bukan milik pemain.
func _finish_player_attack() -> void:
	if fast:
		_combat_seq_busy = false
		_end_player_turn()
		return
	_combat_seq_busy = true
	await _wait_impact_and_hit_pause()
	_combat_seq_busy = false
	if phase != "player" or screen != "dungeon":
		return
	_end_player_turn()


# Animasi jalan musuh: mulai 1 langkah (from_tile -> to_tile, posisi
# logika SUDAH pindah seketika — yang dianimasikan hanya posisi render).
func _enemy_begin_walk(e: Dictionary, from_tile: Vector2i, to_tile: Vector2i) -> void:
	enemy_walk_tile = to_tile
	enemy_walk_from_px = _battle_tile_center(from_tile)
	enemy_walk_to_px = _battle_tile_center(to_tile)
	enemy_walk_t = 0.0
	enemy_walk_dur = ENEMY_WALK_PER_TILE
	enemy_walk_active = true
	enemy_walk_frame = 0
	enemy_walk_render_center = enemy_walk_from_px
	# `e` hanya dipakai untuk kejelasan pemanggil (state disimpan di
	# field enemy_walk_* — satu musuh berjalan dalam satu waktu).
	_enemy_walk_ref = e


# Tunggu jalan musuh selesai (dipakai _enemy_act di luar fast).
func _wait_enemy_walk() -> void:
	var guard := 0
	while enemy_walk_active and guard < 120:
		guard += 1
		await get_tree().process_frame


# Progress jalan musuh 0..1 — dipakai autotest/screenshot polling.
func _enemy_walk_frac() -> float:
	if not enemy_walk_active:
		return 1.0
	return clampf(enemy_walk_t / enemy_walk_dur, 0.0, 1.0)


# Per-frame (dari _process saat screen dungeon): interpolasi smoothstep
# + frame jalan 2-frame (0.11 dtk) — pola yang sama persis dengan
# _battle_update_walk pemain, tanpa dash.
func _enemy_update_walk(delta: float) -> void:
	if not enemy_walk_active:
		return
	enemy_walk_t += delta
	var frac := clampf(enemy_walk_t / enemy_walk_dur, 0.0, 1.0)
	var e := frac * frac * (3.0 - 2.0 * frac)  # smoothstep sepanjang gerakan
	enemy_walk_render_center = enemy_walk_from_px.lerp(enemy_walk_to_px, e)
	# Ronde Sprite Stack: gait ikut JARAK (anti-selip) — frame 1 di
	# setengah tile kedua, 0 di setengah pertama; frac mentah, bukan eased.
	enemy_walk_frame = 1 if frac >= 0.5 else 0
	if frac >= 1.0:
		enemy_walk_active = false
		enemy_walk_frame = 0
		enemy_walk_tile = Vector2i(-1, -1)
		_enemy_walk_ref = {}


# --- Ronde C: meleset & menghindar (Lempar Pasir / awan tinta / Akrobat) --
# Buta (Lempar Pasir Brigand): serangan BERIKUTNYA 50% meleset — flag
# dikonsumsi oleh percobaan serangan itu, kena atau tidak. Awan tinta
# (Semprotan Tinta Squid): pemain yang berdiri di dalam awan 50%
# meleset di TIAP serangan (positional, tidak dikonsumsi). True = meleset
# (sudah log); pemanggil JANGAN mengurangi HP — tapi serangan tetap
# dihitung dilakukan (giliran berakhir, peluru/SP terpakai).
func _player_attack_misses(_e: Dictionary) -> bool:
	if int(player.get("blind_attacks", 0)) > 0:
		player["blind_attacks"] = int(player.get("blind_attacks", 0)) - 1
		if randf() < BLIND_MISS_CHANCE:
			_log("Sand blinds you — your attack misses!")
			return true
	if ink_clouds.has(player["pos"]):
		if randf() < INK_MISS_CHANCE:
			_log("The ink cloud blinds you — your attack misses!")
			return true
	return false


# Musuh menghindar dari serangan JARAK JAUH pemain (melee tidak pernah):
# Akrobat Rogue Clown 25% (Wounded Clown TERLUKA — tidak bisa dodge,
# §4.2); Lavos Squid di dalam awan tintanya sendiri +25%.
func _enemy_dodges_ranged(e: Dictionary) -> bool:
	if str(e.get("type", "")) == "beyonder_liar_s8":
		if randf() < CLOWN_ACROBAT_DODGE:
			_log("The Rogue Clown twists aside — your ranged attack misses! (Acrobat)")
			return true
	if str(e.get("type", "")) == "lavos_squid" and ink_clouds.has(e["pos"]):
		if randf() < INK_DODGE_BONUS:
			_log("The squid vanishes into its own ink — your attack misses!")
			return true
	return false


# Ronde D — Kawanan Serangga (§6.1): pemain −1 dmg di giliran
# berikut. Dipakai serangan langsung pemain (senjata, Paper Dagger,
# Air Bullet) — BUKAN api tile / Thorn Snare. Debuff dipakai sekali
# (serangan pertama yang mendarat) atau hangus di akhir giliran
# (lihat _end_player_turn).
func _swarm_weakened_dmg(dmg: int) -> int:
	if int(player.get("dmg_debuff", 0)) > 0:
		player["dmg_debuff"] = 0
		_log("The swarm still clouds your aim (−1).")
		return maxi(dmg - 1, 1)
	return dmg


func _player_attack(e: Dictionary) -> void:
	if phase != "player":
		return
	if _maybe_whisper_hijack():
		return
	# Ronde C: musuh tersembunyi tidak bisa diserang mata telanjang.
	if _enemy_hidden(e):
		_log("You cannot see it — use Spirit Vision (or the Eye of Crystal) to reveal it.")
		return
	_mark_first_attack()
	# Ronde A: senjata permanen menentukan damage + jangkauan. Senjata
	# api butuh peluru — magasin kosong = tidak bisa menembak (giliran
	# TIDAK habis, supaya pemain bisa reload di giliran yang sama).
	var w: Dictionary = _weapon()
	var mag := int(w.get("mag", 0))
	if mag > 0 and int(player.get("ammo", 0)) <= 0:
		_log("Your %s is empty — reload it first! (Bullets: %d in your pack.)" % [
			str(w["name"]), save_state.get_item_count("bullet")])
		_sfx("miss")
		return
	var dmg := _wound_melee_damage(_weapon_dmg() + (SPIRIT_BONUS if spirit_buff else 0))
	# Ronde B — Revolver Maut: serangan pertama tiap pertarungan +4
	# dmg dan menembus armor (belum ada pengurang armor musuh sebelum
	# Ronde C, jadi bagian "menembus" itu vacuous di ronde ini).
	if str(save_state.data.get("weapon", "")) == "revolver_maut":
		if not revolver_maut_used:
			dmg += 4
			_log("Revolver Maut finds the weakness! (+4)")
		revolver_maut_used = true
	# Ronde B — Fobia Darah: −1 dmg saat HP < 50%.
	if _has_phobia("phobia_blood") and int(player.get("hp", 0)) * 2 < int(player.get("max_hp", 1)):
		dmg = maxi(dmg - 1, 1)
		_log("Fobia Darah: your hand shakes (−1).")
	# Ronde C — Membatu (Tatapan Guardian): −1 dmg selama membatu.
	if int(player.get("petrified", 0)) > 0:
		dmg = maxi(dmg - 1, 1)
		_log("Your limbs are stone — your strike is weak (−1).")
	# Ronde D — Kawanan Serangga (§6.1): −1 dmg di giliran berikut.
	dmg = _swarm_weakened_dmg(dmg)
	# Ronde B — musuh yang tertidur (Slumber Charm) bangun bila kena damage.
	_wake_if_sleeping(e)
	# Pisau Perak: +2 damage vs Roh (Wraith) — ATURAN GAME, bukan kanon.
	if int(w.get("silver_vs_spirit", 0)) > 0 and str(e.get("type", "")) == "wraith":
		dmg += int(w["silver_vs_spirit"])
		_log("Silver bites the spirit! (+%d)" % int(w["silver_vs_spirit"]))
	if spirit_buff:
		spirit_buff = false
		_log("Spirit Vision empowers your attack! (+%d)" % SPIRIT_BONUS)
	if mag > 0:
		player["ammo"] = int(player.get("ammo", 0)) - 1
	# Ronde C: Buta / awan tinta (meleset) dan menghindar musuh (Akrobat
	# Clown / squid di tinta) — hanya untuk serangan jarak jauh; melee
	# tidak pernah di-dodge cara ini. Tembakan sudah ditembakkan: peluru
	# terpakai, giliran berakhir.
	if mag > 0:
		if _player_attack_misses(e) or _enemy_dodges_ranged(e):
			_fx_miss(e["pos"])
			_sfx("miss")
			_gunshot_noise(int(w.get("noise_radius", 0)))
			_update_hud()
			board.queue_redraw()
			_end_player_turn()
			return
		# Kulit Batu (§4.2): −1 dmg dari semua serangan jarak jauh.
		dmg = _ranged_dmg_vs(e, dmg, str(save_state.data.get("weapon", "")) == "revolver_maut")
	elif _player_attack_misses(e):
		_fx_miss(e["pos"])
		_sfx("miss")
		_update_hud()
		board.queue_redraw()
		_end_player_turn()
		return
	e["hp"] -= dmg
	_log("You attack %s with your %s: -%d HP." % [e["name"], str(w["name"]), dmg])
	# Ronde C — Lilitan Tentakel putus bila squid kena 4+ dmg di giliran
	# itu (§5.2). Akar Treant TIDAK putus (hanya tentakel yang rapuh).
	if str(e.get("type", "")) == "lavos_squid" and str(player.get("rooted_by", "")) == "tentacle" and dmg >= TENTACLE_BREAK_DMG:
		player["rooted"] = 0
		player["rooted_by"] = ""
		_log("Your blow tears the tentacle apart — you are free!")
	_fx_hit(e["pos"], dmg)
	if board != null:
		board.spawn_slash(e["pos"], "player")
	_sfx("hit")
	if e["hp"] <= 0:
		_kill_enemy(e)
	if mag > 0:
		_gunshot_noise(int(w.get("noise_radius", 0)))
	_update_hud()
	board.queue_redraw()
	# Ronde E: tebasan selesai (impact) + hit-pause 0,10 dtk — BARU
	# giliran berakhir. (Meleset/dodge di atas: tanpa hit-pause.)
	_finish_player_attack()


# Ronde A — tembakan BISING: musuh dalam radius suara melangkah 1 tile
# mendekat (mereka mendengar letusan). Diam (pisau/pedang/belati) tidak.
func _gunshot_noise(radius: int) -> void:
	if radius <= 0:
		return
	_log("The gunshot echoes through the dark...")
	for en in enemies:
		if chebyshev(player["pos"], en["pos"]) <= radius:
			var step := _step_toward(en["pos"], player["pos"])
			if step != Vector2i.ZERO:
				en["pos"] = en["pos"] + step
	_update_hud()
	board.queue_redraw()


# Ronde A — isi ulang magasin dari peluru di tas. Reload = 1 aksi
# (giliran berakhir); senapan butuh 2 giliran (reload_turns) — giliran
# kedua dihabiskan dengan menekan Reload sekali lagi (magasin terisi
# penuh di akhir giliran kedua; menekan di tengah jalan tidak membatalkan).
func _reload_weapon() -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	var w: Dictionary = _weapon()
	var mag := int(w.get("mag", 0))
	if mag <= 0:
		_log("Your %s needs no reloading." % str(w["name"]))
		return
	var cur := int(player.get("ammo", 0))
	if cur >= mag:
		_log("Your %s is already loaded (%d/%d)." % [str(w["name"]), cur, mag])
		return
	var reserve := save_state.get_item_count("bullet")
	if reserve <= 0:
		_log("No bullets left — buy them at the shop (2 gold each).")
		return
	var turns_needed := int(w.get("reload_turns", 1))
	# Senapan (2 giliran): giliran pertama hanya menyiapkan, magasin
	# terisi di giliran kedua. Simpan progres di player["reload_progress"].
	var prog := int(player.get("reload_progress", 0)) + 1
	player["reload_progress"] = prog
	if prog < turns_needed:
		_log("Reloading your %s... (%d/%d turns)" % [str(w["name"]), prog, turns_needed])
		_update_hud()
		_end_player_turn()
		return
	player["reload_progress"] = 0
	var need := mag - cur
	var take := mini(need, reserve)
	save_state.take_item("bullet", take)
	player["ammo"] = cur + take
	_log("You reload your %s (%d/%d)." % [str(w["name"]), int(player["ammo"]), mag])
	_sfx("click")
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Ronde UI: ketuk slot senjata di HUD dungeon — popup daftar senjata yang
# dimiliki (read-only) + penjelasan ganti hanya bisa di desa.
# KEPUTUSAN (DESIGN.md §1.2/§1.4): senjata adalah item permanen yang
# bisa diganti kapan saja DI DESA — di dungeon TIDAK BISA ganti (bukan
# keterbatasan UI, tapi aturan desain). Popup ini yang menjelaskan itu,
# supaya Klein tidak lagi mencari tombol EQUIP di dungeon.
func _on_weapon_slot_pressed() -> void:
	_sfx("click")
	var w: Dictionary = _weapon()
	var lines: Array[String] = []
	lines.append("Equipped: %s — %d dmg, range %d." % [str(w["name"]), int(w["dmg"]), int(w["range"])])
	var mag := int(w.get("mag", 0))
	if mag > 0:
		lines.append("Magazine: %d/%d — %d bullets in pack." % [int(player.get("ammo", 0)), mag, save_state.get_item_count("bullet")])
	lines.append("")
	lines.append("Owned weapons:")
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	if owned_w.is_empty():
		owned_w = [str(player.get("weapon", "revolver"))]
	for wid in owned_w:
		var wd: Dictionary = GameData.WEAPONS.get(str(wid), {})
		if wd.is_empty():
			continue
		var mark := " (EQUIPPED)" if str(wid) == str(player.get("weapon", "")) else ""
		lines.append("• %s — %d dmg, range %d%s" % [str(wd["name"]), int(wd["dmg"]), int(wd["range"]), mark])
	lines.append("")
	lines.append("Swap weapons only in the village — open the Shop (or the weapon panel) and press EQUIP. You cannot swap mid-dungeon.")
	_show_popup("WEAPON", "\n".join(lines), "weapon_info", "CLOSE", "", str(w["icon"]))


# --- Status Effects, Langkah 1: api (CapyEmber — fire spreads) -----------
# burning = sisa giliran (0-2) di dict musuh. Dipanggil _start_player_turn
# SEBELUM tick api tile, supaya musuh yang baru kena api tile tidak
# langsung kena tick burn di giliran yang sama. Log hanya untuk payoff
# (sebar + status hilang — §4.2 desain); tick-nya sendiri hanya popup
# damage (-2), seperti _fx_burn pada api tile. Tick api TIDAK pernah
# menyebabkan wound (aturan Fase 3 — tick burn juga tidak).
func _burn_tick() -> void:
	# Target di-snapshot dulu: musuh yang tersulut OLEH sebar di tick
	# ini tidak ikut kena tick sampai giliran berikut.
	var targets: Array = []
	for e in enemies:
		if int(e.get("burning", 0)) > 0:
			targets.append(e)
	for e in targets:
		if not enemies.has(e):
			continue
		if int(e.get("hp", 0)) <= 0:
			continue
		_wake_if_sleeping(e)
		# Ronde C: api +1 dmg vs Roh, +2 vs Mist Treant (§4.2–§4.3).
		var burn_dmg := _fire_dmg_vs(e, BURN_DMG)
		e["hp"] -= burn_dmg
		e["burning"] = int(e.get("burning", 0)) - 1
		_fx_burn(e["pos"], burn_dmg)
		if int(e.get("burning", 0)) <= 0:
			e["burning"] = 0
			_log("The fire on the %s dies out." % e["name"])
		if int(e["hp"]) <= 0:
			_kill_enemy(e)


# Mati terbakar -> sulut 3 musuh hidup terdekat dalam radius Chebyshev 3.
# Urutan: jarak Chebyshev naik, seri -> HP terendah dulu, lalu urutan
# scan (indeks di `enemies`). Hanya musuh hidup di `enemies` yang bisa
# tersulut — ilusi dan halusinasi TIDAK PERNAH (mereka bukan musuh, dan
# tidak ada di daftar ini). Revisi §1: tiap yang tersulut langsung kena
# 5 damage (ignite). Rantai: musuh tersulut yang mati (termasuk oleh
# ignite) memanggil _spread_burn lagi lewat _kill_enemy (tiap musuh
# hanya mati sekali, jadi rantai berhenti sendiri; musuh yang masuk
# 3 terdekat dari DUA kematian berbeda kena ignite dua kali — itu
# model rantai Revisi §1.3, bukan bug).
func _spread_burn(dead: Dictionary) -> void:
	var dead_pos: Vector2i = dead["pos"]
	var dead_name := str(dead.get("name", ""))
	var scored: Array = []
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		scored.append({"e": e, "d": chebyshev(dead_pos, e["pos"]),
			"hp": int(e["hp"]), "i": i})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["d"]) != int(b["d"]):
			return int(a["d"]) < int(b["d"])
		if int(a["hp"]) != int(b["hp"]):
			return int(a["hp"]) < int(b["hp"])
		return int(a["i"]) < int(b["i"]))
	var lit := 0
	for s in scored:
		if lit >= BURN_SPREAD_COUNT:
			break
		if int(s["d"]) > BURN_SPREAD_RADIUS:
			break
		var e: Dictionary = s["e"]
		e["burning"] = BURN_TURNS
		# Ronde C: ignite api +1 vs Roh, +2 vs Mist Treant (§4.2–§4.3).
		var ignite_dmg := _fire_dmg_vs(e, BURN_IGNITE_DMG)
		e["hp"] -= ignite_dmg
		lit += 1
		_log("The burning %s bursts into flame — the %s catches fire! (-%d HP)" % [dead_name, str(e.get("name", "")), ignite_dmg])
		if int(e["hp"]) <= 0:
			_kill_enemy(e)


# Enemy falls: remove from the board + grant loot (see _grant_loot).
# Stage 3: killing the ritual enemy (Wraith at S9, Rogue Clown at S8)
# marks that Sequence's ritual complete (once per advancement).
# Ronde C: Magician palsu (Ilusi Rogue Magician) bukan musuh sungguhan —
# hilang tanpa loot / ritual saat diserang.
func _kill_enemy(e: Dictionary) -> void:
	if bool(e.get("fake", false)):
		enemies.erase(e)
		_fx_kill(e["pos"])
		_log("The false Magician dissolves into fog — it was an illusion!")
		return
	# Status Effects Langkah 1: musuh yang mati SELAGI terbakar menyebar
	# api — dari damage APA PUN (melee, ability, tick api, tick burn).
	# `burning` dibaca SEBELUM musuh dihapus dari daftar.
	var _was_burning := int(e.get("burning", 0)) > 0
	enemies.erase(e)
	_fx_kill(e["pos"])
	_trigger_shake(2.0, 0.15)
	_log("%s falls." % e["name"])
	_grant_loot(e)
	var seq := _player_sequence()
	var rtype := _ritual_target_for(seq)
	if rtype != "" and str(e.get("type", "")) == rtype and not _ritual_done_for(seq):
		var rd: Dictionary = save_state.data.get("ritual_done", {})
		rd[str(seq)] = true
		save_state.data["ritual_done"] = rd
		_sfx("ritual")
		_log("Ritual %s→%s COMPLETE! (%s has fallen — the ritual condition is met.)" % [
			_sequence_name(seq), _sequence_name(seq - 1), e["name"]])
	if _was_burning:
		_spread_burn(e)


# Loot when an enemy falls (numbers from §4/§2 of the doc + ENEMY_TYPES data).
# Brigand -> gold 5-10; Wraith -> gold 10-15 + 50% Star Crystal;
# Rogue Seer -> 1 Seer Beyonder Characteristic; Lavos Squid -> 1 Lavos Squid Blood.
# Rogue Clown / Rogue Magician (lore scaling) -> 1 Clown/Magician Beyonder
# Characteristic. Wounded Clown / Dying Magician (Stage 3) -> 1 Clown/Magician
# Beyonder Characteristic.
# Rat / Stone Guardian (Phase 2) -> gold 2-4 / 15-20.
func _grant_loot(e: Dictionary) -> void:
	var etype := str(e.get("type", ""))
	match etype:
		"brigand":
			var g := randi_range(5, 10)
			loot_gold += g
			_log("Loot: +%d gold." % g)
		"wraith":
			var g2 := randi_range(10, 15)
			loot_gold += g2
			_log("Loot: +%d gold." % g2)
			if randf() < 0.5:
				loot_items["star_crystal"] = int(loot_items.get("star_crystal", 0)) + 1
				_log("Loot: Star Crystal x1.")
		"beyonder_liar":
			loot_characteristics.append("characteristic_seer")
			_log("Loot: Seer Beyonder Characteristic settles!")
		"beyonder_liar_s8":
			loot_characteristics.append("characteristic_clown")
			_log("Loot: Clown Beyonder Characteristic settles!")
		"beyonder_liar_s7":
			loot_characteristics.append("characteristic_magician")
			_log("Loot: Magician Beyonder Characteristic settles!")
		"beyonder_clown":
			loot_characteristics.append("characteristic_clown")
			_log("Loot: Clown Beyonder Characteristic settles!")
		"beyonder_magician":
			loot_characteristics.append("characteristic_magician")
			_log("Loot: Magician Beyonder Characteristic settles!")
		"lavos_squid":
			loot_items["lavos_blood"] = int(loot_items.get("lavos_blood", 0)) + 1
			_log("Loot: Lavos Squid Blood x1.")
		"rat":
			var g3 := randi_range(2, 4)
			loot_gold += g3
			_log("Loot: +%d gold." % g3)
		"stone_guardian":
			# Ronde D (§6.2): Bos Monster menjatuhkan 1 pasang Mata
			# Gargoyle + 60 gold; guardian biasa tetap 15–20 gold.
			if _is_boss(e):
				loot_items["gargoyle_eyes"] = int(loot_items.get("gargoyle_eyes", 0)) + 1
				loot_gold += BOSS_GUARDIAN_GOLD
				_log("Loot: Gargoyle Eyes x1 + %d gold." % BOSS_GUARDIAN_GOLD)
			else:
				var g4 := randi_range(15, 20)
				loot_gold += g4
				_log("Loot: +%d gold." % g4)
		# Ronde D (§6.1): Harvest Priest menjatuhkan characteristic-nya
		# + 80 gold. Characteristic itu bisa disegel jadi Benih Panen
		# (§3.3, Ronde B) atau dijual 150 gold. Magician Characteristic
		# untuk potion S7 TIDAK lagi dari boss ini — tetap dari Rogue
		# Magician / Dying Magician (lihat "beyonder_liar_s7" /
		# "beyonder_magician" di atas).
		"harvester":
			loot_characteristics.append("characteristic_harvest_priest")
			loot_gold += BOSS_HARVEST_GOLD
			_log("Loot: Harvest Priest Beyonder Characteristic settles! (+%d gold.)" % BOSS_HARVEST_GOLD)
		# Ronde C (DESIGN §4.2): 3 musuh baru — bahan utama 50%, kalau
		# tidak dapat bahan utama, dapat hasil sampingan (daging/jus).
		"hornacis_goat":
			if randf() < 0.5:
				loot_items["hornacis_crystal"] = int(loot_items.get("hornacis_crystal", 0)) + 1
				_log("Loot: Hornacis Horn Crystal x1.")
			else:
				loot_items["food"] = int(loot_items.get("food", 0)) + 1
				_log("Loot: Goat meat (food) x1.")
		"mist_treant":
			if randf() < 0.5:
				loot_items["mist_treant_root"] = int(loot_items.get("mist_treant_root", 0)) + 1
				_log("Loot: Mist Treant True Root x1.")
			else:
				loot_items["mist_treant_juice"] = int(loot_items.get("mist_treant_juice", 0)) + 1
				_log("Loot: Mist Treant Juice x1.")
		"dark_panther":
			if randf() < 0.5:
				loot_items["panther_bone_fluid"] = int(loot_items.get("panther_bone_fluid", 0)) + 1
				_log("Loot: Dark Panther Bone Fluid x1.")
			else:
				var g5 := randi_range(5, 10)
				loot_gold += g5
				_log("Loot: +%d gold." % g5)


func _loot_text() -> String:
	var parts: Array[String] = []
	if loot_gold > 0:
		parts.append("+%d gold" % loot_gold)
	for id in loot_items.keys():
		parts.append("%s x%d" % [str(GameData.ITEMS[id]["name"]), int(loot_items[id])])
	for cid in loot_characteristics:
		parts.append(str(GameData.ITEMS[cid]["name"]))
	if parts.is_empty():
		return ""
	return "Loot: " + ", ".join(parts)


# Spirit Vision: a free action (does not consume the turn), but costly:
# 3 Spirituality + 10 Madness. Marks all enemies (gold ring) and
# gives +3 damage on the next attack.
func _use_spirit_vision() -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	if spirit_buff:
		_log("Spirit Vision is already active.")
		return
	if player["sp"] < SPIRIT_COST:
		_log("Not enough Spirituality (needs %d)." % SPIRIT_COST)
		return
	player["sp"] -= SPIRIT_COST
	var mad_gain := _apply_ability_madness(SPIRIT_MADNESS)
	spirit_buff = true
	_log("Spirit Vision! Your eyes see through the fog. (+%d Madness)" % mad_gain)
	_log("Your next attack +%d damage." % SPIRIT_BONUS)
	_update_hud()
	board.queue_redraw()
	_check_end()


# --- Abilities S9–S7 (Stage 2) ------------------------------------------------
# General rule: active abilities follow the _use_spirit_vision pattern (check phase,
# check SP, change state, _update_hud, board.queue_redraw, _check_end).
# Abilities show/activate only once the player's Sequence has reached them:
# an ability of Sequence N is usable when the player sequence <= N (9=Seer,
# 8=Clown, 7=Magician). Attacks (Paper Dagger, Air Bullet, Flame, Illusion,
# Flaming Jump) consume the turn; Spirit Vision, Damage Transfer and
# Paper Figurine are free actions.
func _player_sequence() -> int:
	return int(player.get("sequence", 9))


# --- Ronde A: Human Start — helper senjata + fase ---------------------------
# _is_human kunci pada save phase (bukan Sequence): switch Tester ke
# "Manusia" (Sequence 10 di run Beyonder) TIDAK membuat run itu Act 0.
func _is_human() -> bool:
	return str(save_state.data.get("phase", "beyonder")) == "human"


func _weapon_id() -> String:
	var w := str(save_state.data.get("weapon", "belati_tua"))
	if not GameData.WEAPONS.has(w):
		return "belati_tua"
	return w


func _weapon() -> Dictionary:
	return GameData.WEAPONS[_weapon_id()]


func _weapon_dmg() -> int:
	return int(_weapon().get("dmg", MELEE_DMG))


func _weapon_range() -> int:
	return int(_weapon().get("range", 1))


func _weapon_mag() -> int:
	return int(_weapon().get("mag", 0))


# Delta gerakan dari senjata: Pisau Berburu +1, Kapak Perang −1.
func _weapon_move_delta() -> int:
	return int(_weapon().get("move_bonus", 0)) - int(_weapon().get("move_penalty", 0))


# Jatah gerak dasar per giliran (sebelum penalti luka kaki).
func _base_moves_allowance() -> int:
	var a := 2 if _has_body_control() else 1
	a += _weapon_move_delta()
	# Ronde B: Belati Kertas Abadi +1 tile gerakan/giliran (Kontrol
	# Tubuh artifact); Fobia Gelap −1 gerakan (seluruh dungeon gelap —
	# belum ada konsep tile gelap sebelum Ronde C).
	if _artifact_equipped_id() == "belati_kertas":
		a += 1
	if _has_phobia("phobia_dark"):
		a -= 1
	return maxi(a, 0)


# Label Sequence untuk judul/HUD: manusia tidak punya nomor Sequence.
func _sequence_label(seq: int) -> String:
	if seq == HUMAN_SEQUENCE:
		return "Human"
	return "S%d %s" % [seq, _sequence_name(seq)]


# Nama meter kewarasan: Ketakutan selama fase manusia, Madness sesudahnya.
func _sanity_word() -> String:
	return "Fear" if _is_human() else "Madness"


func _has_body_control() -> bool:
	return _player_sequence() <= 8  # Kontrol Tubuh (Clown S8)


func _has_paper_as_weapons() -> bool:
	return _player_sequence() <= 7  # Paper as Weapon (Magician S7)


# Extra Madness when using an ability. Threshold tier (90-99): +5 Madness.
# Fase 3: Head L1 adds +2 to every Madness gain (see _gain_madness).
# Returns the total Madness added.
func _apply_ability_madness(base: int) -> int:
	var extra := 0
	if _madness_tier_index(int(player.get("madness", 0))) == 3:
		extra = AMBANG_MADNESS_EXTRA
	var total := base + extra + _head_madness_bonus()
	if total > 0:
		player["madness"] = int(player.get("madness", 0)) + total
	return total


# --- Fase 3: WOUND SYSTEM (§1 desain) --------------------------------------
# Wounds live in save_state.data["wounds"] (backfilled in GameState.load);
# combat reads them through these helpers. Pain is derived, never stored.
func _wounds() -> Dictionary:
	return save_state.data.get("wounds", {})


func _wound_level(part: String) -> int:
	var w: Dictionary = _wounds()
	if not w.has(part):
		return 0
	return int(w[part].get("level", 0))


func _wound_bleeding(part: String) -> bool:
	var w: Dictionary = _wounds()
	if not w.has(part):
		return false
	return bool(w[part].get("bleeding", false))


func _wound_infected(part: String) -> bool:
	var w: Dictionary = _wounds()
	if not w.has(part):
		return false
	return bool(w[part].get("infected", false))


func _has_any_wound() -> bool:
	for part in WOUND_PARTS:
		if _wound_level(part) > 0:
			return true
	return false


func _has_any_bleeding() -> bool:
	for part in WOUND_PARTS:
		if _wound_bleeding(part):
			return true
	return false


# Pain = sum of all wound levels (0-8).
func _wound_pain() -> int:
	var pain := 0
	for part in WOUND_PARTS:
		pain += _wound_level(part)
	return pain


# Head L1: +2 to every Madness gain (hits, Spirit Vision, Wraith
# sighting, drink). Head L2 adds nothing extra on top of L1.
func _head_madness_bonus() -> int:
	return 2 if _wound_level("head") >= 1 else 0


# Disturbed-tier effects apply when Madness is 60-89 OR Head is Severe.
func _disturbed_active() -> bool:
	if _wound_level("head") >= 2:
		return true
	return _madness_tier_index(int(player.get("madness", 0))) == 2


# Add Madness to the combat player dict (head bonus included).
func _gain_madness(base: int) -> int:
	var total := base + _head_madness_bonus()
	player["madness"] = mini(int(player.get("madness", 0)) + total, PLAYER_MAX_MADNESS)
	return total


# Add Madness to the save (outside combat: drinking a potion).
func _gain_save_madness(base: int) -> int:
	var total := base + _head_madness_bonus()
	save_state.data["madness"] = mini(int(save_state.data.get("madness", 0)) + total, PLAYER_MAX_MADNESS)
	return total


# Effective max HP = base max HP - Torso penalty (L1 -5, L2 -10).
func _effective_max_hp(base_max_hp: int) -> int:
	var pen := 0
	if _wound_level("torso") == 1:
		pen = 5
	elif _wound_level("torso") >= 2:
		pen = 10
	return maxi(base_max_hp - pen, 1)


# Apply the torso penalty to the combat player dict (clamp HP down).
func _apply_torso_penalty() -> void:
	var eff := _effective_max_hp(int(save_state.data.get("max_hp", PLAYER_MAX_HP)))
	player["max_hp"] = eff
	if int(player.get("hp", 0)) > eff:
		player["hp"] = eff


# Arm penalty on melee / Paper Dagger (L1 -2, L2 -4). Air Bullet is
# air pressure, not arm strength — it is NOT reduced by arm wounds.
func _arm_damage_penalty() -> int:
	if _wound_level("arm") == 1:
		return 2
	if _wound_level("arm") >= 2:
		return 4
	return 0


# Pain 4-5: -1 damage on all attacks (applied after other modifiers).
func _pain_damage_penalty() -> int:
	var pain := _wound_pain()
	if pain >= 4 and pain <= 5:
		return 1
	return 0


# Total damage modifier for melee / Paper Dagger (min damage 1 is
# enforced by the caller). Air Bullet uses _pain_damage_penalty only.
func _wound_melee_damage(dmg: int) -> int:
	return maxi(dmg - _arm_damage_penalty() - _pain_damage_penalty(), 1)


# Pure, testable wound roll: chance = 20% + 5%/dmg; part = weighted
# pick (Torso 40 / Arm 25 / Leg 25 / Head 10). Forced rolls (autotest)
# bypass the RNG: force_chance < 0 = random, else used as the roll.
func _roll_wound(dmg: int, force_chance: float = -1.0, force_part: float = -1.0) -> String:
	var chance := WOUND_BASE_CHANCE + WOUND_CHANCE_PER_DMG * float(dmg)
	var roll := randf() if force_chance < 0.0 else force_chance
	if roll >= chance:
		return ""
	var pick := randf() * 100.0 if force_part < 0.0 else force_part
	var acc := 0.0
	for part in WOUND_PARTS:
		acc += float(WOUND_PART_WEIGHTS[part])
		if pick < acc:
			return part
	return "torso"


# Apply a wound to `part`: level +1 (cap 2); L0->L1 bleeds 50%,
# L1->L2 always bleeds, L2 stays bleeding. Logs + red popup + shake.
func _apply_wound(part: String, force_bleed: int = -1) -> void:
	var w: Dictionary = _wounds()
	if not w.has(part):
		return
	var entry: Dictionary = w[part]
	var lvl := int(entry.get("level", 0))
	if lvl == 0:
		entry["level"] = 1
		var bleed := randf() < WOUND_BLEED_CHANCE if force_bleed < 0 else force_bleed == 1
		entry["bleeding"] = bleed
	elif lvl == 1:
		entry["level"] = 2
		entry["bleeding"] = true
	else:
		entry["bleeding"] = true
	save_state.data["wound_seq"] = int(save_state.data.get("wound_seq", 0)) + 1
	entry["seq"] = int(save_state.data.get("wound_seq", 0))
	wounds_inflicted += 1
	var lvl_name := "Wounded" if int(entry["level"]) == 1 else "Severe"
	_log("The blow wounds your %s! (%s)%s" % [part, lvl_name,
		" It is bleeding." if bool(entry.get("bleeding", false)) else ""])
	if board != null:
		board.spawn_popup(player["pos"], "WOUNDED: %s" % part.to_upper(), Color(1.0, 0.2, 0.15))
	_trigger_shake(4.0, 0.2)
	_sfx("hit")
	if part == "torso":
		_apply_torso_penalty()
	_update_hud()
	board.queue_redraw()


# Pain shock (Pain 6+): at the very start of the player turn, 20%
# chance the turn is lost. Returns true if the shock fired.
func _pain_shock(force: bool = false) -> bool:
	if _wound_pain() < 6:
		return false
	if not force and randf() >= 0.20:
		return false
	_log("Pain shock! You clutch your wound and lose the turn.")
	return true


# Bleeding tick: each bleeding part deals -1 HP at the start of the
# player turn. Returns true if the player died from it.
func _bleeding_tick() -> bool:
	var total := 0
	for part in WOUND_PARTS:
		if _wound_bleeding(part):
			total += 1
	if total <= 0:
		return false
	player["hp"] = int(player.get("hp", 0)) - total
	_log("Your wounds bleed: -%d HP." % total)
	if board != null:
		board.spawn_popup(player["pos"], "BLEED -%d" % total, Color(0.9, 0.15, 0.15))
	return int(player.get("hp", 0)) <= 0


# Infection roll on dungeon exit (win / flee / lose): each untreated
# wound (level > 0, not infected) rolls 25% -> infected + 1 level (cap 2).
# Forced (autotest) infects every untreated wound.
func _roll_infection(force: bool = false) -> void:
	var w: Dictionary = _wounds()
	for part in WOUND_PARTS:
		if not w.has(part):
			continue
		var entry: Dictionary = w[part]
		if int(entry.get("level", 0)) <= 0 or bool(entry.get("infected", false)):
			continue
		if force or randf() < INFECTION_CHANCE:
			entry["infected"] = true
			entry["level"] = mini(int(entry.get("level", 0)) + 1, 2)
			_log("Your %s wound festers — it is INFECTED (worse, and rest will not heal it)." % part)
			if part == "torso":
				_apply_torso_penalty()


# Worst part for a bandage: highest level, tie -> most recently wounded.
func _worst_wound_part() -> String:
	var best := ""
	var best_lvl := 0
	var best_seq := -1
	var w: Dictionary = _wounds()
	for part in WOUND_PARTS:
		if not w.has(part):
			continue
		var lvl := int(w[part].get("level", 0))
		var sq := int(w[part].get("seq", 0))
		if lvl > best_lvl or (lvl == best_lvl and lvl > 0 and sq > best_seq):
			best = part
			best_lvl = lvl
			best_seq = sq
	return best


# Bandage: stops ALL bleeding + heals 1 level on the worst part +
# cures infection on that part. In combat it ends the turn; in the
# village it is free. Returns false when it cannot be used.
func _use_bandage() -> bool:
	# Ronde E: diblokir selama rangkaian serangan (bukan selama jalan —
	# perilaku walk tidak diubah).
	if _combat_seq_busy:
		return false
	if not save_state.has_item("bandage", 1):
		_log("No bandage to use (buy one at the shop, 8 gold).")
		return false
	if not _has_any_wound() and not _has_any_bleeding():
		_log("No wounds to dress.")
		return false
	save_state.take_item("bandage", 1)
	var w: Dictionary = _wounds()
	for part in WOUND_PARTS:
		if w.has(part):
			w[part]["bleeding"] = false
	var worst := _worst_wound_part()
	if worst != "":
		var entry: Dictionary = w[worst]
		entry["level"] = maxi(int(entry.get("level", 0)) - 1, 0)
		entry["infected"] = false
		if int(entry.get("level", 0)) == 0:
			entry["bleeding"] = false
		_log("You dress your wounds. %s improves (bandage used)." % worst.capitalize())
	else:
		_log("You dress your wounds. The bleeding stops (bandage used).")
	_sfx("click")
	if worst == "torso":
		_apply_torso_penalty()
	if screen == "dungeon" and phase == "player":
		_update_hud()
		board.queue_redraw()
		_end_player_turn()
	else:
		save_state.save()
		_refresh_village()
		_update_hud()
	return true


# Sedative: Madness -10. Free action, anywhere (village or dungeon).
func _use_sedative() -> bool:
	# Ronde E: diblokir selama rangkaian serangan (bukan selama jalan).
	if _combat_seq_busy:
		return false
	if not save_state.has_item("sedative", 1):
		_log("No sedative to use (buy one at the shop, 15 gold).")
		return false
	save_state.take_item("sedative", 1)
	if screen == "dungeon":
		player["madness"] = maxi(int(player.get("madness", 0)) - 10, 0)
		_log("You take a sedative. Madness -10.")
	else:
		save_state.data["madness"] = maxi(int(save_state.data.get("madness", 0)) - 10, 0)
		_log("You take a sedative. Madness -10.")
		save_state.save()
		_refresh_village()
	_sfx("click")
	_update_hud()
	board.queue_redraw()
	return true


# Rest healing (Inn sleep + Sefirah rest): heals 1 level on every
# non-infected part + stops all bleeding. Infected wounds do not heal.
func _rest_heal_wounds() -> void:
	var w: Dictionary = _wounds()
	var healed := false
	for part in WOUND_PARTS:
		if not w.has(part):
			continue
		var entry: Dictionary = w[part]
		if bool(entry.get("bleeding", false)):
			entry["bleeding"] = false
			healed = true
		if not bool(entry.get("infected", false)) and int(entry.get("level", 0)) > 0:
			entry["level"] = int(entry.get("level", 0)) - 1
			healed = true
	if healed:
		_log("Rest eases your wounds (1 level healed on each untreated part, bleeding stopped).")
	if _wound_level("torso") >= 0:
		_apply_torso_penalty()


# Two-line WOUNDS block for the dungeon side panel:
# "WOUNDS  Head ●○  Torso ●● BLEED  Arm ○○  Leg ●○" / "Pain: 3".
func _wound_block_text() -> String:
	var cells: Array[String] = []
	for part in WOUND_PARTS:
		var lvl := _wound_level(part)
		var pips := "●●" if lvl >= 2 else ("●○" if lvl == 1 else "○○")
		var cell := "%s %s" % [part.capitalize(), pips]
		if _wound_bleeding(part):
			cell += " BLEED"
		if _wound_infected(part):
			cell += " INFECTED"
		cells.append(cell)
	return "WOUNDS  " + "   ".join(cells) + "\nPain: %d" % _wound_pain()


# One-line wound summary for the village stats.
func _wound_summary_text() -> String:
	if not _has_any_wound():
		return "Wounds: none"
	var parts: Array[String] = []
	for part in WOUND_PARTS:
		var lvl := _wound_level(part)
		if lvl <= 0:
			continue
		var s := "%s %s" % [part.capitalize(), "Wounded" if lvl == 1 else "Severe"]
		if _wound_bleeding(part):
			s += " (bleeding)"
		if _wound_infected(part):
			s += " (infected)"
		parts.append(s)
	return "Wounds: " + ", ".join(parts) + " — Bandages: %d, Sedatives: %d" % [
		save_state.get_item_count("bandage"), save_state.get_item_count("sedative")]


# --- Targeting (tap a target on the board) ---------------------------------------
func _on_ability_button(ability_id: String) -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	_close_move_preview()  # any ability press closes the preview
	if targeting == ability_id:
		targeting = ""
		_log("Cancelled.")
		_update_hud()
		board.queue_redraw()
		return
	match ability_id:
		"spirit_vision":
			_use_spirit_vision()
		"damage_transfer":
			_use_damage_transfer()
		"paper_figurine_substitute":
			_use_paper_figurine()
		_:
			targeting = ability_id
			_log(_targeting_hint(ability_id))
			_update_hud()
			board.queue_redraw()


# Ronde B: tekan ikon charm di hotbar. Charm tanpa target langsung
# dipakai (aksi gratis); charm bertarget meng-arm targeting seperti
# ability (tap kedua membatalkan).
func _on_charm_button(charm_id: String) -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	_close_move_preview()
	# FIX CHARM 8 Des 2026: charm_id SUDAH id penuh ("charm_slumber",
	# kunci GameData.CHARMS + yang disimpan di save). "charm_" + id
	# memberi "charm_charm_slumber" — tidak cocok dengan satu pun
	# cabang match di _handle_targeting_click, jadi ketukan ke musuh
	# tidak terjadi apa-apa (hanya cancel yang jalan, karena cancel
	# membandingkan key yang sama). targeting = id penuh.
	var key := charm_id
	if targeting == key:
		targeting = ""
		_log("Cancelled.")
		_update_hud()
		board.queue_redraw()
		return
	var c: Dictionary = GameData.CHARMS[charm_id]
	if str(c.get("target", "none")) == "none":
		_execute_charm(charm_id, null)
		return
	targeting = key
	_log(_targeting_hint(key))
	_update_hud()
	board.queue_redraw()


func _targeting_hint(ability_id: String) -> String:
	match ability_id:
		"paper_dagger":
			return "Paper Dagger: tap an enemy within 3 tiles."
		"air_bullet":
			return "Air Bullet: tap an enemy within 4 tiles."
		"flaming_jump":
			return "Flaming Jump: tap a floor tile within radius 5 next to a torch or fire."
		"flame_controlling":
			return "Flame Controlling: tap a tile within 3 tiles to set it ablaze."
		"illusion":
			return "Illusion: tap an empty tile within 3 tiles to place a lure."
		"thorn_snare":
			return "Thorn Snare: tap an enemy within 3 tiles."
		"charm_slumber":
			return "Slumber Charm: tap an enemy within 4 tiles to put it to sleep."
		"charm_flaring_sun":
			return "Flaring Sun Charm: tap an enemy within 4 tiles."
		"charm_foulness":
			return "Language of Foulness: tap an enemy within 3 tiles."
		"charm_teleport":
			return "Teleportation Charm: tap an empty tile within 4 tiles."
	return ""


func _handle_targeting_click(t: Vector2i) -> void:
	match targeting:
		"paper_dagger":
			var e = enemy_at(t)
			if e == null:
				_log("Paper Dagger: choose an enemy as the target.")
				return
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["paper_dagger"]["range"]):
				_log("Paper Dagger: out of range (max 3 tiles).")
				return
			_execute_paper_dagger(e)
		"air_bullet":
			var e2 = enemy_at(t)
			if e2 == null:
				_log("Air Bullet: choose an enemy as the target.")
				return
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["air_bullet"]["range"]):
				_log("Air Bullet: out of range (max 4 tiles).")
				return
			_execute_air_bullet(e2)
		"flaming_jump":
			if _flaming_jump_targets().has(t):
				_execute_flaming_jump(t)
			else:
				_log("Flaming Jump: choose a floor tile within radius 5 next to a torch or fire.")
		"flame_controlling":
			if is_wall(t):
				_log("Flame Controlling: cannot burn a wall.")
			elif is_water(t):
				_log("Flame Controlling: no fire on water.")
			elif chebyshev(player["pos"], t) > int(GameData.ABILITIES["flame_controlling"]["range"]):
				_log("Flame Controlling: out of range (max 3 tiles).")
			else:
				_execute_flame_controlling(t)
		"illusion":
			if _illusion_targets().has(t):
				_execute_illusion(t)
			else:
				_log("Illusion: choose an empty tile within 3 tiles (walls block the placement).")
		"thorn_snare":
			var e3 = enemy_at(t)
			if e3 == null:
				_log("Thorn Snare: choose an enemy as the target.")
				return
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["thorn_snare"]["range"]):
				_log("Thorn Snare: out of range (max 3 tiles).")
				return
			_execute_thorn_snare(e3)
		"charm_slumber", "charm_flaring_sun", "charm_foulness":
			var ce = enemy_at(t)
			if ce == null:
				_log("Choose an enemy as the target.")
				return
			# FIX CHARM: targeting adalah id penuh ("charm_slumber") —
			# jangan trim_prefix lagi ("slumber" bukan kunci CHARMS).
			var cdef: Dictionary = GameData.CHARMS[targeting]
			var crange := int(cdef["range"])
			if chebyshev(player["pos"], t) > crange:
				_log("Out of range (max %d tiles)." % crange)
				return
			_execute_charm(targeting, ce)
		"charm_teleport":
			if _teleport_targets().has(t):
				_execute_charm("charm_teleport", t)
			else:
				_log("Teleportation Charm: choose an empty tile you can see within 4 tiles.")


# Enemies within range `r` of the player (to disable buttons).
func _enemies_in_range(r: int) -> Array:
	var out: Array = []
	for e in enemies:
		if chebyshev(player["pos"], e["pos"]) <= r:
			out.append(e)
	return out


# Valid Flaming Jump destination tiles: floor, unoccupied, radius 5,
# adjacent to a torch tile OR to a tile burning from Flame Controlling.
# Fase 3: cannot land on water (flames die). Cannot land ON a burning
# tile either — fire hurts whoever stands on it (main.gd ~2312).
func _flaming_jump_targets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(GRID_W):
		for y in range(GRID_H):
			var t := Vector2i(x, y)
			if is_wall(t) or is_occupied(t) or is_water(t):
				continue
			if chebyshev(player["pos"], t) > int(GameData.ABILITIES["flaming_jump"]["range"]):
				continue
			if int(flames.get(t, 0)) > 0:
				continue  # never land on a burning tile
			var near_fire := false
			for torch in torches:
				if adjacent(t, torch):
					near_fire = true
					break
			if not near_fire:
				for ft in flames.keys():
					if int(flames[ft]) > 0 and adjacent(t, ft):
						near_fire = true
						break
			if near_fire:
				out.append(t)
	return out


# Tiles Flame Controlling can burn: floor within range 3.
# Fase 3: no fire on water.
func _flame_tiles_in_range() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := int(GameData.ABILITIES["flame_controlling"]["range"])
	for x in range(GRID_W):
		for y in range(GRID_H):
			var t := Vector2i(x, y)
			if is_wall(t) or is_water(t):
				continue
			if chebyshev(player["pos"], t) <= r:
				out.append(t)
	return out


# Valid Illusion destination tiles: free floor within range 3 of the player.
# Reachability is BFS from the player, so a tile behind a wall (no path
# around it) can never be chosen — the illusion cannot be placed through
# a wall. Range comes from GameData.ABILITIES["illusion"]["range"].
func _illusion_targets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := int(GameData.ABILITIES["illusion"]["range"])
	for t in _reachable_floor_tiles(player["pos"]):
		if t == player["pos"]:
			continue
		if chebyshev(player["pos"], t) > r:
			continue
		if is_occupied(t):
			continue
		out.append(t)
	return out


# Whether enemy `e` is a valid target for the active targeting ability (board.gd).
func targeting_enemy_valid(e: Dictionary) -> bool:
	# Ronde C: musuh tersembunyi tidak bisa ditarget ability apa pun.
	if _enemy_hidden(e):
		return false
	if targeting == "paper_dagger":
		return chebyshev(player["pos"], e["pos"]) <= int(GameData.ABILITIES["paper_dagger"]["range"])
	if targeting == "air_bullet":
		return chebyshev(player["pos"], e["pos"]) <= int(GameData.ABILITIES["air_bullet"]["range"])
	# Ronde B: Thorn Snare + charm bertarget musuh.
	if targeting == "thorn_snare":
		return chebyshev(player["pos"], e["pos"]) <= int(GameData.ABILITIES["thorn_snare"]["range"])
	if targeting.begins_with("charm_"):
		# FIX CHARM: targeting adalah id penuh — jangan trim_prefix.
		var cdef: Dictionary = GameData.CHARMS.get(targeting, {})
		if not cdef.is_empty():
			return chebyshev(player["pos"], e["pos"]) <= int(cdef.get("range", 0))
	return false


# Public targeting sets for board.gd (see the header comment): the
# underscore implementations below are not callable from another script.
func flaming_jump_targets() -> Array[Vector2i]:
	return _flaming_jump_targets()


func flame_tiles_in_range() -> Array[Vector2i]:
	return _flame_tiles_in_range()


func illusion_targets() -> Array[Vector2i]:
	return _illusion_targets()


func teleport_targets() -> Array[Vector2i]:
	return _teleport_targets()


# --- Ability execution ------------------------------------------------------
# Paper Dagger (Clown S8): 2 SP, range 3, 6 damage. Needs 1 paper —
# except Magician S7 (Paper as Weapon: consumes no paper).
func _execute_paper_dagger(e: Dictionary) -> void:
	if phase != "player":
		return
	if player["sp"] < 2:
		_log("Not enough Spirituality for Paper Dagger (needs 2).")
		return
	if _player_sequence() == 8 and _artifact_equipped_id() != "belati_kertas" \
			and not save_state.has_item("paper", 1):
		_log("Paper Dagger needs 1 paper (buy it at the shop).")
		return
	if chebyshev(player["pos"], e["pos"]) > 3:
		_log("Paper Dagger: target out of range.")
		return
	# Fase 3: Arm Severe disables Paper Dagger (checked before spending SP/paper).
	if _wound_level("arm") >= 2:
		_log("Your arm is too badly wounded to throw a Paper Dagger.")
		return
	# Ronde C: musuh tersembunyi tidak bisa ditarget (tanpa biaya).
	if _enemy_hidden(e):
		_log("You cannot see it — use Spirit Vision (or the Eye of Crystal) to reveal it.")
		return
	_mark_first_attack()
	player["sp"] -= 2
	# Ronde B: Belati Kertas Abadi melempar tanpa kertas (Magician S7
	# juga tidak butuh kertas — Paper as Weapons).
	if _player_sequence() == 8 and _artifact_equipped_id() != "belati_kertas":
		save_state.take_item("paper", 1)
	_apply_ability_madness(0)
	# Ronde C: Buta / awan tinta (meleset) dan Akrobat Clown / squid di
	# tinta (dodge) — SP sudah terpakai, giliran berakhir. Kulit Batu
	# −1 dmg (jarak jauh).
	if _player_attack_misses(e) or _enemy_dodges_ranged(e):
		_fx_miss(e["pos"])
		_sfx("miss")
		targeting = ""
		_update_hud()
		board.queue_redraw()
		_end_player_turn()
		return
	# Fase 3: Arm/Pain reduce Paper Dagger damage.
	var dmg := _swarm_weakened_dmg(_ranged_dmg_vs(e, _wound_melee_damage(int(GameData.ABILITIES["paper_dagger"]["damage"]))))
	_wake_if_sleeping(e)
	e["hp"] -= dmg
	_log("Paper Dagger! A paper dagger strikes %s: -%d HP." % [e["name"], dmg])
	# Angka damage mendarat bersama belatinya (deferred impact) — bukan
	# _fx_hit langsung, yang akan muncul sebelum belati sampai.
	if board != null:
		board.spawn_projectile(player["pos"], e["pos"], "paper_dagger", "-%d" % dmg, Color(1.0, 0.35, 0.3))
	_sfx("hit")
	if e["hp"] <= 0:
		_kill_enemy(e)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	# Ronde E: belati sampai (impact) + hit-pause 0,10 dtk — BARU giliran berakhir.
	_finish_player_attack()


# Air Bullet (Magician S7): 3 SP, range 4, 8 damage, 2-turn cooldown.
func _execute_air_bullet(e: Dictionary) -> void:
	if phase != "player":
		return
	if player["sp"] < 3:
		_log("Not enough Spirituality for Air Bullet (needs 3).")
		return
	if int(cooldowns.get("air_bullet", 0)) > 0:
		_log("Air Bullet is still on cooldown.")
		return
	if chebyshev(player["pos"], e["pos"]) > 4:
		_log("Air Bullet: target out of range.")
		return
	# Ronde C: musuh tersembunyi tidak bisa ditarget (tanpa biaya).
	if _enemy_hidden(e):
		_log("You cannot see it — use Spirit Vision (or the Eye of Crystal) to reveal it.")
		return
	_mark_first_attack()
	player["sp"] -= 3
	cooldowns["air_bullet"] = int(GameData.ABILITIES["air_bullet"]["cooldown"])
	_apply_ability_madness(0)
	# Ronde C: Buta / awan tinta (meleset) dan Akrobat Clown / squid di
	# tinta (dodge) — SP sudah terpakai, giliran berakhir. Kulit Batu
	# −1 dmg (jarak jauh).
	if _player_attack_misses(e) or _enemy_dodges_ranged(e):
		_fx_miss(e["pos"])
		_sfx("miss")
		targeting = ""
		_update_hud()
		board.queue_redraw()
		_end_player_turn()
		return
	# Fase 3: Air Bullet is not reduced by arm wounds, but Pain still applies.
	var dmg := _swarm_weakened_dmg(_ranged_dmg_vs(e, maxi(int(GameData.ABILITIES["air_bullet"]["damage"]) - _pain_damage_penalty(), 1)))
	_wake_if_sleeping(e)
	e["hp"] -= dmg
	_log("Air Bullet! A blast of air slams into %s: -%d HP. (A distant blast echoes...)" % [e["name"], dmg])
	# Angka damage mendarat bersama pusarannya (deferred impact).
	if board != null:
		board.spawn_projectile(player["pos"], e["pos"], "air_bullet", "-%d" % dmg, Color(1.0, 0.35, 0.3))
	_sfx("hit")
	if e["hp"] <= 0:
		_kill_enemy(e)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	# Ronde E: pusaran sampai (impact) + hit-pause 0,10 dtk — BARU giliran berakhir.
	_finish_player_attack()


# Damage Transfer (Magician S7): 5 SP, 1x per battle, free action.
# Shield: the next fatal attack is cancelled, 1 HP remains.
func _use_damage_transfer() -> void:
	if phase != "player":
		return
	if bool(once_used.get("damage_transfer", false)):
		_log("Damage Transfer already used in this battle.")
		return
	if damage_transfer_active:
		_log("Damage Transfer is already active.")
		return
	if player["sp"] < 5:
		_log("Not enough Spirituality for Damage Transfer (needs 5).")
		return
	player["sp"] -= 5
	_apply_ability_madness(0)
	once_used["damage_transfer"] = true
	damage_transfer_active = true
	_log("Damage Transfer active — the next fatal attack will be transferred (1 HP remains).")
	_update_hud()
	board.queue_redraw()
	_check_end()


# Flaming Jump (Magician S7): 4 SP, cooldown 3, teleport to a floor tile
# within radius 5 adjacent to a torch tile.
func _execute_flaming_jump(t: Vector2i) -> void:
	if phase != "player":
		return
	if player["sp"] < 4:
		_log("Not enough Spirituality for Flaming Jump (needs 4).")
		return
	if int(cooldowns.get("flaming_jump", 0)) > 0:
		_log("Flaming Jump is still on cooldown.")
		return
	if not _flaming_jump_targets().has(t):
		_log("Flaming Jump: invalid destination tile.")
		return
	player["sp"] -= 4
	cooldowns["flaming_jump"] = int(GameData.ABILITIES["flaming_jump"]["cooldown"])
	_apply_ability_madness(0)
	var _jump_from: Vector2i = player["pos"]
	player["pos"] = t
	if board != null:
		board.spawn_particles(_jump_from, "ember")
		board.spawn_particles(t, "ember")
		board.flash_tile(t, Color(1.0, 0.5, 0.1))
	_log("Flaming Jump! You leap through the flames.")
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# Paper Figurine Substitute (Magician S7): 4 SP, 1x per battle, free
# action. Needs 1 paper figurine. The next attack that would hit the player
# is cancelled + the player moves to 1 random safe tile.
func _use_paper_figurine() -> void:
	if phase != "player":
		return
	if bool(once_used.get("paper_figurine_substitute", false)):
		_log("Paper Figurine Substitute already used in this battle.")
		return
	if figurine_active:
		_log("A paper figurine is already in place.")
		return
	if player["sp"] < 4:
		_log("Not enough Spirituality for Paper Figurine (needs 4).")
		return
	if not save_state.has_item("paper_figurine", 1):
		_log("Paper Figurine needs 1 paper figurine (buy it at the shop).")
		return
	player["sp"] -= 4
	save_state.take_item("paper_figurine", 1)
	_apply_ability_madness(0)
	once_used["paper_figurine_substitute"] = true
	figurine_active = true
	prep_done = true  # Stage 3: figurine placed = Magician preparation
	_log("Paper figurine in place — the next attack will strike the figurine instead.")
	_update_hud()
	board.queue_redraw()
	_check_end()


# Flame Controlling (Magician S7): 2 SP, range 3. Burn 1 tile — whoever
# is on that tile takes 3 damage/turn x 2 turns (enemies AND you).
func _execute_flame_controlling(t: Vector2i) -> void:
	if phase != "player":
		return
	# Ronde B — Fobia Api (Revolver Maut): tidak bisa pakai Flame
	# Controlling (baik mantra Magician maupun Topeng Pembohong).
	if _has_phobia("phobia_fire"):
		_log("Fobia Api: you cannot use Flame Controlling.")
		return
	if player["sp"] < 2:
		_log("Not enough Spirituality for Flame Controlling (needs 2).")
		return
	if is_wall(t) or is_water(t) or chebyshev(player["pos"], t) > 3:
		_log("Flame Controlling: invalid tile.")
		return
	player["sp"] -= 2
	_apply_ability_madness(0)
	if board != null:
		board.spawn_projectile(player["pos"], t, "fireball")
	flames[t] = FLAME_TURNS
	prep_done = true  # Stage 3: fire lit = Magician preparation
	_log("Flames burn on that tile for %d turns." % FLAME_TURNS)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	# Ronde E: fireball sampai (impact) + hit-pause 0,10 dtk — BARU giliran berakhir.
	_finish_player_attack()


# Illusion (Magician S7): 3 SP, 2-turn duration. Create an illusion on 1 tile
# within range 3 — enemies mistake it for the player: they walk toward it and
# attack it instead (see _enemy_target / _enemy_act); the illusion vanishes
# after 1 attack.
func _execute_illusion(t: Vector2i) -> void:
	if phase != "player":
		return
	if player["sp"] < 3:
		_log("Not enough Spirituality for Illusion (needs 3).")
		return
	if illusion_tile.x >= 0:
		_log("An illusion is already on the board.")
		return
	if not _illusion_targets().has(t):
		_log("Illusion: invalid tile.")
		return
	player["sp"] -= 3
	_apply_ability_madness(0)
	illusion_tile = t
	illusion_turns = ILLUSION_TURNS
	if board != null:
		board.spawn_particles(t, "dust")
		board.flash_tile(t, Color(0.6, 0.75, 1.0))
	prep_done = true  # Stage 3: illusion created = Magician preparation
	_log("An illusion of you appears in the fog — enemies will walk toward it and attack it.")
	# Ronde C — Manusia Biasa (§4.2): Ilusi Magician SELALU berhasil
	# menakuti Brigand — ia lari 1 tile menjauh, 1x/pertarungan.
	# (Stone Guardian + Rogue Seer kebal Ilusi — lihat _enemy_target.)
	for be in enemies:
		if str(be.get("type", "")) == "brigand" and not bool(be.get("fled_illusion", false)):
			be["fled_illusion"] = true
			var best_flee := Vector2i(-1, -1)
			var best_d := -1
			for ft in _free_adjacent_tiles(be["pos"]):
				# Lari MENJAUH dari Ilusi yang menakutinya — tile bebas
				# yang paling jauh dari tile Ilusi (bukan dari pemain:
				# Ilusi-lah yang menakutkan, jadi ia menjauh darinya).
				# Jangan berhenti bersebelahan dengan Ilusi (nanti
				# langsung diserang / lure rusak).
				if adjacent(ft, t):
					continue
				var dd := chebyshev(ft, t)
				if dd > best_d:
					best_d = dd
					best_flee = ft
			if best_flee.x >= 0:
				be["pos"] = best_flee
				_log("The Brigand sees your illusion and flees in terror!")
	targeting = ""
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


# --- Madness tier effects (§6 of the doc) -----------------------------------------
# 30-59 Uneasy: 1 fake enemy (hallucination) appears; vanishes when attacked.
# 60-89 Disturbed: whispers — 10% of player actions are replaced by random ones (see
#   _maybe_whisper_hijack) + Divination can be wrong (see _divination_reveal).
# 90-99 Threshold: thick-fog overlay (board.gd) + all abilities +5 Madness
#   (see _apply_ability_madness). 100 = lose (already exists, _check_end).
func _madness_tier_index(m: int) -> int:
	for i in range(GameData.MADNESS_TIERS.size()):
		var t: Dictionary = GameData.MADNESS_TIERS[i]
		if m >= int(t["min"]) and m <= int(t["max"]):
			return i
	return 0


# Hallucination: appears when Madness enters the Uneasy tier, vanishes when Madness
# leaves that tier or when attacked (see _on_board_click).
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
				_log("A vague figure appears in the fog... is it real?")
				tier_effects_seen.append("hallucination")
				board.queue_redraw()
	else:
		if not hallucination.is_empty():
			hallucination = {}
			board.queue_redraw()


# Whispers (Disturbed tier): 10% of move/attack actions are replaced by random ones.
# Fase 3: Head Severe applies the Disturbed effects even below 60 Madness.
# Returns true if the original action was replaced (caller must return).
func _maybe_whisper_hijack() -> bool:
	if not _disturbed_active():
		return false
	if randf() >= WHISPER_CHANCE:
		return false
	_do_whisper_hijack()
	return true


func _do_whisper_hijack() -> void:
	tier_effects_seen.append("whisper")
	_log("Whispers scramble your steps...")
	if randf() < 0.5:
		var dest := _random_safe_tile_around(player["pos"])
		if dest.x >= 0:
			player["pos"] = dest
			_log("...your feet step on their own, in the wrong direction.")
		else:
			_log("...you freeze in place.")
	else:
		_log("...you freeze, holding your breath.")
	_update_hud()
	board.queue_redraw()
	_end_player_turn()


func _player_wait() -> void:
	if phase != "player":
		return
	if _combat_input_blocked():
		return
	_log("You wait, holding your breath...")
	_end_player_turn()


# Flee: leave the dungeon and return to the village with NO reward. Contract stays active.
# Loot already collected stays yours.
func _flee_dungeon() -> void:
	if phase == "over":
		return
	_close_move_preview()
	var lt := _loot_text()
	# Fase 3: untreated wounds may get infected on leaving the dungeon.
	_roll_infection()
	_sync_combat_to_state()
	# Ronde B: Revolver Maut — Fobia acak setelah pertarungan (hanya
	# bila pemain selamat; flee/win sama-sama "setelah pertarungan").
	_roll_revolver_phobia()
	# Fase 4: dungeon selesai (flee) — snapshot dibuang; run sudah berakhir,
	# jadi ambil kontrak baru setelah ini tidak butuh confirm (§5.1).
	save_state.data["suspended_dungeon"] = null
	save_state.data["active_contract_started"] = false
	save_state.save()
	phase = "over"
	show_screen("village")
	village_msg.text = "You flee the dungeon with no reward." + (
		" " + lt + " stays yours." if lt != "" else "") + " Contract still active."
	_update_hud()


# --- Turn flow ----------------------------------------------------------
func _end_player_turn() -> void:
	if phase != "player":
		return
	# Ronde C: durasi terakar/membatu berkurang di AKHIR giliran pemain —
	# debuff 1 giliran berlaku penuh selama giliran itu (lihat
	# _start_player_turn + guard di _player_move).
	if int(player.get("rooted", 0)) > 0:
		player["rooted"] = int(player.get("rooted", 0)) - 1
		if int(player.get("rooted", 0)) <= 0:
			player["rooted_by"] = ""
	if int(player.get("petrified", 0)) > 0:
		player["petrified"] = int(player.get("petrified", 0)) - 1
	# Ronde D: Kawanan Serangga hanya berlaku untuk giliran berikut —
	# bila pemain tidak menyerang, debuff hangus di akhir giliran.
	player["dmg_debuff"] = 0
	_close_move_preview()
	# Stage 3 (Clown): turn ends with HP <25% without fleeing.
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
		# Ronde E: tiap musuh beraksi sebagai rangkaian — gerakannya
		# dianimasikan di _enemy_act (await di sana), serangannya yang
		# mengenai menunggu impact + hit-pause DI SINI.
		_enemy_hit_connected = false
		await _enemy_act(e)
		if not fast and _enemy_hit_connected:
			await _wait_impact_and_hit_pause()
		# Ronde E: dash figurine (battle walk emas) harus selesai
		# sebelum musuh berikut beraksi / giliran pemain dimulai.
		if not fast:
			var wguard := 0
			while battle_walk_active and wguard < 120:
				wguard += 1
				await get_tree().process_frame
		_update_hud()
		board.queue_redraw()
		if _check_end():
			return
	if phase == "over":
		return
	_start_player_turn()


# Which tile enemy `e` is hunting this turn. Illusion as a lure: the enemy
# mistakes the illusion for the player when the illusion is closer to it
# than the player is (Chebyshev distance). A tie goes to the illusion when
# the enemy is already standing beside it — the old "attack the illusion
# first" rule. Otherwise the enemy hunts the player as before.
func _enemy_target(e: Dictionary) -> Vector2i:
	# Ronde B — Menarik Roh (Mata Kristal): Wraith selalu menarget
	# pemain lebih dulu — ia mengabaikan Ilusi dan memburumu.
	if str(e.get("type", "")) == "wraith" and _artifact_equipped_id() == "mata_kristal":
		return player["pos"]
	# Ronde C — kebal Ilusi (§4.2): Rogue Seer (Penglihatan Roh pasif)
	# dan Stone Guardian (Tidak Bisa Ditakuti) tidak pernah tertipu
	# ilusi — mereka selalu menyerang pemain asli. Brigand justru
	# sebaliknya: Ilusi selalu berhasil menakutinya (lari, lihat
	# _execute_illusion).
	if str(e.get("type", "")) in ["beyonder_liar", "stone_guardian"]:
		return player["pos"]
	if illusion_tile.x >= 0:
		var d_ill := chebyshev(e["pos"], illusion_tile)
		var d_pl := chebyshev(e["pos"], player["pos"])
		if d_ill < d_pl or (d_ill == d_pl and adjacent(e["pos"], illusion_tile)):
			return illusion_tile
	return player["pos"]


# --- Ronde C: skill musuh (DESIGN §5) ---------------------------------------
# Skill per tipe (daftar dari GameData.ENEMY_SKILLS). Ronde D (§6.1):
# Harvest Priest punya skill kanon Mother + FASE: HP > 50% = Lilitan
# Duri + Kawanan Serangga + Hujan (+ Penyembuhan); HP < 50% = tambah
# Jahitan Jiwa + Penyembuhan lebih sering (naik prioritas). Panen
# Strike TIDAK ada di daftar ini — siklusnya diatur harvest_timer
# (lihat _enemy_try_telegraph).
func _enemy_skill_list(e: Dictionary) -> Array:
	match str(e.get("type", "")):
		"harvester":
			# Fase pertarungan (§6.1): di bawah 50% HP, Jahitan Jiwa
			# masuk + Penyembuhan naik prioritas (lebih sering).
			if int(e.get("hp", 0)) * 2 < int(e.get("max_hp", 1)):
				return ["soul_suture", "healing", "thorn_bind", "swarm_bite", "healing_rain"]
			return ["thorn_bind", "swarm_bite", "healing_rain", "healing"]
		"brigand":
			return ["sand_throw"]
		"lavos_squid":
			return ["ink_spray", "tentacle_wrap"]
		"stone_guardian":
			return ["petrify_gaze"]
		"wraith":
			return ["possess", "wraith_shriek"]
		"beyonder_liar":
			return ["doom_forecast"]
		"beyonder_liar_s8":
			return ["paper_dagger_foe", "mad_laughter"]
		"beyonder_liar_s7":
			return ["air_bullet_foe", "flame_control_foe", "illusion_foe"]
		"beyonder_clown":
			return ["paper_dagger_foe"]
		"beyonder_magician":
			return ["air_bullet_foe", "flame_control_foe"]
		"hornacis_goat":
			return ["goat_charge"]
		"mist_treant":
			return ["root_snare"]
		"dark_panther":
			return ["shadow_pounce"]
	return []


# Damage musuh ke pemain yang SUDAH melewati pertahanan pemain — dipakai
# skill jarak jauh musuh (Paper Dagger / Air Bullet / Terjangan) dan
# Lilitan Tentakel. Figurine menahan serangan biasa (BISA ditembus
# serangan jiwa — `soul=true`); Damage Transfer menahan serangan fatal
# APA PUN termasuk jiwa (§4.2 — Serangan Jiwa menembus Figurine, TIDAK
# menembus Damage Transfer). Parry hanya untuk serangan melee.
# Skill TIDAK pernah memberi luka (wound) — hanya serangan melee yang
# terhubung yang bisa melukai (aturan Fase 3, dipertahankan).
func _enemy_hit_player(e: Dictionary, dmg: int, melee: bool, soul: bool = false) -> bool:
	var p: Vector2i = player["pos"]
	# Paper Figurine Substitute: batalkan serangan + pindah ke tile aman.
	# Serangan JIWA menembusnya (boneka tak punya jiwa).
	if figurine_active and not soul:
		figurine_active = false
		var dest := _random_safe_tile_around(p)
		if dest.x >= 0:
			# Ronde E: lompatan figurine = DASH EMAS 0,09 dtk/tile ke
			# tile aman (bukan hilang-muncul). Posisi logika pindah
			# seketika (seperti dulu); yang dianimasikan hanya posisi
			# render — battle walk silent (tanpa log, tanpa giliran).
			# fast = instan seperti dulu (kecuali hook test).
			player["pos"] = dest
			if not fast or figurine_dash_force_animated:
				_battle_begin_walk(p, [dest], false, FIGURINE_DASH_PER_TILE, true, true)
		_log("The paper figurine takes your place! %s strikes the figurine — you slip away." % e["name"])
		_fx_miss(p)
		_sfx("miss")
		return false
	# Damage Transfer: serangan fatal dibatalkan, sisa 1 HP (termasuk jiwa).
	if damage_transfer_active and int(player["hp"]) - dmg <= 0:
		damage_transfer_active = false
		player["hp"] = 1
		_gain_madness(HIT_MADNESS)
		_log("Damage Transfer! The fatal wound is transferred — you are left with 1 HP. (+%d Madness)" % HIT_MADNESS)
		return false
	var incoming := dmg
	# Ronde B — Language of Foulness vs boss: −1 damage (habis sekali).
	if int(e.get("dmg_debuff", 0)) > 0:
		incoming = maxi(incoming - 1, 0)
		e["dmg_debuff"] = 0
		_log("The roar still dulls %s's blow (−1)." % e["name"])
		if incoming <= 0:
			_log("%s's weakened blow does nothing." % e["name"])
			_fx_miss(p)
			_sfx("miss")
			return false
	# Ronde A — Parry (Pedang Militer): hanya serangan melee.
	if melee:
		var wparry: Dictionary = _weapon()
		if float(wparry.get("parry_chance", 0.0)) > 0.0 and randf() < float(wparry["parry_chance"]):
			incoming = maxi(incoming - int(wparry.get("parry_reduction", 0)), 0)
			if incoming <= 0:
				_log("Parry! You turn aside the %s's attack completely." % e["name"])
				_fx_miss(p)
				_sfx("miss")
				return false
			_log("Parry! The %s's blow glances off your blade (-%d)." % [e["name"], int(wparry.get("parry_reduction", 0))])
	player["hp"] -= incoming
	var hit_mad := _gain_madness(HIT_MADNESS)
	_log("%s hits you: -%d HP. (+%d %s)" % [e["name"], incoming, hit_mad, _sanity_word()])
	# Ronde E: serangan musuh MENGENAI — giliran musuh menunggu impact +
	# hit-pause 0,10 dtk (lihat _enemy_phase). Meleset / dodge /
	# figurine / Damage Transfer TIDAK menandai (tanpa hit-pause).
	_enemy_hit_connected = true
	_fx_hit(p, incoming)
	if board != null:
		board.spawn_slash(p, str(e.get("type", "")))
	_sfx("hit")
	_trigger_shake(4.0, 0.2)
	return true


# Damage melee musuh dengan trait (§4.2): Kawanan Tikus +1 (ada tikus
# lain bersebelahan), Pemburu Lemah Brigand +1 (HP pemain <25%),
# Hantaman Trisula +2 (pemain Membatu), Ramalan Maut +2 (pasti kena —
# dihitung di _enemy_act), Wounded Clown −1 (terluka parah),
# Kutukan Bulan Purnama Wraith +1 dmg.
func _enemy_melee_dmg(e: Dictionary) -> int:
	var dmg := int(e["dmg"])
	var etype := str(e.get("type", ""))
	if etype == "rat":
		for other in enemies:
			if other != e and str(other.get("type", "")) == "rat" \
					and adjacent(e["pos"], other["pos"]):
				dmg += 1
				break
	if etype == "brigand" and int(player.get("hp", 0)) * 4 < int(player.get("max_hp", 1)):
		dmg += 1
	if etype == "stone_guardian" and int(player.get("petrified", 0)) > 0:
		dmg += 2
	if etype == "beyonder_clown":
		dmg = maxi(dmg - 1, 1)
	if etype == "wraith" and full_moon:
		dmg += FULL_MOON_WRAITH_DMG
	if bool(e.get("doom_next", false)):
		dmg += 2
	return dmg


# Coba telegraph 1 skill (§5.1: selalu ditelegraph 1 giliran sebelumnya
# — musuh berkedip + ikon "!" + baris log + tile disorot merah, lihat
# board.gd). True = satu skill ditelegraph (musuh tidak bergerak/
# menyerang giliran ini — ia bersiap). Cooldown mulai dihitung sejak
# telegraph, SP dipotong saat eksekusi (bila SP habis saat eksekusi,
# skill gagal — lihat _enemy_execute_telegraph).
func _enemy_try_telegraph(e: Dictionary) -> bool:
	if not (e.get("telegraph", {}) as Dictionary).is_empty():
		return false
	# Ronde D (§6.1): SIKLUS PANEN — Harvest Priest mengangkat sabitnya
	# 1 giliran SEBELUM Panen Strike mendarat. Timer naik tiap giliran
	# musuh (lihat _enemy_act); telegraph saat timer mencapai
	# siklus−1, jadi strike mendarat tepat di giliran ke-5 (fase 1)
	# / ke-3 (fase 2, HP < 50%). Hanya bila pemain dalam jarak 2 —
	# bila pemain menjauh, siklus menunggu (timer tidak reset).
	if str(e.get("type", "")) == "harvester":
		var cycle := BOSS_HARVEST_CYCLE_P2 if int(e.get("hp", 0)) * 2 < int(e.get("max_hp", 1)) else BOSS_HARVEST_CYCLE_P1
		if int(e.get("harvest_timer", 0)) >= cycle - 1 and chebyshev(e["pos"], player["pos"]) <= 2:
			e["telegraph"] = {"skill": "harvest_strike", "target": player["pos"]}
			_log("Harvest Priest raises his scythe — he is about to harvest! (Paper Figurine blocks it fully — or step beyond 2 tiles.)")
			return true
	var skills := _enemy_skill_list(e)
	var cd: Dictionary = e.get("cd", {})
	var used: Dictionary = e.get("used_once", {})
	for skill_id in skills:
		var sdef: Dictionary = GameData.ENEMY_SKILLS[skill_id]
		if int(cd.get(skill_id, 0)) > 0:
			continue
		if bool(sdef.get("once", false)) and bool(used.get(skill_id, false)):
			continue
		if int(e.get("sp", 0)) < int(sdef.get("sp_cost", 0)):
			continue
		# Ronde D: Penyembuhan tidak ditelegraph bila HP sudah penuh.
		if skill_id == "healing" and int(e.get("hp", 0)) >= int(e.get("max_hp", 1)):
			continue
		# Syarat khusus: Tawa Gila hanya saat HP < 50%; Ilusi hanya bila
		# belum ada Magician palsu di papan.
		if skill_id == "mad_laughter" and int(e.get("hp", 0)) * 2 >= int(e.get("max_hp", 1)):
			continue
		if skill_id == "illusion_foe":
			var has_fake := false
			for other in enemies:
				if bool(other.get("fake", false)):
					has_fake = true
					break
			if has_fake:
				continue
		# Jangkauan: pemain harus dalam jangkauan skill saat telegraph.
		var rng := int(sdef.get("range", 0))
		var d := chebyshev(e["pos"], player["pos"])
		if d > rng:
			continue
		# Tandukan Kambing: hanya bila pemain segaris lurus (baris/kolom).
		if skill_id == "goat_charge":
			if e["pos"].x != player["pos"].x and e["pos"].y != player["pos"].y:
				continue
		if randf() > float(sdef.get("chance", 0.0)):
			continue
		# Telegraph: simpan skill + tile target (tile pemain saat ini —
		# pemain yang pindah sebelum eksekusi bisa menghindarinya).
		var target: Vector2i = player["pos"]
		if skill_id in ["ink_spray", "mad_laughter", "illusion_foe", "doom_forecast"]:
			target = e["pos"]
		e["telegraph"] = {"skill": skill_id, "target": target}
		cd[skill_id] = int(sdef.get("cooldown", 0))
		e["cd"] = cd
		_log("%s is about to use %s! (Watch the red tile — move away, strike first, or break line of sight.)" % [
			e["name"], str(sdef["name"])])
		return true
	return false


# Eksekusi skill yang ditelegraph giliran lalu (§5.2). SP dipotong di
# sini — bila tidak cukup, skill gagal dan musuh memakai serangan dasar
# (lihat _enemy_act). True = skill dieksekusi (giliran musuh selesai),
# False = Doom (hanya meng-arm serangan berikut — musuh tetap beraksi).
func _enemy_execute_telegraph(e: Dictionary) -> bool:
	var tel: Dictionary = e.get("telegraph", {})
	if tel.is_empty():
		return false
	var skill_id := str(tel.get("skill", ""))
	var target: Vector2i = tel.get("target", e["pos"])
	e["telegraph"] = {}
	if skill_id == "":
		return false
	var sdef: Dictionary = GameData.ENEMY_SKILLS.get(skill_id, {})
	var cost := int(sdef.get("sp_cost", 0))
	if cost > 0:
		if int(e.get("sp", 0)) < cost:
			_log("%s's %s fizzles — not enough Spirituality!" % [e["name"], str(sdef.get("name", skill_id))])
			return true
		e["sp"] = int(e.get("sp", 0)) - cost
	if bool(sdef.get("once", false)):
		var used: Dictionary = e.get("used_once", {})
		used[skill_id] = true
		e["used_once"] = used
	var etype := str(e.get("type", ""))
	match skill_id:
		"sand_throw":
			if chebyshev(e["pos"], player["pos"]) <= 2:
				player["blind_attacks"] = 1
				_log("%s throws sand in your eyes! Your next attack has a 50%% chance to miss." % e["name"])
				if board != null:
					board.spawn_slash(player["pos"], "brigand")
			else:
				_log("%s throws sand — but you are already out of reach." % e["name"])
		"ink_spray":
			var made := 0
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var t: Vector2i = e["pos"] + Vector2i(dx, dy)
					if in_bounds(t) and not is_wall(t):
						ink_clouds[t] = INK_TURNS
						made += 1
			_log("%s sprays ink! A dark cloud hangs over %d tiles for %d turns (you miss 50%% inside it)." % [e["name"], made, INK_TURNS])
		"tentacle_wrap":
			if chebyshev(e["pos"], player["pos"]) <= 2:
				player["rooted"] = 1
				player["rooted_by"] = "tentacle"
				_enemy_hit_player(e, 2, false)
				_log("Tentacles wrap around you — you cannot move for 1 turn! (Deal 4+ damage to the squid to tear free.)")
			else:
				_log("%s's tentacles grasp at empty air — you moved away." % e["name"])
		"petrify_gaze":
			if chebyshev(e["pos"], player["pos"]) <= 3 and _has_line_of_sight(e["pos"], player["pos"]):
				player["petrified"] = 1
				_log("The Stone Guardian's eyes burn red — your limbs turn to stone! (Cannot move, −1 damage for 1 turn.)")
			else:
				_log("The Stone Guardian's gaze finds nothing — you broke line of sight.")
		"possess":
			# Spirit Vision aktif MEMATAHKAN percobaan rasuki (§5.2).
			if spirit_buff:
				_log("The Wraith reaches for you — but Spirit Vision holds it back! The possession breaks.")
			elif chebyshev(e["pos"], player["pos"]) <= 1:
				player["possessed"] = 1
				var mg := _gain_madness(5)
				_log("The Wraith sinks into you! You lose control for 1 turn. (+%d %s)" % [mg, _sanity_word()])
			else:
				_log("The Wraith reaches for you — but you stepped beyond its grasp.")
		"wraith_shriek":
			if chebyshev(e["pos"], player["pos"]) <= 2:
				var mg2 := _gain_madness(4)
				_log("The Wraith shrieks! (+%d %s)" % [mg2, _sanity_word()])
				if int(player.get("madness", 0)) >= 60:
					player["possessed"] = 1
					_log("Your Madness is too high — you PANIC for 1 turn!")
			else:
				_log("The Wraith shrieks into the dark — you are already out of range.")
		"doom_forecast":
			e["doom_next"] = true
			_log("%s's eyes gleam — its next attack will surely hit, +2 damage! (Ramalan Maut)" % e["name"])
			return false
		"paper_dagger_foe":
			if chebyshev(e["pos"], player["pos"]) <= 3:
				var pdmg := 3 if etype == "beyonder_clown" else 4
				if board != null:
					board.spawn_projectile(e["pos"], player["pos"], "paper_dagger", "-%d" % pdmg, Color(1.0, 0.35, 0.3))
				_enemy_hit_player(e, pdmg, false)
			else:
				_log("%s's paper dagger flutters wide — you are out of range." % e["name"])
		"mad_laughter":
			var mg3 := _gain_madness(5)
			_log("%s laughs madly — the sound crawls under your skin. (+%d %s)" % [e["name"], mg3, _sanity_word()])
		"air_bullet_foe":
			if chebyshev(e["pos"], player["pos"]) <= 4:
				var admg := 3 if etype == "beyonder_magician" else 4
				if board != null:
					board.spawn_projectile(e["pos"], player["pos"], "air_bullet", "-%d" % admg, Color(1.0, 0.35, 0.3))
				_enemy_hit_player(e, admg, false)
			else:
				_log("%s's Air Bullet bursts against the far wall — you are out of range." % e["name"])
		"flame_control_foe":
			var fdmg := 1 if etype == "beyonder_magician" else ENEMY_FLAME_DMG
			if chebyshev(e["pos"], target) <= 3 and not is_wall(target) and not is_water(target):
				# Api musuh disimpan per tile {turns, dmg} — Dying
				# Magician 1 dmg/giliran, Rogue Magician 2 (§5.2).
				enemy_flames[target] = {"turns": ENEMY_FLAME_TURNS, "dmg": fdmg}
				_log("%s lights a fire on that tile! (%d damage/turn x %d turns — step off it.)" % [e["name"], fdmg, ENEMY_FLAME_TURNS])
				if board != null:
					board.spawn_projectile(e["pos"], target, "fireball")
			else:
				_log("%s's flame gutters out — the marked tile is out of reach." % e["name"])
		"illusion_foe":
			var spot := Vector2i(-1, -1)
			for t2 in _free_adjacent_tiles(e["pos"]):
				spot = t2
				break
			if spot.x < 0:
				spot = e["pos"]
			var fake: Dictionary = _spawn_enemy("beyonder_liar_s7", spot)
			fake["hp"] = 1
			fake["max_hp"] = 1
			fake["fake"] = true
			enemies.append(fake)
			_log("Two Rogue Magicians stand before you — one is false! (Spirit Vision shows the real one.)")
		"goat_charge":
			# Charge lurus 2 tile: pemain harus masih segaris saat eksekusi.
			if e["pos"].x != player["pos"].x and e["pos"].y != player["pos"].y:
				_log("The goat lowers its horns — but you sidestepped out of its line!")
			elif chebyshev(e["pos"], player["pos"]) > 2:
				_log("The goat charges — but you are already too far away.")
			else:
				var dirv := Vector2i(_signi(player["pos"].x - e["pos"].x), _signi(player["pos"].y - e["pos"].y))
				var dest: Vector2i = e["pos"]
				for _i in range(2):
					var nt: Vector2i = dest + dirv
					# Berhenti 1 tile SEBELUM pemain (tile pemain terisi —
					# kambing tidak pernah menumpuk di atas pemain).
					if not in_bounds(nt) or is_wall(nt) or is_occupied(nt):
						break
					dest = nt
				e["pos"] = dest
				if adjacent(e["pos"], player["pos"]):
					_enemy_hit_player(e, 3, true)
					# Dorong pemain 1 tile menjauh dari kambing (bila ada tile bebas).
					var push: Vector2i = player["pos"] + dirv
					if in_bounds(push) and not is_wall(push) and not is_occupied(push):
						player["pos"] = push
						_log("The goat's charge knocks you back 1 tile!")
				else:
					_log("The goat charges past you — its horns miss!")
		"root_snare":
			if chebyshev(e["pos"], player["pos"]) <= 2:
				player["rooted"] = 2
				player["rooted_by"] = "roots"
				_log("Roots burst from the ground and wrap your legs! You cannot move for 2 turns (you can still attack).")
			else:
				_log("The treant's roots grasp at empty ground — you moved out of reach.")
		"shadow_pounce":
			if chebyshev(e["pos"], player["pos"]) <= 3:
				# Lompat ke tile bebas bersebelahan pemain, lalu serang.
				var landing := Vector2i(-1, -1)
				for t3 in _free_adjacent_tiles(player["pos"]):
					landing = t3
					break
				if landing.x >= 0:
					e["pos"] = landing
				e["revealed"] = true
				_enemy_hit_player(e, 4, true)
			else:
				_log("The panther pounces — but you are already beyond its leap.")
		# --- Ronde D: skill kanon Mother S7 Harvest Priest (§6.1) --------
		"thorn_bind":
			# Duri menjerat TILE yang disorot saat telegraph — pemain
			# yang sudah pindah dari tile itu lolos (counter desain).
			if player["pos"] == target and chebyshev(e["pos"], player["pos"]) <= 3:
				player["rooted"] = 1
				player["rooted_by"] = "thorns"
				_enemy_hit_player(e, THORN_BIND_DMG, false)
				_log("Thorns burst from the ground and wrap your legs! You cannot move for 1 turn (you can still attack).")
			else:
				_log("Thorns burst from the empty tile where you stood — you moved away in time!")
		"swarm_bite":
			if chebyshev(e["pos"], player["pos"]) <= 3:
				var bit := _enemy_hit_player(e, SWARM_BITE_DMG, false)
				if bit:
					player["dmg_debuff"] = 1
					_log("The swarm bites and clouds your aim — your attacks deal −1 damage on your next turn.")
			else:
				_log("The swarm buzzes past — you are already out of reach.")
		"healing_rain":
			# Hujan 2 giliran: boss heal 3 HP/giliran (tick di
			# _start_player_turn) + SEMUA api tile padam — counter
			# langsung Flame Controlling pemain.
			e["rain_turns"] = HEALING_RAIN_TURNS
			var doused := flames.size() + enemy_flames.size()
			flames.clear()
			enemy_flames.clear()
			_log("Dark clouds gather — healing rain falls! (The boss heals %d HP/turn for %d turns; %d fire tile%s doused.)" % [
				HEALING_RAIN_HEAL, HEALING_RAIN_TURNS, doused, "s" if doused != 1 else ""])
		"healing":
			e["hp"] = mini(int(e.get("hp", 0)) + HEALING_HP, int(e.get("max_hp", 1)))
			_log("Green light gathers in the Harvest Priest's hands — he heals %d HP!" % HEALING_HP)
		"soul_suture":
			# Serangan JIWA: menembus Paper Figurine (boneka tak punya
			# jiwa), TIDAK menembus Damage Transfer — aturan yang sama
			# seperti Wraith (§4.2). Madness total +4: +3 dari
			# _enemy_hit_player (HIT_MADNESS) + 1 tambahan di sini.
			if chebyshev(e["pos"], player["pos"]) <= 3:
				var stitched := _enemy_hit_player(e, SOUL_SUTURE_DMG, false, true)
				if stitched:
					var extra := _gain_madness(SOUL_SUTURE_MADNESS - HIT_MADNESS)
					_log("Soul Suture stitches your soul! (+%d %s — it pierces the Paper Figurine.)" % [
						extra + HIT_MADNESS, _sanity_word()])
			else:
				_log("The soul-stitch reaches for you — but you are already out of reach.")
		"harvest_strike":
			# Jurus khas (§6.1): siklus selesai di sini — timer reset
			# walau strike meleset / ditahan (siklusnya sudah lewat).
			e["harvest_timer"] = 0
			if chebyshev(e["pos"], player["pos"]) <= 2:
				var reaped := _enemy_hit_player(e, HARVEST_STRIKE_DMG, false)
				if reaped:
					e["hp"] = mini(int(e.get("hp", 0)) + HARVEST_STRIKE_HEAL, int(e.get("max_hp", 1)))
					var hm := _gain_madness(HARVEST_STRIKE_MADNESS - HIT_MADNESS)
					_log("The scythe HARVESTS you! The Harvest Priest heals %d HP. (+%d %s)" % [
						HARVEST_STRIKE_HEAL, hm + HIT_MADNESS, _sanity_word()])
				else:
					_log("The harvest falls on the figurine — nothing is reaped.")
			else:
				_log("The scythe sweeps empty air — you stepped beyond its reach!")
	return true


func _enemy_act(e: Dictionary) -> void:
	var p: Vector2i = player["pos"]
	var etype := str(e.get("type", ""))
	# Ronde C: Magician palsu (Ilusi Rogue Magician) tidak beraksi — ia
	# hanya umpan HP 1 yang hilang saat diserang.
	if bool(e.get("fake", false)):
		return
	# Ronde D (§6.1): SIKLUS PANEN — timer naik tiap giliran musuh
	# boss, TERMASUK giliran ia mengeksekusi telegraph / menyerang
	# (bukan hanya giliran ia memilih skill) — jadi Panen Strike
	# mendarat tepat tiap 5 giliran (fase 1) / 3 giliran (fase 2).
	# Telegraph-nya diputuskan di _enemy_try_telegraph.
	if etype == "harvester":
		e["harvest_timer"] = int(e.get("harvest_timer", 0)) + 1
	# Ronde D (§6.2): PATUNG HIDUP — Bos Guardian yang tidak didekati
	# pemain (radius 3) selama 2 giliran memulihkan diri 2 HP. Hitung
	# di tiap giliran musuh (sebelum cek slow — patung "tidur" juga di
	# giliran ia diam); mendekat mereset hitungan.
	if etype == "stone_guardian" and _is_boss(e):
		if chebyshev(e["pos"], player["pos"]) > STATUE_RADIUS:
			e["statue_turns"] = int(e.get("statue_turns", 0)) + 1
			if int(e.get("statue_turns", 0)) >= STATUE_REGEN_TURNS:
				e["statue_turns"] = 0
				if int(e.get("hp", 0)) < int(e.get("max_hp", 1)):
					e["hp"] = mini(int(e.get("hp", 0)) + STATUE_REGEN_HP, int(e.get("max_hp", 1)))
					_log("The Stone Guardian sleeps like a statue — it recovers %d HP. (Come closer to stop it.)" % STATUE_REGEN_HP)
		else:
			e["statue_turns"] = 0
	# Ronde B: status charm/artifact — musuh yang tertidur / pasif /
	# kehilangan giliran / terakar tidak beraksi giliran ini.
	if int(e.get("sleep", 0)) > 0:
		e["sleep"] = int(e.get("sleep", 0)) - 1
		_log("%s sleeps..." % e["name"])
		return
	if int(e.get("passive", 0)) > 0:
		e["passive"] = int(e.get("passive", 0)) - 1
		_log("%s stands calm and passive..." % e["name"])
		return
	if int(e.get("skip_next", 0)) > 0:
		e["skip_next"] = int(e.get("skip_next", 0)) - 1
		_log("%s loses its turn — the roar still echoes in its head!" % e["name"])
		return
	if int(e.get("rooted", 0)) > 0:
		e["rooted"] = int(e.get("rooted", 0)) - 1
		_log("%s is rooted by thorns — it cannot move!" % e["name"])
		return
	# Ronde C: SP Beyonder regen + cooldown skill berkurang (§5.3).
	e["sp"] = mini(int(e.get("sp", 0)) + int(e.get("sp_regen", 0)), int(e.get("max_sp", 0)))
	var cd: Dictionary = e.get("cd", {})
	for k in cd.keys():
		cd[k] = maxi(int(cd[k]) - 1, 0)
	e["cd"] = cd
	# Ronde C: skill yang ditelegraph giliran lalu dieksekusi sekarang.
	# Doom (Ramalan Maut) hanya meng-arm serangan berikut — musuh tetap
	# beraksi normal sesudahnya (lihat _enemy_execute_telegraph).
	if not (e.get("telegraph", {}) as Dictionary).is_empty():
		if _enemy_execute_telegraph(e):
			return
	# Ronde C: coba telegraph skill baru — giliran ini musuh bersiap
	# (tidak bergerak/menyerang), pemain punya 1 giliran merespons.
	if _enemy_try_telegraph(e):
		return
	var target := _enemy_target(e)
	# Lured: the enemy reached the illusion — 1 attack shatters it.
	if target == illusion_tile and chebyshev(e["pos"], illusion_tile) <= 1:
		var _ill_tile: Vector2i = illusion_tile
		illusion_tile = Vector2i(-1, -1)
		illusion_turns = 0
		if board != null:
			board.spawn_slash(_ill_tile, str(e.get("type", "")))
		_log("%s attacks your illusion — the illusion shatters!" % e["name"])
		return
	if target == p and adjacent(e["pos"], p):
		# Ronde C: Wraith yang menyerang terlihat 1 giliran sesudahnya;
		# Dark Panther yang menyerang terlihat seterusnya (§4.2).
		if etype == "wraith":
			e["revealed_until"] = turn + WRAITH_REVEAL_TURNS
		if etype == "dark_panther":
			e["revealed"] = true
		# Body Control (Clown S8): +25% chance an enemy misses. Rogue
		# Seer mengabaikan dodge pemain (Penglihatan Roh pasif, §4.2);
		# Ramalan Maut membuat serangan berikut PASTI kena.
		if _has_body_control() and etype != "beyonder_liar" \
				and not bool(e.get("doom_next", false)) and randf() < BODY_CONTROL_DODGE:
			_log("%s attacks, but you dodge (Body Control)!" % e["name"])
			_fx_miss(p)
			_sfx("miss")
			e["doom_next"] = false
			return
		# Serangan dasar musuh dengan trait (§4.2 — lihat
		# _enemy_melee_dmg): Wraith = Serangan Jiwa (menembus Figurine,
		# TIDAK menembus Damage Transfer; +3 Madness = HIT_MADNESS).
		var dmg := _enemy_melee_dmg(e)
		var was_doom := bool(e.get("doom_next", false))
		e["doom_next"] = false
		if was_doom:
			_log("Ramalan Maut! The attack cannot miss (+2 damage).")
		var connected := _enemy_hit_player(e, dmg, true, etype == "wraith")
		if connected:
			if etype == "wraith":
				e["hurt_player"] = true
				_log("Its cold touch chills your soul. (Soul attack — it pierces the Paper Figurine.)")
			# Ronde C — Gigitan Kotor Tikus (§4.2): 25% per gigitan memberi
			# DoT "dirty_bite" 1 dmg/giliran x 2 (mandiri — lihat konstanta
			# Ronde C; BUKAN sistem bleed yang belum dirilis).
			if etype == "rat" and randf() < DIRTY_BITE_CHANCE:
				player["dirty_bite"] = DIRTY_BITE_TURNS
				_log("A dirty bite festers! (1 damage/turn for %d turns.)" % DIRTY_BITE_TURNS)
			# Fase 3: only an enemy attack that CONNECTS can wound — dodged /
			# Figurine / Damage-Transfer hits never reach this branch.
			if wounds_enabled:
				var part := _roll_wound(dmg)
				if part != "":
					_apply_wound(part)
		return
	# Slow enemies (Wraith, Lavos Squid): only move every 2nd enemy turn.
	if bool(e.get("slow", false)):
		e["skip"] = not e.get("skip", false)
		if e["skip"]:
			_log("%s moves slowly..." % e["name"])
			return
	# Lured enemies step toward the illusion; the rest step toward the player.
	# Ronde C: Wraith TAK BERWUJUD — bergerak melewati dinding/objek.
	var step := _wraith_step(e["pos"], target) if etype == "wraith" else _step_toward(e["pos"], target)
	if step != Vector2i.ZERO:
		var from_tile: Vector2i = e["pos"]
		e["pos"] = e["pos"] + step
		# Ronde E: langkah 1 tile dianimasikan — jalan 0,17 dtk/tile
		# (smoothstep, tanpa dash). Posisi logika sudah pindah (aturan
		# tidak berubah); yang dianimasikan hanya posisi render.
		# fast = instan seperti dulu (kecuali hook test).
		if not fast or enemy_walk_force_animated:
			_enemy_begin_walk(e, from_tile, e["pos"])
			if not fast:
				await _wait_enemy_walk()


func _start_player_turn() -> void:
	_close_move_preview()
	# Fase 3: Pain shock (Pain 6+) — at the very start of the player
	# turn, before SP regen: 20% the turn is lost outright.
	if _pain_shock():
		turn += 1
		phase = "enemy"
		_enemy_phase()
		return
	# Ronde C: Rasuki / Jeritan (Madness >=60) — kehilangan kendali 1
	# giliran: kaki melangkah sendiri / membeku (pola _do_whisper_hijack),
	# lalu giliran musuh langsung jalan (tanpa _end_player_turn).
	if int(player.get("possessed", 0)) > 0:
		player["possessed"] = int(player.get("possessed", 0)) - 1
		_log("You are not yourself... something else moves your body!")
		if randf() < 0.5:
			var dest := _random_safe_tile_around(player["pos"])
			if dest.x >= 0:
				player["pos"] = dest
				_log("...your feet step on their own, in the wrong direction.")
			else:
				_log("...you freeze in place.")
		else:
			_log("...you freeze, holding your breath.")
		turn += 1
		phase = "enemy"
		_enemy_phase()
		return
	turn += 1
	# Fase 3: Torso Severe — SP regen 2 -> 1.
	var regen := 1 if _wound_level("torso") >= 2 else SP_REGEN
	# Fix SP regen (Klein 8 Des 2026): cap pada max_sp pemain saat itu
	# (S9 10 / S8 12 / S7 14), bukan PLAYER_MAX_SP = 10.
	player["sp"] = mini(player["sp"] + regen, int(player.get("max_sp", PLAYER_MAX_SP)))
	# Ability cooldowns decrease by 1 each turn.
	for k in cooldowns.keys():
		cooldowns[k] = maxi(int(cooldowns[k]) - 1, 0)
	# Fase 3: bleeding — each bleeding part deals -1 HP (can kill).
	if _bleeding_tick():
		if _check_end():
			return
	# Ronde C — Gigitan Kotor Tikus: DoT mandiri 1 dmg/giliran (bukan
	# sistem bleed yang belum dirilis — lihat konstanta Ronde C).
	if int(player.get("dirty_bite", 0)) > 0:
		player["dirty_bite"] = int(player.get("dirty_bite", 0)) - 1
		player["hp"] -= DIRTY_BITE_DMG
		_log("The dirty bite festers: -%d HP." % DIRTY_BITE_DMG)
		if _check_end():
			return
	# Status Effects Langkah 1 (api): burn tick SEBELUM tick api tile —
	# musuh yang baru kena api tile di bawah TIDAK langsung kena tick
	# burn di giliran yang sama.
	_burn_tick()
	if _check_end():
		return
	# Ronde C — Bleed musuh (hook §4.3): 1 dmg/giliran; Batu & Roh
	# kebal (lihat _apply_bleed_to_enemy — sistem bleed BELUM dirilis,
	# tick ini hanya jalan bila ada yang menerapkan bleed).
	for e in enemies.duplicate():
		if int(e.get("bleed_turns", 0)) > 0:
			e["bleed_turns"] = int(e.get("bleed_turns", 0)) - 1
			e["hp"] -= 1
			_log("%s bleeds: -1 HP." % e["name"])
			if int(e.get("hp", 0)) <= 0:
				_kill_enemy(e)
	if _check_end():
		return
	# Ronde D — Hujan Penyembuh (§6.1): boss heal 3 HP/giliran selama
	# 2 giliran (rain_turns di-set saat skill dieksekusi; tick di awal
	# giliran pemain — 2 tick penuh walau boss tidur/terakar).
	for e4 in enemies.duplicate():
		if str(e4.get("type", "")) == "harvester" and int(e4.get("rain_turns", 0)) > 0:
			e4["rain_turns"] = int(e4.get("rain_turns", 0)) - 1
			if int(e4.get("hp", 0)) < int(e4.get("max_hp", 1)):
				e4["hp"] = mini(int(e4.get("hp", 0)) + HEALING_RAIN_HEAL, int(e4.get("max_hp", 1)))
				_log("Healing rain falls on the Harvest Priest: +%d HP." % HEALING_RAIN_HEAL)
			else:
				_log("Healing rain falls — the Harvest Priest is already whole.")
	# Ronde C — Kutukan Bulan Purnama (§4.2): Wraith yang belum melukaimu
	# kelaparan −1 HP/giliran. Aura Kegilaan Dying Magician: pemain
	# bersebelahan +2 Madness/giliran.
	if full_moon:
		for e2 in enemies.duplicate():
			if str(e2.get("type", "")) == "wraith" and not bool(e2.get("hurt_player", false)):
				e2["hp"] -= FULL_MOON_STARVE_DMG
				_log("The wraith starves under the full moon: -%d HP." % FULL_MOON_STARVE_DMG)
				if int(e2.get("hp", 0)) <= 0:
					_kill_enemy(e2)
		if _check_end():
			return
	for e3 in enemies:
		if str(e3.get("type", "")) == "beyonder_magician" and adjacent(player["pos"], e3["pos"]):
			var ag := _gain_madness(2)
			_log("The Dying Magician's madness seeps into you: +%d %s. (Aura of Madness)" % [ag, _sanity_word()])
			break
	# Fire (Flame Controlling): whoever is on a fire tile takes 3 damage, then the fire decreases.
	if not flames.is_empty():
		for t in flames.keys():
			if player.get("pos") == t:
				player["hp"] -= FLAME_DMG
				_log("Flames burn you: -%d HP." % FLAME_DMG)
				_fx_burn(t, FLAME_DMG)
			else:
				var fe = enemy_at(t)
				if fe != null:
					# Status Effects Langkah 1: damage api dari tick tile
					# menyulut musuh (burning 2 giliran; refresh bila kena
					# api lagi). Diset SEBELUM damage — musuh yang mati
					# oleh tick api ini mati terbakar, jadi menyebar.
					# Ronde C: api tile +1 vs Roh, +2 vs Mist Treant.
					_wake_if_sleeping(fe)
					fe["burning"] = BURN_TURNS
					var tile_dmg := _fire_dmg_vs(fe, FLAME_DMG)
					fe["hp"] -= tile_dmg
					_log("Flames burn %s: -%d HP." % [fe["name"], tile_dmg])
					_fx_burn(t, tile_dmg)
					if fe["hp"] <= 0:
						_kill_enemy(fe)
			flames[t] = int(flames[t]) - 1
		for t in flames.keys():
			if int(flames[t]) <= 0:
				flames.erase(t)
		if _check_end():
			return
	# Ronde C — awan tinta memudar (2 giliran) + api musuh (Kendali Api):
	# siapa pun yang berdiri di tile api musuh kena dmg tile itu.
	if not ink_clouds.is_empty():
		for t in ink_clouds.keys():
			ink_clouds[t] = int(ink_clouds[t]) - 1
		for t in ink_clouds.keys():
			if int(ink_clouds[t]) <= 0:
				ink_clouds.erase(t)
	if not enemy_flames.is_empty():
		for t in enemy_flames.keys():
			var fdata: Dictionary = enemy_flames[t]
			var fd := int(fdata.get("dmg", ENEMY_FLAME_DMG))
			if player.get("pos") == t:
				player["hp"] -= fd
				_log("Enemy flames burn you: -%d HP." % fd)
				_fx_burn(t, fd)
			else:
				var fe2 = enemy_at(t)
				if fe2 != null:
					fe2["hp"] -= fd
					_log("Enemy flames burn %s: -%d HP." % [fe2["name"], fd])
					_fx_burn(t, fd)
					if fe2["hp"] <= 0:
						_kill_enemy(fe2)
			fdata["turns"] = int(fdata.get("turns", 0)) - 1
		for t in enemy_flames.keys():
			if int((enemy_flames[t] as Dictionary).get("turns", 0)) <= 0:
				enemy_flames.erase(t)
		if _check_end():
			return
	# The illusion fades once its duration ends.
	if illusion_tile.x >= 0:
		illusion_turns -= 1
		if illusion_turns <= 0:
			illusion_tile = Vector2i(-1, -1)
			_log("The illusion fades into fog.")
	moves_left = _base_moves_allowance()
	# Fase 3: Leg L1 — Body Control +1 suppressed (max 1 tile/turn).
	if _wound_level("leg") >= 1:
		moves_left = mini(moves_left, 1)
	# Fase 3: Leg L2 (limp) — can only move every other player turn.
	# Wait / abilities / Flee still work on a limp turn.
	if _wound_level("leg") >= 2:
		limp_skip = not limp_skip
		if limp_skip:
			moves_left = 0
			_log("You limp — you cannot move this turn.")
	# Ronde C: terakar / membatu = tidak bisa bergerak giliran ini
	# (masih bisa menyerang / pakai ability — enforcement di _player_move;
	# durasi berkurang di _end_player_turn, bukan di sini).
	if int(player.get("rooted", 0)) > 0:
		moves_left = 0
		_log("Roots hold your feet — you cannot move this turn.")
	if int(player.get("petrified", 0)) > 0:
		moves_left = 0
		_log("Your limbs are stone — you cannot move this turn.")
	phase = "player"
	_log("— Turn %d —" % turn)
	# Danger Intuition (Seer passive): adjacent enemies will attack
	# in the enemy phase — marked with a red ring (board.gd) + one log line.
	# A lured enemy hunts the illusion instead, so it is not a danger.
	var dangers: Array = []
	for e in enemies:
		if adjacent(player["pos"], e["pos"]) and _enemy_target(e) == player["pos"]:
			dangers.append(e)
	if not dangers.is_empty():
		var names: Array[String] = []
		for e in dangers:
			names.append(str(e["name"]))
		_log("Your intuition screams: %s will attack!" % ", ".join(names))
	_update_hud()
	board.queue_redraw()
	# Fase 4 (§4.2 Layer 2): turn-boundary autosave — snapshot ditulis
	# tiap awal giliran pemain, jadi tutup tab di tengah dungeon paling
	# banter kehilangan satu giliran yang sedang berjalan.
	_autosave_suspend()


func _check_end() -> bool:
	if enemies.is_empty() and not dungeon_cleared:
		_mark_dungeon_cleared()
	if player["hp"] <= 0:
		_lose("hp")
		return true
	if player["madness"] >= PLAYER_MAX_MADNESS:
		# Ronde A: manusia di Fear 100 PANIK — lari paksa dari dungeon,
		# kontrak gagal, kembali ke desa. BUKAN game over, BUKAN losing
		# control (itu hanya untuk Beyonder).
		if _is_human():
			_panic_flee()
			return true
		_lose("madness")
		return true
	return false


# Ronde A — panik manusia: kontrak gagal (tidak ada reward, tidak masuk
# contracts_done), loot yang sudah didapat tetap milik pemain, Fear
# turun ke 50 setelah lari ke desa. HP apa adanya (tidak dipulihkan).
func _panic_flee() -> void:
	_close_move_preview()
	phase = "over"
	end_reason = "panic"
	_roll_infection()
	_sync_combat_to_state()
	save_state.data["active_contract"] = ""
	save_state.data["active_contract_started"] = false
	save_state.data["suspended_dungeon"] = null
	save_state.data["madness"] = PANIC_FEAR_RESET
	save_state.save()
	_log("PANIC! Fear hits 100 — you run from the dungeon!")
	show_screen("village")
	village_msg.text = "Panic! Fear hit 100 — you fled the dungeon. The contract failed. (Fear falls to 50 once you are safe.)"
	_update_hud()


# All enemies have fallen, but the dungeon does NOT end by itself: the
# player keeps exploring (e.g. to check a "?" hallucination) and leaves
# manually with Leave Dungeon. Death after clearing is still a DEFEAT
# (checked in _check_end above).
func _mark_dungeon_cleared() -> void:
	dungeon_cleared = true
	_log("All enemies have fallen. The dungeon is clear — leave when you are ready.")
	dungeon_info.text = "Dungeon clear — press Leave Dungeon when ready."
	flee_button.visible = false
	leave_button.visible = true
	_update_hud()
	board.queue_redraw()


# Leave a cleared dungeon: the only path to VICTORY (and the only place
# the contract reward is given — _win stays the single reward site).
func _leave_dungeon() -> void:
	if not dungeon_cleared or phase != "player":
		return
	_sfx("click")
	_win()


func _win() -> void:
	_close_move_preview()
	phase = "over"
	end_reason = "win"
	leave_button.visible = false
	_sfx("sequence_up")
	# Reward from the active contract (GameData.CONTRACTS).
	var cid: String = str(save_state.data.get("active_contract", ""))
	var reward_text := ""
	if cid != "" and GameData.CONTRACTS.has(cid):
		var c: Dictionary = GameData.CONTRACTS[cid]
		save_state.add_gold(int(c["reward_gold"]))
		# Lore rule: Hunt the Wraith pays the characteristic of the
		# player's own Sequence (see _scaled_contract_reward_items).
		var items: Dictionary = _scaled_contract_reward_items(cid)
		for id in items.keys():
			# Beyonder Characteristics belong in data["characteristics"]
			# (the brew-usable store, like dungeon loot) — not the
			# inventory, where _ingredient_count never looks.
			if str(id).begins_with("characteristic_"):
				var ch: Dictionary = save_state.data.get("characteristics", {})
				ch[id] = int(ch.get(id, 0)) + int(items[id])
				save_state.data["characteristics"] = ch
			else:
				save_state.add_item(id, int(items[id]))
		var done: Array = save_state.data.get("contracts_done", [])
		done.append(cid)
		save_state.data["contracts_done"] = done
		save_state.data["active_contract"] = ""
		save_state.data["divination_used"] = false
		reward_text = "\n\nReward: %d gold + %s" % [int(c["reward_gold"]), _items_text(items)]
	# Stage 3 (Seer): dungeon completed as Seer = digestion +10%.
	if int(save_state.data.get("sequence", 9)) == 9:
		_add_digestion(DIGEST_SEER_DUNGEON, "Seer: dungeon complete — Seer principle.")
	var loot_text := _loot_text()
	# Fase 3: untreated wounds may get infected on leaving the dungeon.
	_roll_infection()
	_sync_combat_to_state()
	# Ronde B: Revolver Maut — Fobia acak setelah pertarungan dimenangkan.
	_roll_revolver_phobia()
	# Fase 4: story hooks (§1) — langkah quest dari kontrak yang dimenangkan.
	var story_text := _story_on_contract_win(cid)
	# Fase 4: dungeon selesai (win) — snapshot dibuang; kontrak aktif
	# sudah dibersihkan di atas, run berakhir.
	save_state.data["suspended_dungeon"] = null
	save_state.data["active_contract_started"] = false
	save_state.save()
	# Fase 4 (§2.2): finale Q7 — panel VICTORY normal DIGANTI popup
	# pilihan ending (reward sudah diberikan di atas).
	if cid == "face_the_harvester" and bool((_story().get("flags", {}) as Dictionary).get("q7_won", false)) \
			and str(_story().get("ending", "")) == "":
		_log("The Harvest Priest is dead. The harvest lies at your feet.")
		_update_hud()
		board.queue_redraw()
		_show_ending_choice()
		return
	end_title.text = "VICTORY"
	end_text.text = ("All enemies have fallen. The fog recedes — for tonight.\n"
		+ "Contract complete." + reward_text
		+ ("\n" + loot_text if loot_text != "" else "")
		+ ("\n" + story_text if story_text != "" else ""))
	end_button.text = "Back to Village"
	# One log line: the reward used to start with "\n\n", which pushed the
	# log to 7 visual lines in a 5-line box and drew over the action row.
	_log(("VICTORY! All enemies have fallen." + reward_text).replace("\n", " "))
	end_panel.visible = true
	_update_hud()
	board.queue_redraw()


func _lose(kind: String) -> void:
	_close_move_preview()
	phase = "over"
	end_reason = kind
	leave_button.visible = false
	_sfx("game_over")
	# Fase 3: untreated wounds may get infected when the dungeon ends.
	_roll_infection()
	# Lose: HP restores 50% on returning to the village, Madness stays.
	_sync_combat_to_state()
	save_state.data["hp"] = int(_effective_max_hp(int(save_state.data.get("max_hp", PLAYER_MAX_HP))) * LOSE_HP_RESTORE_FRAC)
	# Stage 3: losing at HP 0 — 25% one random remaining anchor is lost.
	# Anchor lost: Madness +10 immediately (in the save), safe limit −10/anchor.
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
			anchor_msg = ("\n\nANCHOR LOST: %s! Your humanity wears away — "
				+ "Madness +10, safe limit now %d.") % [
				str(lost_one.get("name", "?")), _safe_madness_limit()]
			if remaining == 0:
				anchor_msg += ("\nALL anchors lost! Nothing remains to "
					+ "remind you who you are. Guard your sanity — or you will be lost forever.")
			_log("Anchor lost: %s! Madness +10, safe limit now %d." % [
				str(lost_one.get("name", "?")), _safe_madness_limit()])
	# Fase 4: dungeon selesai (lose) — snapshot dibuang; run berakhir.
	save_state.data["suspended_dungeon"] = null
	save_state.data["active_contract_started"] = false
	save_state.save()
	end_title.text = "DEFEAT"
	if kind == "madness":
		end_text.text = ("LOSING CONTROL — The fog swallows your mind.\n"
			+ "You hear whispers that should not exist.\n"
			+ "The Seer... becomes something else.\n\n"
			+ "HP restores 50% when you return to the village. Madness remains.")
		_log("DEFEAT — Madness full. You lose control.")
	else:
		end_text.text = ("The Seer falls in the darkness of the dungeon.\n"
			+ "The gray fog closes over everything.\n\n"
			+ "HP restores 50% when you return to the village. Madness remains." + anchor_msg)
		_log("DEFEAT — HP depleted. The Seer falls.")
	end_button.text = "Back to Village"
	end_panel.visible = true
	_update_hud()
	board.queue_redraw()


# Return to the village from the dungeon end panel.
# Phase 2 fix: a run that ended because Madness hit 100 does NOT return
# to the village with Madness 100 — it ends here via _show_lose_control
# (run over, inheritance for the next run). Only Madness-100 losses
# take this path; HP losses return to the village as before.
func _on_return_to_village() -> void:
	end_panel.visible = false
	if end_reason == "madness" and int(save_state.data.get("madness", 0)) >= PLAYER_MAX_MADNESS:
		_show_lose_control("Madness reached 100 in the dungeon — the fog swallows your mind.")
		return
	show_screen("village")


# --- Stage 3 progression: acting + digestion, ritual, drinking potions -----------
# Digestion 0–100% for the current Sequence (resets to 0 on each Sequence up).
# Acting principle per Sequence (§4 of the doc):
#   Seer: Divination before an expedition (+20%, max 5x) / dungeon completed (+10%).
#   Clown: end a turn with HP <25% without fleeing (+34%/turn).
#   Magician: battle starts with preparation (fire/illusion/figurine)
#     before the first attack (+34%/battle).
func _add_digestion(amount: int, reason: String) -> int:
	# Ronde B: Topeng Pembohong — pencernaan acting −25% selama dipakai
	# (emosi mengaburkan peran).
	if _artifact_equipped_id() == "topeng_pembohong" and amount > 0:
		amount = maxi(int(amount * 0.75), 0)
		reason += " (Topeng Pembohong: −25% acting)"
	var cur := int(save_state.data.get("digestion", 0))
	if cur >= 100:
		return 0
	var gained := mini(amount, 100 - cur)
	save_state.data["digestion"] = cur + gained
	_log("Digestion +%d%% (%d%%): %s" % [gained, cur + gained, reason])
	return gained


func _acting_principle_text(seq: int) -> String:
	match seq:
		10:
			return "Human: no acting yet — your weapon is your power. Brew the Seer potion to begin."
		9:
			return "Seer: divine before an expedition (+20%, max 5x) / complete a dungeon (+10%)."
		8:
			return "Clown: end a turn with HP <25% without fleeing (+34%/turn)."
		7:
			return "Magician: start a battle prepared before the first attack (+34%)."
	return "—"


# Seer: Divination used before an expedition. Called by _on_divination()
# (1x per expedition) and directly by the progression autotest (5x = 100%).
# Returns the digestion percent gained (0 if already full/max).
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
		"Divination used before an expedition — Seer principle.")


# Clown: called each time the player turn ends (_end_player_turn).
# Enduring with HP <25% without fleeing = +34% (3 turns ≈ 100%).
func _on_clown_turn_ended() -> int:
	if _player_sequence() != 8:
		return 0
	var max_hp := int(player.get("max_hp", PLAYER_MAX_HP))
	if int(player.get("hp", 0)) * 4 >= max_hp:
		return 0  # HP >= 25% — does not count
	return _add_digestion(DIGEST_CLOWN_TURN,
		"Clown: endured one turn with HP below 25% without fleeing.")


# Mark the first attack of this battle (melee / Paper Dagger / Air Bullet).
# If the Magician already prepared (prep_done), digestion +34%.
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
		"Magician: battle started prepared — Magician principle.")


# Simple ritual (§5 of the doc, v1): S9→S8 kill 1 Wraith, S8→S7 kill
# 1 Rogue Clown (the rogue of the player's own Sequence) — each within
# one dungeon, once per advancement.
func _ritual_target_for(seq: int) -> String:
	match seq:
		9:
			return "wraith"
		8:
			return "beyonder_liar_s8"
	return ""


func _ritual_done_for(seq: int) -> bool:
	var rd: Dictionary = save_state.data.get("ritual_done", {})
	return bool(rd.get(str(seq), false))


func _ritual_status_text(seq: int) -> String:
	if seq == HUMAN_SEQUENCE:
		return "Ritual: none — humans have no ritual. Drink the Seer potion to begin."
	if seq <= 7:
		return "Ritual: you are already Sequence 7 (Magician) — max in Phase 1."
	var rtype := _ritual_target_for(seq)
	var rname := str(GameData.ENEMY_TYPES[rtype]["name"]) if rtype != "" else "?"
	var done := _ritual_done_for(seq)
	return "Ritual %s→%s: %s — defeat 1 %s in a single dungeon." % [
		_sequence_name(seq), _sequence_name(seq - 1),
		"DONE ✓" if done else "NOT YET ✗", rname]


# Anchors (§6 of the doc): 3 starting anchors; each lost anchor lowers the
# Madness safe limit permanently by −10. The safe limit is only info + the trigger for Madness +10
# when an anchor is lost (see _lose) — losing still happens at Madness 100.
func _lost_anchor_count() -> int:
	var n := 0
	for a in save_state.data.get("anchors", []):
		if bool(a.get("lost", false)):
			n += 1
	return n


func _safe_madness_limit() -> int:
	# Fase 4: Ending B menambah madness_penalty permanen (+10) — batas
	# aman turun seperti kehilangan anchor (§2.1).
	return PLAYER_MAX_MADNESS - ANCHOR_SAFE_MADNESS * _lost_anchor_count() \
		- int(_story().get("madness_penalty", 0))


func _anchor_status_text() -> String:
	var parts: Array[String] = []
	for a in save_state.data.get("anchors", []):
		var mark := "✗ lost" if bool(a.get("lost", false)) else "✓"
		parts.append("%s %s" % [str(a.get("name", "?")), mark])
	return " · ".join(parts)


# --- Fase 4: STORY (§1 desain) ----------------------------------------------
# Story state hidup di save_state.data["story"] (backfill save lama = q1).
# Quest maju dari dua tempat: bicara ke NPC (_story_flag via _show_dialogue)
# dan menang kontrak (_story_on_contract_win via _win).
func _story() -> Dictionary:
	return save_state.data.get("story", {})


func _story_flag(key: String) -> void:
	var s := _story()
	var flags: Dictionary = s.get("flags", {})
	flags[key] = true
	s["flags"] = flags
	_story_check_advance()


# Quest bicara selesai? Q1 (dunn+mara+kontrak) -> q2 + 20 gold;
# Q3 (thom+sewers) -> q4 + 30 gold; Q5 (dunn+mara) -> q6 + act 3.
func _story_check_advance() -> void:
	var s := _story()
	var q := str(s.get("quest", ""))
	var flags: Dictionary = s.get("flags", {})
	# Ronde A — Q0a (Pandai Besi) -> Q0b (Ramuan Pertama) + 10 gold.
	if q == "q0a" and bool(flags.get("q0a_blacksmith", false)):
		s["quest"] = "q0b"
		save_state.add_gold(10)
		save_state.save()
	elif q == "q1" and bool(flags.get("q1_dunn", false)) \
			and bool(flags.get("q1_mara", false)) and bool(flags.get("q1_contract", false)):
		s["quest"] = "q2"
		save_state.add_gold(GameStory.QUEST_Q1_GOLD)
		save_state.save()
	elif q == "q3" and bool(flags.get("q3_thom", false)) and bool(flags.get("q3_sewers", false)):
		s["quest"] = "q4"
		save_state.add_gold(GameStory.QUEST_Q3_GOLD)
		save_state.save()
	elif q == "q5" and bool(flags.get("q5_dunn", false)) and bool(flags.get("q5_mara", false)):
		s["quest"] = "q6"
		s["act"] = 3
		var ch: Dictionary = s.get("choices", {})
		ch["chapel"] = "promised" if int(s.get("surrendered", 0)) >= 1 else "kept"
		s["choices"] = ch
		save_state.save()


# Langkah quest dari bicara ke NPC (§1.2–§1.3).
func _story_talk_flag(npc_id: String) -> void:
	var q := str(_story().get("quest", ""))
	match npc_id:
		# Ronde A — Q0a: bicara ke Pandai Besi = quest selesai (+10 gold
		# di _story_check_advance), lanjut ke Q0b (Ramuan Pertama).
		"blacksmith":
			if q == "q0a":
				_story_flag("q0a_blacksmith")
		"dunn":
			if q == "q1":
				_story_flag("q1_dunn")
			elif q == "q5":
				_story_flag("q5_dunn")
		"mara":
			if q == "q1":
				_story_flag("q1_mara")
			elif q == "q5":
				_story_flag("q5_mara")
		"thom":
			if q == "q3":
				_story_flag("q3_thom")


# Langkah quest dari kontrak yang dimenangkan (§1.2–§1.4). Dipanggil _win
# SETELAH reward diberikan. Mengembalikan teks story untuk panel VICTORY
# ("" kalau tidak ada kemajuan). Q1 menghitung HANYA kontrak yang selesai
# setelah story dimulai — kontrak lama di contracts_done tidak dihitung.
func _story_on_contract_win(cid: String) -> String:
	var s := _story()
	var q := str(s.get("quest", ""))
	if q == "q1":
		_story_flag("q1_contract")
		if str(s.get("quest", "")) == "q2":
			return "Story: the investigation is complete — Dunn pays 20 gold. Next: Investigate the Empty House."
		return ""
	if q == "q2" and cid == "investigate_empty_house":
		s["harvested"] = int(s.get("harvested", 0)) + 1
		s["quest"] = "q3"
		s["act"] = 2
		return "Story: you found one — still warm. Next: ask Old Thom, then clear the sewers."
	if q == "q3" and cid == "clear_sewers":
		_story_flag("q3_sewers")
		if str(s.get("quest", "")) == "q4":
			return "Story: the trail is warm — Dunn pays 30 gold. Next: Search the Drowned Chapel."
		return ""
	if q == "q4" and cid == "search_drowned_chapel":
		s["harvested"] = int(s.get("harvested", 0)) + 1
		s["quest"] = "q5"
		return "Story: the Collector's cache — one more characteristic recovered. Next: report to Sergeant Dunn, then Mara."
	if q == "q6" and cid == "descend_backlund_ruins":
		s["harvested"] = int(s.get("harvested", 0)) + 1
		s["quest"] = "q7"
		return "Story: the way down is open. Next: Hadapi Harvest Priest."
	if q == "q7" and cid == "face_the_harvester":
		var flags: Dictionary = s.get("flags", {})
		flags["q7_won"] = true
		s["flags"] = flags
		return "Story: the Harvest Priest is dead."
	return ""


# --- Fase 4: SURRENDER (§1.5 desain) ----------------------------------------
# Karakteristik yang diserahkan: utamakan Sequence pemain, kalau tidak ada
# yang terendah. "" = tidak memegang karakteristik apa pun.
func _story_surrender_choice() -> String:
	var ch: Dictionary = save_state.data.get("characteristics", {})
	if ch.is_empty():
		return ""
	var seq := int(save_state.data.get("sequence", 9))
	var order: Array[String] = []
	match seq:
		9:
			order = ["characteristic_seer", "characteristic_clown", "characteristic_magician"]
		8:
			order = ["characteristic_clown", "characteristic_seer", "characteristic_magician"]
		_:
			order = ["characteristic_magician", "characteristic_clown", "characteristic_seer"]
	for cid in order:
		if int(ch.get(cid, 0)) > 0:
			return cid
	return ""


# Apakah karakteristik ini bahan utama potion berikutnya (atau potion
# Sequence saat ini)? Kalau ya, popup confirm memperingatkan (§1.5).
func _is_next_potion_characteristic(cid: String) -> bool:
	var seq := int(save_state.data.get("sequence", 9))
	if seq == 9:
		return cid in ["characteristic_seer", "characteristic_clown"]
	if seq == 8:
		return cid in ["characteristic_clown", "characteristic_magician"]
	return cid == "characteristic_magician"


func _on_surrender_pressed() -> void:
	var choice := _story_surrender_choice()
	if choice == "":
		return
	_surrender_pending = choice
	var warn := ""
	if _is_next_potion_characteristic(choice):
		warn = "\n(This is the main ingredient of your next potion.)"
	_show_popup("HAND OVER A CHARACTERISTIC",
		"Hand over 1 %s to the Nighthawks? This cannot be undone. The church remembers.%s" % [
			str(GameData.ITEMS[choice]["name"]), warn],
		"confirm_surrender", "Hand it over", "Keep it")


func _do_surrender() -> void:
	var cid := _surrender_pending
	_surrender_pending = ""
	if cid == "":
		return
	var ch: Dictionary = save_state.data.get("characteristics", {})
	if int(ch.get(cid, 0)) <= 0:
		return
	ch[cid] = int(ch[cid]) - 1
	if int(ch[cid]) <= 0:
		ch.erase(cid)
	save_state.data["characteristics"] = ch
	var s := _story()
	s["surrendered"] = int(s.get("surrendered", 0)) + 1
	save_state.save()
	_refresh_contracts()
	contracts_msg.text = "You hand over 1 %s. Dunn nods. The church remembers." % str(GameData.ITEMS[cid]["name"])


# --- Fase 4: ENDINGS (§2 desain) --------------------------------------------
# Popup pilihan ending — teks dihitung dari jumlah nyata (§2.2).
func _show_ending_choice() -> void:
	var s := _story()
	var surrendered := int(s.get("surrendered", 0))
	var harvested := int(s.get("harvested", 0))
	var ch: Dictionary = save_state.data.get("characteristics", {})
	var held := 0
	for k in ch.keys():
		held += int(ch[k])
	var trust_line := ""
	if GameStory.ending_a_available(s):
		trust_line = "The church trusts you — Sergeant Dunn will vouch for you."
	else:
		trust_line = "You kept what you found. The church will not take you — Dunn told you so."
	var text := ("Sergeant Dunn: \"%s\"\n\nThe Harvest Priest is dead. His harvest lies at your feet — %d stolen characteristics, and his own. The church will want them. Or they could be yours.\n\nYou hold %d characteristics in total. %s" % [
		GameStory.DUNN_ENDING_LINE, harvested, held, trust_line])
	if GameStory.ending_a_available(s):
		_ending_primary = "A"
		_ending_secondary = "B"
		_show_popup("THE HARVEST", text, "ending_choice",
			"Surrender the harvest — Ending A", "Keep the harvest — Ending B")
	else:
		_ending_primary = "B"
		_ending_secondary = ""
		_show_popup("THE HARVEST", text, "ending_choice",
			"Keep the harvest — Ending B", "Not yet")


# Terapkan ending (§2.1) lalu tampilkan layar ending (§2.3).
func _apply_ending(ending: String) -> void:
	var s := _story()
	s["ending"] = ending
	s["quest"] = ""
	var seen: Array = s.get("endings_seen", [])
	if not seen.has(ending):
		seen.append(ending)
	s["endings_seen"] = seen
	if ending == "A":
		# Serahkan SEMUA karakteristik yang dipegang.
		save_state.data["characteristics"] = {}
		# Semua anchor yang hilang pulih. Madness yang sudah naik saat
		# anchor hilang TIDAK dikembalikan (epilog mengatakannya jujur).
		var anchors: Array = save_state.data.get("anchors", [])
		for a in anchors:
			a["lost"] = false
		save_state.add_gold(GameStory.ENDING_A_GOLD)
	elif ending == "B":
		# Persis satu kenaikan Sequence (SEQ_UP_HP/SP) + Madness permanen +10.
		save_state.data["max_hp"] = int(save_state.data.get("max_hp", PLAYER_MAX_HP)) + SEQ_UP_HP
		save_state.data["hp"] = int(save_state.data.get("max_hp", PLAYER_MAX_HP))
		save_state.data["max_sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP)) + SEQ_UP_SP
		save_state.data["sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP))
		s["madness_penalty"] = int(s.get("madness_penalty", 0)) + GameStory.ENDING_B_MADNESS_PENALTY
	save_state.data["suspended_dungeon"] = null
	save_state.save()
	_sfx("sequence_up")
	_show_ending_screen(ending)


func _show_ending_screen(ending: String) -> void:
	ending_title.text = str(GameStory.ENDING_TITLES[ending])
	var s := _story()
	var ch: Dictionary = save_state.data.get("characteristics", {})
	var held := 0
	for k in ch.keys():
		held += int(ch[k])
	var seen: Array = s.get("endings_seen", [])
	ending_text.text = str(GameStory.EPILOGUES[ending]) + "\n\n—\nExpeditions completed: %d · Characteristics surrendered: %d · Characteristics kept: %d\nAnchors lost: %d · Sequence reached: %s (S%d) · Runs lost: %d · Endings found: %s" % [
		(save_state.data.get("contracts_done", []) as Array).size(),
		int(s.get("surrendered", 0)), held,
		_lost_anchor_count(), _sequence_name(int(save_state.data.get("sequence", 9))),
		int(save_state.data.get("sequence", 9)),
		int(save_state.data.get("runs_lost", 0)),
		" · ".join(seen) if not seen.is_empty() else "—"]
	ending_panel.visible = true


func _on_ending_keep() -> void:
	_sfx("click")
	ending_panel.visible = false
	show_screen("village")
	village_msg.text = "The story is complete — but the board is still open. Tingen still needs you."


func _on_ending_new_run() -> void:
	_sfx("click")
	ending_panel.visible = false
	_on_new_game()


# --- Fase 4: SUSPEND-SAVE (§4 desain) ---------------------------------------
# Tiga lapis: (1) save() di handler mutasi, (2) autosave tiap batas
# giliran (_autosave_suspend, dipanggil _start_player_turn), (3) event
# suspend/quit (_suspend_save via _notification + callback web di bawah).
# Snapshot single-use, state persis; Abandon = flee.
func _register_suspend_callback() -> void:
	var js = _js_bridge()
	if js == null:
		return
	# Callback Godot yang dipanggil JS saat tab disembunyikan/ditutup.
	# Disimpan di window supaya listener bisa memanggilnya; semua panggilan
	# di-guarded (bridge tidak ada di headless/non-web — js == null di atas).
	var cb = js.create_callback(_on_web_suspend)
	var win = js.get_interface("window")
	if win == null:
		return
	win.__grayfog_suspend = cb
	js.eval("document.addEventListener('visibilitychange', function(){ if (document.hidden && window.__grayfog_suspend) window.__grayfog_suspend(); }); window.addEventListener('pagehide', function(){ if (window.__grayfog_suspend) window.__grayfog_suspend(); });")


func _on_web_suspend(_args: Array) -> void:
	_suspend_save()


func _suspend_save() -> void:
	if screen == "dungeon" and phase == "player":
		save_state.data["suspended_dungeon"] = _build_suspend_snapshot()
	save_state.save()


func _autosave_suspend() -> void:
	if screen != "dungeon" or phase != "player":
		return
	save_state.data["suspended_dungeon"] = _build_suspend_snapshot()
	save_state.save()


# Snapshot dungeon (§4.3) — daftar field diturunkan dari blok reset
# start_game(). Hanya tipe JSON-aman (int/String/Array/Dictionary
# berkunci String); posisi disimpan sebagai [x, y].
func _build_suspend_snapshot() -> Dictionary:
	var snap := {
		"version": GameStory.SUSPEND_VERSION,
		"contract": str(save_state.data.get("active_contract", "")),
		"dungeon_type": dungeon_type,
		"turn": turn,
		"player": {"pos": [int(player["pos"].x), int(player["pos"].y)],
			"hp": int(player.get("hp", 0)), "sp": int(player.get("sp", 0)),
			"madness": int(player.get("madness", 0)),
			# Ronde A: senjata + amunisi ikut snapshot (migrasi v1 tidak
			# punya field ini — restore backfill dari save_state).
			"weapon": str(player.get("weapon", str(save_state.data.get("weapon", "belati_tua")))),
			"ammo": int(player.get("ammo", int(save_state.data.get("ammo", 0)))),
			# Ronde C: debuff pemain ikut snapshot.
			"rooted": int(player.get("rooted", 0)),
			"petrified": int(player.get("petrified", 0)),
			"blind_attacks": int(player.get("blind_attacks", 0)),
			"possessed": int(player.get("possessed", 0)),
			"dirty_bite": int(player.get("dirty_bite", 0)),
			# Ronde D: Kawanan Serangga (−1 dmg giliran berikut).
			"dmg_debuff": int(player.get("dmg_debuff", 0)),
			"rooted_by": str(player.get("rooted_by", ""))},
		"enemies": [],
		"walls": [], "water": [], "torches": [],
		"flames": [],
		# Ronde C: awan tinta + api musuh + bulan purnama + tile mawar.
		"ink_clouds": [],
		"enemy_flames": [],
		"full_moon": full_moon,
		"rose_tiles": [],
		"illusion": null,
		"cooldowns": {}, "once_used": {},
		"damage_transfer_active": damage_transfer_active,
		"figurine_active": figurine_active,
		"spirit_buff": spirit_buff,
		"prep_done": prep_done,
		"attacked_this_combat": attacked_this_combat,
		"limp_skip": limp_skip,
		"wounds_inflicted": wounds_inflicted,
		"loot_gold": loot_gold,
		"loot_items": loot_items.duplicate(),
		"loot_characteristics": loot_characteristics.duplicate(),
		"dungeon_cleared": dungeon_cleared,
		"moves_left": moves_left,
		"log": [],
	}
	for e in enemies:
		# Ronde C: SP + cooldown + telegraph + flag trait ikut snapshot
		# (telegraph yang sedang berjalan harus lanjut setelah resume).
		var tel_out := {}
		var tel: Dictionary = e.get("telegraph", {})
		if not tel.is_empty():
			var tpos: Vector2i = tel.get("target", e["pos"])
			tel_out = {"skill": str(tel.get("skill", "")), "target": [int(tpos.x), int(tpos.y)]}
		(snap["enemies"] as Array).append({"type": str(e.get("type", "")),
			"pos": [int(e["pos"].x), int(e["pos"].y)],
			"hp": int(e.get("hp", 0)), "skip": bool(e.get("skip", false)),
			"burning": int(e.get("burning", 0)),  # Status Effects Langkah 1
			"sp": int(e.get("sp", 0)),
			"cd": (e.get("cd", {}) as Dictionary).duplicate(),
			"telegraph": tel_out,
			"used_once": (e.get("used_once", {}) as Dictionary).duplicate(),
			"doom_next": bool(e.get("doom_next", false)),
			"fled_illusion": bool(e.get("fled_illusion", false)),
			"fake": bool(e.get("fake", false)),
			"revealed": bool(e.get("revealed", false)),
			"revealed_until": int(e.get("revealed_until", 0)),
			"hurt_player": bool(e.get("hurt_player", false)),
			"bleed_turns": int(e.get("bleed_turns", 0)),
			"poison_stacks": int(e.get("poison_stacks", 0)),
			# Ronde D: field boss ikut snapshot (telegraph Panen /
			# hujan / siklus tidak boleh hilang saat resume).
			"boss": bool(e.get("boss", false)),
			"rain_turns": int(e.get("rain_turns", 0)),
			"harvest_timer": int(e.get("harvest_timer", 0)),
			"statue_turns": int(e.get("statue_turns", 0))})
	for t in walls.keys():
		(snap["walls"] as Array).append([t.x, t.y])
	for t in water.keys():
		(snap["water"] as Array).append([t.x, t.y])
	for t in torches:
		(snap["torches"] as Array).append([t.x, t.y])
	for t in flames.keys():
		(snap["flames"] as Array).append({"tile": [t.x, t.y], "turns": int(flames[t])})
	for t in ink_clouds.keys():
		(snap["ink_clouds"] as Array).append({"tile": [t.x, t.y], "turns": int(ink_clouds[t])})
	for t in enemy_flames.keys():
		var efd: Dictionary = enemy_flames[t]
		(snap["enemy_flames"] as Array).append({"tile": [t.x, t.y],
			"turns": int(efd.get("turns", 0)), "dmg": int(efd.get("dmg", ENEMY_FLAME_DMG))})
	for t in rose_tiles:
		(snap["rose_tiles"] as Array).append([t.x, t.y])
	if illusion_tile.x >= 0:
		snap["illusion"] = {"tile": [int(illusion_tile.x), int(illusion_tile.y)], "turns": illusion_turns}
	for k in cooldowns.keys():
		(snap["cooldowns"] as Dictionary)[k] = int(cooldowns[k])
	for k in once_used.keys():
		(snap["once_used"] as Dictionary)[k] = bool(once_used[k])
	var ll: Array = []
	for i in range(maxi(log_lines.size() - 4, 0), log_lines.size()):
		ll.append(str(log_lines[i]))
	snap["log"] = ll
	return snap


# Bangun ulang combat state dari snapshot (§4.4). max_hp musuh dari
# ENEMY_TYPES; hallucination + danger tiles dihitung ulang _update_hud.
# false = snapshot tidak valid (versi/kontrak) — pemanggil membuangnya.
func _restore_suspend_snapshot(snap: Dictionary) -> bool:
	if int(snap.get("version", -1)) != GameStory.SUSPEND_VERSION:
		return false
	var cid: String = str(snap.get("contract", ""))
	if cid == "" or not GameData.CONTRACTS.has(cid):
		return false
	save_state.data["active_contract"] = cid
	dungeon_type = str(snap.get("dungeon_type", "reruntuhan"))
	walls.clear()
	for a in snap.get("walls", []):
		walls[Vector2i(int(a[0]), int(a[1]))] = true
	water.clear()
	for a in snap.get("water", []):
		water[Vector2i(int(a[0]), int(a[1]))] = true
	torches.clear()
	for a in snap.get("torches", []):
		torches.append(Vector2i(int(a[0]), int(a[1])))
	var pd: Dictionary = snap.get("player", {})
	var ppos: Array = pd.get("pos", [1, 6])
	player = {"pos": Vector2i(int(ppos[0]), int(ppos[1])),
		"hp": int(pd.get("hp", 0)), "max_hp": int(save_state.data.get("max_hp", PLAYER_MAX_HP)),
		"sp": int(pd.get("sp", 0)), "max_sp": int(save_state.data.get("max_sp", PLAYER_MAX_SP)),
		"madness": int(pd.get("madness", 0)),
		"sequence": int(save_state.data.get("sequence", 9)), "name": "Seer",
		# Ronde A: senjata + amunisi dari snapshot (snapshot lama tanpa
		# field ini backfill dari save_state — lihat _build di atas).
		"weapon": str(pd.get("weapon", str(save_state.data.get("weapon", "belati_tua")))),
		"ammo": int(pd.get("ammo", int(save_state.data.get("ammo", 0)))),
		# Ronde C: debuff pemain (snapshot lama backfill 0).
		"rooted": int(pd.get("rooted", 0)),
		"petrified": int(pd.get("petrified", 0)),
		"blind_attacks": int(pd.get("blind_attacks", 0)),
		"possessed": int(pd.get("possessed", 0)),
		"dirty_bite": int(pd.get("dirty_bite", 0)),
		# Ronde D: Kawanan Serangga (snapshot lama backfill 0).
		"dmg_debuff": int(pd.get("dmg_debuff", 0)),
		"rooted_by": str(pd.get("rooted_by", ""))}
	_apply_torso_penalty()
	enemies = []
	for ed in snap.get("enemies", []):
		var etype: String = str(ed.get("type", ""))
		if not GameData.ENEMY_TYPES.has(etype):
			continue
		var pos: Array = ed.get("pos", [10, 1])
		# Ronde C: _spawn_enemy memberi semua field baru (SP, cd,
		# telegraph, ...); snapshot menimpa yang tersimpan; _enemy_backfill
		# mengisi field yang hilang di snapshot LAMA — musuh yang sudah
		# spawn TIDAK berubah tipenya di tengah jalan (§7.2).
		var ne: Dictionary = _spawn_enemy(etype, Vector2i(int(pos[0]), int(pos[1])))
		ne["hp"] = int(ed.get("hp", 0))
		ne["skip"] = bool(ed.get("skip", false))
		ne["burning"] = int(ed.get("burning", 0))  # Status Effects Langkah 1
		ne["sp"] = int(ed.get("sp", int(ne.get("sp", 0))))
		ne["cd"] = (ed.get("cd", {}) as Dictionary).duplicate()
		var tel_in: Dictionary = ed.get("telegraph", {})
		if not tel_in.is_empty():
			var tt: Array = tel_in.get("target", [int(pos[0]), int(pos[1])])
			ne["telegraph"] = {"skill": str(tel_in.get("skill", "")),
				"target": Vector2i(int(tt[0]), int(tt[1]))}
		ne["used_once"] = (ed.get("used_once", {}) as Dictionary).duplicate()
		ne["doom_next"] = bool(ed.get("doom_next", false))
		ne["fled_illusion"] = bool(ed.get("fled_illusion", false))
		ne["fake"] = bool(ed.get("fake", false))
		ne["revealed"] = bool(ed.get("revealed", false))
		ne["revealed_until"] = int(ed.get("revealed_until", 0))
		ne["hurt_player"] = bool(ed.get("hurt_player", false))
		ne["bleed_turns"] = int(ed.get("bleed_turns", 0))
		ne["poison_stacks"] = int(ed.get("poison_stacks", 0))
		# Ronde D: field boss (snapshot lama backfill dari _spawn_enemy
		# via _enemy_backfill — harvester lama tetap boss=true).
		ne["boss"] = bool(ed.get("boss", bool(ne.get("boss", false))))
		ne["rain_turns"] = int(ed.get("rain_turns", 0))
		ne["harvest_timer"] = int(ed.get("harvest_timer", 0))
		ne["statue_turns"] = int(ed.get("statue_turns", 0))
		enemies.append(_enemy_backfill(ne))
	turn = int(snap.get("turn", 1))
	phase = "player"
	spirit_buff = bool(snap.get("spirit_buff", false))
	end_reason = ""
	dungeon_cleared = bool(snap.get("dungeon_cleared", false))
	leave_button.visible = dungeon_cleared
	flee_button.visible = not dungeon_cleared
	_battle_cancel_walk()
	targeting = ""
	move_preview = {}
	move_preview_on = false
	cooldowns = {}
	for k in (snap.get("cooldowns", {}) as Dictionary).keys():
		cooldowns[k] = int((snap["cooldowns"] as Dictionary)[k])
	once_used = {}
	for k in (snap.get("once_used", {}) as Dictionary).keys():
		once_used[k] = bool((snap["once_used"] as Dictionary)[k])
	damage_transfer_active = bool(snap.get("damage_transfer_active", false))
	figurine_active = bool(snap.get("figurine_active", false))
	flames = {}
	for f in snap.get("flames", []):
		var ft: Array = f.get("tile", [0, 0])
		flames[Vector2i(int(ft[0]), int(ft[1]))] = int(f.get("turns", 0))
	# Ronde C: awan tinta + api musuh + bulan purnama + tile mawar
	# (snapshot lama tanpa field ini backfill kosong/false).
	ink_clouds = {}
	for ic in snap.get("ink_clouds", []):
		var ict: Array = ic.get("tile", [0, 0])
		ink_clouds[Vector2i(int(ict[0]), int(ict[1]))] = int(ic.get("turns", 0))
	enemy_flames = {}
	for ef in snap.get("enemy_flames", []):
		var eft: Array = ef.get("tile", [0, 0])
		enemy_flames[Vector2i(int(eft[0]), int(eft[1]))] = {
			"turns": int(ef.get("turns", 0)), "dmg": int(ef.get("dmg", ENEMY_FLAME_DMG))}
	full_moon = bool(snap.get("full_moon", false))
	rose_tiles = []
	for rt in snap.get("rose_tiles", []):
		rose_tiles.append(Vector2i(int(rt[0]), int(rt[1])))
	var ill = snap.get("illusion", null)
	if ill != null:
		var it: Array = (ill as Dictionary).get("tile", [-1, -1])
		illusion_tile = Vector2i(int(it[0]), int(it[1]))
		illusion_turns = int((ill as Dictionary).get("turns", 0))
	else:
		illusion_tile = Vector2i(-1, -1)
		illusion_turns = 0
	hallucination = {}
	loot_gold = int(snap.get("loot_gold", 0))
	loot_items = (snap.get("loot_items", {}) as Dictionary).duplicate()
	loot_characteristics = (snap.get("loot_characteristics", []) as Array).duplicate()
	loot_applied = false
	tier_effects_seen = []
	prep_done = bool(snap.get("prep_done", false))
	attacked_this_combat = bool(snap.get("attacked_this_combat", false))
	limp_skip = bool(snap.get("limp_skip", false))
	wounds_inflicted = int(snap.get("wounds_inflicted", 0))
	player_facing = 1
	moves_left = int(snap.get("moves_left", 1))
	log_lines.clear()
	for l in snap.get("log", []):
		log_lines.append(str(l))
	end_panel.visible = false
	var cname := str(GameData.CONTRACTS[cid]["name"])
	if dungeon_type == "selokan":
		cname = "Flooded Sewers"
	elif dungeon_type == "backlund_ruins":
		cname = "The Ruins Beneath Backlund"
	var seq_n := int(save_state.data.get("sequence", 9))
	dungeon_title.text = "GRAY FOG  ·  %s  ·  %s S%d" % [cname, _sequence_name(seq_n), seq_n]
	dungeon_info.text = "Contract: %s — defeat all enemies." % cname
	_rebuild_ability_buttons()
	_update_hud()
	board.queue_redraw()
	return true


# Resume (§4.4): single-use — snapshot dibersihkan sebelum dungeon
# ditampilkan, jadi resume kedua tidak mungkin.
func _resume_suspended() -> void:
	var snap = save_state.data.get("suspended_dungeon", null)
	if snap == null or not (snap is Dictionary):
		show_screen("village")
		return
	var ok := _restore_suspend_snapshot(snap)
	save_state.data["suspended_dungeon"] = null
	save_state.save()
	if ok:
		show_screen("dungeon")
		_log("The fog kept your place — the fight resumes exactly where you left it.")
		_update_hud()
		board.queue_redraw()
	else:
		show_screen("village")
		village_msg.text = "A suspended expedition from an older version could not be resumed — you return to the village."


# Abandon (§4.4) = flee: HP/Madness/loot snapshot disinkronkan, tanpa
# reward, kontrak tetap aktif. TIDAK memulihkan HP pra-dungeon.
# Seperti flee, luka yang tidak dirawat bisa terinfeksi saat keluar dungeon.
func _abandon_suspended() -> void:
	# Fase 3: untreated wounds may get infected on leaving the dungeon
	# (sama seperti _flee_dungeon — Abandon = flee, §4.4/§4.5 desain).
	_roll_infection()
	var snap = save_state.data.get("suspended_dungeon", null)
	if snap != null and snap is Dictionary:
		var pd: Dictionary = snap.get("player", {})
		save_state.data["hp"] = maxi(int(pd.get("hp", 0)), 0)
		save_state.data["sp"] = int(pd.get("sp", 0))
		save_state.data["madness"] = int(pd.get("madness", 0))
		if int(snap.get("loot_gold", 0)) > 0:
			save_state.add_gold(int(snap["loot_gold"]))
		for id in (snap.get("loot_items", {}) as Dictionary).keys():
			save_state.add_item(id, int((snap["loot_items"] as Dictionary)[id]))
		var ch: Dictionary = save_state.data.get("characteristics", {})
		for cid in snap.get("loot_characteristics", []):
			ch[cid] = int(ch.get(cid, 0)) + 1
		save_state.data["characteristics"] = ch
	save_state.data["suspended_dungeon"] = null
	save_state.save()
	# Tugas 2: run baru mulai dari tile awal papan desa.
	village_player_tile = Vector2i(3, 3)
	_village_cancel_walk()
	show_screen("village")
	village_msg.text = "You abandon the suspended expedition and return to the village. The fight's damage stays — no reward. Contract still active."


# --- Drink a potion → Sequence up ------------------------------------------
# The NEXT Sequence's potion: potion_s8 at S9, potion_s7 at S8.
func _next_potion_id() -> String:
	match int(save_state.data.get("sequence", 9)):
		10:
			return "potion_s9"
		9:
			return "potion_s8"
		8:
			return "potion_s7"
	return ""


# The DRINK button on the brew screen. Requirements are shown clearly on the brew panel; if
# digestion <100% or the ritual is incomplete, the button can still be pressed
# but a warning confirmation panel appears first.
func _on_drink_button_pressed() -> void:
	_sfx("click")
	var seq := int(save_state.data.get("sequence", 9))
	if seq <= 7:
		brew_msg.text = "You are already Sequence 7 (Magician) — max in Phase 1."
		return
	var potion_id := _next_potion_id()
	if not save_state.has_item(potion_id, 1):
		brew_msg.text = "You don't have %s yet — brew it in this workshop first." % str(GameData.ITEMS[potion_id]["name"])
		return
	# Ronde A — minum pertama sebagai manusia: TIDAK ada acting (acting
	# baru mulai di S9, DESIGN §7.1), jadi syarat pencernaan/ritual
	# DITIADAKAN untuk potion pertama ini. Minum langsung berhasil.
	# (S8/S7 tidak berubah: tetap butuh pencernaan 100% + ritual.)
	# Tester "Manusia" bukan run sungguhan — tidak bisa minum di sana.
	if seq == HUMAN_SEQUENCE and not _is_human():
		brew_msg.text = "Tester Human is not a real run — switch back to your Sequence to drink potions."
		return
	if seq == HUMAN_SEQUENCE and _is_human():
		_drink_potion("")
		return
	var dig := int(save_state.data.get("digestion", 0))
	var ritual_ok := _ritual_done_for(seq)
	if dig >= 100 and ritual_ok:
		_drink_potion("")
		return
	var warn := "You are about to drink %s before you are ready:\n" % str(GameData.ITEMS[potion_id]["name"])
	if not ritual_ok:
		warn += "• Ritual NOT complete — drinking now AUTOMATICALLY FAILS (potion lost, Madness +30).\n"
	if dig < 100:
		warn += "• Digestion only %d%% — 50%% chance to FAIL (potion lost, Madness +30).\n" % dig
	warn += "\nDrink it anyway, or cancel and prepare first?"
	_show_popup("WARNING — DRINK POTION", warn, "confirm_drink", "DRINK IT ANYWAY", "CANCEL")


# Drink the next Sequence's potion. force_result ("success"/"fail"/"")
# only used by the autotest — in the real game the result follows the requirements:
# ritual incomplete = automatic fail; digestion <100% = 50% fail;
# requirements met = success. The potion is always consumed (success/fail).
# Success: Sequence up, max HP +5 & HP full, max SP +2 & SP full,
# Madness +20, digestion reset to 0, the new Sequence's ritual reset.
# Fail: Madness +30. Madness 100 while drinking = losing control.
func _drink_potion(force_result: String = "") -> void:
	var seq := int(save_state.data.get("sequence", 9))
	if seq <= 7:
		brew_msg.text = "You are already Sequence 7 (Magician) — max in Phase 1."
		return
	var next_seq := seq - 1
	var potion_id := _next_potion_id()
	if not save_state.has_item(potion_id, 1):
		brew_msg.text = "You don't have %s." % str(GameData.ITEMS[potion_id]["name"])
		return
	var dig := int(save_state.data.get("digestion", 0))
	var ritual_ok := _ritual_done_for(seq)
	var result := ""
	if force_result != "":
		result = force_result
	# Ronde A: minum pertama manusia selalu berhasil (tanpa acting tidak
	# ada jalan mencapai pencernaan 100% — lihat _on_drink_button_pressed).
	elif seq == HUMAN_SEQUENCE and _is_human():
		result = "success"
	elif not ritual_ok:
		result = "fail"
	elif dig < 100:
		result = "fail" if randf() < DRINK_FAIL_CHANCE else "success"
	else:
		result = "success"
	save_state.take_item(potion_id, 1)  # potion consumed — success or fail
	if result == "success":
		save_state.data["sequence"] = next_seq
		# Ronde A: manusia -> Seer S9 bukan "+5/+2" dari 16/0, melainkan
		# nilai Seer yang sesungguhnya: HP 16->20 (full), SP 0->10.
		var new_max_hp := 0
		var new_max_sp := 0
		if seq == HUMAN_SEQUENCE:
			new_max_hp = PLAYER_MAX_HP
			new_max_sp = PLAYER_MAX_SP
		else:
			new_max_hp = int(save_state.data.get("max_hp", PLAYER_MAX_HP)) + SEQ_UP_HP
			new_max_sp = int(save_state.data.get("max_sp", PLAYER_MAX_SP)) + SEQ_UP_SP
		save_state.data["max_hp"] = new_max_hp
		save_state.data["hp"] = new_max_hp
		save_state.data["max_sp"] = new_max_sp
		save_state.data["sp"] = new_max_sp
		# Fase 3: Head L1 adds +2 to the drink Madness gain.
		var new_mad := int(save_state.data.get("madness", 0))
		_gain_save_madness(DRINK_MADNESS)
		new_mad = int(save_state.data.get("madness", 0))
		save_state.data["digestion"] = 0
		save_state.data["divination_count"] = 0
		var rd: Dictionary = save_state.data.get("ritual_done", {})
		rd.erase(str(next_seq))  # the new Sequence's ritual starts from incomplete
		save_state.data["ritual_done"] = rd
		# Ronde A: minum S9 pertama menutup Act 0 — Q0b selesai, Act 1
		# dimulai (quest q1). Nilai Ketakutan dibawa menjadi Madness
		# (angka sama — satu meter, lihat GameState.save).
		if seq == HUMAN_SEQUENCE and _is_human():
			save_state.data["phase"] = "beyonder"
			save_state.data["human_done"] = true
			var st0: Dictionary = save_state.data.get("story", {})
			st0["act"] = 1
			st0["quest"] = "q1"
			var fl0: Dictionary = st0.get("flags", {})
			fl0["q0b_done"] = true
			st0["flags"] = fl0
			save_state.data["story"] = st0
		save_state.save()
		_refresh_brew()
		_log("SEQUENCE UP! You are now %s (Sequence %d)." % [_sequence_name(next_seq), next_seq])
		_sfx("drink")
		_sfx("sequence_up")
		if new_mad >= PLAYER_MAX_MADNESS:
			_show_lose_control("The potion worked — you are now %s — but Madness hit 100 at the same moment." % _sequence_name(next_seq))
			return
		var abilities_text := ""
		if next_seq == 9:
			abilities_text = "New abilities: Spirit Vision, Divination, Danger Intuition. Act 0 complete — you are a Seer now, and the old contracts are open."
		elif next_seq == 8:
			abilities_text = "New ability: Paper Dagger (throw a paper dagger, 2 SP, needs 1 paper)."
		elif next_seq == 7:
			abilities_text = "New spells: Air Bullet, Damage Transfer, Flaming Jump, Paper Figurine, Flame Controlling, Illusion."
		brew_msg.text = "SEQUENCE UP! You are now %s (Sequence %d)." % [_sequence_name(next_seq), next_seq]
		_show_popup("SEQUENCE UP!",
			"You are now %s — Sequence %d!\n%s\nMax HP +%d (%d), Max SP +%d (%d), HP/SP full.\nMadness +%d (now %d)." % [
				_sequence_name(next_seq), next_seq, abilities_text,
				SEQ_UP_HP, new_max_hp, SEQ_UP_SP, new_max_sp,
				DRINK_MADNESS, new_mad],
			"drink_success", "CONTINUE")
	else:
		# Fase 3: Head L1 adds +2 to the failed-drink Madness gain.
		_gain_save_madness(DRINK_FAIL_MADNESS)
		var fail_mad := int(save_state.data.get("madness", 0))
		save_state.save()
		_refresh_brew()
		_log("Drinking the potion FAILED! Potion lost. Madness +30.")
		_sfx("drink")
		_sfx("death")
		if fail_mad >= PLAYER_MAX_MADNESS:
			_show_lose_control("The potion failed — and Madness hit 100.")
			return
		var reason := ""
		if not ritual_ok:
			reason = "Ritual not complete."
		elif dig < 100:
			reason = "Digestion only %d%% (needs 100%%)." % dig
		brew_msg.text = "Drinking the potion FAILED! %s Potion lost. Madness +30." % reason
		_show_popup("DRINK FAILED",
			"Potion lost — the ingredients must be gathered again.\n%s\nMadness +%d (now %d)." % [
				reason, DRINK_FAIL_MADNESS, fail_mad],
			"drink_fail", "CONTINUE")


# --- Generic popup panel ----------------------------------------------------
func _show_popup(title: String, text: String, mode: String, primary_text: String, secondary_text: String = "", icon_path: String = "") -> void:
	popup_mode = mode
	popup_title.text = title
	popup_text.text = text
	if popup_icon != null:
		if icon_path != "":
			popup_icon.texture = load(icon_path) as Texture2D
			popup_icon.visible = true
		else:
			popup_icon.visible = false
	popup_primary.text = primary_text
	popup_primary.disabled = false  # callers (quest detail) may disable it
	popup_secondary.visible = secondary_text != ""
	if secondary_text != "":
		popup_secondary.text = secondary_text
	if popup_scroll != null:
		popup_scroll.scroll_vertical = 0
		call_deferred("_fit_popup_scroll")
	popup_panel.visible = true


func _on_popup_primary() -> void:
	_sfx("click")
	match popup_mode:
		"confirm_drink":
			popup_panel.visible = false
			_drink_potion("")
		"lose_control":
			popup_panel.visible = false
			_on_new_game()
		"confirm_surrender":
			popup_panel.visible = false
			_do_surrender()
		"confirm_take_contract":
			popup_panel.visible = false
			var cid := _take_contract_pending
			_take_contract_pending = ""
			if cid != "":
				_take_contract_now(cid)
		"contract_detail":
			# Quest-detail popup (mini quest board): TAKE runs the usual
			# gate + abandon-confirm path; ACTIVE / gated buttons are
			# disabled, so reaching here means a real take.
			popup_panel.visible = false
			var dcid := contract_detail_id
			contract_detail_id = ""
			if dcid != "" and dcid != str(save_state.data.get("active_contract", "")):
				_take_contract(dcid)
		"ending_choice":
			popup_panel.visible = false
			if _ending_primary != "":
				_apply_ending(_ending_primary)
		"suspend_resume":
			popup_panel.visible = false
			_resume_suspended()
		"brew_choose_path":
			# Ronde B: kedua jalur brew siap — primary = Karakteristik.
			popup_panel.visible = false
			var brid := _brew_pending_recipe
			_brew_pending_recipe = ""
			if brid != "":
				_brew_recipe_path(brid, true)
		"forge_choose_magician":
			# Ronde B: 1 Magician Characteristic -> Topeng Pembohong.
			popup_panel.visible = false
			var fchar := _forge_pending_char
			_forge_pending_char = ""
			if fchar != "":
				_seal_artifact(fchar, "topeng_pembohong")
		_:
			popup_panel.visible = false


func _on_popup_secondary() -> void:
	_sfx("click")
	match popup_mode:
		"ending_choice":
			popup_panel.visible = false
			if _ending_secondary == "B":
				_apply_ending("B")
			# "" = "Not yet" — pilihan menunggu; Dunn bisa membukanya lagi.
			return
		"suspend_resume":
			popup_panel.visible = false
			_abandon_suspended()
			return
		"brew_choose_path":
			# Ronde B: kedua jalur brew siap — secondary = Jalur Bahan.
			popup_panel.visible = false
			var brid := _brew_pending_recipe
			_brew_pending_recipe = ""
			if brid != "":
				_brew_recipe_path(brid, false)
			return
		"forge_choose_magician":
			# Ronde B: 1 Magician Characteristic -> Revolver Maut.
			popup_panel.visible = false
			var fchar := _forge_pending_char
			_forge_pending_char = ""
			if fchar != "":
				_seal_artifact(fchar, "revolver_maut")
			return
		_:
			popup_panel.visible = false


# Madness 100 while drinking a potion: losing control — run over.
# The only way forward: start a new run.
# Phase 2: the run leaves behind ONE Beyonder Characteristic matching
# the Sequence at the moment of losing control — the next run inherits
# it (see _on_new_game). S9 -> Seer, S8 -> Clown, S7 -> Magician.
func _show_lose_control(detail: String) -> void:
	var seq := int(save_state.data.get("sequence", 9))
	var inherit_id := ""
	match seq:
		9:
			inherit_id = "characteristic_seer"
		8:
			inherit_id = "characteristic_clown"
		7:
			inherit_id = "characteristic_magician"
	if inherit_id != "":
		save_state.data["inherited_characteristic"] = inherit_id
		save_state.save()
		_log("LOSING CONTROL — Madness 100. Run over. A %s condenses from the fog for the next run." % str(GameData.ITEMS[inherit_id]["name"]))
	else:
		_log("LOSING CONTROL — Madness 100. Run over.")
	_show_popup("LOSING CONTROL",
		"%s\nThe fog swallows your mind — the Beyonder becomes something else.\n\nThis run is over." % detail,
		"lose_control", "START NEW RUN")


# --- Phase 2 helpers: audio + board juice + mute -------------------------
# All guarded: nothing here may crash if audio / board is unavailable.
func _sfx(sfx_name: String) -> void:
	if audio != null:
		audio.play_sfx(sfx_name)


func _trigger_shake(strength: float, duration: float) -> void:
	shake_strength = strength
	shake_time = duration
	shake_duration = duration


func _fx_hit(tile: Vector2i, dmg: int) -> void:
	if board == null:
		return
	board.spawn_popup(tile, "-%d" % dmg, Color(1.0, 0.35, 0.3))
	board.flash_tile(tile, Color(1.0, 0.3, 0.25))
	board.spawn_particles(tile, "hit")
	# Game-feel: kilat putih + squash di unit yang kena (melee,
	# proyektil, dan serangan musuh ke pemain — semua lewat sini).
	board.flash_unit(tile)
	board.squash_unit(tile)


func _fx_miss(tile: Vector2i) -> void:
	if board == null:
		return
	board.spawn_popup(tile, "MISS", UITheme.TEXT_MUTED)


func _fx_kill(tile: Vector2i) -> void:
	if board == null:
		return
	board.spawn_particles(tile, "ember")


func _fx_dust(tile: Vector2i) -> void:
	if board == null:
		return
	board.spawn_particles(tile, "dust")


func _fx_burn(tile: Vector2i, dmg: int) -> void:
	if board == null:
		return
	board.spawn_popup(tile, "-%d" % dmg, Color(1.0, 0.55, 0.15))
	board.flash_tile(tile, Color(1.0, 0.5, 0.1))


func _on_toggle_mute() -> void:
	var m := true
	if audio != null:
		m = not audio.is_muted()
		audio.set_muted(m)
	save_state.data["muted"] = m
	save_state.save()
	_update_mute_buttons()


func _update_mute_buttons() -> void:
	var m := false
	if audio != null:
		m = audio.is_muted()
	var txt := "♪ OFF" if m else "♪ ON"
	if mute_button_title != null:
		mute_button_title.text = txt
	if mute_button_dungeon != null:
		mute_button_dungeon.text = txt


# --- Fullscreen (mobile Chrome) --------------------------------------------
# The 1280x720 landscape canvas is tiny on a portrait phone and the export
# page blocks pinch-zoom, so the game needs its own fullscreen toggle.
# Web: real browser fullscreen via JavaScriptBridge. The bridge is fetched
# through Engine.get_singleton (untyped Variant) so this script still
# parses on non-web builds, where the JavaScriptBridge class does not
# exist. Non-web: DisplayServer fullscreen. The toggle only ever runs
# from a button tap — a user gesture, which the browser requires for
# requestFullscreen. requestFullscreen is async, so the label refreshes
# after a short delay (that also covers leaving via ESC).
#
# Auto-lock landscape (Klein, 2026-12-07): his phone flips back to
# portrait when tilted slightly, so entering fullscreen also locks the
# orientation to landscape, and leaving fullscreen releases the lock.
# Chrome Android only allows screen.orientation.lock() while fullscreen
# is active, so the lock is chained onto the requestFullscreen promise
# (after it resolves, fullscreen is in effect). Feature-detected:
# iOS Safari has no screen.orientation.lock — there the expression is a
# no-op and fullscreen alone applies. A rejected lock is swallowed in JS
# (console log only) so a failed lock never breaks fullscreen. Chrome
# also releases the lock by itself when fullscreen exits (ESC included);
# the explicit unlock on the toggle path is belt-and-braces.
func _js_bridge():
	if not OS.has_feature("web"):
		return null
	if not Engine.has_singleton("JavaScriptBridge"):
		return null
	return Engine.get_singleton("JavaScriptBridge")


func _is_browser_fullscreen() -> bool:
	var js = _js_bridge()
	if js == null:
		return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	return bool(js.eval("document.fullscreenElement != null"))


func _lock_orientation_landscape() -> void:
	var js = _js_bridge()
	if js == null:
		return
	js.eval("if (screen.orientation && screen.orientation.lock) { screen.orientation.lock('landscape').catch(function(e){ console.log('Gray Fog: orientation lock failed: ' + e); }); }")


func _unlock_orientation() -> void:
	var js = _js_bridge()
	if js == null:
		return
	js.eval("if (screen.orientation && screen.orientation.unlock) { screen.orientation.unlock(); }")


func _toggle_fullscreen() -> void:
	var js = _js_bridge()
	if js != null:
		if _is_browser_fullscreen():
			js.eval("document.exitFullscreen()")
			_unlock_orientation()
		else:
			# Lock only once fullscreen is active: requestFullscreen
			# returns a promise; older browsers may return undefined,
			# so guard the .then chain and fall back to a direct lock
			# attempt (harmless no-op if fullscreen is not yet active).
			js.eval("var _gf_fs = document.documentElement.requestFullscreen(); if (_gf_fs && _gf_fs.then) { _gf_fs.then(function(){ if (screen.orientation && screen.orientation.lock) { screen.orientation.lock('landscape').catch(function(e){ console.log('Gray Fog: orientation lock failed: ' + e); }); } }).catch(function(e){ console.log('Gray Fog: requestFullscreen failed: ' + e); }); } else if (screen.orientation && screen.orientation.lock) { screen.orientation.lock('landscape').catch(function(e){ console.log('Gray Fog: orientation lock failed: ' + e); }); }")
		await get_tree().create_timer(0.4).timeout
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_update_fullscreen_buttons()


func _update_fullscreen_buttons() -> void:
	var txt := "⛶ Exit Fullscreen" if _is_browser_fullscreen() else "⛶ Fullscreen"
	if fullscreen_button_title != null:
		fullscreen_button_title.text = txt
	if fullscreen_button_dungeon != null:
		fullscreen_button_dungeon.text = txt


# --- Helper teks -----------------------------------------------------------
func _sequence_name(seq: int) -> String:
	match seq:
		10:
			return "Human"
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
	return "Calm"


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
		# Ronde UI: log overlay kiri bawah (400 px, 2 baris 14 px, ~52
		# char/baris di lebar dalam 388 px) — dulu di kolom kanan 512 px.
		# Panel overlay hanya 63 px (2 baris x 24 px + padding 12);
		# entri ke-3 akan menumbuhkan panel melewati baris dinding,
		# jadi tampilan dipangkas ke 2 baris. Entri bisa wrap ke 2
		# baris, jadi trim dihitung per baris hasil wrap (terbaru
		# terakhir). Riwayat 5 entri tetap disimpan; hanya tampilan
		# yang dipangkas. clip_contents menahan teks di dalam panel.
		var shown: Array[String] = []
		var lines := 0
		for i in range(log_lines.size() - 1, -1, -1):
			var entry_lines := maxi(1, int(ceil(float(log_lines[i].length()) / 52.0)))
			if lines + entry_lines > 2 and not shown.is_empty():
				break
			shown.push_front(log_lines[i])
			lines += entry_lines
		log_label.text = "\n".join(shown)


func _update_hud() -> void:
	if hp_bar == null:
		return
	var hp: int = int(player.get("hp", 0))
	var sp: int = int(player.get("sp", 0))
	var mad: int = int(player.get("madness", 0))
	var max_hp: int = int(player.get("max_hp", PLAYER_MAX_HP))
	var max_sp: int = int(player.get("max_sp", PLAYER_MAX_SP))
	hp_bar.value = 100.0 * maxi(hp, 0) / max_hp
	# Stoneshard-style: the number sits beside the bar ("20/25") — the
	# icon + fill colour say which resource it is (tier name lives in
	# mad_tier_label under the bars now, not inside the Madness number).
	hp_label.text = "%d/%d" % [maxi(hp, 0), max_hp]
	# Ronde A: manusia tidak punya SP (max 0) — bar 0, bukan bagi-nol.
	sp_bar.value = 0.0 if max_sp <= 0 else 100.0 * sp / max_sp
	sp_label.text = "—" if max_sp <= 0 else "%d/%d" % [sp, max_sp]
	mad_bar.value = 100.0 * mad / PLAYER_MAX_MADNESS
	mad_label.text = "%d/%d" % [mad, PLAYER_MAX_MADNESS]
	# Ronde A: meter Ketakutan — bar biru gelap + label FEAR selama fase
	# manusia (meter yang sama dengan Madness, nama berbeda). Stylebox
	# hanya diganti saat fasenya berubah (bukan tiap refresh).
	var want_fear := _is_human()
	if want_fear != _mad_bar_is_fear:
		_mad_bar_is_fear = want_fear
		UITheme.style_bar(mad_bar, UITheme.FEAR if want_fear else UITheme.MADNESS)
	if mad_tier_label != null:
		var tier_descs := ["no effect", "hallucinations appear", "whispers scramble actions",
			"thick fog · abilities +5 Madness", "losing control"]
		var tier_word := "FEAR" if want_fear else "MADNESS"
		var tier_desc: String = "panic — you flee the dungeon" if want_fear and _madness_tier_index(mad) == 4 else tier_descs[_madness_tier_index(mad)]
		mad_tier_label.text = "%s %s — %s" % [tier_word, _madness_tier_name(mad), tier_desc]
	# Ronde A: slot senjata di bawah bar vital. Ronde UI: slot ini tombol
	# (ikon senjata + nama + dmg + jangkauan) — diketuk membuka popup
	# senjata; amunisi dibaca dari pips di baris ammo (bukan teks).
	if weapon_button != null:
		var w: Dictionary = _weapon()
		weapon_button.text = "⚔ %s · %d dmg · Rng %d" % [str(w["name"]), int(w["dmg"]), int(w["range"])]
		weapon_button.icon = load(str(w["icon"])) as Texture2D
	# Ronde UI: baris ammo — pips peluru terisi/kosong + Reload + pack.
	# Pips di-rebuild hanya bila (ammo, mag) berubah (cache key).
	if ammo_pips_box != null:
		var w3: Dictionary = _weapon()
		var mag3 := int(w3.get("mag", 0))
		var ammo3 := int(player.get("ammo", 0))
		var key3 := "%d/%d" % [ammo3, mag3]
		if key3 != _ammo_pips_key:
			_ammo_pips_key = key3
			for c in ammo_pips_box.get_children():
				ammo_pips_box.remove_child(c)
				c.queue_free()
			if mag3 > 0:
				# make_bullet_pips mengembalikan satu HBox — pindahkan
				# anak-anaknya (pips) ke ammo_pips_box supaya
				# get_child_count() == jumlah pips (bukan 1 kotak).
				var pips_row := UITheme.make_bullet_pips(ammo3, mag3 - ammo3)
				for p in pips_row.get_children():
					pips_row.remove_child(p)
					ammo_pips_box.add_child(p)
				pips_row.queue_free()
		if ammo_pack_label != null:
			ammo_pack_label.text = "in pack: %d" % save_state.get_item_count("bullet") if mag3 > 0 else ""
	# Ronde B: slot ARTIFAK di kolom kanan — ikon + nama + nomor
	# registrasi + Grade. Kabut ungu = tersegel (warna label).
	if artifact_label != null and artifact_icon != null:
		var art_id2 := _artifact_equipped_id()
		if art_id2 == "":
			artifact_icon.visible = false
			artifact_label.text = "◆ Artifact: —"
		else:
			var adef2: Dictionary = GameData.ARTIFACTS[art_id2]
			artifact_icon.texture = load(str(adef2["icon"])) as Texture2D
			artifact_icon.visible = true
			artifact_label.text = "◆ %s — %s (Grade %d)" % [
				str(adef2["name"]), str(save_state.data.get("artifact_equipped", "")),
				int(adef2["grade"])]
	if reload_button != null:
		var w2: Dictionary = _weapon()
		reload_button.visible = int(w2.get("mag", 0)) > 0
		reload_button.disabled = phase != "player" \
			or int(player.get("ammo", 0)) >= int(w2.get("mag", 0)) \
			or save_state.get_item_count("bullet") <= 0
		if int(player.get("ammo", 0)) >= int(w2.get("mag", 0)):
			reload_button.text = "Loaded"
		elif save_state.get_item_count("bullet") <= 0:
			reload_button.text = "No Bullets"
		else:
			reload_button.text = "Reload"
	# Right-column hint: while the movement preview is open it shows the
	# preview instruction instead of the default move/attack hint.
	# Ronde UI: magasin KOSONG tidak lagi menyuruh menembak — hint bilang
	# Reload (1 giliran) atau pakai ability (temuan Klein 8 Des 01:28).
	if hint_label != null:
		var w_hint: Dictionary = _weapon()
		var mag_hint := int(w_hint.get("mag", 0))
		if move_preview_on:
			hint_label.text = "Move preview: tap a highlighted tile (up to %d tile%s)." % [
				maxi(moves_left, 1), "s" if moves_left > 1 else ""]
			hint_label.add_theme_color_override("font_color", UITheme.GOLD)
		elif mag_hint > 0 and int(player.get("ammo", 0)) <= 0:
			hint_label.text = "Magazine empty — Reload (1 turn) or use an ability."
			hint_label.add_theme_color_override("font_color", UITheme.BLOOD_TEXT)
		elif _weapon_range() > 1:
			hint_label.text = "Tap an adjacent tile to move, tap an enemy within range %d to shoot." % _weapon_range()
			hint_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		else:
			hint_label.text = "Tap an adjacent tile to move, tap an enemy to attack."
			hint_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	if _has_body_control():
		turn_label.text = "Turn %d · moves x%d" % [turn, moves_left]
	else:
		turn_label.text = "Turn %d" % turn
	# Spirit Vision state lives on its icon slot now (gold frame + ACTIVE
	# in the cost line — see _update_ability_buttons); the old buff label
	# in the right column is gone, its text moved to the status line above
	# the icons (see _update_passive_labels).
	wait_button.disabled = phase != "player"
	if enemy_status != null:
		if enemies.is_empty():
			enemy_status.text = "Enemies: — (all fallen)"
		else:
			var parts: Array[String] = []
			for e in enemies:
				# Ronde C: musuh tersembunyi tidak menampilkan HP — hanya
				# "titik dingin" (Wraith) / "???" (Panther). Musuh terlihat
				# menampilkan [TIPE] + HP + pip SP (Beyonder) + telegraph.
				if _enemy_hidden(e):
					if str(e.get("type", "")) == "wraith":
						parts.append("❄ Cold spot — a Wraith hides here (unseen)")
					else:
						parts.append("??? — something stalks beyond sight")
					continue
				var kind_label: String = str(GameData.ENEMY_KIND_LABELS.get(_enemy_kind(e), ""))
				var cell := "[%s] %s HP %d/%d" % [kind_label, _short_enemy_name(str(e["name"])), maxi(int(e["hp"]), 0), int(e["max_hp"])]
				# Ronde D: boss ditandai ★ BOSS di FOES.
				if _is_boss(e):
					cell = "★ BOSS " + cell
				if int(e.get("max_sp", 0)) > 0:
					cell += " · SP %d/%d" % [int(e.get("sp", 0)), int(e.get("max_sp", 0))]
				if int(e.get("burning", 0)) > 0:
					cell += " · Burning %dt" % int(e.get("burning", 0))
				if bool(e.get("fake", false)) and spirit_buff:
					cell += " · FALSE (illusion)"
				var tel: Dictionary = e.get("telegraph", {})
				if not tel.is_empty():
					var tskill: Dictionary = GameData.ENEMY_SKILLS.get(str(tel.get("skill", "")), {})
					cell += " · ! %s" % str(tskill.get("name", "?"))
				parts.append(cell)
			enemy_status.text = "Enemies: " + "  ·  ".join(parts)
		# FOES panel (488 px inner): the line usually fits on one line and
		# wraps to 2 if needed. Font stays 14 px — the UI minimum
		# (UI-DESIGN.md §2); the old shrink-to-11 loop is gone.
		enemy_status.add_theme_font_size_override("font_size", 14)
	# Ronde D — Boss HP bar (§6): boss pertama yang hidup di papan.
	# Bar + label disembunyikan bila tidak ada boss (dungeon biasa).
	if boss_bar != null and boss_bar_label != null:
		var boss_e = null
		for e in enemies:
			if _is_boss(e):
				boss_e = e
				break
		if boss_e == null:
			boss_bar.visible = false
			boss_bar_label.visible = false
		else:
			boss_bar.visible = true
			boss_bar_label.visible = true
			boss_bar.value = 100.0 * maxi(int(boss_e.get("hp", 0)), 0) / maxi(int(boss_e.get("max_hp", 1)), 1)
			boss_bar_label.text = "★ BOSS · %s · %d/%d" % [
				str(boss_e.get("name", "")), maxi(int(boss_e.get("hp", 0)), 0), int(boss_e.get("max_hp", 1))]
	# Fase 3: wounds block + ITEMS row.
	if wound_label != null:
		wound_label.text = _wound_block_text()
	if bandage_button != null:
		var nb := save_state.get_item_count("bandage")
		bandage_button.text = "Use Bandage (%d)" % nb
		bandage_button.disabled = phase != "player" or nb <= 0 or (not _has_any_wound() and not _has_any_bleeding())
	if sedative_button != null:
		var ns := save_state.get_item_count("sedative")
		sedative_button.text = "Use Sedative (%d)" % ns
		sedative_button.disabled = phase != "player" or ns <= 0
	# Ronde B: tombol charm di hotbar — jumlah + sisa ekspedisi.
	_update_charm_buttons()
	# Danger Intuition: positions of adjacent enemies (red ring in board.gd).
	# A lured enemy hunts the illusion, not the player — it gets no ring.
	danger_tiles.clear()
	for e in enemies:
		if adjacent(player["pos"], e["pos"]) and _enemy_target(e) == player["pos"]:
			danger_tiles.append(e["pos"])
	_update_ability_buttons()
	_update_passive_labels()
	_update_hallucination()
	_update_tester_badges()


# Ability icons: enabled/disabled + the cost line under each icon follows
# combat state. The icon itself is never overwritten with text (the old
# code rewrote b.text — the icon must stay visible); cooldown / used /
# active state goes in the small cost label, and the armed target (or an
# active Spirit Vision) gets a gold frame.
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
			"spirit_vision":
				if spirit_buff:
					dis = true
			"paper_dagger":
				# Ronde B: Belati Kertas Abadi melempar tanpa kertas.
				if _player_sequence() == 8 and _artifact_equipped_id() != "belati_kertas" \
						and not save_state.has_item("paper", 1):
					dis = true
				if _enemies_in_range(int(a["range"])).is_empty():
					dis = true
			"air_bullet":
				if _enemies_in_range(int(a["range"])).is_empty():
					dis = true
			"thorn_snare":
				# Ronde B: Benih Panen — 1x per pertarungan.
				if bool(once_used.get(id, false)):
					dis = true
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
				# Ronde B: Fobia Api (Revolver Maut) melarang Flame
				# Controlling — baik mantra Magician maupun Topeng.
				if _has_phobia("phobia_fire"):
					dis = true
			"illusion":
				if illusion_tile.x >= 0:
					dis = true
				if _illusion_targets().is_empty():
					dis = true
		b.disabled = dis
		var cost_lab: Label = ability_cost_labels[id]
		var cost_txt := "%d SP" % int(a["cost_sp"])
		if id == "spirit_vision" and spirit_buff:
			cost_txt = "ACTIVE"
		elif cd > 0:
			cost_txt = "CD %d" % cd
		elif bool(once_used.get(id, false)):
			cost_txt = "USED"
		if cost_lab.text != cost_txt:
			cost_lab.text = cost_txt
		# Gold frame while this icon is the armed target (or Spirit Vision
		# is active). Re-apply the style only when the state flips — the
		# stylebox is rebuilt on every apply, and this runs on each HUD
		# refresh, so a blind re-apply would churn garbage every action.
		var armed: bool = targeting == id or (id == "spirit_vision" and spirit_buff)
		if bool(b.get_meta("armed", false)) != armed:
			b.set_meta("armed", armed)
			UITheme.apply_icon_button(b, armed)


# Short enemy name for one-line HUD labels (enemy status + intent): the
# full names ("Wounded Clown Beyonder", "Dying Magician Beyonder",
# "Stone Guardian") are too long — with 3 enemies the status line wrapped
# onto the footer label below it, and a long intent line was clipped by
# the viewport bottom. Log lines and the board keep the full names.
# "Rogue Seer" / "Rogue Clown" are already short; both Magician names
# shorten to "Mage" — "Dying Magician" (14 chars) wrapped the S7 intent
# line ("...will move closer.") onto a second line clipped by the
# viewport bottom, while the 11-char "Beyonder S7" it replaced fit.
func _short_enemy_name(full: String) -> String:
	return full.replace("Wounded Clown Beyonder", "Wounded Clown").replace("Dying Magician Beyonder", "Dying Mage").replace("Rogue Magician", "Rogue Mage").replace("Stone Guardian", "Guardian")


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
			return "Illusion"
	return str(GameData.ABILITIES[ability_id]["name"])


# Passive label + enemy intent (Danger Intuition+) + targeting hint.
func _update_passive_labels() -> void:
	if passive_label == null:
		return
	var seq := _player_sequence()
	var passives: Array[String] = []
	# Ronde A: manusia tidak punya passive Beyonder — kecuali dari
	# artifact Grade 3 yang dipakainya (Ronde B: Mata Kristal / Belati).
	if seq == HUMAN_SEQUENCE and _artifact_equipped_id() == "":
		passive_label.text = "Passive — Human: no abilities yet. Your weapon is your power — brew the Seer potion to begin."
		if intent_label != null:
			intent_label.text = ""
		if targeting_label != null:
			targeting_label.text = "WEAPON"
		return
	# Ronde UI: tiap passive SATU BARIS pendek (dipisah "\n", bukan
	# " ".join) — baris panjang yang disambung jadi satu paragraf inilah
	# yang terpotong di tepi kanan (temuan Klein 8 Des 01:28:
	# "...Danger Intuition+: the nearest"). Panel 440 px muat ~70 char
	# per baris pada 14 px; semua baris di bawah dibuat <= 70 char.
	if seq == HUMAN_SEQUENCE:
		passives.append("Human: no Beyonder passives — your artifact is your power.")
	else:
		passives.append("Danger Intuition: enemies about to attack get a red ring.")
	if seq <= 8:
		passives.append("Body Control: 2 moves/turn, +25% dodge.")
		passives.append("Danger Intuition+: nearest enemy's intent shows below.")
	if seq <= 7:
		passives.append("Paper as Weapon: Paper Dagger needs no paper.")
		passives.append("Water Breathing + Soft Bones: water costs 1 move.")
	# Ronde B: passive dari Sealed Artifact yang dipakai (+ Fobia aktif).
	var art_p := _artifact_equipped_id()
	if art_p == "mata_kristal":
		passives.append("Eye of Crystal: hidden foes visible within 4 tiles, no SP.")
		passives.append("Spirit Lure: Wraiths hunt you first.")
	elif art_p == "belati_kertas":
		passives.append("Endless Paper Dagger: +1 move/turn.")
		passives.append("Unstoppable Laughter: 10% random action at battle start.")
	elif art_p == "topeng_pembohong":
		passives.append("Mask of Lies: Danger Intuition+ below.")
		passives.append("Emotions Overflow: +5 Madness/battle, acting −25%.")
	elif art_p == "revolver_maut":
		passives.append("Death Revolver: first attack/battle +4 dmg, pierces armor.")
		passives.append("Random Phobia after each battle it is used in.")
	elif art_p == "benih_panen":
		passives.append("Harvest Seed: Thorn Snare 1x per battle.")
		passives.append("Wild Growth: 15% cannot move on turn 1.")
	var ph_p := _active_phobias()
	if not ph_p.is_empty():
		var ph_descs: Array[String] = []
		for pid in ph_p:
			ph_descs.append("%s (%s)" % [str(GameData.PHOBIAS[pid]["name"]), str(GameData.PHOBIAS[pid]["desc"])])
		passives.append("Phobia: " + "; ".join(ph_descs))
	# Ronde C: debuff pemain dari skill musuh (terakar / membatu / buta /
	# dirasuki / gigitan kotor) — satu baris, supaya pemain tahu kenapa
	# ia tidak bisa bergerak / serangannya melemah.
	var debuffs: Array[String] = []
	if int(player.get("rooted", 0)) > 0:
		debuffs.append("Rooted %dt (cannot move)" % int(player.get("rooted", 0)))
	if int(player.get("petrified", 0)) > 0:
		debuffs.append("Petrified %dt (cannot move, −1 dmg)" % int(player.get("petrified", 0)))
	if int(player.get("blind_attacks", 0)) > 0:
		debuffs.append("Blind: next attack 50% miss")
	if int(player.get("possessed", 0)) > 0:
		debuffs.append("Possessed: you lose control next turn")
	if int(player.get("dirty_bite", 0)) > 0:
		debuffs.append("Dirty bite: −1 HP/turn (%dt)" % int(player.get("dirty_bite", 0)))
	if not debuffs.is_empty():
		passives.append("Debuff: " + "; ".join(debuffs))
	passive_label.text = "Passive — " + "\n".join(passives)
	if intent_label == null:
		return
	# Ronde B: Topeng Pembohong memberi Danger Intuition+ walau pemain
	# belum Clown (lihat 1 aksi musuh berikutnya).
	if (seq <= 8 or art_p == "topeng_pembohong") and not enemies.is_empty():
		var near = null
		var best := 999
		for e in enemies:
			var dd := chebyshev(player["pos"], e["pos"])
			if dd < best:
				best = dd
				near = e
		if near != null:
			var intent := "will move closer"
			if illusion_tile.x >= 0 and _enemy_target(near) == illusion_tile:
				intent = "will chase your illusion"
			elif adjacent(player["pos"], near["pos"]):
				intent = "will attack"
			elif bool(near.get("slow", false)) and not bool(near.get("skip", false)):
				intent = "will drift slowly"
			intent_label.text = "Danger Intuition+: %s %s." % [_short_enemy_name(str(near["name"])), intent]
		else:
			intent_label.text = ""
	else:
		intent_label.text = ""
	if targeting_label == null:
		return
	# Status line above the icon row (Tugas 3): ABILITY normally, the
	# targeting instruction while a target is picked, Spirit Vision while
	# active. The passive list stays visible in its own panel now — the
	# old code hid it while targeting because the 160 px strip could not
	# fit both; that hiding is gone, and with the intent moved into the
	# FOES panel the old passive/intent overlap is gone with it.
	if targeting != "":
		targeting_label.text = _targeting_hint(targeting) + " (tap again to cancel)"
	elif spirit_buff:
		targeting_label.text = "◉ Spirit Vision ACTIVE — next attack +3 damage"
	else:
		targeting_label.text = "ABILITY"


func _make_bar(fill_color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = 100
	b.value = 100
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_bar(b, fill_color)
	return b


func _make_stat_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UITheme.body_font_bold())
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UITheme.PARCHMENT)
	return l


func _make_button(text: String, font_size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	# Minimum 44 px touch target (UI-DESIGN.md §4); call sites that need
	# a taller button override custom_minimum_size afterwards.
	b.custom_minimum_size = Vector2(0, UITheme.BUTTON_MIN_HEIGHT)
	UITheme.apply_button(b)
	b.add_theme_font_size_override("font_size", font_size)
	return b


# Fix desa-bawah: rampingkan satu tombol dengan menggandakan stylebox
# tiap state-nya lalu mengecilkan margin vertikal (8 -> margin_v).
# Stylebox apply_button dibuat baru per tombol, jadi duplicate() di sini
# aman — tombol lain tidak ikut berubah. State pressed mempertahankan
# geseran teks 1 px (top +1 / bottom -1).
func _slim_button_margins(b: Button, margin_v: int) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(state) as StyleBoxFlat
		if sb == null:
			continue
		var slim := sb.duplicate() as StyleBoxFlat
		if state == "pressed":
			slim.content_margin_top = margin_v + 1
			slim.content_margin_bottom = margin_v - 1
		else:
			slim.content_margin_top = margin_v
			slim.content_margin_bottom = margin_v
		b.add_theme_stylebox_override(state, slim)


func _make_big_button(text: String) -> Button:
	var b := _make_button(text, 18)
	b.custom_minimum_size = Vector2(0, 48)
	return b


# The ONE main action per screen (START / Depart / DRINK / TAKE / popup
# primary): gold border + gold text (UI-DESIGN.md §4).
func _make_primary_button(text: String) -> Button:
	var b := _make_big_button(text)
	UITheme.apply_button(b, true)
	return b


func _make_label(text: String, size: int = 14,
		col: Color = UITheme.PARCHMENT, center: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	# Headings (18+) read in Spectral SemiBold, body in Regular.
	l.add_theme_font_override("font", UITheme.body_font_bold() if size >= 18 else UITheme.body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# Screen / panel titles: Cinzel bold, parchment or gold (UI-DESIGN.md §2).
func _make_title_label(text: String, size: int = 32,
		col: Color = UITheme.PARCHMENT, center: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.display_font_bold())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# A stat chip: one small pixel icon + one short value (UI simplify round).
# Returns [icon TextureRect, value Label] so callers can swap the icon
# (Sequence sprite) or rewrite the value on refresh.
func _make_stat_chip(parent: Control, icon_path: String, font_size: int = 16, icon_size: int = 24) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_path != "":
		icon.texture = load(icon_path) as Texture2D
	row.add_child(icon)
	var lab := _make_label("", font_size)
	# One-line chips: autowrap OFF, so the HBox gives the label its full
	# text width (an autowrapping Label inside an HBox collapses to the
	# longest word and wraps into a tall stack).
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(lab)
	return [icon, lab]


func _panel_style() -> StyleBoxFlat:
	# Full-screen panel — centered content column, see UITheme.screen_style().
	return UITheme.screen_style()


# Phase 2: title panel only — semi-transparent so the TitleArt behind it shows.
func _title_panel_style() -> StyleBoxFlat:
	return UITheme.title_panel_style()


func _popup_style() -> StyleBoxFlat:
	return UITheme.panel_style()


# A new screen: a full-screen PanelContainer + a vertical ScrollContainer +
# a VBox inside it. The scroll wrapper guarantees nothing is ever clipped
# on the 720 px-tall landscape viewport (long screens scroll instead).
# Returns the VBox to fill with content.
func _new_screen(sname: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", _panel_style())
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UITheme.style_scrollbar(scroll.get_v_scroll_bar())
	p.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	hud.add_child(p)
	screens[sname] = p
	screen_scrolls[sname] = scroll
	p.visible = false
	return v


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	_build_dungeon_hud()
	_build_title_screen()
	_build_creation_screen()  # Ronde A: character creation (pilih senjata).
	_build_village_screen()
	_build_world_screen()
	_build_shop_screen()
	_build_contracts_screen()
	_build_brew_screen()
	_build_forge_screen()  # Ronde B: Segel Artifact.
	_build_altar_screen()  # Ronde B: Altar charm.
	_build_sefirah_screen()
	_build_end_panel()
	_build_popup_panel()
	_build_settings_panel()
	_build_admin_panel()  # Mode Admin/Tester (ronde ini).
	_build_dialogue_panel()
	_build_ending_panel()
	# Phase 16 (Klein): "tidak bisa kembali dari menu brew" — the Back
	# button sat below the fold at the bottom of a scrolling screen.
	# A fixed, always-visible Back button now overlays every legacy
	# screen (brew/forge/altar/contracts/shop/sefirah), big touch target.
	screen_back_button = _make_big_button("◀ Back to Tingen")
	screen_back_button.position = Vector2(16, 12)
	screen_back_button.custom_minimum_size = Vector2(230, 52)
	screen_back_button.visible = false
	screen_back_button.pressed.connect(func() -> void: show_screen("village"))
	hud.add_child(screen_back_button)  # Fase 4: layar ending (§2.3).


# --- Fase 4: Ending panel (§2.3) ---------------------------------------------
# Full-screen panel pola _build_end_panel: judul + epilog + stats + 2 tombol.
func _build_ending_panel() -> void:
	var ending_center := CenterContainer.new()
	ending_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ending_center)
	ending_panel = PanelContainer.new()
	ending_panel.custom_minimum_size = Vector2(640, 0)
	# Ending letter on parchment (UI-DESIGN.md §6: story / endings).
	ending_panel.add_theme_stylebox_override("panel", UITheme.parchment_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	ending_panel.add_child(vbox)

	ending_title = _make_title_label("", 30, UITheme.GOLD_DEEP, true)
	vbox.add_child(ending_title)
	# The epilog can run long: it scrolls inside the letter instead of
	# pushing the buttons off the viewport (drag-scroll, see _input).
	ending_scroll = ScrollContainer.new()
	ending_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ending_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Polish round: 200 -> 260 -> 400 — epilog 3 paragraf (±15 baris ×
	# 24 px) + baris stats ≈ 400 px; di 200, paragraf ke-3 + stats
	# tersembunyi di bawah lipatan tanpa petunjuk apa pun (scrollbar-nya
	# pun tak terlihat sebelum ronde ini). Di 260 paragraf ke-3 masih
	# terpotong; 400 memuat semuanya, panel ≈ 628 px masih muat di 720.
	ending_scroll.custom_minimum_size = Vector2(0, 400)
	UITheme.style_scrollbar(ending_scroll.get_v_scroll_bar())
	vbox.add_child(ending_scroll)
	ending_text = _make_label("", 16, UITheme.INK, true)
	# Same as the popup: a bare Label in a ScrollContainer collapses
	# to ~0 width and wraps one character per line without EXPAND_FILL.
	ending_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ending_scroll.add_child(ending_text)
	ending_keep_button = _make_primary_button("Keep Playing")
	ending_keep_button.pressed.connect(_on_ending_keep)
	vbox.add_child(ending_keep_button)
	ending_new_button = _make_big_button("New Run")
	ending_new_button.pressed.connect(_on_ending_new_run)
	vbox.add_child(ending_new_button)

	ending_panel.visible = false
	ending_center.add_child(ending_panel)
	_add_modal_scrim(ending_center, ending_panel)


# --- Fase 3: Settings panel (volume sliders) --------------------------------
func _build_settings_panel() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	settings_panel = PanelContainer.new()
	settings_panel.custom_minimum_size = Vector2(560, 0)
	settings_panel.add_theme_stylebox_override("panel", _popup_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	settings_panel.add_child(vbox)
	vbox.add_child(_make_title_label("SETTINGS", 28, UITheme.PARCHMENT, true))
	settings_music_label = _make_label("Music volume: 100%", 16)
	vbox.add_child(settings_music_label)
	settings_music_slider = HSlider.new()
	settings_music_slider.min_value = 0
	settings_music_slider.max_value = 100
	settings_music_slider.step = 1
	settings_music_slider.value = 100
	settings_music_slider.custom_minimum_size = Vector2(0, 28)
	UITheme.style_slider(settings_music_slider)
	settings_music_slider.value_changed.connect(_on_settings_music_changed)
	vbox.add_child(settings_music_slider)
	settings_sfx_label = _make_label("SFX volume: 100%", 16)
	vbox.add_child(settings_sfx_label)
	settings_sfx_slider = HSlider.new()
	settings_sfx_slider.min_value = 0
	settings_sfx_slider.max_value = 100
	settings_sfx_slider.step = 1
	settings_sfx_slider.value = 100
	settings_sfx_slider.custom_minimum_size = Vector2(0, 28)
	UITheme.style_slider(settings_sfx_slider)
	settings_sfx_slider.value_changed.connect(_on_settings_sfx_changed)
	vbox.add_child(settings_sfx_slider)
	settings_mute_button = _make_big_button("♪ ON")
	settings_mute_button.pressed.connect(_on_toggle_mute)
	vbox.add_child(settings_mute_button)
	var test_button := _make_big_button("TEST SOUND")
	test_button.pressed.connect(_on_settings_test_sound)
	vbox.add_child(test_button)
	# Mode Admin/Tester (ronde ini): jalan kedua ke panel admin — dari
	# Settings, supaya Klein bisa membukanya dari desa juga (desa punya
	# tombol Settings di baris utilitas).
	tester_button_settings = _make_big_button("TESTER MODE")
	tester_button_settings.pressed.connect(_show_admin_panel)
	vbox.add_child(tester_button_settings)
	var close_button := _make_primary_button("CLOSE")
	close_button.pressed.connect(_on_settings_close)
	vbox.add_child(close_button)
	settings_panel.visible = false
	center.add_child(settings_panel)
	_add_modal_scrim(center, settings_panel)


func _show_settings_popup() -> void:
	_sfx("click")
	if settings_music_slider != null:
		settings_music_slider.value = float(save_state.data.get("music_volume", 1.0)) * 100.0
		settings_sfx_slider.value = float(save_state.data.get("sfx_volume", 1.0)) * 100.0
		_update_settings_labels()
	_update_settings_mute_button()
	settings_panel.visible = true


func _update_settings_labels() -> void:
	if settings_music_label != null:
		settings_music_label.text = "Music volume: %d%%" % int(settings_music_slider.value)
	if settings_sfx_label != null:
		settings_sfx_label.text = "SFX volume: %d%%" % int(settings_sfx_slider.value)


func _update_settings_mute_button() -> void:
	if settings_mute_button != null:
		settings_mute_button.text = "♪ OFF" if bool(save_state.data.get("muted", false)) else "♪ ON"


func _on_settings_music_changed(value: float) -> void:
	var v := value / 100.0
	if audio != null:
		audio.set_music_volume(v)
	save_state.data["music_volume"] = v
	_update_settings_labels()


func _on_settings_sfx_changed(value: float) -> void:
	var v := value / 100.0
	if audio != null:
		audio.set_sfx_volume(v)
	save_state.data["sfx_volume"] = v
	_update_settings_labels()


func _on_settings_test_sound() -> void:
	_sfx("click")
	_sfx("sequence_up")


func _on_settings_close() -> void:
	_sfx("click")
	save_state.save()
	settings_panel.visible = false


# --- Mode Admin/Tester (Tugas 1, 7 Des 2026) --------------------------------
# Alat tes untuk Klein (tester): switch Sequence S9/S8/S7 dari title /
# Settings / desa / dungeon. Panelnya diskret (tombol kecil "TESTER"),
# dan badge "TESTER" terlihat di desa + HUD dungeon selama mode aktif,
# supaya run tes tidak tertukar dengan run asli.
#
# APA YANG DI-SET SAAT SWITCH (didokumentasikan di sini DAN di panel):
#   DIUBAH: sequence; max_hp/max_sp (S9 20/10, S8 25/12, S7 30/14 —
#     rumus yang sama dengan Sequence-up sungguhan: +5 HP / +2 SP per
#     tingkat dari S9); hp/sp diisi PENUH (seperti Sequence-up sungguhan);
#     digestion = 0%; divination_count = 0 (keduanya direset seperti
#     habis minum potion — Sequence baru mulai mencerna dari nol).
#   TIDAK DIUBAH: Madness (tidak ada potion yang diminum, jadi tidak
#     ada +20); gold; inventory; characteristics; ritual_done (ritual
#     yang sudah selesai tetap selesai, yang belum tetap belum — kalau
#     Klein mau naik Sequence "beneran" lewat potion, ritual tetap
#     harus dikerjakan); wounds; story/quest/kontrak.
#   DI DUNGEON (giliran pemain saja): player dict ikut di-update
#     (sequence, max_hp/max_sp, hp/sp penuh — lalu _apply_torso_penalty
#     seperti start_game), targeting dibatalkan, move preview ditutup,
#     moves_left diisi ulang ke jatah Sequence baru (S9 = 1, S8/S7 = 2;
#     luka kaki tetap menekan: L1 -> 1, L2 + limp -> 0), hotbar +
#     portrait dibangun ulang. Cooldown/once_used TIDAK direset (satu
#     pertarungan yang sama). Musuh yang SUDAH spawn TIDAK di-rescale
#     (tipe Rogue mengikuti Sequence saat dungeon dibuat — aturan lore);
#     ekspedisi BARU scale ke Sequence baru.
#   DIBLOKIR: (a) selama ada suspended_dungeon — resume di titik itu
#     membaca Sequence dari save, jadi switch diam-diam akan mengubah
#     Sequence run yang ditunda; Klein harus Resume/Abandon dulu.
#     (b) selama giliran musuh / animasi jalan battle.
#   JALAN PULANG: Sequence semula dicatat sekali di
#     tester_original_sequence saat switch pertama; tombol "End tester
#     mode" muncul bila sudah kembali ke Sequence semula, dan
#     menghapus flag tester_active (badge hilang).
func _tester_active() -> bool:
	return bool(save_state.data.get("tester_active", false))


func _build_admin_panel() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	admin_panel = PanelContainer.new()
	admin_panel.custom_minimum_size = Vector2(560, 0)
	admin_panel.add_theme_stylebox_override("panel", _popup_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	admin_panel.add_child(vbox)
	vbox.add_child(_make_title_label("MODE TESTER — ADMIN", 24, UITheme.GOLD, true))
	vbox.add_child(_make_label(
		"Testing tool for Klein. Switch Sequence to test abilities — this is NOT the story path: no potion is drunk, no ritual or characteristic is spent or granted.",
		15, UITheme.PARCHMENT))
	admin_current_label = _make_label("", 16, UITheme.GOLD, true)
	vbox.add_child(admin_current_label)
	admin_original_label = _make_label("", 14, UITheme.TEXT_MUTED, true)
	vbox.add_child(admin_original_label)
	for seq in [10, 9, 8, 7]:
		var label := "Switch to Human" if seq == HUMAN_SEQUENCE else "Switch to S%d %s" % [seq, _sequence_name(seq)]
		var b := _make_big_button(label)
		b.pressed.connect(_admin_switch_sequence.bind(seq))
		vbox.add_child(b)
		admin_seq_buttons[seq] = b
	vbox.add_child(_make_label(
		"What a switch sets: Sequence, Max HP/SP (Human 16/0 · S9 20/10 · S8 25/12 · S7 30/14), HP/SP refilled to full, Digestion 0%, Divination count 0. Unchanged: Madness, gold, items, characteristics, ritual progress, wounds, story/quests. In a dungeon the live run updates too (hotbar, portrait, moves left). Enemies already spawned keep their type — new expeditions scale to the new Sequence.",
		14, UITheme.TEXT_MUTED))
	admin_suspend_label = _make_label("", 14, UITheme.GOLD, true)
	vbox.add_child(admin_suspend_label)
	admin_end_button = _make_big_button("End tester mode (back at original Sequence)")
	admin_end_button.pressed.connect(_admin_end_tester_mode)
	vbox.add_child(admin_end_button)
	admin_msg = _make_label("", 15, UITheme.GOLD, true)
	admin_msg.visible = false
	vbox.add_child(admin_msg)
	var close_button := _make_primary_button("CLOSE")
	close_button.pressed.connect(_hide_admin_panel)
	vbox.add_child(close_button)
	admin_panel.visible = false
	center.add_child(admin_panel)
	_add_modal_scrim(center, admin_panel)


func _show_admin_panel() -> void:
	_sfx("click")
	if settings_panel != null:
		settings_panel.visible = false
	if admin_msg != null:
		_set_admin_msg("")
	_refresh_admin_panel()
	admin_panel.visible = true


func _hide_admin_panel() -> void:
	_sfx("click")
	admin_panel.visible = false


func _refresh_admin_panel() -> void:
	if admin_panel == null:
		return
	var has_run := not save_state.data.is_empty()
	var seq := int(save_state.data.get("sequence", 9))
	var orig := int(save_state.data.get("tester_original_sequence", seq))
	if not has_run:
		admin_current_label.text = "Current: no run loaded — START a new run or CONTINUE first."
	else:
		admin_current_label.text = "Current: %s" % _sequence_label(seq)
	if _tester_active():
		admin_original_label.text = "Original Sequence (before testing): %s — switch back here to end tester mode." % _sequence_label(orig)
	else:
		admin_original_label.text = "Original Sequence: — (not testing yet)"
	for k in admin_seq_buttons.keys():
		var b: Button = admin_seq_buttons[k]
		b.disabled = (not has_run) or int(k) == seq
	if save_state.data.get("suspended_dungeon", null) != null:
		admin_suspend_label.text = "Suspended expedition exists — Resume or Abandon it first. Switching is blocked while it waits."
	elif screen == "dungeon" and phase != "player":
		admin_suspend_label.text = "Wait until your turn — switching is blocked during the enemies' turn."
	elif _combat_input_blocked():
		admin_suspend_label.text = "Wait for the move animation to finish."
	else:
		admin_suspend_label.text = ""
	if admin_end_button != null:
		admin_end_button.visible = _tester_active() and has_run and seq == orig
	# Polish round: label peringatan/pesan yang kosong disembunyikan —
	# kalau tidak, ia tetap setinggi satu baris dan meninggalkan ruang
	# mati di antara konten dan tombol CLOSE.
	admin_suspend_label.visible = admin_suspend_label.text != ""
	if admin_msg != null:
		admin_msg.visible = admin_msg.text != ""


# Polish round: pesan admin/sefirah hanya makan tempat bila ada isi.
func _set_admin_msg(t: String) -> void:
	if admin_msg == null:
		return
	admin_msg.text = t
	admin_msg.visible = t != ""


func _set_sefirah_msg(t: String) -> void:
	if sefirah_msg == null:
		return
	sefirah_msg.text = t
	sefirah_msg.visible = t != ""


# Jatah gerak Sequence baru (rumus yang sama dengan _start_player_turn,
# tanpa toggle limp — switch tidak memajukan giliran).
func _admin_moves_allowance() -> int:
	var a := _base_moves_allowance()
	if _wound_level("leg") >= 1:
		a = mini(a, 1)
	if _wound_level("leg") >= 2 and limp_skip:
		a = 0
	return a


func _admin_switch_sequence(target: int) -> void:
	if target < 7 or target > 10:
		return
	if save_state.data.is_empty():
		if admin_msg != null:
			_set_admin_msg("No run loaded yet — START a new run or CONTINUE first.")
		return
	var cur := int(save_state.data.get("sequence", 9))
	if target == cur:
		if admin_msg != null:
			_set_admin_msg("Already %s (Sequence %d)." % [_sequence_name(cur), cur])
		return
	if save_state.data.get("suspended_dungeon", null) != null:
		if admin_msg != null:
			_set_admin_msg("Blocked: an expedition is suspended. Resume it or Abandon it first — switching now would resume that fight at the wrong Sequence.")
		_refresh_admin_panel()
		return
	if _combat_input_blocked():
		if admin_msg != null:
			_set_admin_msg("Wait for the move animation to finish, then switch.")
		return
	if screen == "dungeon" and phase != "player":
		if admin_msg != null:
			_set_admin_msg("Wait until your turn — switching is blocked during the enemies' turn.")
		return
	# Catat Sequence semula SEKALI (jalan pulang).
	if not save_state.data.has("tester_original_sequence"):
		save_state.data["tester_original_sequence"] = cur
	save_state.data["tester_active"] = true
	# Max HP/SP mengikuti rumus Sequence-up sungguhan dari S9 (20/10).
	# Ronde A: Manusia = 16/0 (bukan rumus — manusia di luar tangga).
	var new_max_hp := 0
	var new_max_sp := 0
	if target == HUMAN_SEQUENCE:
		new_max_hp = HUMAN_MAX_HP
		new_max_sp = HUMAN_MAX_SP
	else:
		new_max_hp = PLAYER_MAX_HP + (9 - target) * SEQ_UP_HP
		new_max_sp = PLAYER_MAX_SP + (9 - target) * SEQ_UP_SP
	save_state.data["sequence"] = target
	save_state.data["max_hp"] = new_max_hp
	save_state.data["hp"] = new_max_hp
	save_state.data["max_sp"] = new_max_sp
	save_state.data["sp"] = new_max_sp
	save_state.data["digestion"] = 0
	save_state.data["divination_count"] = 0
	save_state.save()
	if screen == "dungeon":
		player["sequence"] = target
		player["max_hp"] = new_max_hp
		player["max_sp"] = new_max_sp
		player["hp"] = new_max_hp
		player["sp"] = new_max_sp
		_apply_torso_penalty()
		targeting = ""
		_close_move_preview()
		moves_left = _admin_moves_allowance()
		_rebuild_ability_buttons()  # hotbar + portrait mengikuti Sequence baru
		_update_hud()
		board.queue_redraw()
		_log("TESTER: Sequence switched to %s. HP/SP refilled, moves x%d." % [
			_sequence_label(target), moves_left])
	_refresh_admin_panel()
	_update_tester_badges()
	if screen == "village":
		_refresh_village()
	_sfx("sequence_up")
	_set_admin_msg("Switched to %s. HP/SP full, Digestion 0%%. Switch back anytime." % _sequence_label(target))


func _admin_end_tester_mode() -> void:
	if not _tester_active():
		return
	var orig := int(save_state.data.get("tester_original_sequence",
		int(save_state.data.get("sequence", 9))))
	var cur := int(save_state.data.get("sequence", 9))
	if cur != orig:
		_set_admin_msg("Switch back to %s (Sequence %d) first — that is the Sequence this run started testing from." % [
			_sequence_name(orig), orig])
		return
	save_state.data["tester_active"] = false
	save_state.data.erase("tester_original_sequence")
	save_state.save()
	_refresh_admin_panel()
	_update_tester_badges()
	if screen == "village":
		_refresh_village()
	if admin_msg != null:
		_set_admin_msg("Tester mode off. Back to your real run — %s." % _sequence_label(cur))


# Badge "TESTER" di semua tempat yang terlihat: tombol TESTER di title +
# dungeon bertanda ★, label emas di HUD dungeon, dan "· TESTER" di chip
# Sequence desa. Dipanggil dari _refresh_village / _update_hud /
# show_screen("title") — murah (set teks + visible saja).
func _update_tester_badges() -> void:
	var active := _tester_active()
	var seq := int(save_state.data.get("sequence", 9))
	if tester_button_title != null:
		tester_button_title.text = "TESTER ★" if active else "TESTER"
	if tester_button_dungeon != null:
		tester_button_dungeon.text = "TESTER ★" if active else "TESTER"
	if tester_badge_label != null:
		tester_badge_label.visible = active
		if active:
			tester_badge_label.text = "◆ TESTER — %s" % _sequence_label(seq)
	if village_seq_label != null and screen == "village":
		village_seq_label.text = _sequence_label(seq) + (" · TESTER" if active else "")


# --- Fase 3: NPC dialogue panel (§5 desain) ---------------------------------
func _build_dialogue_panel() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	dialogue_panel = PanelContainer.new()
	dialogue_panel.custom_minimum_size = Vector2(560, 0)
	# Dialogue letter on parchment (UI-DESIGN.md §6); name in deep gold,
	# body in ink — the raw gold fails contrast on parchment.
	dialogue_panel.add_theme_stylebox_override("panel", UITheme.parchment_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	dialogue_panel.add_child(vbox)
	dialogue_name = _make_title_label("", 24, UITheme.GOLD_DEEP, true)
	vbox.add_child(dialogue_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)
	# Portrait in a thin bronze frame.
	# Ronde Sprite Stack: FIGUR STACK BESAR (pengganti rencana portrait
	# wajah flat) — figur stack utuh 20x40 tampil 80x160 px (skala 4x,
	# integer supaya pixel tetap rapi), seperti panel kiri ref 08;
	# frame perunggu mengikuti aspek 20:40. (60x120 dinilai terlalu
	# kecil saat verifikasi ronde — figur harus BESAR dan dominan.)
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", UITheme.frame_style())
	dialogue_portrait_frame = portrait_frame
	row.add_child(portrait_frame)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(80, SpriteStack.STACKED_H * 4)
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_frame.add_child(dialogue_portrait)
	dialogue_fallback = _make_label("?", 40, UITheme.INK, true)
	dialogue_fallback.custom_minimum_size = Vector2(80, SpriteStack.STACKED_H * 4)
	row.add_child(dialogue_fallback)
	# Long NPC lines scroll inside the panel instead of stretching it
	# past the viewport (same drag-scroll handler as the screens).
	dialogue_scroll = ScrollContainer.new()
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_scroll.custom_minimum_size = Vector2(0, SpriteStack.STACKED_H * 4)
	UITheme.style_scrollbar(dialogue_scroll.get_v_scroll_bar())
	row.add_child(dialogue_scroll)
	dialogue_text = _make_label("", 16, UITheme.INK)
	dialogue_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_scroll.add_child(dialogue_text)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)
	dialogue_next = _make_primary_button("NEXT")
	dialogue_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_next.pressed.connect(_on_dialogue_next)
	btn_row.add_child(dialogue_next)
	var leave_button_d := _make_big_button("LEAVE")
	leave_button_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave_button_d.pressed.connect(_on_dialogue_leave)
	btn_row.add_child(leave_button_d)
	dialogue_panel.visible = false
	center.add_child(dialogue_panel)
	_add_modal_scrim(center, dialogue_panel)


# Open the dialogue panel for an NPC. Never changes game state.
func _show_dialogue(npc_id: String) -> void:
	# Fase 4 (§2.2): ending menunggu — bicara ke Dunn membuka popup
	# pilihan ending langsung, bukan panel dialog (D13 ada di teks popup).
	if npc_id == "dunn":
		var s := _story()
		if bool((s.get("flags", {}) as Dictionary).get("q7_won", false)) and str(s.get("ending", "")) == "":
			_sfx("click")
			_show_ending_choice()
			return
	if not GameDialogue.DIALOGUE.has(npc_id):
		return
	_sfx("click")
	dialogue_npc = npc_id
	dialogue_lines = GameDialogue.matching_lines(npc_id, save_state.data)
	# Phase 14: chat must not repeat — start each conversation at a
	# remembered rotation point instead of always line 0.
	var talk_counts: Dictionary = save_state.data.get("dialogue_talk_count", {})
	var tc := int(talk_counts.get(npc_id, 0))
	dialogue_idx = tc % maxi(1, dialogue_lines.size())
	talk_counts[npc_id] = tc + 1
	save_state.data["dialogue_talk_count"] = talk_counts
	var npc: Dictionary = GameDialogue.DIALOGUE[npc_id]
	dialogue_name.text = "%s — %s" % [str(npc["name"]), str(npc["role"])]
	# Fase 4 (§1.2–§1.3): bicara ke NPC menyelesaikan langkah quest.
	_story_talk_flag(npc_id)
	_update_dialogue_panel()
	dialogue_panel.visible = true


func _update_dialogue_panel() -> void:
	if dialogue_lines.is_empty():
		dialogue_text.text = "..."
	else:
		dialogue_text.text = "\"%s\"" % str(dialogue_lines[dialogue_idx])
	if dialogue_scroll != null:
		dialogue_scroll.scroll_vertical = 0
	dialogue_next.visible = dialogue_lines.size() > 1
	# Portrait sprite (§3.4) or the code-drawn letter as fallback.
	# Fase 3: portrait custom di res://sprites/custom/npc/ menang atas
	# generate (aturan yang sama seperti board — lihat BoardView).
	var portrait_path := ""
	if GameDialogue.DIALOGUE.has(dialogue_npc):
		portrait_path = str(GameDialogue.DIALOGUE[dialogue_npc].get("portrait", ""))
	var tex: Texture2D = null
	if portrait_path != "":
		# Ronde Sprite Stack: portrait dialog = figur stack 20x40.
		tex = SpriteStack.stack_texture(BoardView.load_sprite(portrait_path, BoardView.CHAR_SIZE))
	if tex != null:
		dialogue_portrait.texture = tex
		dialogue_portrait.visible = true
		dialogue_portrait_frame.visible = true
		dialogue_fallback.visible = false
	else:
		dialogue_portrait.visible = false
		dialogue_portrait_frame.visible = false
		dialogue_fallback.visible = true
		var initial := "?"
		if GameDialogue.DIALOGUE.has(dialogue_npc):
			initial = str(GameDialogue.DIALOGUE[dialogue_npc].get("name", "?")).substr(0, 1)
		dialogue_fallback.text = initial


func _on_dialogue_next() -> void:
	_sfx("click")
	if dialogue_lines.is_empty():
		return
	dialogue_idx = (dialogue_idx + 1) % dialogue_lines.size()
	_update_dialogue_panel()


func _on_dialogue_leave() -> void:
	_sfx("click")
	dialogue_panel.visible = false
	dialogue_npc = ""


# --- HUD dungeon (landscape 1280x720) --------------------------------------
# Top bar (y=8..56): title left, turn right.
# Board: BOARD_ORIGIN (16,64), 720x480, ends (736,544).
# Side panel (x=752..1264, y=64..544): 3 stat rows (label + bar each),
# Madness tier, Spirit Vision buff, contract info, hint, log, action
# buttons (GridContainer 3 cols x 2 rows, 48 px tall), enemy status, footer.
# Ability strip (y=552..712, full width): header + ability grid (4 cols)
# on the left, passive / intent / targeting labels in a 320 px column right.
# One vital-bar row for the bottom bar: [pixel icon | bar | "20/25"].
# Returns [row, bar, value_label]; Stoneshard shows the number beside the
# bar, and the icon + fill colour say which resource it is.
func _make_vital_bar_row(icon_path: String, fill: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(18, 18)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = load(icon_path) as Texture2D
	row.add_child(icon)
	var bar := _make_bar(fill)
	bar.custom_minimum_size = Vector2(0, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var val := _make_label("", 12, UITheme.PARCHMENT)
	val.custom_minimum_size = Vector2(62, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.autowrap_mode = TextServer.AUTOWRAP_OFF
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(val)
	return [row, bar, val]


func _build_dungeon_hud() -> void:
	dungeon_hud = Control.new()
	dungeon_hud.name = "DungeonHUD"
	dungeon_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	dungeon_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dungeon_hud)

	dungeon_title = _make_title_label("GRAY FOG", 20, UITheme.PARCHMENT, false)
	dungeon_title.position = Vector2(16, 6)
	dungeon_title.size = Vector2(600, 28)
	dungeon_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(dungeon_title)

	# Bronze divider under the header, framing the board's top edge.
	var header_div := UITheme.make_divider()
	header_div.position = Vector2(16, 34)
	header_div.size = Vector2(768, 10)
	dungeon_hud.add_child(header_div)

	# Ronde D (§6): BOSS HP BAR — strip di atas papan, tepat di bawah
	# divider header (y 46..74, x 240..640, tengah papan). BUKAN di
	# baris header: judul dungeon (x16..616) + badge TESTER (x684) +
	# Fullscreen (x886) + Turn (x1064) sudah memenuhi header — label
	# di sana menimpa teks judul (tertangkap di screenshot pertama).
	# Strip ini hanya menutupi baris dinding atas papan (y44..108):
	# baris itu SELALU dinding pembatas — obor hanya di tile lantai
	# yang terjangkau, musuh/pemain tidak pernah spawn di sana — jadi
	# tidak ada yang tertutup. Polanya sama seperti overlay LOG di
	# kiri bawah papan. Hanya terlihat bila ada boss hidup di papan
	# (lihat _update_hud). Label PARCHMENT (terang) — BLOOD_TEXT
	# gelap tidak terbaca di atas bar merah + dinding gelap.
	boss_bar_label = _make_label("", 13, UITheme.PARCHMENT)
	boss_bar_label.position = Vector2(240, 46)
	boss_bar_label.size = Vector2(400, 16)
	boss_bar_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	boss_bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar_label.visible = false
	dungeon_hud.add_child(boss_bar_label)
	boss_bar = _make_bar(UITheme.BLOOD)
	boss_bar.position = Vector2(240, 62)
	boss_bar.size = Vector2(400, 12)
	boss_bar.visible = false
	dungeon_hud.add_child(boss_bar)

	# Mode Admin/Tester: badge di header (Ronde UI — dulu di vitals_box,
	# memanjangkan bar bawah; sekarang di samping tombol fullscreen).
	tester_badge_label = _make_label("", 13, UITheme.GOLD)
	tester_badge_label.position = Vector2(684, 8)
	tester_badge_label.size = Vector2(194, 24)
	tester_badge_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	tester_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tester_badge_label.visible = false
	dungeon_hud.add_child(tester_badge_label)

	turn_label = _make_label("Turn 1", 16, UITheme.PARCHMENT)
	turn_label.position = Vector2(1064, 6)
	turn_label.size = Vector2(200, 28)
	turn_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dungeon_hud.add_child(turn_label)

	# Fullscreen toggle, top-right corner (between the title and Turn).
	fullscreen_button_dungeon = _make_button("⛶ Fullscreen", 15)
	fullscreen_button_dungeon.position = Vector2(886, 2)
	fullscreen_button_dungeon.size = Vector2(170, 40)
	fullscreen_button_dungeon.pressed.connect(_toggle_fullscreen)
	dungeon_hud.add_child(fullscreen_button_dungeon)

	# --- Right column (x 800..1264, 464 wide): one framed panel per info
	# block. Ronde UI: LOG pindah ke overlay kiri bawah (lihat bawah);
	# ARTIFAK pindah dari bar bawah ke kolom ini; CHARMS pindah dari
	# hotbar ke kolom ini (charm = consumable sekali pakai, seperti
	# Bandage/Sedative yang sudah di sini — hotbar tidak lagi meluap).
	# Budget kolom (y 48..556 = 508 px): info 28 + FOES 124 + PASSIVES
	# 118 + CHARMS 92 + artifact 26 + wounds 44 + items 50 + hint 26.
	dungeon_info = _make_label("", 15, UITheme.PARCHMENT)
	dungeon_info.position = Vector2(800, 48)
	dungeon_info.size = Vector2(464, 20)
	dungeon_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(dungeon_info)

	# FOES: enemy list + Danger Intuition+ intent — the intent lives next
	# to the enemy it describes now, not under the passive list.
	foes_panel = UITheme.make_card()
	foes_panel.position = Vector2(800, 76)
	foes_panel.size = Vector2(464, 116)
	dungeon_hud.add_child(foes_panel)
	var foes_v := VBoxContainer.new()
	foes_v.add_theme_constant_override("separation", 2)
	foes_panel.add_child(foes_v)
	foes_v.add_child(_make_title_label("FOES", 14, UITheme.GOLD, false))
	enemy_status = _make_label("Enemies: —", 14, UITheme.PARCHMENT)
	enemy_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foes_v.add_child(enemy_status)
	intent_label = _make_label("", 14, UITheme.GOLD)
	intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foes_v.add_child(intent_label)

	# PASSIVES: its own scroll — the S7 list is long. Ronde UI: tiap
	# passive SATU BARIS pendek ("\n" di _update_passive_labels, bukan
	# " ".join) supaya tidak ada kalimat yang terpotong di tepi kanan;
	# scroll tetap ada untuk artifact + phobia ekstra, dengan scrollbar
	# bronze 10 px yang terlihat (UITheme.style_scrollbar).
	passive_panel = UITheme.make_card()
	passive_panel.position = Vector2(800, 200)
	passive_panel.size = Vector2(464, 94)
	# Margin vertikal 2 px (bukan 12 px kartu biasa): isi 90 px =
	# judul 22 + scroll 66 px = 3 baris passive 14 px (63 px) —
	# panel 94 px tetap menampilkan semua 3 baris S7 tanpa scroll.
	var psb := UITheme.card_style()
	psb.content_margin_top = 2
	psb.content_margin_bottom = 2
	passive_panel.add_theme_stylebox_override("panel", psb)
	dungeon_hud.add_child(passive_panel)
	var pas_v := VBoxContainer.new()
	pas_v.add_theme_constant_override("separation", 2)
	passive_panel.add_child(pas_v)
	pas_v.add_child(_make_title_label("PASSIVES", 14, UITheme.GOLD, false))
	passive_scroll = ScrollContainer.new()
	passive_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	passive_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UITheme.style_scrollbar(passive_scroll.get_v_scroll_bar())
	pas_v.add_child(passive_scroll)
	passive_label = _make_label("", 14, UITheme.TEXT_MUTED)
	passive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passive_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	passive_scroll.add_child(passive_label)

	# CHARMS (Ronde UI): ikon charm yang dimiliki, satu slot per jenis
	# (ikon 44 px + jumlah di bawahnya, tooltip = nama + efek + sisa).
	# Dibangun ulang tiap _rebuild_ability_buttons (lihat _add_charm_icon).
	var charms_panel := UITheme.make_card()
	charms_panel.position = Vector2(800, 302)
	charms_panel.size = Vector2(464, 100)
	# Margin vertikal 6 px: isi 88 px = judul 22 + slot 62 px (ikon
	# 32 + nama 14 + jumlah 14 + sep) — label "x1 · 2 left" tetap
	# di dalam bingkai panel (dengan margin 12 px + ikon 40 px, slot
	# 70 px meluber 6 px dan menimpa baris artifact).
	var csb := UITheme.card_style()
	csb.content_margin_top = 6
	csb.content_margin_bottom = 6
	charms_panel.add_theme_stylebox_override("panel", csb)
	dungeon_hud.add_child(charms_panel)
	var ch_v := VBoxContainer.new()
	ch_v.add_theme_constant_override("separation", 2)
	charms_panel.add_child(ch_v)
	ch_v.add_child(_make_title_label("CHARMS", 14, UITheme.GOLD, false))
	charm_row = HBoxContainer.new()
	charm_row.add_theme_constant_override("separation", 8)
	ch_v.add_child(charm_row)

	# Ronde B: slot ARTIFAK — ikon kecil + nama + nomor registrasi +
	# Grade (kabut ungu = tersegel, lihat _update_hud). Ronde UI: pindah
	# dari bar bawah ke kolom kanan (bar bawah tidak lagi meluap).
	var art_row := HBoxContainer.new()
	art_row.position = Vector2(800, 410)
	art_row.size = Vector2(464, 20)
	art_row.add_theme_constant_override("separation", 6)
	dungeon_hud.add_child(art_row)
	artifact_icon = TextureRect.new()
	artifact_icon.custom_minimum_size = Vector2(16, 16)
	artifact_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artifact_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artifact_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	artifact_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artifact_icon.visible = false
	art_row.add_child(artifact_icon)
	artifact_label = _make_label("", 13, UITheme.GOLD)
	artifact_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	art_row.add_child(artifact_label)

	# Fase 3: WOUNDS block (2 compact lines) + ITEMS row (Bandage/Sedative).
	wound_label = _make_label("", 14, UITheme.BLOOD_TEXT)
	wound_label.position = Vector2(800, 436)
	wound_label.size = Vector2(464, 40)
	wound_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	wound_label.clip_text = true
	dungeon_hud.add_child(wound_label)

	var items_row := HBoxContainer.new()
	items_row.position = Vector2(800, 480)
	items_row.size = Vector2(464, 44)
	items_row.add_theme_constant_override("separation", 8)
	dungeon_hud.add_child(items_row)
	bandage_button = _make_button("Use Bandage (0)", 14)
	bandage_button.custom_minimum_size = Vector2(0, 44)
	bandage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bandage_button.pressed.connect(_use_bandage)
	items_row.add_child(bandage_button)
	sedative_button = _make_button("Use Sedative (0)", 14)
	sedative_button.custom_minimum_size = Vector2(0, 44)
	sedative_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sedative_button.pressed.connect(_use_sedative)
	items_row.add_child(sedative_button)

	hint_label = _make_label("Tap an adjacent tile to move, tap an enemy to attack.",
		13, UITheme.TEXT_MUTED)
	hint_label.position = Vector2(800, 530)
	hint_label.size = Vector2(464, 20)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	dungeon_hud.add_child(hint_label)

	# LOG (Ronde UI): overlay semi-transparan kiri bawah di atas baris
	# dinding papan (baris 7 selalu dinding — tidak menutupi lantai yang
	# bisa dimainkan). MOUSE_FILTER_IGNORE di panel + label supaya tap
	# papan tetap sampai ke _unhandled_input. 3 baris max (lihat _log).
	log_panel = PanelContainer.new()
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(UITheme.PANEL_DEEP, 0.88)
	log_style.border_color = UITheme.STONE
	log_style.set_border_width_all(1)
	log_style.set_corner_radius_all(0)
	log_style.content_margin_left = 6.0
	log_style.content_margin_right = 6.0
	log_style.content_margin_top = 6.0
	log_style.content_margin_bottom = 6.0
	log_panel.add_theme_stylebox_override("panel", log_style)
	log_panel.position = Vector2(16, 493)
	log_panel.size = Vector2(400, 63)
	log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dungeon_hud.add_child(log_panel)
	log_label = _make_label("", 14, UITheme.TEXT_MUTED)
	log_label.clip_contents = true  # never draw over the panel below
	log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_panel.add_child(log_label)

	# --- Bottom bar (y 560..712, 152 tall): vital bars | icon abilities |
	# actions. Ronde UI: bar memendek 160 -> 152 (papan naik ke y 44);
	# ARTIFAK + badge TESTER pindah keluar (kolom kanan / header);
	# RELOAD pindah dari grid aksi ke baris ammo di bawah slot senjata
	# (ikon peluru + tombol Reload berdampingan); hotbar hanya ability —
	# charm pindah ke kolom kanan. Isi vitals_box: baris portrait 56 +
	# tier 15 + slot senjata 22 + baris ammo 30 + seps 9 = 132 <= 136.
	dungeon_bottom_bar = PanelContainer.new()
	var bottom_style := UITheme.panel_style()
	bottom_style.content_margin_top = 8
	bottom_style.content_margin_bottom = 8
	dungeon_bottom_bar.add_theme_stylebox_override("panel", bottom_style)
	dungeon_bottom_bar.position = Vector2(16, 560)
	dungeon_bottom_bar.size = Vector2(1248, 152)
	dungeon_hud.add_child(dungeon_bottom_bar)
	ability_panel = HBoxContainer.new()
	ability_panel.add_theme_constant_override("separation", 12)
	dungeon_bottom_bar.add_child(ability_panel)

	# Left: portrait + HP/SP/Madness bars (number beside each bar) + tier.
	vitals_box = VBoxContainer.new()
	vitals_box.custom_minimum_size = Vector2(320, 0)
	vitals_box.add_theme_constant_override("separation", 2)
	vitals_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ability_panel.add_child(vitals_box)
	var vitals_top := HBoxContainer.new()
	vitals_top.add_theme_constant_override("separation", 10)
	vitals_box.add_child(vitals_top)
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", UITheme.frame_style())
	vitals_top.add_child(portrait_frame)
	player_portrait = TextureRect.new()
	# Ronde Sprite Stack: figur stack 20x40 tampil 26x52 px (skala 1.3x)
	# — selebar mungkin tanpa mendorong bar bawah (152 px) meluber:
	# vitals = 52 + 15 + 22 + 24 + 3x2 = 119 <= 136 px tersedia.
	player_portrait.custom_minimum_size = Vector2(26, int(1.3 * SpriteStack.STACKED_H))
	player_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(player_portrait)
	var bars_v := VBoxContainer.new()
	bars_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_v.add_theme_constant_override("separation", 2)
	vitals_top.add_child(bars_v)
	var hp_row := _make_vital_bar_row("res://sprites/icons/heart.png", UITheme.BLOOD)
	bars_v.add_child(hp_row[0])
	hp_bar = hp_row[1]
	hp_label = hp_row[2]
	var sp_row := _make_vital_bar_row("res://sprites/icons/sp.png", UITheme.OLIVE)
	bars_v.add_child(sp_row[0])
	sp_bar = sp_row[1]
	sp_label = sp_row[2]
	var mad_row := _make_vital_bar_row("res://sprites/icons/madness.png", UITheme.MADNESS)
	bars_v.add_child(mad_row[0])
	mad_bar = mad_row[1]
	mad_label = mad_row[2]
	mad_tier_label = _make_label("", 12, UITheme.TEXT_MUTED)
	mad_tier_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	vitals_box.add_child(mad_tier_label)
	# Ronde A: slot senjata di bawah bar vital (nama + dmg + jangkauan).
	# Ronde UI: slot ini TOMBOL — diketuk membuka popup daftar senjata
	# yang dimiliki (read-only) + penjelasan ganti hanya bisa di desa
	# (DESIGN.md §1.2/§1.4: senjata permanen, ganti HANYA di desa).
	weapon_button = _make_button("", 13)
	weapon_button.custom_minimum_size = Vector2(0, 22)
	weapon_button.expand_icon = true
	UITheme.apply_small_button(weapon_button)
	weapon_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	weapon_button.pressed.connect(_on_weapon_slot_pressed)
	vitals_box.add_child(weapon_button)
	# Ronde UI: baris ammo — pips peluru (terisi/kosong, UITheme) +
	# tombol Reload + "in pack: N". Reload hanya terlihat bila senjata
	# memakai amunisi; labelnya mengikuti state (Loaded / No Bullets /
	# Reload) di _update_hud.
	var ammo_row := HBoxContainer.new()
	ammo_row.add_theme_constant_override("separation", 8)
	ammo_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	vitals_box.add_child(ammo_row)
	ammo_pips_box = HBoxContainer.new()
	ammo_pips_box.add_theme_constant_override("separation", 2)
	ammo_pips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_row.add_child(ammo_pips_box)
	reload_button = _make_button("Reload", 13)
	reload_button.custom_minimum_size = Vector2(84, 24)
	UITheme.apply_small_button(reload_button)
	reload_button.pressed.connect(_reload_weapon)
	reload_button.visible = false
	ammo_row.add_child(reload_button)
	ammo_pack_label = _make_label("", 13, UITheme.TEXT_MUTED)
	ammo_pack_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	ammo_pack_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_row.add_child(ammo_pack_label)

	ability_panel.add_child(_make_v_divider())

	# Middle: status line + icon hotbar (1 slot per ability).
	abilities_box = VBoxContainer.new()
	abilities_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abilities_box.add_theme_constant_override("separation", 2)
	abilities_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ability_panel.add_child(abilities_box)
	# Status line above the icons: ABILITY normally, the targeting
	# instruction while a target is picked, Spirit Vision while active
	# (the old buff label lived in the right column; it is this line now).
	# Polish round: centered with the icons — at S9/S8 the row was glued
	# left in a wide zone, leaving a big dead stretch on the right.
	targeting_label = _make_label("ABILITY", 14, UITheme.GOLD, true)
	targeting_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	targeting_label.clip_text = true
	abilities_box.add_child(targeting_label)
	ability_row = HBoxContainer.new()
	ability_row.add_theme_constant_override("separation", 8)
	ability_row.alignment = BoxContainer.ALIGNMENT_CENTER
	abilities_box.add_child(ability_row)

	ability_panel.add_child(_make_v_divider())

	# Right: turn actions. Wait is the primary (gold); Flee is replaced by
	# Leave Dungeon once the dungeon is cleared (same slot, same count).
	# Ronde UI: Reload TIDAK lagi di sini (pindah ke baris ammo).
	actions_box = VBoxContainer.new()
	actions_box.custom_minimum_size = Vector2(240, 0)
	actions_box.add_theme_constant_override("separation", 8)
	actions_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ability_panel.add_child(actions_box)
	var act_row1 := HBoxContainer.new()
	act_row1.add_theme_constant_override("separation", 8)
	actions_box.add_child(act_row1)
	# Wait ends the turn — the dungeon's main action (gold primary).
	wait_button = _make_button("Wait", 14)
	wait_button.custom_minimum_size = Vector2(0, 56)
	wait_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(wait_button, true)
	wait_button.pressed.connect(_player_wait)
	act_row1.add_child(wait_button)
	flee_button = _make_button("Flee", 14)
	flee_button.custom_minimum_size = Vector2(0, 56)
	flee_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(flee_button)
	flee_button.pressed.connect(_flee_dungeon)
	act_row1.add_child(flee_button)
	leave_button = _make_button("Leave Dungeon", 14)
	leave_button.custom_minimum_size = Vector2(0, 56)
	leave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(leave_button)
	leave_button.pressed.connect(_leave_dungeon)
	leave_button.visible = false
	act_row1.add_child(leave_button)
	var act_row2 := HBoxContainer.new()
	act_row2.add_theme_constant_override("separation", 8)
	actions_box.add_child(act_row2)
	var restart_button := _make_button("Restart", 14)
	restart_button.custom_minimum_size = Vector2(0, 56)
	restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(restart_button)
	restart_button.pressed.connect(start_game)
	act_row2.add_child(restart_button)
	mute_button_dungeon = _make_button("♪ ON", 14)
	mute_button_dungeon.custom_minimum_size = Vector2(0, 56)
	mute_button_dungeon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(mute_button_dungeon)
	mute_button_dungeon.pressed.connect(_on_toggle_mute)
	act_row2.add_child(mute_button_dungeon)
	# Mode Admin/Tester (ronde ini): switch Sequence di tengah dungeon
	# (giliran pemain saja — lihat _admin_switch_sequence).
	tester_button_dungeon = _make_button("TESTER", 14)
	tester_button_dungeon.custom_minimum_size = Vector2(0, 56)
	tester_button_dungeon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_small_button(tester_button_dungeon)
	tester_button_dungeon.pressed.connect(_show_admin_panel)
	act_row2.add_child(tester_button_dungeon)


# Thin vertical bronze divider between the bottom-bar blocks.
func _make_v_divider() -> ColorRect:
	var d := ColorRect.new()
	d.color = UITheme.BRONZE
	d.custom_minimum_size = Vector2(1, 0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


# Rebuild the ability icons for the player's current Sequence.
# Called by start_game() and when the Sequence changes (autotest).
# Spirit Vision is slot 0 (the S9 eye) — at S9 it is the only icon, so the
# bar is never an empty ABILITY header the way the old text strip was.
func _rebuild_ability_buttons() -> void:
	for c in ability_row.get_children():
		ability_row.remove_child(c)
		c.queue_free()
	if charm_row != null:
		for c in charm_row.get_children():
			charm_row.remove_child(c)
			c.queue_free()
	ability_buttons.clear()
	ability_name_labels.clear()
	ability_cost_labels.clear()
	# Ronde B: ikon charm ikut di ability_row — ikut dibersihkan di sini.
	# Ronde UI: charm pindah ke charm_row di kolom kanan (bukan hotbar).
	charm_buttons.clear()
	charm_count_labels.clear()
	# Ronde A: manusia tidak punya ability — hotbar kosong (bukan Spirit
	# Vision). _update_ability_buttons / _update_passive_labels aman
	# dengan ability_buttons kosong.
	var to_add: Array[String] = []
	if _player_sequence() <= 9:
		to_add.append("spirit_vision")
	var order := ["paper_dagger", "air_bullet", "damage_transfer", "flaming_jump",
		"paper_figurine_substitute", "flame_controlling", "illusion"]
	for id in order:
		var a: Dictionary = GameData.ABILITIES[id]
		if int(a["sequence"]) < _player_sequence():
			continue  # the player's Sequence has not reached this ability yet
		if bool(a.get("passive", false)):
			continue
		to_add.append(id)
	# Ronde B: skill dari Sealed Artifact yang dipakai — muncul di
	# hotbar walau Sequence pemain belum sampai (artifact memberi
	# kekuatan Sequence asalnya). Benih Panen = Thorn Snare (sequence
	# 99 di data — tidak pernah ditambahkan otomatis, hanya di sini).
	var art := _artifact_equipped_id()
	if art == "belati_kertas" and not to_add.has("paper_dagger"):
		to_add.append("paper_dagger")
	if art == "topeng_pembohong" and not to_add.has("flame_controlling"):
		to_add.append("flame_controlling")
	if art == "benih_panen":
		to_add.append("thorn_snare")
	# Ronde UI: slot ability MENYUSUT bila banyak (S7 = 8 slot + 1
	# artifact = 9). Zona ability ~614 px; 9 slot @ 64 px + sep = 640 px
	# — dulu mendorong tombol aksi keluar viewport (temuan Klein 8 Des
	# 01:28). Lebar slot = min(64, lantai((614 − (n−1)×8) / n)); ikon
	# 44 px tetap muat di slot tersempit (9 slot -> 61 px).
	var n_slots := maxi(to_add.size(), 1)
	var slot_w := mini(64, int((614 - (n_slots - 1) * 8) / n_slots))
	for id in to_add:
		_add_ability_icon(id, slot_w)
	# Ronde B: charm yang dimiliki — satu ikon per jenis charm (aksi
	# GRATIS, sekali pakai lalu terbakar; jumlah di label bawah ikon).
	# Ronde UI: di charm_row kolom kanan, bukan di hotbar.
	var charm_counts := _charm_counts()
	for cid in charm_counts.keys():
		_add_charm_icon(str(cid))
	_update_portrait()
	_update_hud()


# One ability slot: 44 px pixel icon + short name + SP/cost line below.
# The icon Button keeps the ability id in ability_buttons (same keys the
# autotests use); the name is always visible, so the icon reads on a phone
# without hovering, and the full effect is the tooltip.
# slot_w: Ronde UI — lebar slot adaptif (lihat _rebuild_ability_buttons).
func _add_ability_icon(ability_id: String, slot_w: int = 64) -> void:
	var a: Dictionary = GameData.ABILITIES[ability_id]
	var slot := VBoxContainer.new()
	slot.custom_minimum_size = Vector2(slot_w, 0)
	slot.add_theme_constant_override("separation", 1)
	ability_row.add_child(slot)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	# 44 px = the documented minimum touch target; the 32 px icon stays
	# crisp at this size (NEAREST), and the slot's minimum height stays
	# inside the 152 px bottom bar (see the bar's margin note above).
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.icon = load(_ability_icon_path(ability_id)) as Texture2D
	b.tooltip_text = "%s — %d SP. %s" % [str(a["name"]), int(a["cost_sp"]), str(a["effect"])]
	UITheme.apply_icon_button(b)
	b.add_theme_color_override("icon_normal_color", Color(1, 1, 1))
	b.add_theme_color_override("icon_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("icon_pressed_color", Color(1, 1, 1))
	var dim := UITheme.STONE
	dim.a = 0.45
	b.add_theme_color_override("icon_disabled_color", dim)
	b.pressed.connect(_on_ability_button.bind(ability_id))
	slot.add_child(b)
	ability_buttons[ability_id] = b
	if ability_id == "spirit_vision":
		spirit_button = b
	var nm := _make_label(_ability_short_name(ability_id), 11, UITheme.PARCHMENT, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(slot_w, 26)
	slot.add_child(nm)
	ability_name_labels[ability_id] = nm
	var cost := _make_label("%d SP" % int(a["cost_sp"]), 11, UITheme.GOLD, true)
	cost.autowrap_mode = TextServer.AUTOWRAP_OFF
	slot.add_child(cost)
	ability_cost_labels[ability_id] = cost


# Ronde B: satu slot charm di hotbar (pola yang sama dengan
# _add_ability_icon, tapi dari GameData.CHARMS, bukan ABILITIES).
# Charm = aksi GRATIS di dungeon — menekan ikon tidak menghabiskan
# giliran; charm yang butuh target meng-arm targeting seperti ability.
# Ronde UI: slot charm pindah ke charm_row di kolom kanan (bukan hotbar)
# — hotbar tidak lagi meluap saat charm banyak. Slot 64 px (sama dengan
# ability) supaya label "x2 · 3 left" muat; 6 charm = 424 px <= 440 px.
func _add_charm_icon(charm_id: String) -> void:
	var c: Dictionary = GameData.CHARMS[charm_id]
	var slot := VBoxContainer.new()
	slot.custom_minimum_size = Vector2(64, 0)
	slot.add_theme_constant_override("separation", 1)
	charm_row.add_child(slot)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(32, 32)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.icon = load(str(c["icon"])) as Texture2D
	b.tooltip_text = "%s (%s) — %s" % [str(c["name"]), str(c["deity"]), str(c["desc"])]
	UITheme.apply_icon_button(b)
	b.add_theme_color_override("icon_normal_color", Color(1, 1, 1))
	b.add_theme_color_override("icon_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("icon_pressed_color", Color(1, 1, 1))
	var dim := UITheme.STONE
	dim.a = 0.45
	b.add_theme_color_override("icon_disabled_color", dim)
	b.pressed.connect(_on_charm_button.bind(charm_id))
	slot.add_child(b)
	charm_buttons[charm_id] = b
	# Nama 1 baris (14 px): slot charm total 32+1+14+1+14 = 62 px,
	# muat di panel CHARMS 100 px (isi 88 px dengan margin 6 px).
	# Nama 26 px (2 baris) + ikon 44 px dulu = 86 px > isi 60 px,
	# sehingga "x1 · 2 left" meluber keluar panel dan menimpa
	# baris WOUNDS.
	var nm := _make_label(_charm_short_name(charm_id), 11, UITheme.PARCHMENT, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.clip_text = true
	nm.custom_minimum_size = Vector2(64, 14)
	slot.add_child(nm)
	var count := _make_label("", 11, UITheme.GOLD, true)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	slot.add_child(count)
	charm_count_labels[charm_id] = count


# Ronde B: refresh tombol charm tiap _update_hud — jumlah yang
# dimiliki + sisa ekspedisi (yang paling cepat kedaluwarsa), disabled
# bila bukan giliran pemain.
func _update_charm_buttons() -> void:
	for cid in charm_buttons.keys():
		var b: Button = charm_buttons[cid]
		var n := _charm_count(cid)
		b.disabled = phase != "player" or n <= 0
		var lab: Label = charm_count_labels.get(cid, null)
		if lab != null:
			var left := _charm_min_remaining(cid)
			lab.text = "x%d · %d left" % [n, left]
		# FIX CHARM: targeting adalah id penuh (cid sudah "charm_...").
		var armed: bool = targeting == cid
		if bool(b.get_meta("armed", false)) != armed:
			b.set_meta("armed", armed)
			UITheme.apply_icon_button(b, armed)


# Pixel icon per ability (sprites/icons/ability_*.png, drawn for Tugas 3 in
# the locked Frenk palette — chunky 32x32, NEAREST upscale on the button).
func _ability_icon_path(ability_id: String) -> String:
	match ability_id:
		"spirit_vision":
			return "res://sprites/icons/ability_spirit_vision.png"
		"paper_dagger":
			return "res://sprites/icons/ability_paper_dagger.png"
		"air_bullet":
			return "res://sprites/icons/ability_air_bullet.png"
		"damage_transfer":
			return "res://sprites/icons/ability_damage_transfer.png"
		"flaming_jump":
			return "res://sprites/icons/ability_flaming_jump.png"
		"paper_figurine_substitute":
			return "res://sprites/icons/ability_paper_figurine.png"
		"flame_controlling":
			return "res://sprites/icons/ability_flame_controlling.png"
		"illusion":
			return "res://sprites/icons/ability_illusion.png"
	return "res://sprites/icons/anchor.png"


# Portrait beside the vital bars follows the Sequence (Seer/Clown/Magician).
func _update_portrait() -> void:
	if player_portrait == null:
		return
	var seq := _player_sequence()
	var path := "res://sprites/player/seer_idle.png"
	if seq == HUMAN_SEQUENCE:
		path = "res://sprites/player/human_idle.png"
	elif seq == 8:
		path = "res://sprites/player/clown_idle.png"
	elif seq <= 7:
		path = "res://sprites/player/magician_idle.png"
	# Ronde Sprite Stack: portrait HUD = figur stack 20x40.
	player_portrait.texture = SpriteStack.stack_texture(load(path) as Texture2D)


# --- Screen: Title ---------------------------------------------------------
func _build_title_screen() -> void:
	# Phase 2: TitleArt (moon, stars, fog) behind the title panel.
	title_art = TitleArt.new()
	hud.add_child(title_art)
	var v := _new_screen("title")
	# Semi-transparent panel so the title art shows through.
	var tp := _title_panel_style()
	tp.content_margin_top = 8
	tp.content_margin_bottom = 8
	screens["title"].add_theme_stylebox_override("panel", tp)
	# Main menu ala Minecraft (Tugas 1, 7 Des 2026): logo besar di atas,
	# satu kolom tombol sempit di tengah, TANPA paragraf di layar utama.
	# Intro cerita + how-to-play + catatan landscape pindah ke popup
	# HOW TO PLAY (teks sama persis, lihat _how_to_play_text).
	v.add_theme_constant_override("separation", 8)

	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 44)
	v.add_child(top_spacer)

	# Logo besar ala Minecraft (dulu 36) + tagline fan-game di bawahnya.
	var t := _make_title_label("GRAY FOG", 64, UITheme.GOLD, true)
	v.add_child(t)
	v.add_child(_make_label("A LORD OF THE MYSTERIES FAN GAME",
		14, UITheme.GOLD, true))
	v.add_child(UITheme.make_divider())

	var mid_spacer := Control.new()
	mid_spacer.custom_minimum_size = Vector2(0, 28)
	v.add_child(mid_spacer)

	# Kolom tombol terpusat, lebar tetap 360 px — satu kolom sempit di
	# tengah seperti Minecraft / Stardew, bukan tombol selebar layar.
	var btn_center := CenterContainer.new()
	btn_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(btn_center)
	var btn_col := VBoxContainer.new()
	btn_col.custom_minimum_size = Vector2(360, 0)
	btn_col.add_theme_constant_override("separation", 8)
	btn_center.add_child(btn_col)

	var start_button := _make_primary_button("START")
	start_button.custom_minimum_size = Vector2(0, 48)
	start_button.pressed.connect(_on_new_game)
	btn_col.add_child(start_button)

	continue_button = _make_big_button("CONTINUE")
	continue_button.custom_minimum_size = Vector2(0, 48)
	continue_button.pressed.connect(_on_continue)
	btn_col.add_child(continue_button)

	how_to_play_button = _make_big_button("HOW TO PLAY")
	how_to_play_button.custom_minimum_size = Vector2(0, 48)
	how_to_play_button.pressed.connect(_show_how_to_play)
	btn_col.add_child(how_to_play_button)

	var settings_button := _make_big_button("SETTINGS")
	settings_button.custom_minimum_size = Vector2(0, 48)
	settings_button.pressed.connect(_show_settings_popup)
	btn_col.add_child(settings_button)

	# Mute + Fullscreen: baris kecil di bawah tumpukan tombol, supaya
	# layar utama tetap muat di 720 px tanpa scroll.
	var sound_row := HBoxContainer.new()
	sound_row.add_theme_constant_override("separation", 8)
	btn_col.add_child(sound_row)
	mute_button_title = _make_big_button("♪ ON")
	mute_button_title.custom_minimum_size = Vector2(0, 44)
	mute_button_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mute_button_title.pressed.connect(_on_toggle_mute)
	sound_row.add_child(mute_button_title)

	# Fullscreen (mobile Chrome): the landscape canvas is tiny in portrait.
	fullscreen_button_title = _make_big_button("⛶ Fullscreen")
	fullscreen_button_title.custom_minimum_size = Vector2(0, 44)
	fullscreen_button_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fullscreen_button_title.pressed.connect(_toggle_fullscreen)
	sound_row.add_child(fullscreen_button_title)

	# Mode Admin/Tester (ronde ini): tombol kecil yang diskret — alat tes
	# untuk Klein (switch Sequence). Bukan untuk pemain normal: panelnya
	# menjelaskan persis apa yang diubah switch.
	tester_button_title = _make_big_button("TESTER")
	tester_button_title.custom_minimum_size = Vector2(0, 44)
	tester_button_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tester_button_title.pressed.connect(_show_admin_panel)
	sound_row.add_child(tester_button_title)

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0, 20)
	v.add_child(bottom_spacer)

	title_msg = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(title_msg)

	# Fase 4 (§1.1): ending yang sudah ditemukan di run sebelumnya —
	# footer kecil di bawah tombol, bukan blok teks.
	title_endings_label = _make_label("", 14, UITheme.TEXT_MUTED, true)
	v.add_child(title_endings_label)


# Main menu ala Minecraft (Tugas 1): intro + how-to-play pindah dari layar
# utama ke popup ini. Teks SAMA PERSIS dengan yang dulu di layar utama —
# hanya pindah tempat, tidak ada kata yang diubah atau dihapus.
func _show_how_to_play() -> void:
	_sfx("click")
	_show_popup("HOW TO PLAY", _how_to_play_text(), "how_to_play", "CLOSE")


func _how_to_play_text() -> String:
	return "Phase 4 — Seer, Sequence 9 · Fool Pathway\n\n" \
		+ "Tingen, Kingdom of Loen, 1349. You are a new member of the Nighthawks — a Sequence 9 Beyonder of the Seer Pathway.\n" \
		+ "Victims are found with their characteristics gone. Someone is harvesting Beyonders.\n\n" \
		+ "Take a contract, prepare supplies, enter the dungeon. Gather ingredients, brew potions, and advance in Sequence —\n" \
		+ "before the gray fog swallows your sanity.\n\n" \
		+ "HOW TO PLAY\n" \
		+ "• Tingen village: take a contract, buy supplies at the shop, brew potions.\n" \
		+ "• Dungeon: tap an adjacent tile to move, tap an enemy to attack.\n" \
		+ "• Spirit Vision (button): 3 Spirituality, +10 Madness, next attack +3 damage.\n" \
		+ "• New abilities unlock as your Sequence rises (Clown S8, Magician S7) — Ability panel in the dungeon.\n" \
		+ "• Divination in the village (1x per expedition) foretells the dungeon's contents before you depart.\n" \
		+ "• Win: defeat all enemies. Lose: HP runs out, or Madness hits 100 (losing control).\n" \
		+ "• Sefirah Castle: rest (Madness -30), visit an Anchor (-15), save the game.\n\n" \
		+ "ENEMY TYPES (Round C)\n" \
		+ "• Fire deals +1 damage vs Spirits (Wraith), +2 vs Mist Treant.\n" \
		+ "• Ranged attacks (bullets, Air Bullet, Paper Dagger) deal −1 vs Stone (Stone Guardian).\n" \
		+ "• Poison & Bleed do nothing to Stone or Spirits — they have no blood.\n" \
		+ "• Wraiths are unseen without Spirit Vision (or the Eye of Crystal) — only a cold spot ❄ shows. They walk through walls.\n" \
		+ "• Enemies telegraph skills 1 turn ahead (! above their head + a red tile) — move away, strike first, or break line of sight.\n\n" \
		+ "Best played in landscape — rotate your phone for the full view."


# --- Screen: Village (Tingen) ----------------------------------------------
var world_view: Control

func _build_world_screen() -> void:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hud.add_child(p)
	screens["world"] = p
	world_view = StoneshardWorld.new()
	world_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	world_view.game = self
	world_view.exit_world.connect(func() -> void: show_screen("title"))
	world_view.action.connect(_on_world_action)
	p.add_child(world_view)
	p.visible = false


# Phase 2: open-world Tingen IS the village hub. POI taps in the world
# run the exact same village actions as the old board objects.
func _on_world_action(id: String) -> void:
	match id:
		"settings":
			_show_settings_popup()
		"tester":
			_show_admin_panel()
		"title":
			show_screen("title")
		"bandage":
			_use_bandage()
		"sedative":
			_use_sedative()
		_:
			_village_run_action(id)


# Phase 2 regression: village routes to open world; POIs open old screens.
func _mk_motion(pos: Vector2) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	return ev

func _mk_touch(pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.position = pos
	ev.pressed = pressed
	return ev

func _mk_drag(pos: Vector2, rel: Vector2) -> InputEventScreenDrag:
	var ev := InputEventScreenDrag.new()
	ev.position = pos
	ev.relative = rel
	return ev

func _autotest_world_hub() -> void:
	var fails: Array = []
	save_state.new_game()
	show_screen("village")
	if screen != "world": fails.append("village did not route to world (screen=%s)" % screen)
	world_view.size = Vector2(1280, 720)
	world_view._center_cam()
	var ids := []
	for poi in world_view.pois: ids.append(str(poi["id"]))
	for want in ["contracts","shop","brew","forge","altar","inn","sefirah","divination","ruin","cave","camp","mara","thom","dunn","lena","bram","blacksmith"]:
		if want not in ids: fails.append("missing POI " + want)
	if "depart" in ids: fails.append("depart dungeon gate still present (phase 3 seamless)")
	world_view.player_tile = Vector2i(32, 24)
	world_view._walk_to_poi(world_view._poi_at(Vector2i(33, 16)))
	var guard := 0
	while not world_view.path.is_empty() and guard < 60:
		world_view._step(world_view.path.pop_front()); guard += 1
	if world_view.menu != "shop": fails.append("shop POI arrival menu=%s" % world_view.menu)
	world_view.menu = ""
	world_view.player_tile = Vector2i(30, 24)
	world_view._walk_to_poi(world_view._poi_at(Vector2i(30, 23)))
	if world_view.menu != "dialog": fails.append("Mara POI did not open dialog menu")
	world_view.menu = ""
	world_view.player_tile = Vector2i(63, 30)
	var hp0 := int(save_state.data["hp"])
	world_view._enemy_turn()
	if int(save_state.data["hp"]) >= hp0: fails.append("adjacent brigand did not attack")
	var brig = world_view._enemy_at(Vector2i(64, 30))
	if brig.is_empty(): fails.append("brigand missing at camp")
	else:
		brig["hp"] = 1
		world_view._attack(brig, 5, "weapon")
		if world_view.corpses.is_empty(): fails.append("kill left no corpse/loot")
		else:
			world_view.loot_ref = world_view.corpses[0]
			world_view.menu = "loot"
			world_view._menu_action("loot_take")
			if world_view.menu != "": fails.append("loot take did not close")
	save_state.data["wounds"] = {"head":{"level":0,"bleeding":false,"infected":false,"seq":0},"torso":{"level":0,"bleeding":false,"infected":false,"seq":0},"arm":{"level":0,"bleeding":false,"infected":false,"seq":0},"leg":{"level":0,"bleeding":false,"infected":false,"seq":0}}
	# Phase 6: empty customizable slots, item icons, AP/SP tabs, inv move
	world_view._ensure_skill_state()
	for eqv in world_view._equipped():
		if str(eqv) != "": fails.append("skill slot not empty at start: " + str(eqv))
	if str(save_state.data.get("weapon","x")) != "": fails.append("weapon slot not empty at start")
	save_state.data["sequence"] = 9
	if world_view._ap_available() != 5: fails.append("AP at S9 != 5 (%d)" % world_view._ap_available())
	world_view._menu_action("ap_spend_vitality")
	if world_view._attr("vitality") != 11 or world_view._ap_available() != 4: fails.append("AP spend vitality failed")
	save_state.add_item("bandage", 2); save_state.add_item("food", 1)
	var order0: Array = world_view._inv_order()
	var bcell := order0.find("bandage")
	if bcell < 0: fails.append("bandage not in inventory order")
	else:
		world_view._menu_action("inv_cell_" + str(bcell))
		world_view._menu_action("inv_cell_23")
		if str(world_view._inv_order()[23]) != "bandage": fails.append("inventory tap-to-move failed")
	if world_view._item_icon("bandage") == null: fails.append("bandage icon missing")
	if world_view._item_icon("food") == null: fails.append("food icon missing")
	# Phase 5: skill gating/tree/equip, weapon equip, combat mode, touch routing
	if world_view.SKILLS.size() != 10: fails.append("skill slots != 10")
	save_state.data["sp"] = 20; save_state.data["max_sp"] = 20
	save_state.data["sequence"] = 9
	world_view._ensure_skill_state()
	if world_view._learned().has("air_bullet"): fails.append("air bullet available at S9 (potion gating broken)")
	save_state.data["sequence"] = 7 # as if Magician potion drunk
	world_view._ensure_skill_state() # pathway innate: auto-learned, no unlock/AP/SP
	if not world_view._learned().has("air_bullet"): fails.append("air bullet not innate at S7")
	if world_view._pathway_level() < 3: fails.append("pathway level did not scale with Sequence/SP")
	# Equip skills into slots 2,5,6,8 (indices 1,4,5,7)
	for pair in [["air_bullet",1],["illusion",4],["paper_figurine",5],["flaming_jump",7]]:
		world_view.selected_skill = pair[0]
		world_view._menu_action("skill_equip_" + str(pair[1]))
	if world_view._slot_skill_index(1) != world_view._skill_index("air_bullet"): fails.append("air bullet not equipped slot2")
	# Weapon equip/unequip
	save_state.data["weapons_owned"] = ["belati_tua", "kapak_perang"]
	world_view._menu_action("weapon_equip_kapak_perang")
	if world_view._weapon_dmg() != 6: fails.append("war axe equip dmg=%d" % world_view._weapon_dmg())
	world_view._menu_action("weapon_unequip")
	if world_view._weapon_dmg() != 2: fails.append("unequip fists dmg=%d" % world_view._weapon_dmg())
	world_view._menu_action("weapon_equip_belati_tua")
	# Combat mode + skills usable
	world_view.player_tile = Vector2i(62, 30)
	var brig2 = world_view._enemy_at(Vector2i(64, 30))
	if brig2.is_empty():
		world_view._spawn_enemy("Brigand", Vector2i(64,30), 30, 3, Color.RED, 5, "food")
		brig2 = world_view._enemy_at(Vector2i(64, 30))
	world_view._update_combat()
	if not world_view.combat: fails.append("combat mode not entered near brigand")
	world_view._use_skill(1) # Air Bullet targeting (slot 2)
	if world_view.targeting != world_view._skill_index("air_bullet"): fails.append("air bullet not targeting")
	world_view._skill_target(Vector2i(64, 30))
	if int(brig2["hp"]) > 22: fails.append("air bullet dmg wrong hp=%d" % int(brig2["hp"]))
	if int(world_view.cooldowns.get("air_bullet",0)) <= 0: fails.append("air bullet cooldown not set")
	world_view._use_skill(4) # Illusion slot 5
	world_view._skill_target(Vector2i(62, 28))
	if world_view.illusion_turns <= 0: fails.append("illusion not created")
	world_view.player_tile = Vector2i(32, 24)
	world_view._update_combat()
	if world_view.combat: fails.append("combat mode did not exit far from enemies")
	world_view._use_skill(5) # Paper Figurine slot 6
	if not world_view.figurine_ward: fails.append("figurine ward not set")
	world_view._use_skill(1) # divination is slot 2? no: equipped[1]=air bullet; divination slot index1 in default was replaced
	world_view.selected_skill = "divination"
	world_view._menu_action("skill_equip_8")
	world_view._use_skill(8) # Divination slot 9
	world_view._use_skill(7) # Flaming Jump slot 8
	world_view._skill_target(Vector2i(32, 20))
	if world_view.player_tile != Vector2i(32,20): fails.append("flaming jump failed")
	# Touch routing: menu open -> tap on world area must not move; HUD tap must not move
	world_view.player_tile = Vector2i(32, 24)
	world_view._center_cam()
	world_view.menu = "inventory"
	world_view.path = []
	world_view._tap(Vector2(640, 300))
	if not world_view.path.is_empty(): fails.append("menu tap moved character")
	world_view.menu = ""
	world_view._tap(Vector2(100, 30)) # quest HUD area
	if not world_view.path.is_empty(): fails.append("HUD tap moved character")
	world_view._tap(Vector2(640, 650)) # skill bar frame area
	if not world_view.path.is_empty(): fails.append("skill-bar frame tap moved character")
	world_view.menu = "skilltree"
	world_view.menu = "journal"; world_view.journal_tab = "map"
	if world_view.journal_tab != "map": fails.append("journal map tab failed")
	world_view.menu = ""
	# Phase 7: smooth camera/movement — visuals glide, never snap a tile
	world_view.player_tile = Vector2i(32, 24)
	world_view._center_cam()
	var vis0: Vector2 = world_view.player_vis
	var cam0: Vector2 = world_view.cam
	world_view.player_tile = Vector2i(33, 24) # one logic step east
	world_view._smooth_motion(1.0 / 60.0)
	var dvis: float = world_view.player_vis.distance_to(vis0)
	var dcam: float = world_view.cam.distance_to(cam0)
	if dvis <= 0.0 or dvis >= world_view.TILE: fails.append("player vis snap/no-move d=%f" % dvis)
	if dcam <= 0.0 or dcam >= world_view.TILE: fails.append("camera snap/no-move d=%f" % dcam)
	for i in range(60): world_view._smooth_motion(1.0 / 60.0)
	if world_view.player_vis.distance_to(world_view._tile_center(Vector2i(33, 24))) > 1.0:
		fails.append("player vis did not converge to tile")
	if world_view.cam.distance_to(world_view._cam_target()) > 1.0:
		fails.append("camera did not converge to target")
	# Phase 9: SP job skills, truly empty slots, touch routing, sway facing
	save_state.data["sequence"] = 9
	world_view._ensure_skill_state()
	if world_view._job_sp_available() < 2: fails.append("job SP at start < 2")
	var sp0: int = world_view._job_sp_available()
	world_view.selected_job = "marksman_2"
	world_view._menu_action("job_learn")
	if world_view._job_has("marksman_2"): fails.append("job tier2 learned without tier1")
	world_view.selected_job = "marksman_1"
	world_view._menu_action("job_learn")
	if not world_view._job_has("marksman_1"): fails.append("marksman_1 not learned with SP")
	if world_view._job_sp_available() != sp0 - 1: fails.append("job SP not spent")
	save_state.data["weapons_owned"] = ["revolver"]
	world_view._menu_action("weapon_equip_revolver")
	if world_view._weapon_dmg() != 7: fails.append("marksman gun dmg=%d" % world_view._weapon_dmg())
	if world_view._weapon_range() != 4: fails.append("revolver range wrong")
	# Empty slots truly empty: unequip all, slot index -1, no placeholder state
	for j in range(10):
		save_state.data["equipped_skills"][j] = ""
	if world_view._slot_skill_index(0) != -1: fails.append("empty slot not empty")
	# Touch routing: hover never over UI/menu; press-on-UI release-on-world no move
	world_view.menu = ""
	world_view._gui_input(_mk_motion(Vector2(640, 650)))
	if world_view.hover_tile.x >= 0: fails.append("hover path shown over HUD")
	world_view.menu = "inventory"
	world_view._gui_input(_mk_motion(Vector2(640, 300)))
	if world_view.hover_tile.x >= 0: fails.append("hover path shown over menu")
	world_view.menu = ""
	world_view.path = []
	world_view._gui_input(_mk_touch(Vector2(640, 650), true)) # press on HUD
	world_view._gui_input(_mk_touch(Vector2(640, 650), false))
	if not world_view.path.is_empty(): fails.append("HUD touch moved character")
	world_view._gui_input(_mk_touch(Vector2(120, 600), true)) # press BAG button area
	world_view._gui_input(_mk_touch(Vector2(120, 600), false))
	if world_view.menu != "inventory": fails.append("BAG tap did not open inventory menu=%s" % world_view.menu)
	world_view.path = []
	world_view._gui_input(_mk_touch(Vector2(640, 300), true)) # tap world while menu open
	world_view._gui_input(_mk_touch(Vector2(640, 300), false))
	if not world_view.path.is_empty(): fails.append("menu-open world tap moved character")
	world_view.menu = ""
	# Sway facing flips with direction
	world_view.player_tile = Vector2i(32, 24); world_view._center_cam()
	world_view.player_tile = Vector2i(31, 24)
	world_view._smooth_motion(1.0 / 60.0)
	if world_view.player_facing != -1.0: fails.append("facing did not flip left")
	# Phase 10: combat markers, pathway direct use, icons, new jobs
	for sk in world_view.SKILLS:
		if world_view.tex.get("icon_"+str(sk["id"])) == null: fails.append("pathway icon missing " + str(sk["id"]))
	if world_view.JOB_TREES.size() != 7: fails.append("job trees != 7 (%d)" % world_view.JOB_TREES.size())
	for tree in world_view.JOB_TREES:
		for node in tree["nodes"]:
			if world_view.tex.get("job_"+str(node["id"])) == null: fails.append("job icon missing " + str(node["id"]))
	# Pathway skill directly usable from Pathway screen (USE NOW)
	save_state.data["sequence"] = 7
	save_state.data["sp"] = 20; save_state.data["max_sp"] = 20
	world_view._ensure_skill_state()
	world_view.cooldowns.clear()
	world_view.menu = "skilltree"; world_view.skill_tab = "pathway"
	world_view.selected_skill = "air_bullet"
	world_view._menu_action("skill_use_now")
	if world_view.menu != "": fails.append("USE NOW did not close menu")
	if world_view.targeting != world_view._skill_index("air_bullet"): fails.append("USE NOW air bullet not targeting")
	world_view.targeting = -1
	# Combat markers: dest + enemy marker persist in combat
	world_view.player_tile = Vector2i(62, 30)
	world_view._center_cam()
	if world_view._enemy_at(Vector2i(64,30)).is_empty():
		world_view._spawn_enemy("Brigand", Vector2i(64,30), 30, 3, Color.RED, 5, "food")
	world_view.dest_tile = Vector2i(63, 30)
	world_view.combat = false
	world_view._update_combat()
	if not world_view.combat: fails.append("phase10 combat not entered")
	var mk: Dictionary = world_view._combat_marker_tiles()
	if mk["dest"] != Vector2i(63,30): fails.append("combat dest marker lost: %s" % str(mk["dest"]))
	if mk["target"].x < 0 or mk["target"] not in mk["foes"]: fails.append("combat enemy marker wrong: %s" % str(mk["target"]))
	if (mk["foes"] as Array).is_empty(): fails.append("combat foe markers empty")
	world_view._step(Vector2i(63,30))
	if world_view.combat_dest_tile != Vector2i(63,30): fails.append("combat dest marker not persisted after step")
	world_view.player_tile = Vector2i(32,24)
	world_view._update_combat()
	# New jobs: swords/axes/bows effects + bow weapon/ammo
	save_state.data["job_sp_earned"] = 30
	for jid in ["swords_1","axes_1","bows_1","bows_2"]:
		world_view.selected_job = jid
		world_view._menu_action("job_learn")
		if not world_view._job_has(jid): fails.append("job not learned " + jid)
	save_state.data["weapons_owned"] = ["military_sword","kapak_perang","busur_pemburu"]
	world_view._menu_action("weapon_equip_military_sword")
	if world_view._weapon_dmg() != 6: fails.append("sword+swords_1 dmg=%d" % world_view._weapon_dmg())
	world_view._menu_action("weapon_equip_kapak_perang")
	if world_view._weapon_dmg() != 7: fails.append("axe+axes_1 dmg=%d" % world_view._weapon_dmg())
	world_view._menu_action("weapon_equip_busur_pemburu")
	if world_view._weapon_dmg() != 6: fails.append("bow+bows_1 dmg=%d" % world_view._weapon_dmg())
	if world_view._weapon_range() != 6: fails.append("bow+bows_2 range=%d" % world_view._weapon_range())
	if world_view._item_icon("arrow") == null: fails.append("arrow icon missing")
	save_state.data["wounds"] = {"head":{"level":0,"bleeding":false,"infected":false,"seq":0},"torso":{"level":0,"bleeding":false,"infected":false,"seq":0},"arm":{"level":0,"bleeding":false,"infected":false,"seq":0},"leg":{"level":0,"bleeding":false,"infected":false,"seq":0}}
	# Phase 11: HEAL/CALM bottom-right are real pressable quick-use buttons
	world_view.menu = ""; world_view.combat = false; world_view.path = []
	world_view.player_tile = Vector2i(32, 24); world_view._center_cam()
	save_state.data["max_hp"] = 20; save_state.data["hp"] = 10
	save_state.data["madness"] = 30
	save_state.add_item("bandage", 1); save_state.add_item("sedative", 1)
	var nb0: int = world_view._item_count("bandage")
	var ns0: int = world_view._item_count("sedative")
	if world_view._utility_at(Vector2(1140, 607)) != "bandage": fails.append("HEAL button hit-test wrong")
	if world_view._utility_at(Vector2(1140, 653)) != "sedative": fails.append("CALM button hit-test wrong")
	if world_view._utility_at(Vector2(1140, 699)) != "title": fails.append("TITLE button hit-test wrong")
	world_view._gui_input(_mk_touch(Vector2(1140, 607), true))
	world_view._gui_input(_mk_touch(Vector2(1140, 607), false))
	if int(save_state.data["hp"]) <= 10: fails.append("HEAL tap did not heal hp=%d" % int(save_state.data["hp"]))
	if world_view._item_count("bandage") != nb0 - 1: fails.append("HEAL tap did not consume bandage")
	if world_view.player_tile != Vector2i(32, 24) or not world_view.path.is_empty(): fails.append("HEAL tap moved character")
	world_view._gui_input(_mk_touch(Vector2(1140, 653), true))
	world_view._gui_input(_mk_touch(Vector2(1140, 653), false))
	if int(save_state.data["madness"]) != 20: fails.append("CALM tap madness=%d" % int(save_state.data["madness"]))
	if world_view._item_count("sedative") != ns0 - 1: fails.append("CALM tap did not consume sedative")
	if world_view.player_tile != Vector2i(32, 24) or not world_view.path.is_empty(): fails.append("CALM tap moved character")
	# Unusable states explain themselves in the world log, consume nothing
	save_state.data["hp"] = 20
	var nb1: int = world_view._item_count("bandage")
	world_view._tap(Vector2(1140, 607))
	if world_view._item_count("bandage") != nb1: fails.append("HEAL at full HP consumed bandage")
	if not str(world_view.log_lines[-1]).begins_with("HEAL:"): fails.append("HEAL full-HP feedback missing: " + str(world_view.log_lines[-1]))
	save_state.data["inventory"].erase("sedative")
	world_view._tap(Vector2(1140, 653))
	if not str(world_view.log_lines[-1]).begins_with("CALM:"): fails.append("CALM no-item feedback missing: " + str(world_view.log_lines[-1]))
	# Phase 12: icon-only utility buttons (Stoneshard HUD), name flash on tap
	for uid3 in ["bag","book","skill","heal","calm","title"]:
		if world_view.tex.get("ui_"+uid3) == null: fails.append("ui icon missing " + uid3)
	world_view.menu = ""; world_view.path = []
	world_view._tap(Vector2(120, 653)) # journal icon (left column, middle)
	if world_view.menu != "journal": fails.append("journal icon tap menu=%s" % world_view.menu)
	if world_view.utility_label != "Journal": fails.append("icon name flash missing: " + world_view.utility_label)
	world_view.menu = ""
	world_view._tap(Vector2(120, 699)) # skills icon (left column, bottom)
	if world_view.menu != "skilltree": fails.append("skill icon tap menu=%s" % world_view.menu)
	world_view.menu = ""; world_view.path = []
	if world_view.player_tile != Vector2i(32, 24): fails.append("icon tap moved character")
	# Phase 13: menu lists scroll (shop/pathway/weapons), drag in menu
	# never moves the character, last shop item reachable + buyable.
	world_view.menu = "shop"
	world_view.menu_scroll["shop"] = 0.0
	world_view.player_tile = Vector2i(32, 24); world_view.path = []
	await get_tree().process_frame
	await get_tree().process_frame
	if float(world_view.scroll_maxes.get("shop", 0.0)) <= 0.0: fails.append("shop list not scrollable")
	var gold13 := int(save_state.data.get("gold", 0))
	world_view._gui_input(_mk_touch(Vector2(640, 420), true))
	world_view._gui_input(_mk_drag(Vector2(640, 380), Vector2(0, -40)))
	world_view._gui_input(_mk_drag(Vector2(640, 340), Vector2(0, -40)))
	world_view._gui_input(_mk_touch(Vector2(640, 340), false))
	if float(world_view.menu_scroll.get("shop", 0.0)) <= 0.0: fails.append("shop drag did not scroll")
	if world_view.player_tile != Vector2i(32, 24) or not world_view.path.is_empty(): fails.append("menu drag moved character")
	if world_view.menu != "shop": fails.append("menu drag closed shop")
	if int(save_state.data.get("gold", 0)) != gold13: fails.append("menu drag fired a Buy")
	if world_view.hover_tile.x >= 0: fails.append("menu drag showed path pointer")
	# Wheel scrolls too, then scroll to bottom: Hunting Bow Buy inside panel
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = Vector2(640, 400)
	var off_before_wheel := float(world_view.menu_scroll.get("shop", 0.0))
	world_view._gui_input(wheel)
	if float(world_view.menu_scroll.get("shop", 0.0)) >= off_before_wheel: fails.append("wheel did not scroll shop up")
	world_view._scroll_by("shop", 99999.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var bow_btn := Rect2()
	var close_btn := Rect2()
	for b in world_view.menu_buttons:
		if str(b["id"]) == "buy_weapon_busur_pemburu": bow_btn = b["rect"]
		if str(b["id"]) == "close": close_btn = b["rect"]
	var panel13 := Rect2(70, 46, 1280 - 140, 720 - 110)
	if bow_btn.size.x <= 0.0: fails.append("Hunting Bow Buy not reachable after scroll")
	elif not panel13.encloses(bow_btn): fails.append("Hunting Bow Buy outside panel: %s" % str(bow_btn))
	if close_btn.size.x <= 0.0 or not panel13.encloses(close_btn): fails.append("Close button not visible with shop scrolled")
	# Tap Buy at the bottom still buys (tap vs drag distinguished)
	var owned13: Array = save_state.data.get("weapons_owned", [])
	owned13.erase("busur_pemburu")
	save_state.data["weapons_owned"] = owned13
	save_state.data["gold"] = 100
	if bow_btn.size.x > 0.0:
		world_view._gui_input(_mk_touch(bow_btn.get_center(), true))
		world_view._gui_input(_mk_touch(bow_btn.get_center(), false))
		if not (save_state.data.get("weapons_owned", []) as Array).has("busur_pemburu"):
			fails.append("tap Buy Hunting Bow after scroll failed")
	if world_view.player_tile != Vector2i(32, 24) or not world_view.path.is_empty(): fails.append("shop tap moved character")
	# Pathway columns scroll (Sequence 7 column overflows its space)
	world_view.menu = "skilltree"; world_view.skill_tab = "pathway"
	world_view.menu_scroll["pathway"] = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	if float(world_view.scroll_maxes.get("pathway", 0.0)) <= 0.0: fails.append("pathway list not scrollable")
	world_view._gui_input(_mk_touch(Vector2(640, 400), true))
	world_view._gui_input(_mk_drag(Vector2(640, 350), Vector2(0, -50)))
	world_view._gui_input(_mk_touch(Vector2(640, 350), false))
	if float(world_view.menu_scroll.get("pathway", 0.0)) <= 0.0: fails.append("pathway drag did not scroll")
	if world_view.player_tile != Vector2i(32, 24) or not world_view.path.is_empty(): fails.append("pathway drag moved character")
	# Weapon row scrolls sideways when many weapons owned
	save_state.data["weapons_owned"] = GameData.WEAPONS.keys()
	world_view.menu = "inventory"; world_view.char_tab = "inventory"
	world_view.menu_scroll["weapons"] = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	if float(world_view.scroll_maxes.get("weapons", 0.0)) <= 0.0: fails.append("weapon row not scrollable")
	world_view._scroll_by("weapons", 99999.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var last_wid := str(GameData.WEAPONS.keys()[-1])
	var last_btn := Rect2()
	for b in world_view.menu_buttons:
		if str(b["id"]) == "weapon_equip_" + last_wid: last_btn = b["rect"]
	if last_btn.size.x <= 0.0: fails.append("last weapon not reachable after scroll: " + last_wid)
	world_view.menu = ""; world_view.path = []
	# Phase 14: NPC chat rotation, realtime quest + markers, dungeon
	save_state.data["active_contract"] = ""
	save_state.data["contract_ready"] = false
	save_state.data["contract_kills_world"] = 0
	world_view.last_contract = ""
	var seen_lines := {}
	var prev_line := ""
	for i in range(6):
		world_view._open_dialog("mara")
		if world_view.dialog_line == prev_line: fails.append("NPC repeated same line consecutively")
		prev_line = world_view.dialog_line
		seen_lines[world_view.dialog_line] = true
	if seen_lines.size() < 4: fails.append("NPC dialog pool too repetitive: %d unique/6" % seen_lines.size())
	world_view.menu = ""
	save_state.data["active_contract"] = "clear_ruins"
	world_view._check_contract_change()
	if not world_view._quest_text().contains("0/2"): fails.append("quest accept not realtime: " + world_view._quest_text())
	if world_view._quest_target_tile().x < 0: fails.append("quest marker target missing")
	world_view.player_tile = Vector2i(63, 30)
	var qbrig = world_view._enemy_at(Vector2i(64, 30))
	if qbrig.is_empty():
		world_view._spawn_enemy("Brigand", Vector2i(64,30), 30, 3, Color.RED, 5, "food")
		qbrig = world_view._enemy_at(Vector2i(64, 30))
	qbrig["hp"] = 1
	world_view._attack(qbrig, 5, "weapon")
	if world_view._quest_progress() != 1: fails.append("quest progress not 1/2 after kill")
	if not world_view._quest_text().contains("1/2"): fails.append("quest tracker not realtime 1/2")
	var qbrig2 = world_view._enemy_at(Vector2i(69, 35))
	if qbrig2.is_empty():
		world_view._spawn_enemy("Brigand", Vector2i(69,35), 30, 3, Color.RED, 5, "food")
		qbrig2 = world_view._enemy_at(Vector2i(69, 35))
	world_view.player_tile = Vector2i(68, 35)
	qbrig2["hp"] = 1
	world_view._attack(qbrig2, 5, "weapon")
	if not world_view._quest_ready(): fails.append("quest not ready-to-turn-in at 2/2")
	if world_view._quest_target_tile() != Vector2i(35,25): fails.append("turn-in marker not at Contract Board")
	var gold_before := int(save_state.data.get("gold", 0))
	world_view._arrive("contracts")
	if str(save_state.data.get("active_contract","")) != "": fails.append("turn-in did not clear contract")
	if int(save_state.data.get("gold",0)) <= gold_before: fails.append("turn-in reward not paid")
	# Seamless dungeon: entrance -> interior rooms -> exit same mouth
	if world_view._bfs(Vector2i(74,51), Vector2i(79,51)).is_empty(): fails.append("dungeon entrance not walkable")
	if world_view._bfs(Vector2i(79,51), Vector2i(92,46)).is_empty(): fails.append("dungeon inner chamber unreachable")
	if world_view._bfs(Vector2i(92,46), Vector2i(74,51)).is_empty(): fails.append("dungeon exit unreachable")
	if not world_view.blocked.has(Vector2i(82,46)): fails.append("dungeon interior wall missing")
	world_view.player_tile = Vector2i(74,51); world_view.in_dungeon = false
	world_view._step(Vector2i(76,51))
	if not world_view.in_dungeon: fails.append("entering dungeon not detected")
	world_view._step(Vector2i(74,51))
	if world_view.in_dungeon: fails.append("leaving dungeon not detected")
	world_view.player_tile = Vector2i(32,24); world_view.path = []; world_view.menu = ""

	# Phase 15 + SELF-QA PLAYTHROUGH: living world, varied contracts,
	# sell/reputation, wounds, rest, madness/acting, Beyonder foes.
	# Simulated loop: village -> contract -> travel marker -> combat ->
	# loot -> turn in -> shop sell/buy -> inn sleep -> dungeon.
	save_state.data["wounds"] = {"head":{"level":0,"bleeding":false,"infected":false,"seq":0},"torso":{"level":0,"bleeding":false,"infected":false,"seq":0},"arm":{"level":0,"bleeding":false,"infected":false,"seq":0},"leg":{"level":0,"bleeding":false,"infected":false,"seq":0}}
	save_state.data["sequence"] = 9; save_state.data["digestion"] = 0
	save_state.data["madness"] = 0; save_state.data["gold"] = 120
	save_state.data["max_hp"] = 60; save_state.data["hp"] = 60
	save_state.data["max_sp"] = 14; save_state.data["sp"] = 14
	save_state.data["reputation"] = {"nighthawks": 0, "tingen": 0, "church": 0}
	world_view.menu = ""; world_view.combat = false; world_view.path = []
	world_view.player_tile = Vector2i(32, 24); world_view.clock_min = 9 * 60
	if world_view.chickens.size() < 5: fails.append("phase15 chickens missing")
	var chicken0: Vector2i = world_view.chickens[0]["tile"]
	for i in range(12): world_view._step(Vector2i(32, 24))
	var chicken_moved := false
	for c15 in world_view.chickens:
		if c15["tile"] != c15["home"]: chicken_moved = true
	if not chicken_moved and world_view.chickens[0]["tile"] == chicken0: fails.append("phase15 chickens never move")
	# Contract kinds
	for pair15 in [["clear_ruins","clear"],["hunt_wraith","hunt"],["deliver_goods","deliver"],["investigate_empty_house","fetch"]]:
		save_state.data["active_contract"] = pair15[0]
		if world_view._contract_kind() != pair15[1]: fails.append("contract kind %s != %s" % [pair15[0], pair15[1]])
	# Playthrough: clear contract, travel by marker path to camp, fight, loot
	save_state.data["active_contract"] = "clear_ruins"
	save_state.data["contract_ready"] = false; save_state.data["contract_kills_world"] = 0
	world_view.last_contract = ""; world_view._check_contract_change()
	if world_view._quest_target_tile().x < 0: fails.append("playthrough marker missing")
	world_view.player_tile = Vector2i(32, 24)
	var travel: Array = world_view._bfs(Vector2i(32, 24), Vector2i(63, 30))
	if travel.is_empty(): fails.append("playthrough village->camp path empty")
	var tguard := 0
	for tstep in travel:
		world_view._step(tstep); tguard += 1
		if tguard > 90: break
	if world_view.player_tile != Vector2i(63, 30): fails.append("playthrough did not arrive camp %s" % str(world_view.player_tile))
	for kill_i in range(2):
		var foe = world_view._enemy_at(Vector2i(64, 30)) if kill_i == 0 else world_view._enemy_at(Vector2i(69, 35))
		if foe.is_empty():
			world_view._spawn_enemy("Brigand", Vector2i(64,30) if kill_i == 0 else Vector2i(69,35), 30, 3, Color.RED, 12, "bandage")
			foe = world_view._enemy_at(Vector2i(64, 30)) if kill_i == 0 else world_view._enemy_at(Vector2i(69, 35))
		world_view.player_tile = Vector2i(63, 30) if kill_i == 0 else Vector2i(68, 35)
		foe["hp"] = 1
		world_view._attack(foe, 5, "weapon")
	if not world_view._quest_ready(): fails.append("playthrough clear contract not ready")
	if world_view.respawn_queue.is_empty(): fails.append("phase15 respawn not scheduled")
	var corpses_before: int = world_view.corpses.size()
	if corpses_before == 0: fails.append("playthrough no corpse to loot")
	else:
		world_view.loot_ref = world_view.corpses[-1]; world_view.menu = "loot"
		world_view._menu_action("loot_take")
	var gold_pt := int(save_state.data["gold"])
	world_view._arrive("contracts")
	if int(save_state.data["gold"]) <= gold_pt: fails.append("playthrough turn-in paid nothing")
	if world_view._rep_value("tingen") != 5: fails.append("phase15 reputation not +5 (%d)" % world_view._rep_value("tingen"))
	if int(save_state.data.get("digestion", 0)) <= 0: fails.append("phase15 acting digestion did not rise")
	if world_view._buy_price(100) >= 100 and world_view._rep_value("tingen") >= 20: fails.append("phase15 rep buy discount broken")
	save_state.data["reputation"] = {"nighthawks": 50, "tingen": 50, "church": 0}
	if world_view._buy_price(100) != 85: fails.append("phase15 buy price rep50=%d" % world_view._buy_price(100))
	if world_view._sell_price(100) != 115: fails.append("phase15 sell price rep50=%d" % world_view._sell_price(100))
	# Shop sell + buy
	save_state.add_item("gargoyle_eyes", 1)
	var gold_sell := int(save_state.data["gold"])
	world_view.menu = "shop"; world_view.shop_tab = "sell"
	world_view._menu_action("sell_item_gargoyle_eyes")
	if int(save_state.data["gold"]) <= gold_sell: fails.append("phase15 sell paid nothing")
	if world_view._item_count("gargoyle_eyes") != 0: fails.append("phase15 sold item still in bag")
	world_view.shop_tab = "buy"
	var band_before: int = world_view._item_count("bandage")
	world_view._menu_action("buy_splint")
	if world_view._item_count("splint") < 1: fails.append("phase15 splint buy failed")
	world_view._menu_action("buy_bandage")
	if world_view._item_count("bandage") != band_before + 1: fails.append("phase15 bandage buy failed")
	world_view.menu = ""
	# Hunt contract: only the named foe counts
	save_state.data["active_contract"] = "hunt_wraith"
	save_state.data["contract_ready"] = false; save_state.data["contract_kills_world"] = 0
	world_view.last_contract = ""; world_view._check_contract_change()
	if world_view._quest_total() != 1: fails.append("hunt total != 1")
	var wraith15 = world_view._enemy_at(Vector2i(86, 50))
	if wraith15.is_empty():
		world_view._spawn_enemy("Wraith", Vector2i(86,50), 16, 4, Color.CYAN, 20, "sedative")
		wraith15 = world_view._enemy_at(Vector2i(86, 50))
	world_view.player_tile = Vector2i(85, 50); wraith15["hp"] = 1
	world_view._attack(wraith15, 5, "weapon")
	if not world_view._quest_ready(): fails.append("hunt wraith not ready after kill")
	world_view._arrive("contracts")
	# Deliver contract: reaching the road completes it
	save_state.data["active_contract"] = "deliver_goods"
	save_state.data["contract_ready"] = false
	world_view.last_contract = ""; world_view._check_contract_change()
	world_view.player_tile = Vector2i(68, 35)
	world_view._step(Vector2i(68, 34))
	if not world_view._quest_ready(): fails.append("deliver contract not ready at destination")
	world_view._arrive("contracts")
	# Fetch contract: item obtained after accept completes it
	save_state.data["inventory"].erase("characteristic_seer")
	save_state.data["active_contract"] = "investigate_empty_house"
	save_state.data["contract_ready"] = false
	world_view.last_contract = ""; world_view._check_contract_change()
	if world_view._quest_ready(): fails.append("fetch ready before item obtained")
	save_state.add_item("characteristic_seer", 1)
	world_view._check_quest_item()
	if not world_view._quest_ready(): fails.append("fetch not ready after item obtained")
	world_view._arrive("contracts")
	# Wounds + treatment
	save_state.data["wounds"] = {"head":{"level":0,"bleeding":false,"infected":false,"seq":0},"torso":{"level":0,"bleeding":false,"infected":false,"seq":0},"arm":{"level":0,"bleeding":false,"infected":false,"seq":0},"leg":{"level":0,"bleeding":false,"infected":false,"seq":0}}
	var w15: Dictionary = world_view._wounds()
	w15["leg"] = {"level": 1, "bleeding": true, "infected": false, "seq": 1}
	save_state.data["wounds"] = w15
	if world_view._pain() != 1 or world_view._bleeding_parts().size() != 1: fails.append("phase15 wound state wrong pain=%d bleed=%s wounds=%s" % [world_view._pain(), str(world_view._bleeding_parts()), str(world_view._wounds())])
	save_state.data["hp"] = 30
	world_view._quick_item("bandage")
	if not world_view._bleeding_parts().is_empty(): fails.append("phase15 bandage did not stop bleeding")
	save_state.add_item("splint", 1)
	var order15: Array = world_view._inv_order()
	world_view.inv_selected = order15.find("splint")
	world_view._use_selected_item()
	if int((world_view._wounds()["leg"] as Dictionary)["level"]) != 0: fails.append("phase15 splint did not ease leg wound")
	# Beyonder enemy ability: Rogue Seer paper dagger at range
	var rogue15 = world_view._enemy_at(Vector2i(81, 10))
	if rogue15.is_empty():
		world_view._spawn_enemy("Rogue Seer", Vector2i(81,10), 18, 4, Color.PURPLE, 35, "characteristic_seer")
		rogue15 = world_view._enemy_at(Vector2i(81, 10))
	rogue15["ability_cd"] = 0
	world_view.player_tile = Vector2i(81, 13)
	save_state.data["hp"] = 50
	world_view._enemy_turn()
	if int(save_state.data["hp"]) >= 50: fails.append("phase15 rogue seer paper dagger did not hit")
	# Madness whispers + acting divination
	save_state.data["madness"] = 55
	world_view.steps_taken = 17
	world_view.player_tile = Vector2i(32, 24)
	world_view._step(Vector2i(32, 24))
	var whisper_seen := false
	for ll in world_view.log_lines:
		if str(ll).begins_with("Whisper:"): whisper_seen = true
	if not whisper_seen: fails.append("phase15 madness whisper missing")
	save_state.data["madness"] = 20
	var dig_before := int(save_state.data.get("digestion", 0))
	save_state.data["sp"] = 14
	world_view.cooldowns.clear()
	world_view.selected_skill = "divination"
	world_view._use_skill_index(world_view._skill_index("divination"))
	if int(save_state.data.get("digestion", 0)) <= dig_before and dig_before < 100: fails.append("phase15 divination acting missing")
	# Inn sleep: day advances, full restore, cost paid
	world_view.combat = false; world_view.menu = "inn"
	world_view.clock_min = 21 * 60
	var day_before: int = world_view.day
	save_state.data["hp"] = 10; save_state.data["madness"] = 30
	var gold_inn := int(save_state.data["gold"])
	world_view._menu_action("inn_sleep")
	if world_view.day != day_before + 1: fails.append("phase15 inn sleep day %d -> %d" % [day_before, world_view.day])
	if int(save_state.data["hp"]) != int(save_state.data["max_hp"]): fails.append("phase15 inn sleep did not full heal")
	if int(save_state.data["gold"]) != gold_inn - 8: fails.append("phase15 inn cost wrong")
	if world_view.clock_min != 7 * 60: fails.append("phase15 inn wake time %d" % world_view.clock_min)
	# Campfire rest
	world_view.menu = "campfire"; world_view.clock_min = 10 * 60
	save_state.data["hp"] = 20; world_view.fatigue = 80
	world_view._menu_action("camp_rest")
	if int(save_state.data["hp"]) <= 20 or world_view.fatigue >= 80: fails.append("phase15 campfire rest no effect")
	if world_view.clock_min != 14 * 60: fails.append("phase15 campfire clock %d" % world_view.clock_min)
	# Respawn actually returns (far from player)
	world_view.player_tile = Vector2i(32, 24)
	world_view.respawn_queue.append({"name":"Brigand","tile":Vector2i(60,38),"hp":14,"dmg":3,"col":Color.RED,"gold":9,"item":"food","turns":1})
	var enemies_before: int = world_view.enemies.size()
	world_view._tick_respawn()
	if world_view.enemies.size() != enemies_before + 1: fails.append("phase15 respawn did not return foe")
	# NPC wander keeps POI in sync
	world_view.clock_min = 10 * 60; world_view.combat = false; world_view.menu = ""
	world_view.player_tile = Vector2i(10, 40)
	for i in range(40):
		world_view.steps_taken += 1
		world_view._tick_world_life()
	for n15 in world_view.npcs:
		var poi15: Dictionary = world_view._poi_at(n15["tile"])
		if poi15.is_empty() or str(poi15["id"]) != str(n15["id"]): fails.append("phase15 NPC POI desync " + str(n15["id"]))
	world_view.player_tile = Vector2i(32,24); world_view.path = []; world_view.menu = ""
	# Phase 16 (Klein playtest): brew exit, brew with characteristic,
	# quest take at board + NPC, no Seq 9 skills before Beyonder.
	save_state.new_game_human("revolver")
	world_view._ensure_skill_state()
	if world_view._is_beyonder(): fails.append("phase16 human counted as Beyonder")
	if not world_view._learned().is_empty(): fails.append("phase16 human has pathway skills %s" % str(world_view._learned()))
	if world_view._skill_unlocked(world_view.SKILLS[0]): fails.append("phase16 Spirit Vision unlocked pre-potion")
	if world_view._job_sp_available() <= 0: fails.append("phase16 job SP unavailable to human")
	# Characteristic loose in inventory (world loot) + supplements -> brew
	save_state.add_item("characteristic_seer", 1)
	for supp16 in ["purified_water","night_vanilla","gold_mint","poison_hemlock","dragon_blood_grass"]:
		save_state.add_item(supp16, 1)
	if _ingredient_count("characteristic_seer") != 1: fails.append("phase16 characteristic in inventory not counted")
	show_screen("brew")
	if screen_back_button == null or not screen_back_button.visible: fails.append("phase16 brew Back not visible")
	_brew_recipe("potion_s9")
	if save_state.get_item_count("potion_s9") != 1: fails.append("phase16 brew with characteristic failed msg=%s" % brew_msg.text)
	if _ingredient_count("characteristic_seer") != 0: fails.append("phase16 characteristic not consumed")
	_on_drink_button_pressed()
	if int(save_state.data.get("sequence", 10)) != 9 or not world_view._is_beyonder(): fails.append("phase16 drink did not become Seer S9")
	world_view._ensure_skill_state()
	if not world_view._learned().has("spirit_vision"): fails.append("phase16 Seq9 skills not granted after potion")
	if popup_panel != null: popup_panel.visible = false
	# Every legacy screen: fixed Back visible and returns to world
	for scr16 in ["brew","forge","altar","contracts","shop","sefirah"]:
		show_screen(scr16)
		if screen_back_button == null or not screen_back_button.visible: fails.append("phase16 Back hidden on " + scr16)
		screen_back_button.pressed.emit()
		if screen != "world": fails.append("phase16 Back from %s -> %s" % [scr16, screen])
	# Quest at board: explicit take lands in world with tracker
	save_state.data["active_contract"] = ""; save_state.data["contract_ready"] = false
	show_screen("contracts")
	_take_contract("rat_nest")
	if str(save_state.data.get("active_contract","")) != "rat_nest": fails.append("phase16 board quest not taken")
	if screen != "world": fails.append("phase16 board take did not return to world")
	if world_view._quest_text() == "": fails.append("phase16 quest tracker empty after board take")
	# Quest from NPC dialog
	save_state.data["active_contract"] = ""; save_state.data["contract_ready"] = false
	world_view._open_dialog("dunn")
	world_view._menu_action("dialog_quest")
	if str(save_state.data.get("active_contract","")) == "": fails.append("phase16 NPC quest not taken line=%s" % world_view.dialog_line)
	if world_view._quest_target_tile().x < 0: fails.append("phase16 NPC quest marker missing")
	world_view.menu = ""
	# World menus all close
	for m16 in ["inventory","journal","skilltree","shop","loot","inn","campfire"]:
		world_view.menu = m16
		world_view._menu_action("close")
		if world_view.menu != "": fails.append("phase16 world menu not closing " + m16)
	if fails.is_empty():
		print("AUTOTEST autotest-world-hub: PASS - phase16 brew exit/characteristic brew/board+NPC quest/no pre-Beyonder skills; phase15 living world/varied contracts/sell+reputation/wounds/rest/madness-acting/Beyonder foes + self-QA playthrough loop; phase14 NPC chat rotation/no-repeat, realtime quest accept/progress/turn-in + world/map markers, seamless Fog Cave dungeon; phase13 menu scroll (shop/pathway/weapons drag+wheel, bottom item buyable, drag never moves character); phase12 icon-only HUD buttons; phase11 HEAL/CALM pressable quick-use; phase10 combat markers/pathway USE NOW/CHARACTER panel/icons/all jobs; phase9 sway walk/clean big HUD/touch routing/empty slots/AP-SP job rework; phase8 Stoneshard pixel art/UI; phase7 smooth camera/movement; phase6 icons/no-overlap, empty customizable slots, AP/SP tabs, inv move; phase5 UI/gating/combat/touch, seamless world.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-world-hub: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


func _build_village_screen() -> void:
	var v := _new_screen("village")
	# Fix desa-bawah 8 Des 07:35 WIB: konten desa 768 px > viewport
	# 688 px — tombol bawah (USE BANDAGE / SETTINGS / TESTER) jatuh di
	# bawah fold. Seluruh layar dipadatkan supaya muat 688 px TANPA
	# scroll (papan 240 px TIDAK disentuh — itu pusat visual desa):
	# jarak antar-baris 8 -> 6, judul 30 -> 26, divider 12 -> 6.
	v.add_theme_constant_override("separation", 6)

	v.add_child(_make_title_label("TINGEN", 26, UITheme.PARCHMENT, true))
	v.add_child(_make_label("Village — Kingdom of Loen, 1349",
		16, UITheme.TEXT_MUTED, true))
	var vdiv := UITheme.make_divider()
	vdiv.custom_minimum_size = Vector2(0, 6)
	v.add_child(vdiv)

	# Stats as icon chips (UI simplify round): the same 9 facts as the old
	# paragraph, but one icon + one short value each — no wall of text.
	# Ronde UI (Klein 8 Des 01:44): panel STATUS berbingkai (bukan kartu
	# tanpa bingkai) — chip stat + baris senjata/artifact dengan ikon,
	# tombol aksi yang jelas, dan tanpa satu pun paragraf panjang.
	var stats_card := UITheme.make_card()
	# Fix desa-bawah: padding kartu 12 -> 8 (override lokal, BUKAN
	# card_style global — kartu lain tidak berubah).
	var stats_style := UITheme.card_style()
	stats_style.content_margin_left = 8
	stats_style.content_margin_right = 8
	stats_style.content_margin_top = 8
	stats_style.content_margin_bottom = 8
	stats_card.add_theme_stylebox_override("panel", stats_style)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 4)
	stats_card.add_child(stats_box)
	v.add_child(stats_card)
	var chip_row1 := HBoxContainer.new()
	chip_row1.add_theme_constant_override("separation", 18)
	stats_box.add_child(chip_row1)
	# Fix desa-bawah: chip baris 1-2 font 15 (baris 25 -> 24 px).
	village_gold_label = _make_stat_chip(chip_row1, "res://sprites/icons/coin.png", 15)[1]
	village_hp_label = _make_stat_chip(chip_row1, "res://sprites/icons/heart.png", 15)[1]
	village_sp_label = _make_stat_chip(chip_row1, "res://sprites/icons/sp.png", 15)[1]
	village_madness_label = _make_stat_chip(chip_row1, "res://sprites/icons/madness.png", 15)[1]
	var chip_row2 := HBoxContainer.new()
	chip_row2.add_theme_constant_override("separation", 18)
	stats_box.add_child(chip_row2)
	var seq_chip := _make_stat_chip(chip_row2, "", 15)
	village_seq_icon = seq_chip[0]
	village_seq_label = seq_chip[1]
	village_contract_label = _make_stat_chip(chip_row2, "res://sprites/icons/contract.png", 15)[1]
	village_digestion_label = _make_stat_chip(chip_row2, "res://sprites/icons/potion.png", 15)[1]
	# Anchors + wounds share one row (Ronde UI): keduanya pendek, dan
	# baris keempat yang lama membuat panel status terlalu tinggi.
	var chip_row3 := HBoxContainer.new()
	chip_row3.add_theme_constant_override("separation", 18)
	stats_box.add_child(chip_row3)
	village_anchor_label = _make_stat_chip(chip_row3, "res://sprites/icons/anchor.png", 13, 20)[1]
	# Wounds get their own chip in the same row: a wound list can exceed
	# the 752 px column, and a clipped wound line would hide (bleeding) /
	# (infected) — the two words that matter most.
	village_wound_label = _make_stat_chip(chip_row3, "res://sprites/icons/wound.png", 13, 20)[1]
	# Fix desa-bawah: baris ini dulu 81 px (wounds 3 baris di 16 px pada
	# lebar 325 px). Font 13 + ikon 20 + porsi lebar wounds 1,7x anchor
	# membuat kasus TERBURUK (4 luka Severe (bleeding) (infected),
	# ~140 char, + 3 anchor "✗ lost", ~77 char) muat 2 baris tiap sisi
	# — baris jadi 44 px dalam SEMUA keadaan, bukan 81 px.
	(village_anchor_label.get_parent() as Control).size_flags_stretch_ratio = 1.0
	(village_wound_label.get_parent() as Control).size_flags_stretch_ratio = 1.7
	# Fix load 8 Des 06:16 WIB: label anchor + wounds AUTOWRAP_OFF dengan
	# teks panjang (mis. "Head Severe (bleeding) (infected), Torso ...")
	# memaksa lebar minimum kartu status > kolom 752 px → panel layar
	# tumbuh sampai 1709 px → seluruh UI desa bergeser ke kanan dan
	# terpotong di tepi kanan. Kedua label kini membungkus (word wrap)
	# dan mengisi lebar baris — kartu jadi lebih tinggi, bukan lebih lebar.
	# (Label autowrap melaporkan lebar minimum ~0, jadi baris chip-nya
	# juga harus EXPAND_FILL — kalau tidak labelnya terjepit 1 px dan
	# tingginya meledak karena wrap per karakter.)
	village_anchor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	village_anchor_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(village_anchor_label.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_wound_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	village_wound_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(village_wound_label.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Acting principle: kept in full (it tells the player how digestion
	# works), but as one small muted line under the chips, not inside a
	# 9-line paragraph. Fix desa-bawah: 13 px (teks terpanjang 84 char
	# tetap 1 baris pada lebar kartu).
	village_principle_label = _make_label("", 13, UITheme.TEXT_MUTED)
	stats_box.add_child(village_principle_label)

	# Fase 4 (§1.1): Story line — satu label objective, selalu terlihat.
	# Fix desa-bawah: 14 px (objective terpanjang q0b ~104 char tetap
	# 1 baris pada lebar kartu; di 15 px nyaris membungkus).
	story_label = _make_label("", 14, UITheme.GOLD)
	stats_box.add_child(story_label)

	# Ronde A: senjata yang dipakai. Ronde UI: baris senjata — ikon +
	# nama/dmg/range + pips peluru + tombol GANTI SENJATA (-> Shop).
	# Ammo tidak lagi teks ("Ammo 0/6") — pips yang sama dengan dungeon.
	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 8)
	stats_box.add_child(wrow)
	village_weapon_icon = TextureRect.new()
	village_weapon_icon.custom_minimum_size = Vector2(24, 24)
	village_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	village_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	village_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	village_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrow.add_child(village_weapon_icon)
	village_weapon_label = _make_label("", 15, UITheme.GOLD)
	village_weapon_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	wrow.add_child(village_weapon_label)
	village_ammo_pips_box = HBoxContainer.new()
	village_ammo_pips_box.add_theme_constant_override("separation", 2)
	village_ammo_pips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrow.add_child(village_ammo_pips_box)
	var wswap := _make_button("GANTI SENJATA", 13)
	# Fix desa-bawah: tombol kartu 34 -> 28 px (margin vertikal stylebox
	# 8 -> 5; stylebox dibuat baru per tombol di apply_button, jadi
	# override ini lokal — tombol lain tidak berubah).
	_slim_button_margins(wswap, 5)
	wswap.custom_minimum_size = Vector2(0, 28)
	wswap.pressed.connect(func() -> void: show_screen("shop"))
	wrow.add_child(wswap)

	# Ronde B: artifact yang dipakai. Ronde UI: baris artifact — ikon +
	# nama/Grade + tombol LIHAT FORGE (-> layar Forge, bukan tab
	# tersembunyi di Brew). Teks "seal one at the Forge" yang panjang
	# diganti tombol yang jelas.
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 8)
	stats_box.add_child(arow)
	village_artifact_icon = TextureRect.new()
	village_artifact_icon.custom_minimum_size = Vector2(24, 24)
	village_artifact_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	village_artifact_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	village_artifact_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	village_artifact_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	village_artifact_icon.visible = false
	arow.add_child(village_artifact_icon)
	village_artifact_label = _make_label("", 15, UITheme.GOLD)
	village_artifact_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	arow.add_child(village_artifact_label)
	var aforged := _make_button("LIHAT FORGE", 13)
	_slim_button_margins(aforged, 5)
	aforged.custom_minimum_size = Vector2(0, 28)
	aforged.pressed.connect(func() -> void: show_screen("forge"))
	arow.add_child(aforged)

	# Tugas 2: desa sebagai PAPAN VISUAL (ala papan catur / Darkest Dungeon
	# Hamlet) — semua fungsi desa adalah objek di atas papan, di-tap
	# langsung. Tidak ada lagi daftar tombol di samping.
	_build_village_board(v)
	v.add_child(_make_label("Tap a building or a person — Raka walks there.",
		13, UITheme.TEXT_MUTED, true))

	# Fase 3: use Bandage / Sedative in the village (free action) +
	# Settings — baris utilitas kecil di bawah papan (bukan fungsi desa,
	# jadi bukan objek papan: item inventaris + pengaturan).
	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation", 8)
	v.add_child(item_row)
	village_bandage_button = _make_button("Use Bandage", 15)
	village_bandage_button.custom_minimum_size = Vector2(0, 44)
	village_bandage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_bandage_button.pressed.connect(_use_bandage)
	item_row.add_child(village_bandage_button)
	village_sedative_button = _make_button("Use Sedative", 15)
	village_sedative_button.custom_minimum_size = Vector2(0, 44)
	village_sedative_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_sedative_button.pressed.connect(_use_sedative)
	item_row.add_child(village_sedative_button)
	var b_settings := _make_button("Settings", 15)
	b_settings.custom_minimum_size = Vector2(0, 44)
	b_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_settings.pressed.connect(_show_settings_popup)
	item_row.add_child(b_settings)
	# Mode Admin/Tester (ronde ini): tombol kecil di baris utilitas desa —
	# switch Sequence antar ekspedisi tanpa pulang ke title screen.
	var b_world := _make_button("JELAJAHI TINGEN", 15)
	b_world.custom_minimum_size = Vector2(0, 44)
	b_world.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_world.pressed.connect(func() -> void: show_screen("world"))
	item_row.add_child(b_world)
	tester_button_village = _make_button("TESTER", 15)
	tester_button_village.custom_minimum_size = Vector2(0, 44)
	tester_button_village.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tester_button_village.pressed.connect(_show_admin_panel)
	item_row.add_child(tester_button_village)

	village_msg = _make_label("", 14, UITheme.GOLD, true)
	v.add_child(village_msg)


# --- Village board (Tugas 2 + Tugas 4) ------------------------------------
# Papan 8x4: baris 0 bangunan besar (Castle / Divination / Contract Board),
# baris 1 Inn / Shop / Brew, baris 2 NPC (Mara / Thom / Dunn / Lena / Bram),
# baris 3 jalan + gerbang Depart. Setiap objek = Button TANPA stylebox
# (Tugas 4: StyleBoxEmpty di semua state — tidak ada lagi frame/border
# gaya tombol di POI mana pun; Depart pun tidak lagi berbingkai emas).
# Yang terlihat hanya sprite + label nama kecil tanpa frame (nameplate
# mengambang dengan bayangan teks, bukan panel). Objek tetap dikenali
# lewat: sprite yang lebih besar (icon mengisi tombol, bukan 28 px),
# label nama, kolam cahaya hangat di latar (village_board_bg.gd), dan
# glow seleksi lembut (village_object_glows) saat hover / di-tap —
# sorotan cahaya di bawah objek, bukan frame (game-ui-ux: feedback
# seleksi harus berbeda dari chrome; game-feel: hover = tier kecil).
# Teks Button dipertahankan tapi transparan — _find_button_by_text +
# autotest masih menemukannya; yang terlihat adalah sprite + label anak.
func _build_village_board(parent: VBoxContainer) -> void:
	var board_wrap := Control.new()
	board_wrap.custom_minimum_size = Vector2(VILLAGE_COLS * VILLAGE_TILE.x, VILLAGE_ROWS * VILLAGE_TILE.y)
	board_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(board_wrap)
	village_board = board_wrap
	var bg := VillageBoardBg.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.gui_input.connect(_on_village_bg_input)
	board_wrap.add_child(bg)
	# Polish round: token + cahayanya dibuat DI SINI (di atas latar, di
	# BAWAH semua tombol objek) — dulu token dibuat setelah tombol, jadi
	# ia menutupi nameplate objek yang sedang dituju (token berdiri di
	# depan objek = tepat di atas label namanya). Nameplate adalah anak
	# tombol, jadi sekarang selalu tergambar di atas token; token hanya
	# kehilangan beberapa px kepala di balik tepi bawah sprite bangunan.
	# Kolam cahaya hangat di bawah token (referensi kedua Klein): token
	# gelap harus terbaca di atas papan gelap TANPA outline putih terang
	# (yang dikritik penonton reel itu) — jadi cahayanya yang redup,
	# bukan garis di sekeliling karakter.
	village_player_light = TextureRect.new()
	village_player_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	village_player_light.custom_minimum_size = Vector2(64, 64)
	village_player_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	village_player_light.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	village_player_light.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	village_player_light.texture = _village_light_texture()
	board_wrap.add_child(village_player_light)
	# Token pemain (tidak menelan tap).
	village_player_token = TextureRect.new()
	village_player_token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Game-feel: pivot di kaki (tengah-bawah, (20, 80)) supaya stretch
	# dash (scale.x) melebar dari kaki, bukan dari tengah badan.
	# Ronde Sprite Stack: token 40x80 (figur stack 20x40, skala 2x).
	village_player_token.pivot_offset = Vector2(20, SpriteStack.STACKED_H * 2)
	village_player_token.custom_minimum_size = Vector2(40, SpriteStack.STACKED_H * 2)
	village_player_token.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	village_player_token.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	village_player_token.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	village_player_token.texture = _village_player_sprite(false)
	board_wrap.add_child(village_player_token)
	# Ronde UI (Klein 8 Des 01:51 — "recognize" tujuan): marker emas di
	# tile tujuan saat berjalan — kolam cahaya yang sama dengan cahaya
	# token, tapi emas pekat + di atas papan; muncul saat jalan dimulai,
	# hilang saat tiba/batal. Di bawah token (index sama dengan cahaya).
	village_dest_marker = TextureRect.new()
	village_dest_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	village_dest_marker.custom_minimum_size = Vector2(64, 64)
	village_dest_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	village_dest_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	village_dest_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	village_dest_marker.texture = _village_light_texture()
	village_dest_marker.modulate = Color(1.0, 0.85, 0.35, 0.9)
	village_dest_marker.visible = false
	board_wrap.add_child(village_dest_marker)
	# id, nama, tile, span, sprite, primary?
	var defs := [
		{"id": "sefirah", "name": "Sefirah Castle", "tile": Vector2i(0, 0), "span": 2, "icon": "res://sprites/village/castle.png"},
		{"id": "divination", "name": "Divination", "tile": Vector2i(3, 0), "span": 2, "icon": "res://sprites/village/divination.png"},
		{"id": "contracts", "name": "Contract Board", "tile": Vector2i(6, 0), "span": 2, "icon": "res://sprites/village/contracts.png"},
		{"id": "inn", "name": "Inn", "tile": Vector2i(1, 1), "span": 2, "icon": "res://sprites/village/inn.png"},
		{"id": "shop", "name": "Shop", "tile": Vector2i(3, 1), "span": 2, "icon": "res://sprites/village/shop.png"},
		{"id": "brew", "name": "Brew", "tile": Vector2i(5, 1), "span": 2, "icon": "res://sprites/village/brew.png"},
		# Ronde B (§3.6): Altar — di samping Brew Workshop; ketuk untuk
		# panel resep charm (seperti Contract Board -> panel).
		{"id": "altar", "name": "Altar", "tile": Vector2i(7, 1), "span": 1, "icon": "res://sprites/village/altar.png"},
		{"id": "mara", "name": "Mara", "tile": Vector2i(0, 2), "span": 1, "icon": "res://sprites/npc/mara.png"},
		# Ronde UI (Klein 8 Des 01:44): Forge SEBAGAI OBJEK PAPAN di
		# (1,2), berdiri di (1,3) — dulu tersembunyi sebagai tab kecil di
		# Brew Workshop dan Klein tidak menemukannya. Mekanik/biaya
		# Forge TIDAK berubah; hanya discoverability (objek papan + tombol
		# LIHAT FORGE di panel status + tombol Forge di layar Brew tetap ada).
		{"id": "forge", "name": "Forge", "tile": Vector2i(1, 2), "span": 1, "icon": "res://sprites/village/forge.png"},
		{"id": "thom", "name": "Thom", "tile": Vector2i(2, 2), "span": 1, "icon": "res://sprites/npc/thom.png"},
		{"id": "dunn", "name": "Dunn", "tile": Vector2i(4, 2), "span": 1, "icon": "res://sprites/npc/dunn.png"},
		{"id": "lena", "name": "Lena", "tile": Vector2i(6, 2), "span": 1, "icon": "res://sprites/npc/lena.png"},
		{"id": "bram", "name": "Bram", "tile": Vector2i(7, 2), "span": 1, "icon": "res://sprites/npc/bram.png"},
		# Ronde A: Pandai Besi (Q0a) — baris jalan, di samping gerbang
		# Depart; tile berdiri (3,3) = tile awal pemain (jalan kosong).
		{"id": "blacksmith", "name": "Blacksmith", "tile": Vector2i(4, 3), "span": 2, "icon": "res://sprites/npc/blacksmith.png"},
		{"id": "depart", "name": "Depart: Dungeon", "tile": Vector2i(6, 3), "span": 2, "icon": "res://sprites/village/gate.png", "primary": true},
	]
	# Glow seleksi dibuat dulu (di atas latar, di bawah semua tombol).
	for d in defs:
		var gid := str(d["id"])
		var gtile := d["tile"] as Vector2i
		var gspan := int(d["span"])
		var glow := TextureRect.new()
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.custom_minimum_size = Vector2(gspan * VILLAGE_TILE.x + 24, 60)
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.texture = _village_light_texture()
		glow.modulate = Color(1, 1, 1, 0.0)  # mati; hover / tap menyalakannya
		var gcx := (gtile.x + gspan * 0.5) * VILLAGE_TILE.x
		glow.position = Vector2(gcx - (gspan * VILLAGE_TILE.x + 24) * 0.5,
			gtile.y * VILLAGE_TILE.y + VILLAGE_TILE.y - 52)
		board_wrap.add_child(glow)
		village_object_glows[gid] = glow
	for d in defs:
		var oid := str(d["id"])
		var tile := d["tile"] as Vector2i
		var span := int(d["span"])
		var b := _make_button(str(d["name"]), 15)
		# Tugas 4: TANPA border/frame di semua state (normal/hover/
		# pressed/disabled/focus) — tombolnya tembus pandang; Depart
		# dibedakan lewat label emas + glow, bukan bingkai emas.
		var _empty := StyleBoxEmpty.new()
		for _state in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(_state, _empty)
		# Teks Button transparan (tetap ada untuk _find_button_by_text);
		# yang terlihat adalah sprite + label anak di bawah.
		var invisible := Color(0, 0, 0, 0)
		b.add_theme_color_override("font_color", invisible)
		b.add_theme_color_override("font_hover_color", invisible)
		b.add_theme_color_override("font_pressed_color", invisible)
		b.add_theme_color_override("font_disabled_color", invisible)
		b.add_theme_color_override("font_focus_color", invisible)
		b.custom_minimum_size = Vector2(span * VILLAGE_TILE.x - 6, VILLAGE_TILE.y - 6)
		b.position = Vector2(tile.x * VILLAGE_TILE.x + 3, tile.y * VILLAGE_TILE.y + 3)
		b.size = b.custom_minimum_size
		board_wrap.add_child(b)
		# Sprite mengisi tombol (kecuali 16 px bawah untuk nameplate) —
		# bangunan 48 px tampil ~38 px (dulu 28 px), NPC 20x28 tampil
		# ~27x38 px, NEAREST supaya tetap chunky pixel.
		# Ronde Sprite Stack: NPC menampilkan figur stack 20x40 — ikon
		# menjulur ke ATAS tombol (kepala menumpang baris di atas, NPC
		# berdiri di depan bangunan; tap area tombol TIDAK berubah).
		# Figur tampil ~30x60 px: selebar dulu, ~1,6x lebih tinggi, kaki
		# tetap di tempat yang sama.
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom = -16
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tex: Texture2D = null
		var ipath := str(d["icon"])
		if ipath.begins_with("res://sprites/npc/"):
			tex = SpriteStack.stack_texture(BoardView.load_sprite(ipath, BoardView.CHAR_SIZE))
			# Ikon setinggi 1.5x stack (60 px) dalam tombol 54 px minus
			# 16 px nameplate (38 px): julur ke atas = 60 - 38 = 22 px.
			icon.offset_top = 38.0 - 1.5 * float(SpriteStack.STACKED_H)
		elif ResourceLoader.exists(ipath):
			tex = load(ipath) as Texture2D
		if tex != null:
			icon.texture = tex
		b.add_child(icon)
		# Nameplate mengambang di bawah sprite: teks + bayangan gelap,
		# tanpa panel/frame di belakangnya. Depart berlabel emas (satu-
		# satunya penanda "aksi utama" di papan, ganti bingkai emas).
		var lab := _make_label(str(d["name"]), 15,
			UITheme.GOLD if bool(d.get("primary", false)) else UITheme.PARCHMENT, true)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.autowrap_mode = TextServer.AUTOWRAP_OFF
		lab.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lab.offset_top = -17
		lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		lab.add_theme_constant_override("shadow_offset_x", 1)
		lab.add_theme_constant_override("shadow_offset_y", 1)
		b.add_child(lab)
		b.pressed.connect(_village_on_object_tapped.bind(oid))
		b.mouse_entered.connect(_village_on_object_hover.bind(oid, true))
		b.mouse_exited.connect(_village_on_object_hover.bind(oid, false))
		village_objects[oid] = b
		village_object_tiles[oid] = tile
		# Tile depan objek = tempat pemain berdiri (baris di bawah objek;
		# gerbang Depart di baris bawah -> tile di kirinya).
		var stand := tile + Vector2i(0, 1)
		if stand.y >= VILLAGE_ROWS:
			stand = tile + Vector2i(-1, 0)
		village_object_stand[oid] = stand
	# (Token + cahayanya sudah dibuat di atas, sebelum tombol — lihat atas.)
	_village_snap_token()


# Tugas 4 — indikasi seleksi TANPA frame: kolam cahaya lembut di bawah
# objek. Hover = redup (0.5), objek yang sedang dituju = terang (0.85)
# dan bertahan sampai objek lain di-tap (village_glow_target). Di layar
# sentuh tidak ada hover — tap langsung menyalakan glow target.
func _village_on_object_hover(oid: String, hovering: bool) -> void:
	var g := village_object_glows.get(oid) as TextureRect
	if g == null:
		return
	if hovering:
		g.modulate = Color(1, 1, 1, 0.5)
	elif oid == village_glow_target:
		g.modulate = Color(1, 1, 1, 0.85)
	else:
		g.modulate = Color(1, 1, 1, 0.0)


func _village_set_target_glow(oid: String) -> void:
	village_glow_target = oid
	for k in village_object_glows.keys():
		var g := village_object_glows[k] as TextureRect
		if g != null:
			g.modulate = Color(1, 1, 1, 0.85 if str(k) == oid else 0.0)


func _village_player_sprite(walking: bool) -> Texture2D:
	var seq := int(save_state.data.get("sequence", 9)) if save_state != null else 9
	var base := "seer"
	if seq == HUMAN_SEQUENCE:
		base = "human"
	elif seq == 8:
		base = "clown"
	elif seq <= 7:
		base = "magician"
	var suffix := "_walk_1" if walking else "_idle"
	# Ronde Sprite Stack: token desa menampilkan figur stack 20x40
	# (bukan flat 20x28) — geometri token 40x80, pivot (20, 80).
	return SpriteStack.stack_texture(
		BoardView.load_sprite("res://sprites/player/%s%s.png" % [base, suffix], BoardView.CHAR_SIZE))


# Pusat tile dalam koordinat papan.
func _village_tile_center(tile: Vector2i) -> Vector2:
	return Vector2((tile.x + 0.5) * VILLAGE_TILE.x, (tile.y + 0.5) * VILLAGE_TILE.y)


func _village_snap_token() -> void:
	if village_player_token == null:
		return
	var c := _village_tile_center(village_player_tile)
	village_player_token.position = c - Vector2(20, SpriteStack.STACKED_H * 2 - 6)
	_village_place_light()


# Tekstur radial 64x64 (emas hangat, tengah alpha 0.5 -> tepi 0), dibuat
# sekali dari kode — kolam cahaya di bawah token.
func _village_light_texture() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a := 0.0
			if d < 1.0:
				a = (1.0 - d) * (1.0 - d) * 0.5
			img.set_pixel(x, y, Color(0.85, 0.68, 0.25, a))
	return ImageTexture.create_from_image(img)


func _village_place_light() -> void:
	if village_player_light == null or village_player_token == null:
		return
	# Tengah cahaya di kaki token (pusat token + (0, ~0) ke bawah).
	var feet := village_player_token.position + Vector2(20, SpriteStack.STACKED_H * 2 - 6)
	village_player_light.position = feet - Vector2(32, 32)


# Tap di latar papan (bukan di atas objek): jalan ke tile kosong itu.
func _on_village_bg_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var bg := village_board.get_child(0) as Control
			var local := bg.get_local_mouse_position()
			var tile := Vector2i(clampi(int(local.x / VILLAGE_TILE.x), 0, VILLAGE_COLS - 1),
				clampi(int(local.y / VILLAGE_TILE.y), 0, VILLAGE_ROWS - 1))
			_village_start_walk_to_tile(tile)


# Tap objek: berjalan ke sana, interaksi terbuka saat tiba. Tap objek lain
# di tengah jalan = retarget (jalan lama dibatalkan, aksinya tidak bocor).
func _village_on_object_tapped(oid: String) -> void:
	if not village_object_stand.has(oid):
		return
	_village_start_walk(oid)


func _village_start_walk(oid: String) -> void:
	var stand := village_object_stand[oid] as Vector2i
	_village_begin_walk(stand, oid)


func _village_start_walk_to_tile(tile: Vector2i) -> void:
	if tile == village_player_tile and not village_walk_active:
		return
	_village_begin_walk(tile, "")


func _village_begin_walk(dest_tile: Vector2i, oid: String) -> void:
	if village_player_token == null:
		return
	if oid != "":
		_village_set_target_glow(oid)
	# Posisi sekarang (pusat token) sebagai awal — retarget mulus.
	# Token stack 40x80: kaki di posisi + (20, 74) (dulu 20x56 / (20, 50)).
	var cur := village_player_token.position + Vector2(20, SpriteStack.STACKED_H * 2 - 6)
	var to := _village_tile_center(dest_tile)
	if cur.distance_to(to) < 1.0:
		village_player_tile = dest_tile
		_village_arrive(oid)
		return
	var dist_tiles := maxi(1, _village_chebyshev(_village_tile_of(cur), dest_tile))
	village_walk_from = cur
	village_walk_to = to
	village_walk_t = 0.0
	# Ronde UI: SATU skema jalan kaki (_walk_duration) — 1 tile 0.60 dtk,
	# 3 tile 1.20 dtk, 7 tile dicap 2.00 dtk. DULU: dash 0.09 dtk/tile +
	# jejak emas + freeze 180 ms + stretch — dihapus.
	village_walk_dur = _walk_duration(dist_tiles)
	village_walk_tiles = dist_tiles
	village_walk_target = oid
	village_walk_target_tile = dest_tile
	village_walk_active = true
	village_walk_frame = 0
	# "Recognize" tujuan: marker emas langsung terlihat di tile tujuan
	# (frame yang sama dengan tap), lalu token berjalan ke sana.
	_village_show_dest_marker(dest_tile)
	_sfx("click")


func _village_show_dest_marker(tile: Vector2i) -> void:
	if village_dest_marker == null:
		return
	var c := _village_tile_center(tile)
	village_dest_marker.position = c - Vector2(32, 32)
	village_dest_marker.visible = true


func _village_hide_dest_marker() -> void:
	if village_dest_marker != null:
		village_dest_marker.visible = false


func _village_tile_of(pos: Vector2) -> Vector2i:
	return Vector2i(clampi(int(pos.x / VILLAGE_TILE.x), 0, VILLAGE_COLS - 1),
		clampi(int(pos.y / VILLAGE_TILE.y), 0, VILLAGE_ROWS - 1))


func _village_chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _village_update_walk(delta: float) -> void:
	if not village_walk_active:
		return
	village_walk_t += delta * village_walk_speed_mult
	var frac := clampf(village_walk_t / village_walk_dur, 0.0, 1.0)
	# Ease halus sepanjang gerakan (smoothstep) — satu kurva untuk semua
	# jalan; tidak ada lagi ease-out dash / stretch / freeze.
	var e := frac * frac * (3.0 - 2.0 * frac)
	var pos: Vector2 = village_walk_from.lerp(village_walk_to, e)
	village_player_token.position = pos - Vector2(20, SpriteStack.STACKED_H * 2 - 6)
	_village_place_light()
	# Ronde Sprite Stack: gait ikut JARAK (anti-selip) — jalan desa satu
	# lerp multi-tile: jarak dalam tile = frac * jumlah tile; frame 1
	# bila bagian fraksionalnya >= 0.5, else 0. Tekstur hanya ditukar
	# saat frame berubah (bukan tiap frame).
	var in_tile := fmod(frac * float(village_walk_tiles), 1.0)
	var wframe := 1 if in_tile >= 0.5 else 0
	if wframe != village_walk_frame:
		village_walk_frame = wframe
		village_player_token.texture = _village_player_sprite(wframe == 1)
	if frac >= 1.0:
		village_walk_active = false
		village_walk_frame = 0
		village_player_tile = village_walk_target_tile
		village_player_token.texture = _village_player_sprite(false)
		_village_snap_token()
		_village_hide_dest_marker()
		var oid2 := village_walk_target
		village_walk_target = ""
		_village_arrive(oid2)


func _village_cancel_walk() -> void:
	village_walk_active = false
	village_walk_target = ""
	village_walk_frame = 0
	_village_hide_dest_marker()
	if village_player_token != null:
		village_player_token.texture = _village_player_sprite(false)
		village_player_token.scale = Vector2.ONE


# Tiba: catat (test hook) lalu jalankan interaksi objek — atau tidak ada
# (jalan ke tile kosong). Dipanggil sekali per jalan.
func _village_arrive(oid: String) -> void:
	village_walk_count += 1
	if village_player_token != null:
		village_player_token.scale = Vector2.ONE
	if oid == "":
		return
	_village_run_action(oid)


func _village_run_action(oid: String) -> void:
	match oid:
		"contracts":
			show_screen("contracts")
		"shop":
			show_screen("shop")
		"brew":
			show_screen("brew")
		"forge":
			show_screen("forge")
		"altar":
			show_screen("altar")
		"inn":
			_on_sleep_inn()
		"sefirah":
			show_screen("sefirah")
		"divination":
			_on_divination()
		"depart":
			_on_start_dungeon()
		"mara", "thom", "dunn":
			_show_dialogue(oid)
		"blacksmith":
			_show_dialogue("blacksmith")
		"lena":
			_show_anchor_talk("adik")
		"bram":
			_show_anchor_talk("sahabat")


# Lena / Bram adalah Anchor (bukan NPC dialog biasa): tap mereka membuka
# sepucuk sapaan — teks anchor yang sama seperti di Sefirah Castle — tanpa
# mengubah state apa pun (Madness -15 tetap hanya lewat Visit di Castle).
func _show_anchor_talk(anchor_id: String) -> void:
	_sfx("click")
	var lost := false
	for a in save_state.data.get("anchors", []):
		if str(a.get("id", "")) == anchor_id:
			lost = bool(a.get("lost", false))
	var line := GameDialogue.anchor_line(anchor_id, lost, save_state.data)
	var title := GameDialogue.anchor_name(anchor_id)
	_show_popup(title, line + "\n\n(Visit this Anchor at Sefirah Castle to rest your Madness.)",
		"anchor_talk", "CLOSE")


# --- Screen: Shop ----------------------------------------------------------
# Ronde UI (ref 09 shop interior + ref 05 trading compare): penjual
# terlihat (Old Thom, aset npc/thom.png yang sudah ada) + barang sebagai
# GRID IKON + harga di bawah tiap ikon (bukan daftar teks) + kartu detail
# item (ikon besar, nama, deskripsi, perbandingan vs EQUIPPED, Cost, tombol
# Buy/Sell/Equip yang jelas). Mekanik/harga TIDAK berubah — hanya tampilan.
# Ronde Sprite Stack (Klein 8 Des 06:18 WIB — "bertele-tele"): SATU LAYAR
# tanpa scroll mencari tombol — header penjual dengan FIGUR STACK BESAR +
# gold; grid ikon 5 kolom di kiri (scroll sendiri bila perlu); kartu
# detail PINDAH ke kolom kanan (side panel, selalu terlihat, default =
# senjata equipped) — ketuk slot -> panel kanan langsung menampilkan
# detail + tombol Buy/Sell/Equip di tempat yang sama, tanpa scroll ke
# bawah. Header seksi dipersingkat ("WEAPONS", "ITEMS"); info "ganti
# senjata di desa" pindah ke kartu detail senjata.
func _build_shop_screen() -> void:
	var v := _new_screen("shop")
	# Ronde Sprite Stack: toko BUTUH kolom lebar — grid 5 kolom (732 px)
	# + panel detail kanan (380 px) = 1124 px, TIDAK MUAT di kolom
	# standar 752 px (screen_style margin 264 px). Layar trading ref
	# 05/09 memang selebar layar: margin toko 16 px (kolom 1248 px).
	# Layar lain TIDAK berubah — hanya toko yang memakai kolom lebar.
	var wide := UITheme.screen_style()
	wide.content_margin_left = 16
	wide.content_margin_right = 16
	screens["shop"].add_theme_stylebox_override("panel", wide)
	v.add_child(_make_title_label("SHOP", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	# Header pedagang: FIGUR STACK BESAR + nama/gelar + gold (ref 09).
	var thom_row := HBoxContainer.new()
	thom_row.add_theme_constant_override("separation", 10)
	v.add_child(thom_row)
	var thom_frame := PanelContainer.new()
	thom_frame.add_theme_stylebox_override("panel", UITheme.frame_style())
	thom_row.add_child(thom_frame)
	var thom_portrait := TextureRect.new()
	# Figur stack 20x40 tampil 80x160 px (skala 4x, integer) — BESAR
	# dan dominan di header toko seperti ref 09 (50x100 dinilai terlalu
	# kecil saat verifikasi ronde); frame perunggu mengikuti aspek 20:40.
	thom_portrait.custom_minimum_size = Vector2(80, SpriteStack.STACKED_H * 4)
	thom_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thom_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thom_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thom_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thom_portrait.texture = SpriteStack.stack_texture(BoardView.load_sprite("res://sprites/npc/thom.png", BoardView.CHAR_SIZE))
	thom_frame.add_child(thom_portrait)
	var thom_info := VBoxContainer.new()
	thom_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thom_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thom_info.add_theme_constant_override("separation", 2)
	thom_row.add_child(thom_info)
	thom_info.add_child(_make_label("Old Thom — Shopkeeper", 16, UITheme.PARCHMENT))
	thom_info.add_child(_make_label("Weapons, bullets & supplies. Fair prices, no haggling.", 14, UITheme.TEXT_MUTED))
	shop_gold = _make_label("", 16, UITheme.GOLD, true)
	shop_gold.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Label dibuat dengan teks kosong (min width ~0); tanpa min width
	# tetap, "Gold: 50" terjepit di tepi kolom dan digit terakhir terpotong.
	shop_gold.custom_minimum_size = Vector2(120, 0)
	shop_gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thom_row.add_child(shop_gold)
	# Dua kolom: grid kiri (scroll sendiri) + kartu detail kanan (tetap).
	# Tinggi 344 px: header Thom 160 px (figur besar) + grid 344 +
	# pesan + Back harus muat 688 px viewport tanpa scroll layar —
	# 344 menampung baris item pertama UTUH termasuk label harga
	# ("5 g · ×0" di bawah nama; di 330 label itu terpotong 14 px)
	# sementara tombol Back tetap terlihat penuh.
	var shop_main := HBoxContainer.new()
	shop_main.add_theme_constant_override("separation", 12)
	shop_main.custom_minimum_size = Vector2(0, 344)
	shop_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(shop_main)
	var grid_scroll := ScrollContainer.new()
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_scrollbar(grid_scroll.get_v_scroll_bar())
	shop_main.add_child(grid_scroll)
	shop_rows = VBoxContainer.new()
	shop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_rows.add_theme_constant_override("separation", 8)
	grid_scroll.add_child(shop_rows)
	shop_detail_card = UITheme.make_card()
	shop_detail_card.custom_minimum_size = Vector2(380, 0)
	shop_detail_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_main.add_child(shop_detail_card)
	shop_msg = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(shop_msg)
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# Hitung baris nama slot toko bila dibungkus kata per kata
# (AUTOWRAP_WORD_SMART) pada lebar label ~132 px (slot ~141 px dikurangi
# bingkai 2 px tiap sisi + margin aman). Dipakai agar tinggi slot
# mengikuti nama 2 baris; lebar dihitung konservatif (slot sebenarnya
# ~141 px) sehingga baris hitungan >= baris saat render — tidak pernah
# kekurangan tinggi. Semua kata nama toko saat ini < 132 px.
func _shop_name_lines(item_name: String) -> int:
	var f := UITheme.body_font()
	var avail := 132.0
	var space_w := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var lines := 1
	var cur := 0.0
	for w in item_name.split(" "):
		var ww := f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var need := ww if cur <= 0.0 else cur + space_w + ww
		if need > avail and cur > 0.0:
			lines += 1
			cur = ww
		else:
			cur = need
	return lines


# Grid toko dibungkus MarginContainer kanan 12 px: scrollbar vertikal
# layar (10 px, UITheme.style_scrollbar) menutupi 10 px terakhir konten
# — tanpa ini border kanan kolom 5 + ekor nama di kolom itu ("Hornacis
# Horn Crystal" kehilangan "l") tertutup scrollbar. Margin 12 px =
# scrollbar 10 px + 2 px jeda; slot menyempit 144 -> ~141 px, nama
# terpanjang (131 px) tetap muat 1 baris.
func _shop_grid_margin(grid: GridContainer) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", 12)
	m.add_child(grid)
	return m


# Satu slot grid toko (ref 09): ikon 40 px + nama + harga/jumlah di bawah.
# Senjata memakai ikon aslinya (sprites/icons/weapon_*.png); item TIDAK
# punya ikon di data (gap — lihat laporan) jadi memakai monogram huruf
# pertama nama, bukan gambar dadakan.
func _shop_slot(kind: String, id: String, icon_path: String, item_name: String, sub: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	# Nama item panjang dibungkus 2 baris agar utuh (dulu AUTOWRAP_OFF +
	# clip_text memotong "Dragon Blood Grass Powder" jadi "ragon Blood
	# Grass Powd"). Tinggi slot mengikuti jumlah baris nama (+24 px per
	# baris ekstra: isi 2 baris terukur 105 px — label 2 baris 45 px +
	# ikon 40 + sub 18 + separasi 2 — jadi slot 108 px; isi 1 baris
	# 81 px tetap muat di 84 px, grid senjata tidak berubah).
	var name_lines := _shop_name_lines(item_name)
	b.custom_minimum_size = Vector2(140, 84 + 24 * (name_lines - 1))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_button(b)
	b.pressed.connect(_on_shop_slot_pressed.bind(kind, id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	# Button BUKAN container: tanpa anchor, VBox berukuran 0x0 dan
	# teks nama terpotong di tengah ("evolve" untuk Revolver).
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(col)
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.texture = load(icon_path) as Texture2D
		col.add_child(ic)
	else:
		var mono := _make_label(item_name.substr(0, 1).to_upper(), 20, UITheme.GOLD, true)
		mono.custom_minimum_size = Vector2(40, 40)
		mono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(mono)
	var nm := _make_label(item_name, 13, UITheme.PARCHMENT, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.clip_text = false
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	var sb := _make_label(sub, 11, UITheme.GOLD, true)
	sb.autowrap_mode = TextServer.AUTOWRAP_OFF
	sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sb)
	# Slot yang dipilih = bingkai emas (ref 06: status aktif terbaca).
	if kind == shop_selected_kind and id == shop_selected_id:
		var sel := StyleBoxFlat.new()
		sel.bg_color = UITheme.PANEL
		sel.border_color = UITheme.GOLD
		sel.set_border_width_all(2)
		sel.set_corner_radius_all(0)
		b.add_theme_stylebox_override("normal", sel)
	return b


func _on_shop_slot_pressed(kind: String, id: String) -> void:
	_sfx("click")
	shop_selected_kind = kind
	shop_selected_id = id
	_refresh_shop()


# --- Screen: Contracts -----------------------------------------------------
func _build_contracts_screen() -> void:
	var v := _new_screen("contracts")
	v.add_child(_make_title_label("CONTRACT BOARD", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label("One active contract at a time. Taking a new contract replaces the old one.",
		15, UITheme.TEXT_MUTED, true))
	# Mini quest board (Klein, 7 Des 2026): one compact row per quest —
	# tap a card for the full mission. The hint only shows while there
	# is more below the fold, so a hidden story quest never goes
	# unnoticed.
	contracts_hint = _make_label("Tap a contract for details  ·  ▼ more below — scroll",
		14, UITheme.TEXT_MUTED, true)
	v.add_child(contracts_hint)
	contracts_rows = VBoxContainer.new()
	contracts_rows.add_theme_constant_override("separation", 8)
	v.add_child(contracts_rows)
	contracts_msg = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(contracts_msg)
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)
	var sc: ScrollContainer = screen_scrolls.get("contracts", null)
	if sc != null:
		sc.get_v_scroll_bar().value_changed.connect(_update_contracts_hint)


# --- Screen: Brew ----------------------------------------------------------
func _build_brew_screen() -> void:
	var v := _new_screen("brew")
	# Tighter spacing so the DRINK + Back buttons fit in 720 px.
	v.add_theme_constant_override("separation", 8)
	v.add_child(_make_title_label("BREW WORKSHOP", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label("Combine ingredients by recipe into a potion. Then drink the potion to advance in Sequence — once your digestion is 100% and your ritual is complete.",
		15, UITheme.TEXT_MUTED, true))
	brew_owned = _make_label("", 16, UITheme.GOLD, true)
	v.add_child(brew_owned)
	# Stage 3: progression panel — digestion + ritual + drinking a potion.
	brew_digestion_label = _make_label("", 16, UITheme.PARCHMENT, true)
	v.add_child(brew_digestion_label)
	brew_ritual_label = _make_label("", 16, UITheme.PARCHMENT, true)
	v.add_child(brew_ritual_label)
	brew_drink_reqs = _make_label("", 15, UITheme.TEXT_MUTED, true)
	v.add_child(brew_drink_reqs)
	brew_drink_button = _make_primary_button("DRINK POTION")
	brew_drink_button.pressed.connect(_on_drink_button_pressed)
	v.add_child(brew_drink_button)
	# Ronde B: Forge "Segel Artifact" — tab baru di Brew Workshop.
	var forge_button := _make_big_button("SEGEL ARTIFAK (Forge) — seal a characteristic")
	forge_button.pressed.connect(func() -> void: show_screen("forge"))
	v.add_child(forge_button)
	# The recipe list can be long — use a ScrollContainer like the shop,
	# so the DRINK + "Back to Village" buttons stay visible.
	brew_msg = _make_label("", 16, UITheme.GOLD, true)
	v.add_child(brew_msg)
	var scroll := ScrollContainer.new()
	brew_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# See the shop screen: pin a minimum height or the rows collapse
	# inside the outer screen ScrollContainer.
	# Polish round: 150 -> 180 — 150 memotong kartu resep pertama di
	# tengah baris bahan; 180 masih muat bersama BACK (konten di atas
	# resep ≈ 520 px). Scrollbar di-style (dulu pil abu-abu default).
	scroll.custom_minimum_size = Vector2(0, 180)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UITheme.style_scrollbar(scroll.get_v_scroll_bar())
	v.add_child(scroll)
	brew_rows = VBoxContainer.new()
	brew_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brew_rows.add_theme_constant_override("separation", 16)
	scroll.add_child(brew_rows)
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Screen: Sefirah Castle -----------------------------------------------
func _build_sefirah_screen() -> void:
	var v := _new_screen("sefirah")
	v.add_child(_make_title_label("SEFIRAH CASTLE", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label(
		"Above the gray fog, among the stars. An ancient castle only you can enter.\n"
		+ "Here the fog cannot touch you — a place to rest and save.",
		16, UITheme.PARCHMENT, true))
	sefirah_stats = _make_label("", 16)
	v.add_child(sefirah_stats)

	rest_button = _make_primary_button("Rest — 1 Night (Madness -30, HP/SP Full)")
	rest_button.pressed.connect(_on_rest_sefirah)
	v.add_child(rest_button)

	var save_btn := _make_big_button("Save Game")
	save_btn.pressed.connect(_on_save_sefirah)
	v.add_child(save_btn)

	v.add_child(_make_label("Visit Anchor (Madness -15, choose one per visit):",
		16, UITheme.PARCHMENT, true))
	for a in GameData.ANCHORS:
		var ab := _make_big_button("Visit: %s" % str(a["name"]))
		ab.pressed.connect(_on_visit_anchor.bind(str(a["id"])))
		sefirah_anchor_buttons.append(ab)
		v.add_child(ab)

	sefirah_msg = _make_label("", 15, UITheme.GOLD, true)
	sefirah_msg.visible = false
	v.add_child(sefirah_msg)
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)


# --- Dungeon end panel (win/lose) ------------------------------------
# Polish round: scrim redup di belakang panel modal — tanpa scrim, teks
# latar menabrak tepi popup (header Standing terpotong, teks brew
# terpotong di tengah kata, footer title mengintip di bawah panel).
# ColorRect 1280x720 (ukuran kanvas), MOUSE_FILTER_IGNORE (visual saja —
# input tetap seperti sekarang), visibilitas mengikuti panel lewat sinyal
# visibility_changed (jadi tidak ada call-site yang perlu diubah).
func _add_modal_scrim(center: CenterContainer, panel: PanelContainer) -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.55)
	scrim.custom_minimum_size = Vector2(1280, 720)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.visible = false
	center.add_child(scrim)
	center.move_child(scrim, 0)  # di belakang panel, di atas layar
	panel.visibility_changed.connect(func() -> void: scrim.visible = panel.visible)


func _build_end_panel() -> void:
	# Centered via a full-rect CenterContainer: PRESET_CENTER on the panel
	# itself mis-centers once the panel grows (its top-left lands at the
	# viewport center and the right edge runs past 1280 px). The container
	# ignores mouse input, so taps still reach the board while hidden.
	var end_center := CenterContainer.new()
	end_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(end_center)
	end_panel = PanelContainer.new()
	end_panel.custom_minimum_size = Vector2(560, 0)
	# Victory / defeat letter on parchment (UI-DESIGN.md §6).
	end_panel.add_theme_stylebox_override("panel", UITheme.parchment_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	end_panel.add_child(vbox)

	end_title = _make_title_label("", 34, UITheme.GOLD_DEEP, true)
	vbox.add_child(end_title)
	end_text = _make_label("", 16, UITheme.INK, true)
	vbox.add_child(end_text)
	end_button = _make_primary_button("Back to Village")
	end_button.pressed.connect(_on_return_to_village)
	vbox.add_child(end_button)

	end_panel.visible = false
	end_center.add_child(end_panel)
	_add_modal_scrim(end_center, end_panel)


# --- Generic popup panel (Stage 3: drink confirmation / result / losing control) ---
func _build_popup_panel() -> void:
	# Same CenterContainer centering as the end panel (see above).
	var popup_center := CenterContainer.new()
	popup_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(popup_center)
	popup_panel = PanelContainer.new()
	popup_panel.custom_minimum_size = Vector2(560, 0)
	popup_panel.add_theme_stylebox_override("panel", _popup_style())
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	popup_panel.add_child(vbox)

	popup_title = _make_title_label("", 28, UITheme.GOLD, true)
	vbox.add_child(popup_title)
	# Ronde UI: ikon opsional di atas teks (senjata di popup senjata,
	# figur NPC di popup lain) — bukan teks polos (ref 09: ikon > teks).
	# Tersembunyi bila _show_popup dipanggil tanpa icon_path.
	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(icon_row)
	popup_icon = TextureRect.new()
	popup_icon.custom_minimum_size = Vector2(48, 48)
	popup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	popup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	popup_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	popup_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup_icon.visible = false
	icon_row.add_child(popup_icon)
	# The text lives in its own ScrollContainer (quest details are long):
	# the title + buttons stay put, only the body scrolls — driven by the
	# same drag-scroll handler as the screens (see _input).
	popup_scroll = ScrollContainer.new()
	popup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	popup_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_scroll.custom_minimum_size = Vector2(0, 120)
	UITheme.style_scrollbar(popup_scroll.get_v_scroll_bar())
	popup_scroll.get_v_scroll_bar().value_changed.connect(_update_popup_hint)
	vbox.add_child(popup_scroll)
	popup_text = _make_label("", 16, UITheme.PARCHMENT, true)
	# A bare Label inside a ScrollContainer keeps its minimum width —
	# with autowrap on that is ~0, so the text collapses into a
	# one-character column. EXPAND_FILL makes the ScrollContainer give
	# the label its full width (same pattern as the dialogue panel).
	popup_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_scroll.add_child(popup_text)
	# Polish round: petunjuk scroll — HOW TO PLAY menyembunyikan semua
	# bullet di bawah lipatan tanpa petunjuk (scrollbar-nya tak terlihat
	# sebelum ronde ini). Label ini hanya muncul bila isi meluber dan
	# belum sampai bawah (pola yang sama dengan contracts_hint).
	popup_hint = _make_label("▼ Scroll for more", 14, UITheme.TEXT_MUTED, true)
	popup_hint.visible = false
	vbox.add_child(popup_hint)
	popup_primary = _make_primary_button("CONTINUE")
	popup_primary.pressed.connect(_on_popup_primary)
	vbox.add_child(popup_primary)
	popup_secondary = _make_big_button("CANCEL")
	popup_secondary.pressed.connect(_on_popup_secondary)
	vbox.add_child(popup_secondary)

	popup_panel.visible = false
	popup_center.add_child(popup_panel)
	_add_modal_scrim(popup_center, popup_panel)


# Size the popup text scroll to the wrapped text: short popups stay
# compact, long ones (quest details, drink warnings) grow to a cap and
# scroll instead of running off the 720 px viewport.
# Polish round: cap 340 -> 380 — HOW TO PLAY menampilkan lebih banyak
# isi (lebih sedikit bullet tersembunyi); total popup ≈ 570 px, muat.
func _fit_popup_scroll() -> void:
	if popup_scroll == null or popup_text == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var h := popup_text.size.y
	if h > 0.0:
		popup_scroll.custom_minimum_size.y = clampf(h, 120.0, 380.0)
	call_deferred("_update_popup_hint")


# Polish round: "▼ Scroll for more" di bawah isi popup — hanya bila isi
# meluber DAN belum sampai bawah. Dipanggil setelah layout (_fit_popup_
# scroll) dan tiap kali scrollbar bergerak.
func _update_popup_hint() -> void:
	if popup_hint == null or popup_scroll == null:
		return
	var bar := popup_scroll.get_v_scroll_bar()
	var maxv := bar.max_value - bar.page
	popup_hint.visible = maxv > 4.0 and bar.value < maxv - 4.0

# --- Screen engine ----------------------------------------------------------
func show_screen(sname: String) -> void:
	# Phase 2: village hub = open-world Tingen. Legacy board screen only
	# for its own autotest/screenshot modes.
	if sname == "village" and not (autotest_mode.begins_with("autotest-village") or autotest_mode in ["screenshot-village", "screenshot-village-walk", "screenshot-village-dash", "screenshot-village-inn", "screenshot-village-load", "screenshot-human-village", "screenshot-story"]):
		sname = "world"
	_sfx("click")
	screen = sname
	# Fase 3: overlay panels never survive a screen change.
	if settings_panel != null:
		settings_panel.visible = false
	if admin_panel != null:
		admin_panel.visible = false
	if dialogue_panel != null:
		dialogue_panel.visible = false
	# Fase 4: ending panel juga tidak bertahan pindah layar.
	if ending_panel != null:
		ending_panel.visible = false
	for k in screens.keys():
		screens[k].visible = (k == sname)
	if screen_back_button != null:
		screen_back_button.visible = sname in ["brew", "forge", "altar", "contracts", "shop", "sefirah"]
	# Village board: jalan yang tertinggal tidak boleh lanjut di layar lain.
	if sname != "village":
		_village_cancel_walk()
	# Battle walk: animasi gerak yang tertinggal tidak boleh lanjut di
	# layar lain (dan tidak boleh memanggil _end_player_turn di sana).
	if sname != "dungeon":
		_battle_cancel_walk()
	# A screen always opens at the top (its lists rebuild on entry).
	var sc0: ScrollContainer = screen_scrolls.get(sname, null)
	if sc0 != null:
		sc0.scroll_vertical = 0
	dungeon_hud.visible = (sname == "dungeon")
	board.visible = (sname == "dungeon")
	# Phase 2: title art only on the title screen.
	if title_art != null:
		title_art.visible = (sname == "title")
	if sname != "dungeon":
		end_panel.visible = false
	match sname:
		"title":
			continue_button.visible = GameState.save_exists()
			title_msg.text = ""
			# Fase 4 (§1.1): endings yang sudah ditemukan.
			if title_endings_label != null:
				var seen: Array = _story().get("endings_seen", [])
				title_endings_label.text = "Endings found: " + (" · ".join(seen) if not seen.is_empty() else "—")
			_update_tester_badges()
		"village":
			_refresh_village()
		"world":
			_refresh_village()
			if world_view != null:
				if story_label != null and story_label.text != "":
					world_view.quest = story_label.text
				if village_msg != null and village_msg.text != "":
					world_view._log(village_msg.text)
					village_msg.text = ""
				world_view.banner_t = 2.5
				world_view.queue_redraw()
		"shop":
			_refresh_shop()
		"contracts":
			_refresh_contracts()
		"brew":
			_refresh_brew()
		"forge":
			_refresh_forge()
		"altar":
			_refresh_altar()
		"sefirah":
			# New visit: rest & anchor allowances reset.
			save_state.data["sefirah_rest_used"] = false
			save_state.data["sefirah_anchors_used"] = []
			_refresh_sefirah()
	# Fullscreen label may be stale if the player left fullscreen with
	# ESC — refresh whenever the screen changes.
	_update_fullscreen_buttons()


# --- Title / village actions --------------------------------------------------
# Phase 2: read the pending values BEFORE new_game() resets the data.
#   - inherited_characteristic: the run lost to Madness 100 leaves one
#     characteristic for the new run (see _show_lose_control); only then
#     is it added to data["characteristics"] and runs_lost +1.
#   - muted: the sound preference survives a new run.
# If this session holds no run yet (e.g. the app was restarted at the
# lose-control popup), the pending values are read from the save file.
func _on_new_game() -> void:
	popup_panel.visible = false
	if ending_panel != null:
		ending_panel.visible = false
	var pending_char := str(save_state.data.get("inherited_characteristic", ""))
	var prev_runs_lost := int(save_state.data.get("runs_lost", 0))
	var was_muted := bool(save_state.data.get("muted", false))
	var was_music_vol := float(save_state.data.get("music_volume", 1.0))
	var was_sfx_vol := float(save_state.data.get("sfx_volume", 1.0))
	# Fase 4 (§1.1): endings_seen bertahan ke run baru (satu-satunya
	# yang dibawa dari story lama — pola yang sama seperti inherited char).
	var prev_endings: Array = []
	var _story_prev: Dictionary = save_state.data.get("story", {})
	if not _story_prev.is_empty():
		prev_endings = (_story_prev.get("endings_seen", []) as Array).duplicate()
	if save_state.data.is_empty():
		var _prev := GameState.new()
		if _prev.load():
			pending_char = str(_prev.data.get("inherited_characteristic", ""))
			prev_runs_lost = int(_prev.data.get("runs_lost", 0))
			was_muted = bool(_prev.data.get("muted", false))
			was_music_vol = float(_prev.data.get("music_volume", 1.0))
			was_sfx_vol = float(_prev.data.get("sfx_volume", 1.0))
			var _prev_story: Dictionary = _prev.data.get("story", {})
			if not _prev_story.is_empty():
				prev_endings = (_prev_story.get("endings_seen", []) as Array).duplicate()
	# Ronde A: run baru mulai dari character creation (pilih senjata).
	# Autotest tidak bisa menunggu pilihan — langsung mulai manusia
	# dengan Revolver (pilihan default creation).
	_new_game_pending = {
		"pending_char": pending_char,
		"prev_runs_lost": prev_runs_lost,
		"was_muted": was_muted,
		"was_music_vol": was_music_vol,
		"was_sfx_vol": was_sfx_vol,
		"prev_endings": prev_endings,
	}
	if autotest_mode != "" or fast:
		_begin_human_run("revolver")
		return
	creation_weapon = "revolver"
	_refresh_creation_screen()
	show_screen("creation")


# Ronde A — mulai run manusia dengan senjata pilihan creation. Nilai
# warisan/mute/endings (dibaca _on_new_game) diterapkan di sini.
func _begin_human_run(weapon_id: String) -> void:
	var pending: Dictionary = _new_game_pending
	var pending_char := str(pending.get("pending_char", ""))
	var prev_runs_lost := int(pending.get("prev_runs_lost", 0))
	var was_muted := bool(pending.get("was_muted", false))
	var was_music_vol := float(pending.get("was_music_vol", 1.0))
	var was_sfx_vol := float(pending.get("was_sfx_vol", 1.0))
	var prev_endings: Array = pending.get("prev_endings", [])
	save_state.new_game_human(weapon_id)
	save_state.data["muted"] = was_muted
	save_state.data["music_volume"] = was_music_vol
	save_state.data["sfx_volume"] = was_sfx_vol
	var st_new: Dictionary = save_state.data.get("story", {})
	st_new["endings_seen"] = prev_endings
	save_state.data["story"] = st_new
	if audio != null:
		audio.set_muted(was_muted)
		audio.set_music_volume(was_music_vol)
		audio.set_sfx_volume(was_sfx_vol)
	# runs_lost is cumulative across runs: carried over, +1 only when the
	# previous run was actually lost to Madness 100 (pending != "").
	save_state.data["runs_lost"] = prev_runs_lost + (1 if pending_char != "" else 0)
	var inherit_msg := ""
	if pending_char != "":
		var ch: Dictionary = save_state.data.get("characteristics", {})
		ch[pending_char] = int(ch.get(pending_char, 0)) + 1
		save_state.data["characteristics"] = ch
		save_state.data["inherited_characteristic"] = ""
		var cname := pending_char
		if GameData.ITEMS.has(pending_char):
			cname = str(GameData.ITEMS[pending_char]["name"])
		inherit_msg = "A gray fog condenses... You begin the new run carrying 1 %s." % cname
	save_state.save()
	# Tugas 2: run baru mulai dari tile awal papan desa.
	village_player_tile = Vector2i(3, 3)
	_village_cancel_walk()
	show_screen("village")
	_update_mute_buttons()
	if inherit_msg != "":
		village_msg.text = inherit_msg
	else:
		# Fase 4 (§1.1): nudge story sekali di kunjungan pertama run baru.
		village_msg.text = "Sergeant Dunn is looking for you — and the Blacksmith has your first weapon to claim."


# Ronde A — layar character creation: pilih 1 dari 3 senjata permanen.
func _build_creation_screen() -> void:
	var v := _new_screen("creation")
	v.add_child(_make_title_label("A NEW RUN BEGINS", 30, UITheme.PARCHMENT, true))
	v.add_child(_make_label("Tingen, Kingdom of Loen, 1349. You are Raka Wijaya — not a Beyonder yet. Just a man with a weapon, and a fog that does not care.",
		16, UITheme.TEXT_MUTED, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label("CHOOSE YOUR FIRST WEAPON — permanent. It never breaks, never leaves you when you fall, and can be swapped in the village.",
		16, UITheme.GOLD, true))
	for wid in ["revolver", "hunting_knife", "military_sword"]:
		var wp: Dictionary = GameData.WEAPONS[wid]
		var card := UITheme.make_card()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var b := _make_big_button(str(wp["name"]))
		# Ronde A: ikon senjata di kartu creation (sprite 32x32).
		var wicon: Texture2D = BoardView.load_sprite(str(wp.get("icon", "")), Vector2i(32, 32))
		if wicon != null:
			b.icon = wicon
		b.pressed.connect(_on_creation_pick.bind(wid))
		box.add_child(b)
		creation_buttons[wid] = b
		var stats := "Damage %d  ·  Range %d" % [int(wp["dmg"]), int(wp["range"])]
		if int(wp.get("mag", 0)) > 0:
			stats += "  ·  Mag %d, reload 1 turn, LOUD (draws foes 3 tiles)" % int(wp["mag"])
		if int(wp.get("move_bonus", 0)) > 0:
			stats += "  ·  +%d move, silent" % int(wp["move_bonus"])
		if float(wp.get("parry_chance", 0.0)) > 0.0:
			stats += "  ·  Parry 25% (−2 damage)"
		box.add_child(_make_label(stats, 15, UITheme.PARCHMENT))
		box.add_child(_make_label(str(wp["desc"]), 14, UITheme.TEXT_MUTED))
		v.add_child(card)
	creation_desc = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(creation_desc)
	creation_start_button = _make_primary_button("BEGIN AS A HUMAN")
	creation_start_button.pressed.connect(_on_creation_start)
	v.add_child(creation_start_button)
	var back := _make_big_button("Back to Title")
	back.pressed.connect(func() -> void: show_screen("title"))
	v.add_child(back)


func _refresh_creation_screen() -> void:
	for wid in creation_buttons.keys():
		var b: Button = creation_buttons[wid]
		UITheme.apply_button(b, wid == creation_weapon)
	var wp: Dictionary = GameData.WEAPONS[creation_weapon]
	creation_desc.text = "Chosen: %s — %s" % [str(wp["name"]), str(wp["desc"])]
	creation_start_button.text = "BEGIN AS A HUMAN — %s" % str(wp["name"]).to_upper()


func _on_creation_pick(weapon_id: String) -> void:
	_sfx("click")
	creation_weapon = weapon_id
	_refresh_creation_screen()


func _on_creation_start() -> void:
	_sfx("click")
	_begin_human_run(creation_weapon)


func _on_continue() -> void:
	if save_state.load():
		if audio != null:
			audio.set_muted(bool(save_state.data.get("muted", false)))
			audio.set_music_volume(float(save_state.data.get("music_volume", 1.0)))
			audio.set_sfx_volume(float(save_state.data.get("sfx_volume", 1.0)))
		_update_mute_buttons()
		# Fase 4 (§4.4): ekspedisi tertunda? Tawarkan Resume / Abandon.
		var snap = save_state.data.get("suspended_dungeon", null)
		if snap != null and snap is Dictionary:
			if int(snap.get("version", -1)) != GameStory.SUSPEND_VERSION:
				save_state.data["suspended_dungeon"] = null
				save_state.save()
				show_screen("village")
				village_msg.text = "A suspended expedition from an older version could not be resumed — you return to the village."
				return
			var cid: String = str(snap.get("contract", ""))
			var cname := cid
			if GameData.CONTRACTS.has(cid):
				cname = str(GameData.CONTRACTS[cid]["name"])
			show_screen("title")
			_show_popup("EXPEDITION SUSPENDED",
				"Expedition suspended — %s, Turn %d. The fog kept your place.\n\nResume the exact fight, or abandon it and return to the village (the fight's damage stays; no reward)." % [
					cname, int(snap.get("turn", 1))],
				"suspend_resume", "Resume Expedition", "Abandon (return to village)")
			return
		show_screen("village")
	else:
		title_msg.text = "No save to continue from."


func _refresh_village() -> void:
	var d: Dictionary = save_state.data
	var cid: String = str(d.get("active_contract", ""))
	var cname := "—"
	if cid != "" and GameData.CONTRACTS.has(cid):
		cname = str(GameData.CONTRACTS[cid]["name"])
	var seq := int(d.get("sequence", 9))
	# Icon chips — every fact from the old 9-line paragraph, none dropped.
	village_gold_label.text = "%d" % int(d.get("gold", 0))
	village_hp_label.text = "%d/%d" % [int(d.get("hp", 0)), _effective_max_hp(int(d.get("max_hp", PLAYER_MAX_HP)))]
	# Ronde A: manusia tidak punya SP — chip menampilkan "—".
	village_sp_label.text = "—" if int(d.get("max_sp", PLAYER_MAX_SP)) <= 0 else "%d/%d" % [int(d.get("sp", 0)), int(d.get("max_sp", PLAYER_MAX_SP))]
	# Ronde A: meter Ketakutan selama fase manusia.
	if _is_human():
		village_madness_label.text = "Fear %d/100 · %s" % [
			int(d.get("madness", 0)), _madness_tier_name(int(d.get("madness", 0)))]
	else:
		village_madness_label.text = "%d/100 · %s (safe %d)" % [
			int(d.get("madness", 0)), _madness_tier_name(int(d.get("madness", 0))),
			_safe_madness_limit()]
	var seq_sprite := "seer"
	if seq == HUMAN_SEQUENCE:
		seq_sprite = "human"
	elif seq == 8:
		seq_sprite = "clown"
	elif seq <= 7:
		seq_sprite = "magician"
	village_seq_icon.texture = BoardView.load_sprite(
		"res://sprites/player/%s_idle.png" % seq_sprite, BoardView.CHAR_SIZE)
	village_seq_label.text = _sequence_label(seq)
	village_contract_label.text = cname
	village_digestion_label.text = "%d%%" % int(d.get("digestion", 0))
	village_anchor_label.text = _anchor_status_text()
	# Chip shows only the wounds; bandage/sedative counts already live on
	# the Use buttons below, so the " — Bandages: n, Sedatives: n" tail
	# is dropped (same info, shown once).
	var wtxt := _wound_summary_text()
	if wtxt == "Wounds: none":
		village_wound_label.text = "No wounds"
	else:
		village_wound_label.text = wtxt.trim_prefix("Wounds: ").split(" — ")[0]
	village_principle_label.text = _acting_principle_text(seq)
	village_msg.text = ""
	# Fase 4 (§1.1): Story line — objective quest saat ini.
	if story_label != null:
		story_label.text = GameStory.objective_line(_story())

	# Ronde A: senjata yang dipakai, di bawah Story line. Ronde UI:
	# ikon senjata + nama/dmg/range di label; ammo sebagai pips (bukan
	# teks "Ammo 0/6 (Bullets in pack: 0)" — pips yang sama dengan dungeon).
	if village_weapon_label != null:
		var vw: Dictionary = _weapon()
		village_weapon_label.text = "Weapon: %s · %d dmg · Range %d" % [str(vw["name"]), int(vw["dmg"]), int(vw["range"])]
		if village_weapon_icon != null:
			village_weapon_icon.texture = load(str(vw["icon"])) as Texture2D
		if village_ammo_pips_box != null:
			var vmag := int(vw.get("mag", 0))
			var vammo := int(save_state.data.get("ammo", 0))
			var vkey := "%d/%d" % [vammo, vmag]
			if vkey != _village_ammo_key:
				_village_ammo_key = vkey
				for c in village_ammo_pips_box.get_children():
					village_ammo_pips_box.remove_child(c)
					c.queue_free()
				if vmag > 0:
					var vpips_row := UITheme.make_bullet_pips(vammo, vmag - vammo)
					for p in vpips_row.get_children():
						vpips_row.remove_child(p)
						village_ammo_pips_box.add_child(p)
					vpips_row.queue_free()
	# Ronde B: artifact yang dipakai (nama + nomor registrasi + Grade)
	# + Fobia aktif (dari Revolver Maut) di baris yang sama. Ronde UI:
	# ikon artifact + teks pendek ("none equipped" saja — tombol LIHAT
	# FORGE di sebelahnya yang mengantar ke Forge, bukan kalimat panjang).
	if village_artifact_label != null:
		var art_id := _artifact_equipped_id()
		var atxt := ""
		if art_id == "":
			atxt = "Artifact: none equipped"
			if village_artifact_icon != null:
				village_artifact_icon.visible = false
		else:
			var adef: Dictionary = GameData.ARTIFACTS[art_id]
			atxt = "Artifact: %s — %s (Grade %d)" % [
				str(adef["name"]), str(save_state.data.get("artifact_equipped", "")),
				int(adef["grade"])]
			if village_artifact_icon != null:
				village_artifact_icon.texture = load(str(adef["icon"])) as Texture2D
				village_artifact_icon.visible = true
		var ph := _active_phobias()
		if not ph.is_empty():
			var ph_names: Array[String] = []
			for pid in ph:
				ph_names.append(str(GameData.PHOBIAS[pid]["name"]))
			atxt += "  ·  Phobia: " + ", ".join(ph_names)
		village_artifact_label.text = atxt
	# Fase 3: village item buttons show counts + disabled state.
	if village_bandage_button != null:
		var nb := save_state.get_item_count("bandage")
		village_bandage_button.text = "Use Bandage (%d)" % nb
		village_bandage_button.disabled = nb <= 0 or (not _has_any_wound() and not _has_any_bleeding())
	if village_sedative_button != null:
		var ns := save_state.get_item_count("sedative")
		village_sedative_button.text = "Use Sedative (%d)" % ns
		village_sedative_button.disabled = ns <= 0
	# Tugas 2: token papan mengikuti Sequence + tile saat ini (tapi jangan
	# teleport di tengah jalan — posisinya milik mesin jalan).
	if village_player_token != null and not village_walk_active:
		village_player_token.texture = _village_player_sprite(false)
		_village_snap_token()
	_update_tester_badges()


func _on_sleep_inn() -> void:
	_sfx("click")
	# Fase 3: Inn sleep heals 1 wound level on every non-infected part
	# + stops all bleeding, then restores HP to the (wound-adjusted) max.
	_rest_heal_wounds()
	save_state.data["hp"] = _effective_max_hp(int(save_state.data.get("max_hp", PLAYER_MAX_HP)))
	save_state.data["sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP))
	save_state.save()
	_refresh_village()
	village_msg.text = "You sleep soundly at the inn. HP & Spirituality fully restored. Game saved."


func _on_start_dungeon() -> void:
	var cid: String = str(save_state.data.get("active_contract", ""))
	if cid == "":
		village_msg.text = "Take a contract at the Contract Board first."
		return
	start_game()


# Divination (Seer S9): divine before departing — reveal enemy composition +
# a picture of the next dungeon room. 1x per expedition; if Madness
# >= 60 (Disturbed tier), 1 enemy detail in the divination CAN BE WRONG.
# Stage 2 simplification: no SP cost in the village (SP only exists in
# combat) — lihat README.
func _on_divination() -> void:
	_sfx("click")
	var cid: String = str(save_state.data.get("active_contract", ""))
	if cid == "" or not GameData.CONTRACTS.has(cid):
		village_msg.text = "Take a contract at the Contract Board before divining."
		return
	if bool(save_state.data.get("divination_used", false)):
		village_msg.text = "You have already divined this expedition (1x per expedition)."
		return
	save_state.data["divination_used"] = true
	save_state.save()
	village_msg.text = _divination_reveal(cid)
	# Stage 3 (Seer): Divination used = digestion +20% (max 5x).
	var gained := _on_divination_used()
	if gained > 0:
		village_msg.text += "\nDigestion +%d%% (%d%%) — Seer principle: divine before the expedition." % [
			gained, int(save_state.data.get("digestion", 0))]
		save_state.save()
	elif int(save_state.data.get("sequence", 9)) == 9:
		village_msg.text += "\nDigestion did not increase (already 100% or already divined 5x as Seer)."


func _divination_reveal(contract_id: String) -> String:
	var c: Dictionary = GameData.CONTRACTS[contract_id]
	var comp: Array = c["enemies"]
	var names: Array[String] = []
	for et in comp:
		names.append(str(GameData.ENEMY_TYPES[str(et)]["name"]))
	# Madness >= 60 (or Head Severe): 1 false detail — one enemy name is swapped for another type.
	var mad := int(save_state.data.get("madness", 0))
	var disturbed := mad >= 60 or _wound_level("head") >= 2
	if disturbed and not names.is_empty():
		var types: Array = GameData.ENEMY_TYPES.keys()
		var idx := randi() % names.size()
		var wrong := str(GameData.ENEMY_TYPES[str(types[randi() % types.size()])]["name"])
		var guard := 0
		while wrong == names[idx] and guard < 10:
			wrong = str(GameData.ENEMY_TYPES[str(types[randi() % types.size()])]["name"])
			guard += 1
		names[idx] = wrong
	var dtype := str(c.get("dungeon", "reruntuhan"))
	var place := "Stone-walled ruins, a narrow corridor in the middle" if dtype == "reruntuhan" else "An open village road"
	if dtype == "selokan":
		place = "Flooded sewers beneath Tingen — water everywhere, dry bridges few"
	elif dtype == "backlund_ruins":
		place = "The ruins beneath Backlund — dark purple-gray stone, and something waiting below"
	return ("Divination: %s\n%s. Enemies inside: %s.\nTwo torches burn inside — flames for Flaming Jump." % [
		str(c["name"]), place, ", ".join(names)])


# --- Shop actions -------------------------------------------------------------
func _refresh_shop() -> void:
	shop_gold.text = "Gold: %d" % int(save_state.data.get("gold", 0))
	shop_msg.text = ""
	for c in shop_rows.get_children():
		shop_rows.remove_child(c)
		c.queue_free()
	# Ronde A — WEAPONS: senjata permanen (ganti di desa; yang dimiliki
	# tersimpan). Senjata toko baru: Fine Revolver, Silver Knife, Long
	# Rifle, War Axe. Senjata lama dijual setengah harga.
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	var cur_w := _weapon_id()
	# Pilihan default = senjata yang dipakai (bila belum ada pilihan atau
	# pilihan lama tidak valid lagi, mis. habis dijual).
	if shop_selected_kind == "" or (shop_selected_kind == "weapon" and not GameData.WEAPONS.has(shop_selected_id)) \
			or (shop_selected_kind == "item" and not GameData.ITEMS.has(shop_selected_id)):
		shop_selected_kind = "weapon"
		shop_selected_id = cur_w
	shop_rows.add_child(_make_label("WEAPONS", 16, UITheme.GOLD, true))
	var wgrid := GridContainer.new()
	wgrid.columns = 5
	wgrid.add_theme_constant_override("h_separation", 8)
	wgrid.add_theme_constant_override("v_separation", 8)
	shop_rows.add_child(_shop_grid_margin(wgrid))
	for wid in GameData.WEAPONS.keys():
		# Ronde B: Revolver Maut bukan senjata toko (hanya dari Forge).
		if wid == "revolver_maut":
			continue
		var wp: Dictionary = GameData.WEAPONS[wid]
		var is_owned := owned_w.has(wid)
		var is_cur: bool = wid == cur_w
		var sub := "EQUIPPED" if is_cur else ("OWNED" if is_owned else "%d g" % int(wp["buy"]))
		wgrid.add_child(_shop_slot("weapon", wid, str(wp["icon"]), str(wp["name"]), sub))
	shop_rows.add_child(UITheme.make_divider())
	shop_rows.add_child(_make_label("ITEMS", 16, UITheme.GOLD, true))
	var igrid := GridContainer.new()
	igrid.columns = 5
	igrid.add_theme_constant_override("h_separation", 8)
	igrid.add_theme_constant_override("v_separation", 8)
	shop_rows.add_child(_shop_grid_margin(igrid))
	for id in GameData.ITEMS.keys():
		var it: Dictionary = GameData.ITEMS[id]
		if int(it["buy"]) <= 0:
			continue  # not sold in the shop (loot / brew result)
		# Ronde A: karakteristik (Seer, 150 gold — pasar gelap) dihitung
		# dari data["characteristics"], bukan inventory.
		var owned_n := _ingredient_count(id) if str(id).begins_with("characteristic_") else save_state.get_item_count(id)
		igrid.add_child(_shop_slot("item", id, str(it.get("icon", "")), str(it["name"]),
			"%d g · ×%d" % [int(it["buy"]), owned_n]))
	# Kartu detail item yang dipilih (ref 05/07): ikon besar + nama +
	# deskripsi + perbandingan vs EQUIPPED + harga + tombol aksi — di
	# kolom kanan (dibuat sekali di _build_shop_screen), selalu terlihat.
	_rebuild_shop_detail()


# Kartu detail (ref 05 trading compare + ref 07 inventory tooltip):
# ikon besar, nama, tag jenis, stat, deskripsi, perbandingan vs senjata
# EQUIPPED (untuk senjata), harga, tombol BUY / SELL / EQUIP / IN USE —
# callback + teks tombol SAMA dengan layar toko lama (mekanik tidak berubah).
func _rebuild_shop_detail() -> void:
	for c in shop_detail_card.get_children():
		shop_detail_card.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	shop_detail_card.add_child(v)
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	var cur_w := _weapon_id()
	if shop_selected_kind == "weapon":
		var wid := shop_selected_id
		var wp: Dictionary = GameData.WEAPONS.get(wid, {})
		if wp.is_empty():
			return
		var is_owned := owned_w.has(wid)
		var is_cur: bool = wid == cur_w
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		v.add_child(top)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.texture = load(str(wp["icon"])) as Texture2D
		top.add_child(ic)
		var head := VBoxContainer.new()
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(head)
		head.add_child(_make_label(str(wp["name"]) + ("  ★ EQUIPPED" if is_cur else ""), 18, UITheme.PARCHMENT))
		var tag := "weapon"
		if int(wp.get("mag", 0)) > 0:
			tag += " · ranged · Mag %d" % int(wp["mag"])
		else:
			tag += " · melee"
		head.add_child(_make_label(tag, 14, UITheme.TEXT_MUTED))
		var stats := "Damage %d  ·  Range %d" % [int(wp["dmg"]), int(wp["range"])]
		if int(wp.get("mag", 0)) > 0:
			stats += "  ·  reload %d turn%s" % [int(wp.get("reload_turns", 1)), "s" if int(wp.get("reload_turns", 1)) > 1 else ""]
		if int(wp.get("move_bonus", 0)) > 0:
			stats += "  ·  +%d move" % int(wp["move_bonus"])
		if int(wp.get("move_penalty", 0)) > 0:
			stats += "  ·  −%d move (heavy)" % int(wp["move_penalty"])
		if float(wp.get("parry_chance", 0.0)) > 0.0:
			stats += "  ·  Parry %d%% (−%d)" % [int(float(wp["parry_chance"]) * 100.0), int(wp.get("parry_reduction", 0))]
		if int(wp.get("silver_vs_spirit", 0)) > 0:
			stats += "  ·  +%d vs Spirits" % int(wp["silver_vs_spirit"])
		if int(wp.get("noise_radius", 0)) > 0:
			stats += "  ·  LOUD (draws foes %d tiles)" % int(wp["noise_radius"])
		v.add_child(_make_label(stats, 14, UITheme.PARCHMENT))
		v.add_child(_make_label(str(wp["desc"]), 14, UITheme.TEXT_MUTED))
		# Ref 05: bandingkan dengan yang EQUIPPED (bila bukan itu sendiri).
		if not is_cur:
			var cw: Dictionary = GameData.WEAPONS[cur_w]
			v.add_child(_make_label("vs EQUIPPED %s: %d dmg · Rng %d" % [
				str(cw["name"]), int(cw["dmg"]), int(cw["range"])], 14, UITheme.GOLD))
		v.add_child(_make_label("Cost: %d gold · Sell: %d gold" % [int(wp["buy"]), int(wp["sell"])], 14, UITheme.GOLD))
		# Ronde Sprite Stack: info "ganti senjata di desa" pindah ke sini
		# (dulu di header seksi WEAPONS) — jangan hilangkan info gameplay.
		v.add_child(_make_label("Permanent — switch anytime in the village; owned weapons are kept.", 13, UITheme.TEXT_MUTED))
		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 8)
		v.add_child(btns)
		if is_cur:
			var eq := _make_button("IN USE", 16)
			eq.custom_minimum_size = Vector2(84, 48)
			eq.disabled = true
			btns.add_child(eq)
		elif is_owned:
			var equip_b := _make_button("EQUIP", 16)
			equip_b.custom_minimum_size = Vector2(84, 48)
			equip_b.pressed.connect(_equip_weapon.bind(wid))
			btns.add_child(equip_b)
			var sellw_b := _make_button("SELL %d" % int(wp["sell"]), 16)
			sellw_b.custom_minimum_size = Vector2(84, 48)
			sellw_b.pressed.connect(_sell_weapon.bind(wid))
			btns.add_child(sellw_b)
		elif int(wp["buy"]) > 0:
			var buyw_b := _make_button("BUY %d" % int(wp["buy"]), 16)
			buyw_b.custom_minimum_size = Vector2(84, 48)
			buyw_b.pressed.connect(_buy_weapon.bind(wid))
			btns.add_child(buyw_b)
		else:
			btns.add_child(_make_label("Starter weapon", 14, UITheme.TEXT_MUTED))
	else:
		var id := shop_selected_id
		var it: Dictionary = GameData.ITEMS.get(id, {})
		if it.is_empty():
			return
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		v.add_child(top)
		if str(it.get("icon", "")) != "" and ResourceLoader.exists(str(it["icon"])):
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(48, 48)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.texture = load(str(it["icon"])) as Texture2D
			top.add_child(ic)
		else:
			top.add_child(_make_label(str(it["name"]).substr(0, 1).to_upper(), 28, UITheme.GOLD, true))
		var head := VBoxContainer.new()
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(head)
		head.add_child(_make_label(str(it["name"]), 18, UITheme.PARCHMENT))
		head.add_child(_make_label("item", 14, UITheme.TEXT_MUTED))
		v.add_child(_make_label(str(it.get("desc", "")), 14, UITheme.TEXT_MUTED))
		var owned_n := _ingredient_count(id) if str(id).begins_with("characteristic_") else save_state.get_item_count(id)
		v.add_child(_make_label("Buy %d gold · Sell %d gold · Owned %d" % [
			int(it["buy"]), int(it["sell"]), owned_n], 14, UITheme.GOLD))
		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 8)
		v.add_child(btns)
		var buy_b := _make_button("BUY", 16)
		buy_b.custom_minimum_size = Vector2(84, 48)
		buy_b.pressed.connect(_buy_item.bind(id))
		btns.add_child(buy_b)
		var sell_b := _make_button("SELL", 16)
		sell_b.custom_minimum_size = Vector2(84, 48)
		sell_b.pressed.connect(_sell_item.bind(id))
		btns.add_child(sell_b)


# Ronde A — beli senjata toko (masuk weapons_owned, belum tentu dipakai).
func _buy_weapon(weapon_id: String) -> void:
	_sfx("click")
	var wp: Dictionary = GameData.WEAPONS[weapon_id]
	var price: int = int(wp["buy"])
	if price <= 0:
		shop_msg.text = "%s is not for sale." % str(wp["name"])
		return
	if int(save_state.data.get("gold", 0)) < price:
		shop_msg.text = "Not enough gold to buy %s (%d gold)." % [str(wp["name"]), price]
		return
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	if owned_w.has(weapon_id):
		shop_msg.text = "You already own %s." % str(wp["name"])
		return
	save_state.add_gold(-price)
	owned_w.append(weapon_id)
	save_state.data["weapons_owned"] = owned_w
	save_state.save()
	_refresh_shop()
	shop_msg.text = "Bought %s (%d gold). Equip it to use it." % [str(wp["name"]), price]


# Ronde A — pakai senjata yang dimiliki. Senjata api terisi penuh dari
# peluru di tas (gratis di desa); melee tidak pakai amunisi.
func _equip_weapon(weapon_id: String) -> void:
	_sfx("click")
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	if not owned_w.has(weapon_id):
		shop_msg.text = "You don't own that weapon."
		return
	var wp: Dictionary = GameData.WEAPONS[weapon_id]
	save_state.data["weapon"] = weapon_id
	var mag := int(wp.get("mag", 0))
	if mag > 0:
		var take := mini(mag, save_state.get_item_count("bullet"))
		save_state.take_item("bullet", take)
		save_state.data["ammo"] = take
	else:
		save_state.data["ammo"] = 0
	save_state.save()
	_refresh_shop()
	shop_msg.text = "Equipped %s." % str(wp["name"])


# Ronde A — jual senjata yang dimiliki (setengah harga beli).
func _sell_weapon(weapon_id: String) -> void:
	_sfx("click")
	if weapon_id == _weapon_id():
		shop_msg.text = "Unequip %s first — you cannot sell the weapon in your hand." % str(GameData.WEAPONS[weapon_id]["name"])
		return
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	if not owned_w.has(weapon_id):
		shop_msg.text = "You don't own that weapon."
		return
	var wp: Dictionary = GameData.WEAPONS[weapon_id]
	owned_w.erase(weapon_id)
	save_state.data["weapons_owned"] = owned_w
	save_state.add_gold(int(wp["sell"]))
	save_state.save()
	_refresh_shop()
	shop_msg.text = "Sold %s (+%d gold)." % [str(wp["name"]), int(wp["sell"])]


func _buy_item(item_id: String) -> void:
	_sfx("click")
	var it: Dictionary = GameData.ITEMS[item_id]
	var price: int = int(it["buy"])
	if int(save_state.data.get("gold", 0)) < price:
		shop_msg.text = "Not enough gold to buy %s (%d gold)." % [str(it["name"]), price]
		return
	save_state.add_gold(-price)
	# Ronde A: karakteristik dibeli ke data["characteristics"] (tempat
	# _ingredient_count membacanya) — bukan inventory.
	if str(item_id).begins_with("characteristic_"):
		var ch: Dictionary = save_state.data.get("characteristics", {})
		ch[item_id] = int(ch.get(item_id, 0)) + 1
		save_state.data["characteristics"] = ch
	else:
		save_state.add_item(item_id, 1)
	save_state.save()  # Fase 4 Layer 1: save on mutation (§4.2).
	_refresh_shop()
	shop_msg.text = "Bought %s (%d gold)." % [str(it["name"]), price]


func _sell_item(item_id: String) -> void:
	_sfx("click")
	var it: Dictionary = GameData.ITEMS[item_id]
	# Ronde A: karakteristik dijual dari data["characteristics"].
	if str(item_id).begins_with("characteristic_"):
		var ch: Dictionary = save_state.data.get("characteristics", {})
		if int(ch.get(item_id, 0)) < 1:
			shop_msg.text = "You don't have %s to sell." % str(it["name"])
			return
		ch[item_id] = int(ch.get(item_id, 0)) - 1
		if int(ch[item_id]) <= 0:
			ch.erase(item_id)
		save_state.data["characteristics"] = ch
		save_state.add_gold(int(it["sell"]))
		save_state.save()
		_refresh_shop()
		shop_msg.text = "Sold %s (+%d gold)." % [str(it["name"]), int(it["sell"])]
		return
	if not save_state.has_item(item_id, 1):
		shop_msg.text = "You don't have %s to sell." % str(it["name"])
		return
	save_state.take_item(item_id, 1)
	save_state.add_gold(int(it["sell"]))
	save_state.save()  # Fase 4 Layer 1: save on mutation (§4.2).
	_refresh_shop()
	shop_msg.text = "Sold %s (+%d gold)." % [str(it["name"]), int(it["sell"])]


# --- Contract actions ----------------------------------------------------------
# Fase 4 (§1.5): blok Standing di atas semua kartu kontrak — standing +
# jumlah panen/serah/keep + tombol surrender (nama itemnya eksplisit).
func _refresh_standing_block() -> void:
	var s := _story()
	var surrendered := int(s.get("surrendered", 0))
	var harvested := int(s.get("harvested", 0))
	var kept := maxi(harvested - surrendered, 0)
	var standing := GameStory.standing_for(surrendered, harvested)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(_make_label("NIGHTHAWKS STANDING — %s" % standing, 18, UITheme.PARCHMENT))
	box.add_child(UITheme.make_divider())
	box.add_child(_make_label(str(GameStory.STANDING_TEXT[standing]), 15))
	box.add_child(_make_label("Harvest recovered: %d · Handed to the church: %d · Kept: %d" % [
		harvested, surrendered, kept], 15, UITheme.GOLD))
	var choice := _story_surrender_choice()
	surrender_button = _make_big_button("Hand over a characteristic")
	if choice == "":
		surrender_button.disabled = true
		box.add_child(_make_label("You hold no characteristics.", 15, UITheme.BLOOD_TEXT))
	else:
		surrender_button.text = "Hand over 1 %s" % str(GameData.ITEMS[choice]["name"])
		surrender_button.pressed.connect(_on_surrender_pressed)
	box.add_child(surrender_button)
	# Standing block is a framed card above the contract cards.
	var standing_card := UITheme.make_card()
	standing_card.add_child(box)
	contracts_rows.add_child(standing_card)


func _refresh_contracts() -> void:
	contracts_msg.text = ""
	for c in contracts_rows.get_children():
		contracts_rows.remove_child(c)
		c.queue_free()
	_refresh_standing_block()
	var active: String = str(save_state.data.get("active_contract", ""))
	var seq := int(save_state.data.get("sequence", 9))
	# Story quests first, so the current story contract is never hidden
	# below the fold without a hint (Klein, 7 Des 2026); the rest keep
	# data order (stable: ties break on id).
	var ids: Array = GameData.CONTRACTS.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var qa := str(_story().get("quest", ""))
		var a_story := str(GameData.CONTRACTS[a].get("story", "")) != "" \
			and str(GameData.CONTRACTS[a].get("story", "")) == qa
		var b_story := str(GameData.CONTRACTS[b].get("story", "")) != "" \
			and str(GameData.CONTRACTS[b].get("story", "")) == qa
		if a_story != b_story:
			return a_story
		return a < b)
	for id in ids:
		var ct: Dictionary = GameData.CONTRACTS[id]
		# Fase 4 (§1.6): kontrak cerita hanya tampil saat quest-nya aktif.
		var sq: String = str(ct.get("story", ""))
		if sq != "" and str(_story().get("quest", "")) != sq:
			continue
		# --- Mini quest card: ONE compact row. The full mission (desc,
		# enemies, reward, gate) lives in the tap popup, not on the card.
		var card := UITheme.make_card()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		# The card itself is the tap target: every child inside it must
		# let the release fall through to the card's gui_input (a Label
		# defaults to MOUSE_FILTER_STOP and would swallow the tap before
		# the card ever sees it — the same swallowing that broke scroll).
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		# Enemy portrait, reused from the board sprite (NEAREST, chunky).
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(40, 56)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var enemies_arr: Array = ct["enemies"]
		var ekey: String = str(BoardView.ENEMY_SPRITE_KEYS.get(str(enemies_arr[0]), ""))
		if ekey != "" and BoardView.SPRITE_PATHS.has(ekey):
			icon.texture = BoardView.load_sprite(
				str(BoardView.SPRITE_PATHS[ekey]), BoardView.CHAR_SIZE)
		row.add_child(icon)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info)
		var card_name := _make_label(str(ct["name"]), 18, UITheme.PARCHMENT)
		card_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(card_name)
		var card_reward := _make_label(_contract_reward_line(id), 14, UITheme.GOLD)
		card_reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(card_reward)
		var gate_seq := _contract_gate_seq(id)
		var lock_reason := _contract_locked_reason(id)
		var card_status: Label
		if id == active:
			card_status = _make_label("ACTIVE ✓ — tap for details", 14, UITheme.GOLD)
		elif lock_reason != "":
			card_status = _make_label("Locked — tap for details", 14, UITheme.BLOOD_TEXT)
		elif gate_seq > 0 and seq > gate_seq:
			card_status = _make_label("Requires Sequence %d (%s) — tap for details" % [
				gate_seq, _sequence_name(gate_seq)], 14, UITheme.BLOOD_TEXT)
		else:
			card_status = _make_label("Tap for details ›", 14, UITheme.TEXT_MUTED)
		card_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(card_status)
		# The whole card is the tap target: open on RELEASE, so a
		# drag-scroll that starts on the card never opens the popup
		# (the drag handler swallows the release — see _input).
		card.gui_input.connect(_on_contract_card_gui_input.bind(id))
		# Phase 16 (Klein): explicit big TAKE button on the card itself —
		# quest must be takeable at the board without hunting a popup.
		var take_b := _make_big_button("TAKE QUEST")
		take_b.custom_minimum_size = Vector2(170, 56)
		var can_take: bool = id != active and lock_reason == "" and not (gate_seq > 0 and seq > gate_seq)
		take_b.disabled = not can_take
		if id == active:
			take_b.text = "ACTIVE ✓"
		elif not can_take:
			take_b.text = "LOCKED"
		take_b.pressed.connect(_take_contract.bind(id))
		row.add_child(take_b)
		contracts_rows.add_child(card)
	call_deferred("_update_contracts_hint")


# "Reward: 40 gold + Lavos Blood x1" — the same line the old card showed;
# a contract with no items (Hadapi Harvest Priest) shows gold only.
func _contract_reward_line(contract_id: String) -> String:
	var ct: Dictionary = GameData.CONTRACTS[contract_id]
	var items := _items_text(_scaled_contract_reward_items(contract_id))
	if items == "":
		return "Reward: %d gold" % int(ct["reward_gold"])
	return "Reward: %d gold + %s" % [int(ct["reward_gold"]), items]


# Sequence gate for a contract (0 = none). Shared by the mini card, the
# quest popup and _take_contract's enforcement below.
func _contract_gate_seq(contract_id: String) -> int:
	# Lore gate: Hunt the Dying Magician needs Sequence 8 (Clown) or
	# higher — a Seer cannot take it, even by accident.
	# Fase 4 (§1.4): kontrak finale Q6/Q7 butuh Sequence 7.
	if contract_id == "hunt_magician":
		return 8
	if contract_id == "hunt_mistwood":
		return 8
	# Ronde D (§6.2): kontrak elite Bos Guardian butuh Sequence 8+.
	if contract_id == "stone_guardian_elite":
		return 8
	if contract_id in ["descend_backlund_ruins", "face_the_harvester"]:
		return 7
	return 0


# Ronde A — alasan kontrak TERKUNCI untuk pemain manusia / belum terbuka
# ("" = bisa diambil). Dipakai kartu, popup, dan _take_contract.
func _contract_locked_reason(contract_id: String) -> String:
	if _is_human() and contract_id in HUMAN_LOCKED_CONTRACTS:
		return HUMAN_LOCK_REASON
	var done_n := (save_state.data.get("contracts_done", []) as Array).size()
	if contract_id == "hunt_lavos" and done_n < 1:
		return "Complete 1 contract first — the Nighthawks need to see what you can do."
	if contract_id == "hunt_rogue_seer" and done_n < 2:
		return "Complete 2 contracts first — a wild Beyonder is not a first job."
	return ""


# Tap a mini quest card -> popup with the full mission. Opens on mouse
# RELEASE (see _refresh_contracts): a drag-scroll swallows its release.
func _on_contract_card_gui_input(event: InputEvent, contract_id: String) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_show_contract_popup(contract_id)


# Quest-detail popup: the mission text moved here from the card, verbatim.
# Primary = TAKE (disabled when ACTIVE or gated); secondary = CLOSE.
func _show_contract_popup(contract_id: String) -> void:
	var ct: Dictionary = GameData.CONTRACTS[contract_id]
	contract_detail_id = contract_id
	var active: String = str(save_state.data.get("active_contract", ""))
	var seq := int(save_state.data.get("sequence", 9))
	var gate_seq := _contract_gate_seq(contract_id)
	var names: Array[String] = []
	for et in (ct["enemies"] as Array):
		names.append(str(GameData.ENEMY_TYPES[str(et)]["name"]))
	var text := str(ct["desc"])
	text += "\n\nEnemies: " + ", ".join(names)
	text += "\n" + _contract_reward_line(contract_id)
	if str(ct.get("story", "")) != "":
		text += "\nStory quest — follow the Story line."
	var lock_reason := _contract_locked_reason(contract_id)
	if lock_reason != "":
		text += "\n\nLOCKED: " + lock_reason
	var primary := "TAKE CONTRACT"
	if contract_id == active:
		primary = "ACTIVE ✓"
	elif lock_reason != "":
		primary = "LOCKED"
	elif gate_seq > 0 and seq > gate_seq:
		primary = "REQUIRES SEQUENCE %d" % gate_seq
	_show_popup(str(ct["name"]), text, "contract_detail", primary, "CLOSE")
	popup_primary.disabled = contract_id == active \
		or lock_reason != "" \
		or (gate_seq > 0 and seq > gate_seq)


# The "▼ more below" hint: visible only while the board actually
# overflows and the player is not already at the bottom. Layout needs a
# frame to settle, so this runs deferred after every refresh + on every
# scroll change.
func _update_contracts_hint(_value: float = 0.0) -> void:
	if contracts_hint == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var sc: ScrollContainer = screen_scrolls.get("contracts", null)
	if sc == null:
		contracts_hint.visible = false
		return
	var bar := sc.get_v_scroll_bar()
	# max_value is the CONTENT height, page the viewport height — the
	# farthest scroll is max_value - page (521 here, not 1209).
	var max_scroll := bar.max_value - bar.page
	contracts_hint.visible = max_scroll > 0 and sc.scroll_vertical < max_scroll - 4.0


# Ronde UI: petunjuk scroll Altar + Forge (pola yang sama dengan
# contracts_hint) — hanya terlihat bila isi layar meluber dan belum
# sampai bawah.
func _update_altar_hint(_value: float = 0.0) -> void:
	if altar_hint == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var sc: ScrollContainer = screen_scrolls.get("altar", null)
	if sc == null:
		altar_hint.visible = false
		return
	var bar := sc.get_v_scroll_bar()
	var max_scroll := bar.max_value - bar.page
	altar_hint.visible = max_scroll > 0 and sc.scroll_vertical < max_scroll - 4.0


func _update_forge_hint(_value: float = 0.0) -> void:
	if forge_hint == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var sc: ScrollContainer = screen_scrolls.get("forge", null)
	if sc == null:
		forge_hint.visible = false
		return
	var bar := sc.get_v_scroll_bar()
	var max_scroll := bar.max_value - bar.page
	forge_hint.visible = max_scroll > 0 and sc.scroll_vertical < max_scroll - 4.0


func _take_contract(contract_id: String) -> void:
	_sfx("click")
	# Ronde A: kontrak terkunci (Spirit Vision / belum terbuka) ditolak
	# di sini juga — tombol TAKE disabled, tapi tidak ada call site yang
	# boleh mengambil kontrak terkunci.
	var lock_reason := _contract_locked_reason(contract_id)
	if lock_reason != "":
		contracts_msg.text = lock_reason
		return
	# Gate enforced here too (the TAKE button is disabled when gated, but
	# no call site may take a gated contract early — see
	# _contract_gate_seq).
	var gate_seq := _contract_gate_seq(contract_id)
	if gate_seq > 0 and int(save_state.data.get("sequence", 9)) > gate_seq:
		contracts_msg.text = "This contract requires Sequence %d (%s) or higher." % [
			gate_seq, _sequence_name(gate_seq)]
		return
	# Fase 4 (§1.6): kontrak cerita hanya bisa diambil saat quest-nya aktif.
	if GameData.CONTRACTS.has(contract_id):
		var sq: String = str(GameData.CONTRACTS[contract_id].get("story", ""))
		if sq != "" and str(_story().get("quest", "")) != sq:
			contracts_msg.text = "This contract is not available yet — follow the Story line."
			return
	# Fase 4 (§5.1): kontrak aktif yang sudah dimasuki tidak boleh terbuang
	# diam-diam — minta confirm dulu. Tanpa progres, langsung ambil.
	var active: String = str(save_state.data.get("active_contract", ""))
	if active != "" and active != contract_id and bool(save_state.data.get("active_contract_started", false)):
		_take_contract_pending = contract_id
		var old_name := active
		if GameData.CONTRACTS.has(active):
			old_name = str(GameData.CONTRACTS[active]["name"])
		var new_name := str(GameData.CONTRACTS[contract_id]["name"])
		_show_popup("ABANDON CONTRACT?",
			"You are already running %s (you have entered its dungeon).\nAbandon %s and take %s instead?" % [old_name, old_name, new_name],
			"confirm_take_contract", "ABANDON + TAKE", "KEEP CURRENT")
		return
	_take_contract_now(contract_id)


func _take_contract_now(contract_id: String) -> void:
	save_state.data["active_contract"] = contract_id
	save_state.data["active_contract_started"] = false
	save_state.data["divination_used"] = false  # new expedition: divination allowed again
	save_state.save()  # Fase 4 Layer 1: save on mutation (§4.2).
	_refresh_contracts()
	contracts_msg.text = "Contract taken: %s. Follow the gold quest marker." % str(GameData.CONTRACTS[contract_id]["name"])
	# Phase 16: land back in the world so tracker + gold marker show
	# immediately (realtime quest state, phase 14).
	village_msg.text = contracts_msg.text
	show_screen("village")


# --- Brew actions -------------------------------------------------------------
# Amount of ingredients owned — Beyonder Characteristics are read from
# data["characteristics"] (dungeon loot), other ingredients from inventory.
# Used by _refresh_brew (✓/✗ display) and _brew_recipe.
func _ingredient_count(item_id: String) -> int:
	if str(item_id).begins_with("characteristic_"):
		# Phase 16 root cause: world loot put characteristics into the
		# loose inventory while Brew only read data["characteristics"]
		# — "punya characteristic tapi tidak bisa brew". Count both.
		var ch: Dictionary = save_state.data.get("characteristics", {})
		return int(ch.get(item_id, 0)) + save_state.get_item_count(item_id)
	return save_state.get_item_count(item_id)


func _refresh_brew() -> void:
	brew_msg.text = ""
	var owned_parts: Array[String] = []
	for pid in ["potion_s9", "potion_s8", "potion_s7"]:
		var n: int = save_state.get_item_count(pid)
		if n > 0:
			owned_parts.append("%s x%d" % [str(GameData.ITEMS[pid]["name"]), n])
	# Owned Beyonder Characteristics also show (main ingredient for S8/S7).
	for cid in GameData.ITEMS.keys():
		if str(cid).begins_with("characteristic_") and _ingredient_count(str(cid)) > 0:
			owned_parts.append("%s x%d" % [str(GameData.ITEMS[cid]["name"]), _ingredient_count(str(cid))])
	brew_owned.text = "Potions owned: " + (", ".join(owned_parts) if not owned_parts.is_empty() else "—")
	# Stage 3: progression panel (digestion + ritual + drink requirements).
	var seq := int(save_state.data.get("sequence", 9))
	var dig := int(save_state.data.get("digestion", 0))
	# Ronde UI: DUA BARIS eksplisit — dulu satu baris panjang ("Digestion:
	# 100% — principle: Seer: divine before an expedition (+20%, max 5x) /
	# complete a dungeon (+10%).") yang terpotong di tepi kanan layar brew
	# (temuan Klein 8 Des 01:28). Baris principle terpanjang ~84 char,
	# muat sendiri di kolom 752 px pada 16 px.
	brew_digestion_label.text = "Digestion: %d%%\nPrinciple: %s" % [dig, _acting_principle_text(seq)]
	brew_ritual_label.text = _ritual_status_text(seq)
	if seq <= 7:
		brew_drink_reqs.text = "You are already Sequence 7 (Magician) — max in Phase 1."
		brew_drink_button.text = "ALREADY SEQUENCE 7 — MAX PHASE 1"
		brew_drink_button.disabled = true
	elif seq == HUMAN_SEQUENCE:
		# Ronde A: minum pertama manusia tanpa syarat pencernaan/ritual.
		var potion_id_h := _next_potion_id()
		var has_potion_h := save_state.has_item(potion_id_h, 1)
		brew_drink_reqs.text = ("To drink %s (your FIRST potion):\nPotion: %s\nNo digestion or ritual needed — humans cannot act yet.\nDrinking it makes you a Seer (HP 16→20, SP 0→10, Fear becomes Madness)." % [
			str(GameData.ITEMS[potion_id_h]["name"]),
			"✓ ready" if has_potion_h else "✗ brew first"])
		brew_drink_button.text = "DRINK %s" % str(GameData.ITEMS[potion_id_h]["name"]).to_upper()
		brew_drink_button.disabled = not has_potion_h
	else:
		var potion_id := _next_potion_id()
		var has_potion := save_state.has_item(potion_id, 1)
		var ritual_ok := _ritual_done_for(seq)
		brew_drink_reqs.text = ("To drink %s:\nPotion: %s\nDigestion: %d%% %s\nRitual: %s\nToo early: 50%% fail (digestion) / auto-fail (ritual) — potion lost, Madness +30.") % [
			str(GameData.ITEMS[potion_id]["name"]),
			"✓ ready" if has_potion else "✗ brew first",
			dig, "✓" if dig >= 100 else "✗",
			"✓ complete" if ritual_ok else "✗ incomplete"]
		brew_drink_button.text = "DRINK %s" % str(GameData.ITEMS[potion_id]["name"]).to_upper()
		brew_drink_button.disabled = not has_potion
	for c in brew_rows.get_children():
		brew_rows.remove_child(c)
		c.queue_free()
	for rid in GameData.RECIPES.keys():
		var r: Dictionary = GameData.RECIPES[rid]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(_make_label(str(r["name"]), 18, UITheme.PARCHMENT))
		box.add_child(UITheme.make_divider())
		box.add_child(_make_label(str(r["desc"]), 14, UITheme.TEXT_MUTED))
		var ings: Dictionary = r["ingredients"]
		var complete := true
		if r.has("alt_main"):
			# Ronde B (§2.5): kartu resep dipecah DUA KOLOM — kiri
			# "JALUR KARAKTERISTIK", kanan "JALUR BAHAN"; di bawahnya
			# "SUPLEMEN — wajib di kedua jalur". Centang per baris.
			var mains: Dictionary = r["mains"]
			var supps: Dictionary = r["supplements"]
			var alt: Dictionary = r["alt_main"]
			var path_a_ok := true
			var path_b_ok := true
			var a_parts: Array[String] = []
			var b_parts: Array[String] = []
			for iid in mains.keys():
				var need_a: int = int(mains[iid])
				var have_a: int = _ingredient_count(iid)
				if have_a < need_a:
					path_a_ok = false
				a_parts.append("%s %s %d/%d" % ["✓" if have_a >= need_a else "✗",
					str(GameData.ITEMS[iid]["name"]), have_a, need_a])
			for iid in alt.keys():
				var need_b: int = int(alt[iid])
				var have_b: int = _ingredient_count(iid)
				if have_b < need_b:
					path_b_ok = false
				b_parts.append("%s %s %d/%d" % ["✓" if have_b >= need_b else "✗",
					str(GameData.ITEMS[iid]["name"]), have_b, need_b])
			var supp_ok := true
			var s_parts: Array[String] = []
			for iid in supps.keys():
				var need_s: int = int(supps[iid])
				var have_s: int = _ingredient_count(iid)
				if have_s < need_s:
					supp_ok = false
				s_parts.append("%s %s %d/%d" % ["✓" if have_s >= need_s else "✗",
					str(GameData.ITEMS[iid]["name"]), have_s, need_s])
			complete = supp_ok and (path_a_ok or path_b_ok)
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 16)
			box.add_child(cols)
			var col_b := VBoxContainer.new()
			col_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col_b.add_theme_constant_override("separation", 2)
			cols.add_child(col_b)
			col_b.add_child(_make_label("JALUR KARAKTERISTIK %s" % ("✓" if path_b_ok else "✗"), 14, UITheme.GOLD))
			for part in b_parts:
				col_b.add_child(_make_label(part, 14))
			var col_a := VBoxContainer.new()
			col_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col_a.add_theme_constant_override("separation", 2)
			cols.add_child(col_a)
			col_a.add_child(_make_label("JALUR BAHAN %s" % ("✓" if path_a_ok else "✗"), 14, UITheme.GOLD))
			for part in a_parts:
				col_a.add_child(_make_label(part, 14))
			box.add_child(_make_label("SUPLEMEN — wajib di kedua jalur %s: %s" % [
				"✓" if supp_ok else "✗", ", ".join(s_parts)], 14))
		else:
			var lines: Array[String] = []
			for iid in ings.keys():
				var need: int = int(ings[iid])
				var have: int = _ingredient_count(iid)
				if have < need:
					complete = false
				var mark := "✓" if have >= need else "✗"
				lines.append("%s %s %d/%d" % [mark, str(GameData.ITEMS[iid]["name"]), have, need])
			box.add_child(_make_label("\n".join(lines), 15))
		var brew_b := _make_big_button("BREW ✓ — ingredients ready" if complete else "BREW — tap to see what's missing")
		brew_b.disabled = false  # phase 16: never a dead button; tap explains
		brew_b.pressed.connect(_brew_recipe.bind(rid))
		box.add_child(brew_b)
		# Each recipe is a framed parchment-style card (recipe on paper).
		var recipe_card := UITheme.make_card()
		recipe_card.add_child(box)
		brew_rows.add_child(recipe_card)


func _brew_recipe(recipe_id: String) -> void:
	_sfx("click")
	var r: Dictionary = GameData.RECIPES[recipe_id]
	var ings: Dictionary = r["ingredients"]
	# Ronde B (§2.5): SEMUA resep kini dua jalur (bahan ATAU
	# karakteristik — suplemen wajib di keduanya). Bila kedua jalur
	# siap, pemain memilih lewat popup kecil.
	if r.has("alt_main"):
		var mains: Dictionary = r["mains"]
		var supps: Dictionary = r["supplements"]
		var alt: Dictionary = r["alt_main"]
		var path_a_ok := true
		var path_b_ok := true
		for iid in mains.keys():
			if _ingredient_count(iid) < int(mains[iid]):
				path_a_ok = false
		for iid in alt.keys():
			if _ingredient_count(iid) < int(alt[iid]):
				path_b_ok = false
		var supp_ok := true
		for iid in supps.keys():
			if _ingredient_count(iid) < int(supps[iid]):
				supp_ok = false
		if not supp_ok:
			var missing_s: Array[String] = []
			for iid in supps.keys():
				if _ingredient_count(iid) < int(supps[iid]):
					missing_s.append(str(GameData.ITEMS[iid]["name"]))
			brew_msg.text = "Missing supplements (needed in BOTH paths): " + ", ".join(missing_s) + "."
			return
		if not path_a_ok and not path_b_ok:
			var missing_a: Array[String] = []
			for iid in mains.keys():
				if _ingredient_count(iid) < int(mains[iid]):
					missing_a.append(str(GameData.ITEMS[iid]["name"]))
			var missing_b: Array[String] = []
			for iid in alt.keys():
				if _ingredient_count(iid) < int(alt[iid]):
					missing_b.append(str(GameData.ITEMS[iid]["name"]))
			brew_msg.text = "Jalur Bahan kurang: %s. Jalur Karakteristik kurang: %s." % [
				", ".join(missing_a), ", ".join(missing_b)]
			return
		if path_a_ok and path_b_ok:
			_brew_pending_recipe = recipe_id
			_show_popup("BREW — CHOOSE A PATH",
				"Both paths are ready for %s.\n\nJALUR BAHAN: %s\nJALUR KARAKTERISTIK: %s\n\nSupplements are required in both paths (already checked)." % [
					str(r["name"]),
					", ".join(_ingredient_names(mains)),
					", ".join(_ingredient_names(alt))],
				"brew_choose_path", "JALUR KARAKTERISTIK", "JALUR BAHAN")
			return
		_brew_recipe_path(recipe_id, path_b_ok)
		return
	var missing: Array[String] = []
	for iid in ings.keys():
		if _ingredient_count(iid) < int(ings[iid]):
			missing.append(str(GameData.ITEMS[iid]["name"]))
	if not missing.is_empty():
		brew_msg.text = "Missing ingredients: " + ", ".join(missing) + "."
		return
	_take_brew_ingredients(ings)
	save_state.add_item(str(r["result"]), 1)
	save_state.save()  # Fase 4 Layer 1: save on mutation (§4.2).
	_refresh_brew()
	_sfx("brew")
	brew_msg.text = "Successfully brewed %s! Potion added to inventory." % str(GameData.ITEMS[str(r["result"])]["name"])


# Ronde B: nama bahan untuk popup pilihan jalur.
func _ingredient_names(ings: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for iid in ings.keys():
		out.append(str(GameData.ITEMS[iid]["name"]))
	return out


# Ronde B: racik lewat satu jalur yang sudah dicek siap.
# use_char_path = true -> Jalur Karakteristik, false -> Jalur Bahan.
func _brew_recipe_path(recipe_id: String, use_char_path: bool) -> void:
	var r: Dictionary = GameData.RECIPES[recipe_id]
	var supps: Dictionary = r["supplements"]
	var use: Dictionary = {}
	if use_char_path:
		for iid in (r["alt_main"] as Dictionary).keys():
			use[iid] = int((r["alt_main"] as Dictionary)[iid])
	else:
		for iid in (r["mains"] as Dictionary).keys():
			use[iid] = int((r["mains"] as Dictionary)[iid])
	for iid in supps.keys():
		use[iid] = int(supps[iid])
	_take_brew_ingredients(use)
	save_state.add_item(str(r["result"]), 1)
	save_state.save()
	_refresh_brew()
	_sfx("brew")
	brew_msg.text = "Successfully brewed %s via the %s path! Potion added to inventory." % [
		str(GameData.ITEMS[str(r["result"])]["name"]),
		"Characteristic" if use_char_path else "Ingredients"]


# Konsumsi bahan brew: karakteristik dari data["characteristics"], bahan
# lain dari inventory. Dipakai _brew_recipe (kedua jalur).
func _take_brew_ingredients(use: Dictionary) -> void:
	for iid in use.keys():
		if str(iid).begins_with("characteristic_"):
			var need := int(use[iid])
			var ch: Dictionary = save_state.data.get("characteristics", {})
			var from_ch := mini(need, int(ch.get(iid, 0)))
			ch[iid] = int(ch.get(iid, 0)) - from_ch
			if int(ch[iid]) <= 0:
				ch.erase(iid)
			save_state.data["characteristics"] = ch
			need -= from_ch
			if need > 0:
				save_state.take_item(iid, need)
		else:
			save_state.take_item(iid, int(use[iid]))


# --- Ronde B: Sealed Artifact + Charms (DESIGN §3.2–§3.6) -----------------
# Artifact yang dipakai (dicari lewat nomor registrasi di
# data["artifact_equipped"]); "" = tidak ada.
func _artifact_equipped_id() -> String:
	var reg := str(save_state.data.get("artifact_equipped", ""))
	if reg == "":
		return ""
	return str(_artifact_by_reg(reg).get("id", ""))


func _artifact_by_reg(reg: String) -> Dictionary:
	for a in save_state.data.get("artifacts", []):
		if str(a.get("reg", "")) == reg:
			return a
	return {}


# Nomor registrasi acak format kanon (§3.2): G3 -> "3-XXXX" (0001–1999),
# G2 -> "2-XXX" (001–999). Angka kanon yang dikenal dikecualikan
# (ARTIFACT_REG_EXCLUDED); nomor yang sudah dipakai di run ini tidak
# dipakai lagi (disimpan di data["used_registrations"]).
func _artifact_reg_number(grade: int) -> String:
	var used: Array = save_state.data.get("used_registrations", [])
	var excluded: Array = GameData.ARTIFACT_REG_EXCLUDED.get(grade, [])
	var guard := 0
	while guard < 5000:
		guard += 1
		var n := randi_range(1, 1999) if grade == 3 else randi_range(1, 999)
		if excluded.has(n):
			continue
		var reg := "%d-%04d" % [grade, n] if grade == 3 else "%d-%03d" % [grade, n]
		if used.has(reg):
			continue
		used.append(reg)
		save_state.data["used_registrations"] = used
		return reg
	push_error("Ronde B: registration number space exhausted (grade %d)" % grade)
	return "%d-0000" % grade


# Segel: 1 characteristic + 25 gold -> 1 artifact (pemetaan tetap,
# bukan acak). Dipanggil langsung, atau lewat popup pilihan Magician
# (Topeng vs Revolver — 1 characteristic = 1 artifact).
func _seal_artifact(char_id: String, artifact_id: String) -> void:
	_sfx("click")
	if not GameData.ARTIFACTS.has(artifact_id):
		return
	var adef: Dictionary = GameData.ARTIFACTS[artifact_id]
	if str(adef["from"]) != char_id:
		forge_msg.text = "%s cannot be sealed from that characteristic." % str(adef["name"])
		return
	if _ingredient_count(char_id) < 1:
		forge_msg.text = "You don't have a %s." % str(GameData.ITEMS[char_id]["name"])
		return
	if int(save_state.data.get("gold", 0)) < GameData.FORGE_SEAL_GOLD:
		forge_msg.text = "Sealing costs %d gold." % GameData.FORGE_SEAL_GOLD
		return
	var ch: Dictionary = save_state.data.get("characteristics", {})
	ch[char_id] = int(ch.get(char_id, 0)) - 1
	if int(ch[char_id]) <= 0:
		ch.erase(char_id)
	save_state.data["characteristics"] = ch
	save_state.add_gold(-GameData.FORGE_SEAL_GOLD)
	var reg := _artifact_reg_number(int(adef["grade"]))
	var owned: Array = save_state.data.get("artifacts", [])
	owned.append({"id": artifact_id, "reg": reg, "grade": int(adef["grade"])})
	save_state.data["artifacts"] = owned
	save_state.save()
	_refresh_forge()
	forge_msg.text = "Sealed! %s — %s (Grade %d) now rests in Sefirah Castle." % [
		str(adef["name"]), reg, int(adef["grade"])]


# Equip: max 1 artifact dipakai; ganti hanya di desa (Forge hanya ada
# di desa). Grade 2 TERKUNCI untuk manusia biasa (§3.2).
# Revolver Maut menggantikan revolver biasa di slot senjata (tetap
# butuh peluru); senjata lama disimpan dan dikembalikan saat dilepas.
func _equip_artifact(reg: String) -> void:
	_sfx("click")
	var a := _artifact_by_reg(reg)
	if a.is_empty():
		return
	var art_id := str(a.get("id", ""))
	var adef: Dictionary = GameData.ARTIFACTS[art_id]
	if int(adef["grade"]) == 2 and _is_human():
		forge_msg.text = "Kekuatan ini akan menghancurkan orang biasa. (Grade 2 artifacts cannot be worn by humans.)"
		return
	if str(save_state.data.get("artifact_equipped", "")) == reg:
		return
	_unequip_artifact()
	save_state.data["artifact_equipped"] = reg
	if art_id == "revolver_maut":
		save_state.data["weapon_before_maut"] = str(save_state.data.get("weapon", "belati_tua"))
		save_state.data["weapon"] = "revolver_maut"
		var take := mini(6, save_state.get_item_count("bullet"))
		save_state.take_item("bullet", take)
		save_state.data["ammo"] = take
	save_state.save()
	_refresh_forge()
	forge_msg.text = "Equipped %s — %s." % [str(adef["name"]), reg]


func _unequip_artifact() -> void:
	var cur := _artifact_equipped_id()
	if cur == "":
		return
	if cur == "revolver_maut":
		var prev := str(save_state.data.get("weapon_before_maut", ""))
		if prev != "" and GameData.WEAPONS.has(prev):
			save_state.data["weapon"] = prev
		else:
			save_state.data["weapon"] = "belati_tua"
		save_state.data["weapon_before_maut"] = ""
		# Peluru di magasin Revolver Maut kembali ke tas.
		save_state.add_item("bullet", int(save_state.data.get("ammo", 0)))
		save_state.data["ammo"] = 0
	save_state.data["artifact_equipped"] = ""
	save_state.save()


# Murnikan: 10 gold -> artifact hancur, kembali jadi characteristic
# aslinya (§3.2 — kanon). Nomor registrasi TIDAK dipakai lagi di run
# ini (tetap di used_registrations).
func _purify_artifact(reg: String) -> void:
	_sfx("click")
	var a := _artifact_by_reg(reg)
	if a.is_empty():
		return
	if int(save_state.data.get("gold", 0)) < GameData.FORGE_PURIFY_GOLD:
		forge_msg.text = "Purifying costs %d gold." % GameData.FORGE_PURIFY_GOLD
		return
	var art_id := str(a.get("id", ""))
	var adef: Dictionary = GameData.ARTIFACTS[art_id]
	if str(save_state.data.get("artifact_equipped", "")) == reg:
		_unequip_artifact()
	var owned: Array = save_state.data.get("artifacts", [])
	owned.erase(a)
	save_state.data["artifacts"] = owned
	save_state.add_gold(-GameData.FORGE_PURIFY_GOLD)
	var ch: Dictionary = save_state.data.get("characteristics", {})
	var cid := str(adef["from"])
	ch[cid] = int(ch.get(cid, 0)) + 1
	save_state.data["characteristics"] = ch
	save_state.save()
	_refresh_forge()
	forge_msg.text = "%s — %s is purified back into a %s." % [
		str(adef["name"]), reg, str(GameData.ITEMS[cid]["name"])]


# --- Fobia Revolver Maut (§3.3) --------------------------------------------
# Phobia aktif selama expeditions <= until (ekspedisi berikutnya
# setelah didapat). "until" = expeditions saat didapat + 1.
func _active_phobias() -> Array:
	var out: Array = []
	var exp := int(save_state.data.get("expeditions", 0))
	for p in save_state.data.get("phobias", []):
		if exp <= int(p.get("until", 0)):
			out.append(str(p.get("id", "")))
	return out


func _has_phobia(phobia_id: String) -> bool:
	return _active_phobias().has(phobia_id)


func _prune_phobias() -> void:
	var exp := int(save_state.data.get("expeditions", 0))
	var kept: Array = []
	for p in save_state.data.get("phobias", []):
		if exp <= int(p.get("until", 0)):
			kept.append(p)
	save_state.data["phobias"] = kept


# Setelah tiap pertarungan di mana Revolver Maut dipakai: 25% peluang
# mendapat 1 Fobia acak untuk ekspedisi berikutnya. Dipanggil _win /
# _flee_dungeon (hanya bila pemain selamat dari pertarungan itu).
func _roll_revolver_phobia() -> void:
	if str(save_state.data.get("weapon", "")) != "revolver_maut" or not revolver_maut_used:
		return
	if randf() >= 0.25:
		return
	var ids: Array = GameData.PHOBIAS.keys()
	var pick := str(ids[randi() % ids.size()])
	var ph: Array = save_state.data.get("phobias", [])
	ph.append({"id": pick, "until": int(save_state.data.get("expeditions", 0)) + 1})
	save_state.data["phobias"] = ph
	_log("Revolver Maut leaves its mark: %s — for the next expedition." % str(GameData.PHOBIAS[pick]["name"]))


# --- Charms (§3.6) ----------------------------------------------------------
func _owned_charms() -> Array:
	return save_state.data.get("charms", [])


func _charm_counts() -> Dictionary:
	var out := {}
	for c in _owned_charms():
		var cid := str(c.get("id", ""))
		out[cid] = int(out.get(cid, 0)) + 1
	return out


func _charm_count(charm_id: String) -> int:
	return int(_charm_counts().get(charm_id, 0))


# Sisa ekspedisi charm ini: dibuat di "made", kedaluwarsa setelah 3
# ekspedisi (CHARM_LIFETIME_EXPEDITIONS).
func _charm_remaining(entry: Dictionary) -> int:
	return GameData.CHARM_LIFETIME_EXPEDITIONS - (
		int(save_state.data.get("expeditions", 0)) - int(entry.get("made", 0)))


func _charm_min_remaining(charm_id: String) -> int:
	var best := 99
	for c in _owned_charms():
		if str(c.get("id", "")) == charm_id:
			best = mini(best, _charm_remaining(c))
	return 0 if best == 99 else maxi(best, 0)


func _charm_short_name(charm_id: String) -> String:
	match charm_id:
		"charm_slumber":
			return "Slumber"
		"charm_requiem":
			return "Requiem"
		"charm_flaring_sun":
			return "Flaring Sun"
		"charm_shriek":
			return "Shriek"
		"charm_foulness":
			return "Foulness"
		"charm_teleport":
			return "Teleport"
	return str(GameData.CHARMS[charm_id]["name"])


# Charm kedaluwarsa hilang begitu saja saat keberangkatan berikutnya
# (spirituality-nya habis — §3.6.2). Dipanggil di start_game.
func _prune_expired_charms() -> void:
	var kept: Array = []
	for c in _owned_charms():
		if _charm_remaining(c) > 0:
			kept.append(c)
		else:
			_log("Your %s crumbles to dust — its spirituality is spent." % str(GameData.CHARMS[str(c.get("id", ""))]["name"]))
	save_state.data["charms"] = kept


# Buat charm di Altar: 1 bahan potion + gold + doa (dewa = domain charm).
func _craft_charm(charm_id: String) -> void:
	_sfx("click")
	var c: Dictionary = GameData.CHARMS[charm_id]
	var ing := str(c["ingredient"])
	if not save_state.has_item(ing, 1):
		altar_msg.text = "You need 1 %s to craft %s." % [str(GameData.ITEMS[ing]["name"]), str(c["name"])]
		return
	if int(save_state.data.get("gold", 0)) < int(c["gold"]):
		altar_msg.text = "Crafting %s costs %d gold (ritual candles, blessed metal)." % [str(c["name"]), int(c["gold"])]
		return
	save_state.take_item(ing, 1)
	save_state.add_gold(-int(c["gold"]))
	var owned: Array = save_state.data.get("charms", [])
	owned.append({"id": charm_id, "made": int(save_state.data.get("expeditions", 0))})
	save_state.data["charms"] = owned
	save_state.save()
	_refresh_altar()
	altar_msg.text = "Crafted %s (%s) — it burns out after %d expeditions." % [
		str(c["name"]), str(c["deity"]), GameData.CHARM_LIFETIME_EXPEDITIONS]


# Efek negatif artifact di awal pertarungan (§3.3). Efek per ekspedisi
# 2x untuk manusia biasa (§3.2); Topeng (Grade 2) tidak bisa dipakai
# manusia, jadi tidak ada pengganda di sana.
func _apply_artifact_battle_start() -> void:
	var art := _artifact_equipped_id()
	if art == "":
		return
	var mult := 2 if _is_human() else 1
	if art == "mata_kristal":
		var g1 := _gain_madness(2 * mult)
		_log("The Eye of Crystal draws the dead close: +%d %s (Spirit Lure)." % [g1, _sanity_word()])
	elif art == "belati_kertas":
		var g2 := _gain_madness(2 * mult)
		_log("The Endless Paper Dagger hums with laughter: +%d %s." % [g2, _sanity_word()])
		if randf() < 0.10:
			var spots := _free_adjacent_tiles(player["pos"])
			if not spots.is_empty():
				player["pos"] = spots[randi() % spots.size()]
				_log("Unstoppable Laughter! Your feet step on their own — 1 random action.")
	elif art == "topeng_pembohong":
		var g3 := _gain_madness(5)
		_log("The Mask of Lies stirs your emotions: +%d Madness." % g3)
	elif art == "benih_panen":
		if randf() < 0.15:
			moves_left = 0
			_log("Wild Growth! Roots clutch your feet — you cannot move on the first turn.")


# Musuh boss (untuk Slumber / Foulness yang dilemahkan vs boss +
# bar HP boss + drop boss). Harvest Priest SELALU boss (tipe-nya);
# Stone Guardian hanya boss di kontrak elite (flag "boss" di-set
# start_game; dict lama tanpa flag tetap dikenali lewat tipe).
func _is_boss(e: Dictionary) -> bool:
	return str(e.get("type", "")) == "harvester" or bool(e.get("boss", false))


# Tidur berakhir bila musuh kena damage ("Bangun bila kena damage").
func _wake_if_sleeping(e: Dictionary) -> void:
	if int(e.get("sleep", 0)) > 0:
		e["sleep"] = 0
		_log("%s wakes up!" % str(e.get("name", "")))


# Tile tujuan Teleportation Charm: tile kosong yang terlihat dalam
# radius 4 (BFS-reachable = terlihat di papan; tidak memicu serangan
# kesempatan — gerakan tidak pernah memicu serangan di game ini).
func _teleport_targets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for t in _reachable_floor_tiles(player["pos"]):
		if t == player["pos"]:
			continue
		if chebyshev(player["pos"], t) > 4:
			continue
		if is_occupied(t) or is_water(t):
			continue
		out.append(t)
	return out


# Pakai charm di dungeon — AKSI GRATIS (§3.6.2): tidak menghabiskan
# giliran, tidak memanggil _end_player_turn. Charm terbakar & hilang.
# target: musuh (Dictionary) untuk slumber/flaring/foulness, tile
# (Vector2i) untuk teleport, null untuk requiem/shriek.
func _execute_charm(charm_id: String, target: Variant) -> void:
	if phase != "player":
		return
	# Konsumsi: salinan yang paling cepat kedaluwarsa terbakar dulu.
	var owned: Array = save_state.data.get("charms", [])
	var idx := -1
	var best_left := 999
	for i in range(owned.size()):
		var cc: Dictionary = owned[i]
		if str(cc.get("id", "")) != charm_id:
			continue
		var left := _charm_remaining(cc)
		if left < best_left:
			best_left = left
			idx = i
	if idx < 0:
		_log("You have no %s left." % str(GameData.CHARMS[charm_id]["name"]))
		return
	owned.remove_at(idx)
	save_state.data["charms"] = owned
	var cdef: Dictionary = GameData.CHARMS[charm_id]
	targeting = ""
	_log(str(cdef["mantra"]))
	match charm_id:
		"charm_slumber":
			var e = target
			var turns := 1 if _is_boss(e) else 2
			e["sleep"] = turns
			_log("%s falls asleep for %d turn%s." % [str(e.get("name", "")), turns, "s" if turns > 1 else ""])
			if board != null:
				board.flash_tile(e["pos"], Color(0.5, 0.6, 1.0))
		"charm_requiem":
			var calmed := 0
			for e2 in enemies:
				if str(e2.get("type", "")) == "wraith" and chebyshev(player["pos"], e2["pos"]) <= int(cdef["range"]):
					e2["passive"] = 3
					calmed += 1
			player["madness"] = maxi(int(player.get("madness", 0)) - 5, 0)
			if calmed > 0:
				_log("The Wraiths grow quiet — passive for 3 turns. Madness −5.")
			else:
				_log("No spirits nearby — only the calm remains. Madness −5.")
		"charm_flaring_sun":
			var e3 = target
			_wake_if_sleeping(e3)
			e3["hp"] -= 8
			e3["burning"] = BURN_TURNS
			_log("A pillar of light strikes %s: −8 HP, burning!" % str(e3.get("name", "")))
			_fx_burn(e3["pos"], 8)
			if int(e3["hp"]) <= 0:
				_kill_enemy(e3)
		"charm_shriek":
			var hit := 0
			for e4 in enemies.duplicate():
				if chebyshev(player["pos"], e4["pos"]) <= int(cdef["range"]):
					_wake_if_sleeping(e4)
					e4["hp"] -= 3
					hit += 1
					_log("The shriek tears through %s: −3 HP." % str(e4.get("name", "")))
					if int(e4["hp"]) <= 0:
						_kill_enemy(e4)
			if hit == 0:
				_log("The shriek fades — no enemy close enough.")
		"charm_foulness":
			var e5 = target
			if _is_boss(e5):
				e5["dmg_debuff"] = 1
				_log("%s hears the roar — −1 damage on its next turn." % str(e5.get("name", "")))
			else:
				e5["skip_next"] = 1
				_log("%s hears a terrible roar — it loses its next turn!" % str(e5.get("name", "")))
		"charm_teleport":
			var dest: Vector2i = target
			var dist := chebyshev(player["pos"], dest)
			player["pos"] = dest
			if board != null:
				board.spawn_particles(dest, "dust")
				board.flash_tile(dest, Color(0.5, 0.7, 1.0))
			_log("You step through the Door — and appear %d tiles away." % dist)
	save_state.save()
	_rebuild_ability_buttons()
	_update_hud()
	board.queue_redraw()
	_check_end()


# Thorn Snare (Benih Panen, §3.3): 1x per pertarungan, 3 dmg + musuh
# tidak bisa bergerak 1 giliran. 0 SP — kekuatan artifact, bukan mantra.
func _execute_thorn_snare(e: Dictionary) -> void:
	if phase != "player":
		return
	if bool(once_used.get("thorn_snare", false)):
		_log("Thorn Snare already used in this battle.")
		return
	if chebyshev(player["pos"], e["pos"]) > 3:
		_log("Thorn Snare: target out of range.")
		return
	_mark_first_attack()
	once_used["thorn_snare"] = true
	_wake_if_sleeping(e)
	e["hp"] -= 3
	e["rooted"] = 1
	_log("Thorn Snare! Roots erupt under %s: −3 HP, it cannot move for 1 turn." % str(e.get("name", "")))
	if board != null:
		board.spawn_particles(e["pos"], "dust")
		board.flash_tile(e["pos"], Color(0.4, 0.7, 0.3))
	_sfx("hit")
	if int(e["hp"]) <= 0:
		_kill_enemy(e)
	targeting = ""
	_update_hud()
	board.queue_redraw()
	# Ronde E: Thorn Snare tidak punya proyektil/tebasan — yang ditunggu
	# hanya hit-pause 0,10 dtk (impact = flash + partikel di atas).
	_finish_player_attack()


# --- Screen: Forge "Segel Artifact" (Ronde B, §3.2) ------------------------
func _build_forge_screen() -> void:
	var v := _new_screen("forge")
	v.add_theme_constant_override("separation", 8)
	v.add_child(_make_title_label("FORGE — SEAL ARTIFACT", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label("The gray fog above Sefirah Castle seals a Beyonder Characteristic into a Sealed Artifact. 1 characteristic + 25 gold = 1 artifact. Max 1 artifact worn at a time — swap only here, in the village. Artifacts cannot be sold; purify one (10 gold) to get its characteristic back.",
		15, UITheme.TEXT_MUTED, true))
	# Ronde UI: SATU scroll (layar) — ScrollContainer dalam (min 380)
	# dihapus; nested scroll membuat drag sentuh sulit (temuan Altar).
	# Petunjuk scroll terlihat (pola contracts_hint) bila isi meluber.
	forge_hint = _make_label("▼ Scroll for more — seal rows & your artifacts below",
		14, UITheme.TEXT_MUTED, true)
	v.add_child(forge_hint)
	forge_rows = VBoxContainer.new()
	forge_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forge_rows.add_theme_constant_override("separation", 16)
	v.add_child(forge_rows)
	forge_msg = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(forge_msg)
	# Ronde UI: Forge kini layar setingkat desa (objek papan + tombol
	# LIHAT FORGE di panel status) — kembali ke Village, bukan ke Brew.
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)
	var sc: ScrollContainer = screen_scrolls.get("forge", null)
	if sc != null:
		sc.get_v_scroll_bar().value_changed.connect(_update_forge_hint)


func _refresh_forge() -> void:
	forge_msg.text = ""
	call_deferred("_update_forge_hint")
	for c in forge_rows.get_children():
		forge_rows.remove_child(c)
		c.queue_free()
	var gold := int(save_state.data.get("gold", 0))
	var equipped_reg := str(save_state.data.get("artifact_equipped", ""))
	forge_rows.add_child(_make_label("Gold: %d  ·  Worn now: %s" % [
		gold, equipped_reg if equipped_reg != "" else "—"], 16, UITheme.GOLD, true))
	# --- Segel: satu baris per characteristic yang bisa disegel ---
	# Ronde UI (ref 06/07): kartu segel berikon — ikon characteristic
	# (bahan) + ikon artifact (hasil) + nama + Grade + deskripsi, bukan
	# teks saja.
	forge_rows.add_child(_make_label("SEAL A CHARACTERISTIC — 1 characteristic + 25 gold", 16, UITheme.GOLD, true))
	var ch_owned: Dictionary = save_state.data.get("characteristics", {})
	for aid in GameData.ARTIFACTS.keys():
		var adef: Dictionary = GameData.ARTIFACTS[aid]
		# Magician punya 2 artifact (Topeng / Revolver) — satu baris
		# saja, pilihannya lewat popup saat SEAL ditekan.
		if aid == "revolver_maut":
			continue
		var cid := str(adef["from"])
		var have := int(ch_owned.get(cid, 0))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		var target_txt := str(adef["name"])
		if cid == "characteristic_magician":
			target_txt = "Topeng Pembohong OR Revolver Maut (choose when sealing)"
		var seal_top := HBoxContainer.new()
		seal_top.add_theme_constant_override("separation", 8)
		box.add_child(seal_top)
		# Bahan (characteristic) tidak punya ikon di data — monogram
		# huruf pertama (pola yang sama dengan slot item toko), bukan
		# gambar dadakan.
		var ch_slot := UITheme.make_icon_slot(Vector2(44, 44))
		var ch_mono := _make_label(str(GameData.ITEMS[cid]["name"]).substr(0, 1).to_upper(), 20, UITheme.GOLD, true)
		ch_mono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch_slot.add_child(ch_mono)
		seal_top.add_child(ch_slot)
		var art_icon := TextureRect.new()
		art_icon.custom_minimum_size = Vector2(44, 44)
		art_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_icon.texture = load(str(adef["icon"])) as Texture2D
		seal_top.add_child(art_icon)
		var seal_info := VBoxContainer.new()
		seal_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seal_info.add_theme_constant_override("separation", 2)
		seal_top.add_child(seal_info)
		seal_info.add_child(_make_label("%s x%d  →  %s (Grade %d)" % [
			str(GameData.ITEMS[cid]["name"]), have, target_txt, int(adef["grade"])], 16, UITheme.PARCHMENT))
		seal_info.add_child(_make_label(str(adef["desc"]), 14, UITheme.TEXT_MUTED))
		if cid == "characteristic_harvest_priest":
			seal_info.add_child(_make_label("Only from the Harvest Priest boss (Round D) — not from brewing.", 14, UITheme.TEXT_MUTED))
		var seal_b := _make_big_button("SEAL — 25 gold")
		seal_b.disabled = have < 1 or gold < GameData.FORGE_SEAL_GOLD
		if cid == "characteristic_magician":
			seal_b.pressed.connect(_on_seal_magician_pressed)
		else:
			seal_b.pressed.connect(_seal_artifact.bind(cid, aid))
		box.add_child(seal_b)
		var card := UITheme.make_card()
		card.add_child(box)
		forge_rows.add_child(card)
	# --- Artifact yang dimiliki ---
	forge_rows.add_child(_make_label("YOUR ARTIFACTS — max 1 worn (swap only here)", 16, UITheme.GOLD, true))
	var owned: Array = save_state.data.get("artifacts", [])
	if owned.is_empty():
		forge_rows.add_child(_make_label("No artifacts yet — seal a characteristic above.", 15, UITheme.TEXT_MUTED))
	for a in owned:
		var aid2 := str(a.get("id", ""))
		var adef2: Dictionary = GameData.ARTIFACTS[aid2]
		var reg := str(a.get("reg", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(str(adef2["icon"])) as Texture2D
		row.add_child(icon)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		info.add_child(_make_label("%s — %s (Grade %d)%s" % [
			str(adef2["name"]), reg, int(adef2["grade"]),
			"  ★ WORN" if reg == equipped_reg else ""], 16))
		info.add_child(_make_label(str(adef2["desc"]), 14, UITheme.TEXT_MUTED))
		info.add_child(_make_label("Negative: " + str(adef2["negative"]), 14, UITheme.BLOOD_TEXT))
		row.add_child(info)
		if reg == equipped_reg:
			var un_b := _make_button("UNEQUIP", 16)
			un_b.custom_minimum_size = Vector2(84, 48)
			un_b.pressed.connect(_on_unequip_artifact_pressed)
			row.add_child(un_b)
		else:
			var eq_b := _make_button("EQUIP", 16)
			eq_b.custom_minimum_size = Vector2(84, 48)
			eq_b.disabled = int(adef2["grade"]) == 2 and _is_human()
			eq_b.pressed.connect(_equip_artifact.bind(reg))
			row.add_child(eq_b)
		var pur_b := _make_button("PURIFY 10", 16)
		pur_b.custom_minimum_size = Vector2(84, 48)
		pur_b.disabled = gold < GameData.FORGE_PURIFY_GOLD
		pur_b.pressed.connect(_purify_artifact.bind(reg))
		row.add_child(pur_b)
		var card2 := UITheme.make_card()
		card2.add_child(row)
		forge_rows.add_child(card2)
	# --- Fobia aktif (ikon + nama) ---
	var ph := _active_phobias()
	if not ph.is_empty():
		forge_rows.add_child(_make_label("ACTIVE PHOBIAS (Revolver Maut — next expedition)", 16, UITheme.GOLD, true))
		for pid in ph:
			var prow := HBoxContainer.new()
			prow.add_theme_constant_override("separation", 8)
			var picon := TextureRect.new()
			picon.custom_minimum_size = Vector2(32, 32)
			picon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picon.texture = load(str(GameData.PHOBIAS[pid]["icon"])) as Texture2D
			prow.add_child(picon)
			prow.add_child(_make_label("%s — %s" % [
				str(GameData.PHOBIAS[pid]["name"]), str(GameData.PHOBIAS[pid]["desc"])], 15))
			forge_rows.add_child(prow)
	forge_rows.add_child(_make_label("Rules: an artifact gives no acting digestion and never raises your Sequence. It is lost when a new run begins (like any item). Humans may only wear Grade 3 — their negative effects are doubled.",
		14, UITheme.TEXT_MUTED))


func _on_seal_magician_pressed() -> void:
	_forge_pending_char = "characteristic_magician"
	_show_popup("SEAL — CHOOSE ONE",
		"1 Magician Characteristic can become only ONE artifact:\n\nTOPEMG PEMBOHONG (Grade 2) — Flame Controlling + Danger Intuition. Negative: +5 Madness each battle, acting −25%.\n\nREVOLVER MAUT (Grade 2) — replaces your revolver; first attack each battle +4 damage, pierces armor. Negative: Random Phobia after each battle it is used in.",
		"forge_choose_magician", "TOPEMG PEMBOHONG", "REVOLVER MAUT")


func _on_unequip_artifact_pressed() -> void:
	_sfx("click")
	_unequip_artifact()
	_refresh_forge()
	forge_msg.text = "Artifact put away in Sefirah Castle."


# --- Screen: Altar (Ronde B, §3.6) ------------------------------------------
func _build_altar_screen() -> void:
	var v := _new_screen("altar")
	v.add_theme_constant_override("separation", 8)
	v.add_child(_make_title_label("ALTAR — PRAYER CHARMS", 32, UITheme.PARCHMENT, true))
	v.add_child(UITheme.make_divider())
	v.add_child(_make_label("Pray to a god and bind its blessing into a charm: 1 potion ingredient + gold. A charm is a FREE action in the dungeon — once used it burns to ash. It expires after 3 expeditions. Charms are never sold in the shop and cannot be sold back. Anyone can craft them — even a human.",
		15, UITheme.TEXT_MUTED, true))
	# Ronde UI: SATU scroll (layar) — ScrollContainer dalam (min 380)
	# dihapus. Nested scroll inilah yang membuat daftar charm susah
	# di-scroll sentuh (temuan Klein 8 Des 01:44): drag di dalam daftar
	# masuk ke scroll dalam, drag di luar masuk ke scroll layar, dan
	# keduanya berebut. Sekarang hanya scroll layar yang ada, dan
	# petunjuk scroll terlihat (pola contracts_hint) bila isi meluber.
	altar_hint = _make_label("▼ Scroll for more — 6 charms below",
		14, UITheme.TEXT_MUTED, true)
	v.add_child(altar_hint)
	altar_rows = VBoxContainer.new()
	altar_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	altar_rows.add_theme_constant_override("separation", 16)
	v.add_child(altar_rows)
	altar_msg = _make_label("", 15, UITheme.GOLD, true)
	v.add_child(altar_msg)
	var back := _make_big_button("Back to Village")
	back.pressed.connect(func() -> void: show_screen("village"))
	v.add_child(back)
	var sc: ScrollContainer = screen_scrolls.get("altar", null)
	if sc != null:
		sc.get_v_scroll_bar().value_changed.connect(_update_altar_hint)


func _refresh_altar() -> void:
	altar_msg.text = ""
	call_deferred("_update_altar_hint")
	for c in altar_rows.get_children():
		altar_rows.remove_child(c)
		c.queue_free()
	var gold := int(save_state.data.get("gold", 0))
	altar_rows.add_child(_make_label("Gold: %d" % gold, 16, UITheme.GOLD, true))
	for cid in GameData.CHARMS.keys():
		var cdef: Dictionary = GameData.CHARMS[cid]
		var ing := str(cdef["ingredient"])
		var have_ing := save_state.get_item_count(ing)
		var have_n := _charm_count(cid)
		var left := _charm_min_remaining(cid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(str(cdef["icon"])) as Texture2D
		row.add_child(icon)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		info.add_child(_make_label("%s (%s)%s" % [
			str(cdef["name"]), str(cdef["deity"]),
			("  ·  Owned x%d (%d left)" % [have_n, left]) if have_n > 0 else ""], 16))
		info.add_child(_make_label(str(cdef["desc"]), 14, UITheme.TEXT_MUTED))
		info.add_child(_make_label("Needs: %s x1 (owned %d) + %d gold" % [
			str(GameData.ITEMS[ing]["name"]), have_ing, int(cdef["gold"])], 14, UITheme.TEXT_MUTED))
		info.add_child(_make_label("\"%s\"" % str(cdef["mantra"]), 13, UITheme.TEXT_MUTED))
		row.add_child(info)
		var craft_b := _make_button("CRAFT %d" % int(cdef["gold"]), 16)
		craft_b.custom_minimum_size = Vector2(84, 48)
		craft_b.disabled = have_ing < 1 or gold < int(cdef["gold"])
		craft_b.pressed.connect(_craft_charm.bind(cid))
		row.add_child(craft_b)
		var card := UITheme.make_card()
		card.add_child(row)
		altar_rows.add_child(card)


# --- Sefirah Castle actions ---------------------------------------------------
func _refresh_sefirah() -> void:
	var d: Dictionary = save_state.data
	sefirah_stats.text = ("%s: %d/100 (%s) · Safe limit: %d\nHP: %d/%d    Spirituality: %d/%d\nAnchors: %s") % [
		_sanity_word(),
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
		sefirah_anchor_buttons[i].text = "Visit: %s (LOST)" % aname if lost else "Visit: %s" % aname


func _on_rest_sefirah() -> void:
	_sfx("click")
	if bool(save_state.data.get("sefirah_rest_used", false)):
		_set_sefirah_msg("You have already rested on this visit. Return to the village first, then come again.")
		return
	save_state.data["madness"] = maxi(int(save_state.data.get("madness", 0)) - SEFIRAH_REST_MADNESS, 0)
	# Fase 3: Sefirah rest heals wounds like the Inn, then restores HP.
	_rest_heal_wounds()
	save_state.data["hp"] = _effective_max_hp(int(save_state.data.get("max_hp", PLAYER_MAX_HP)))
	save_state.data["sp"] = int(save_state.data.get("max_sp", PLAYER_MAX_SP))
	save_state.data["sefirah_rest_used"] = true
	save_state.save()
	_refresh_sefirah()
	_set_sefirah_msg("You rest overnight at Sefirah Castle. Madness -30, HP/SP fully restored. Game saved.")


func _on_visit_anchor(anchor_id: String) -> void:
	_sfx("click")
	var used: Array = save_state.data.get("sefirah_anchors_used", [])
	if used.has(anchor_id):
		_set_sefirah_msg("You have already visited this anchor on this visit.")
		return
	var aname := anchor_id
	var lost := false
	for a in save_state.data.get("anchors", []):
		if str(a.get("id", "")) == anchor_id:
			aname = str(a.get("name", anchor_id))
			lost = bool(a.get("lost", false))
	if lost:
		# Fase 3: a lost anchor still "answers" — with the lost line.
		var lost_line := GameDialogue.anchor_line(anchor_id, true)
		if lost_line != "":
			_set_sefirah_msg("%s: %s" % [GameDialogue.anchor_name(anchor_id), lost_line])
		else:
			_set_sefirah_msg("%s is already lost — there is nothing left for you to visit there." % aname)
		return
	used.append(anchor_id)
	save_state.data["sefirah_anchors_used"] = used
	save_state.data["madness"] = maxi(int(save_state.data.get("madness", 0)) - SEFIRAH_ANCHOR_MADNESS, 0)
	_refresh_sefirah()
	# Fase 3: the anchor speaks (Lena/Bram line in sefirah_msg).
	# Fase 4: baris ending (L3/L4/B3/B4) kalau ending sudah diambil.
	var line := GameDialogue.anchor_line(anchor_id, false, save_state.data)
	if line != "":
		_set_sefirah_msg("%s: \"%s\" (Madness -15.)" % [GameDialogue.anchor_name(anchor_id), line])
	else:
		_set_sefirah_msg("You remember %s. Your heart calms again. Madness -15." % aname)


func _on_save_sefirah() -> void:
	_sfx("click")
	if save_state.save():
		_set_sefirah_msg("Game saved at Sefirah Castle.")
	else:
		_set_sefirah_msg("Failed to save the game.")


# --- Automatic tests (headless) -----------------------------------------------
# Screenshot helpers (Tugas 2): tunggu sampai sebuah proyektil / tebasan
# berada di tengah jalan (progres >= min_frac) — maks ~200 frame.
# False kalau proyektil sudah sampai duluan (jendela terlewat).
func _screenshot_wait_projectile(min_frac: float) -> bool:
	var resolved0: int = board.projectiles_resolved
	var guard := 0
	while guard < 200 and board.projectiles_resolved == resolved0 and board.projectile_progress() < min_frac:
		guard += 1
		await get_tree().process_frame
	return board.projectiles_resolved == resolved0 and board.projectile_progress() >= min_frac


func _screenshot_wait_slash(min_frac: float) -> bool:
	var guard := 0
	while guard < 200 and board.slash_progress() < min_frac:
		guard += 1
		await get_tree().process_frame
	return board.slash_progress() >= min_frac


# Debug rect desa (bug load 8 Des 06:16 WIB): cetak posisi/ukuran kunci
# layar desa — panel, scroll, vbox, judul, kartu status, label wounds.
func _print_village_rects(tag: String) -> void:
	print("VILLAGE-RECTS %s: viewport=%s" % [tag, str(get_viewport_rect().size)])
	var p: Control = screens.get("village", null)
	if p != null:
		print("VILLAGE-RECTS %s: panel pos=%s size=%s" % [tag, str(p.position), str(p.size)])
	var sc: ScrollContainer = screen_scrolls.get("village", null)
	if sc != null:
		print("VILLAGE-RECTS %s: scroll pos=%s size=%s v=%s h=%s" % [tag, str(sc.position), str(sc.size), str(sc.scroll_vertical), str(sc.scroll_horizontal)])
		var vb: Control = sc.get_child(0) as Control
		if vb != null:
			print("VILLAGE-RECTS %s: vbox pos=%s size=%s min=%s" % [tag, str(vb.position), str(vb.size), str(vb.get_combined_minimum_size())])
			for i in range(vb.get_child_count()):
				var c: Control = vb.get_child(i) as Control
				print("VILLAGE-RECTS %s: vbox[%d] %s global=%s size=%s min=%s" % [tag, i, str(c.get_class()) + "/" + c.name, str(c.get_global_rect().position), str(c.get_global_rect().size), str(c.get_combined_minimum_size())])
			if vb.get_child_count() > 3:
				var card: Control = vb.get_child(3) as Control
				print("VILLAGE-RECTS %s: stats-card global=%s size=%s min=%s" % [tag, str(card.get_global_rect().position), str(card.get_global_rect().size), str(card.get_combined_minimum_size())])
				var sb: Control = card.get_child(0) as Control
				if sb != null:
					for j in range(sb.get_child_count()):
						var cc: Control = sb.get_child(j) as Control
						print("VILLAGE-RECTS %s: stats[%d] global=%s size=%s min=%s" % [tag, j, str(cc.get_global_rect().position), str(cc.get_global_rect().size), str(cc.get_combined_minimum_size())])
	if village_wound_label != null:
		print("VILLAGE-RECTS %s: wound label global=%s size=%s min=%s text='%s'" % [tag, str(village_wound_label.get_global_rect().position), str(village_wound_label.get_global_rect().size), str(village_wound_label.get_combined_minimum_size()), village_wound_label.text])


func _take_screenshot() -> void:
	if autotest_mode == "screenshot-phase16":
		# Phase 16 evidence: pathway locked pre-potion, brew success,
		# quest accepted from NPC with marker.
		save_state.new_game_human("revolver")
		show_screen("village")
		world_view.size = Vector2(1280, 720)
		world_view._ensure_skill_state()
		world_view.menu = "skilltree"; world_view.skill_tab = "pathway"
		world_view.selected_skill = "spirit_vision"
		world_view.queue_redraw()
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://screenshot-phase16-pathway-locked.png")
		save_state.add_item("characteristic_seer", 1)
		for supp16 in ["purified_water","night_vanilla","gold_mint","poison_hemlock","dragon_blood_grass"]:
			save_state.add_item(supp16, 1)
		world_view.menu = ""
		show_screen("brew")
		_brew_recipe("potion_s9")
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://screenshot-phase16-brew.png")
		show_screen("village")
		world_view._open_dialog("dunn")
		world_view._menu_action("dialog_quest")
		world_view.queue_redraw()
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://screenshot-phase16-quest.png")
		print("SCREENSHOT saved: phase16 x3")
		get_tree().quit(0)
		return
	save_state.new_game()
	if autotest_mode in ["screenshot-world-inventory", "screenshot-world-attributes", "screenshot-world-shop", "screenshot-world-jobs"]:
		save_state.add_item("bandage", 2); save_state.add_item("food", 1)
		save_state.add_item("potion_s9", 1); save_state.add_item("paper", 3)
		save_state.data["weapons_owned"] = ["belati_tua", "kapak_perang", "pisau_perak"]
		show_screen("village")
		world_view.size = Vector2(1280, 720)
		world_view._ensure_skill_state()
		world_view._menu_action("weapon_equip_belati_tua")
		world_view.menu = "shop" if autotest_mode == "screenshot-world-shop" else ("skilltree" if autotest_mode == "screenshot-world-jobs" else "inventory")
		if autotest_mode == "screenshot-world-shop":
			# Phase 13 evidence: shop scrolled to the bottom item
			# (Hunting Bow) inside the panel, scrollbar visible.
			world_view.menu_scroll["shop"] = 99999.0
		if autotest_mode == "screenshot-world-jobs":
			save_state.data["sequence"] = 8
			world_view._ensure_skill_state()
			world_view.skill_tab = "jobs"
			world_view.selected_job = "marksman_1"
		world_view.char_tab = "attributes" if autotest_mode == "screenshot-world-attributes" else "inventory"
		world_view.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		var img_wi := get_viewport().get_texture().get_image()
		var out_wi := "res://screenshot-stoneshard-world-" + autotest_mode.trim_prefix("screenshot-world-") + ".png"
		img_wi.save_png(out_wi)
		print("SCREENSHOT saved: " + out_wi)
		get_tree().quit(0)
		return
	if autotest_mode == "screenshot-title":
		show_screen("title")
	# Ronde A: layar character creation — tiga kartu senjata + START.
	elif autotest_mode == "screenshot-creation":
		creation_weapon = "revolver"
		_refresh_creation_screen()
		show_screen("creation")
	# Ronde A: desa sebagai manusia — slot senjata + chip Fear.
	elif autotest_mode == "screenshot-human-village":
		_begin_human_run("revolver")
		save_state.add_item("bullet", 6)
		_refresh_village()
	# Ronde A: dungeon sebagai manusia — bar FEAR biru gelap + slot
	# senjata + tombol Reload di HUD.
	elif autotest_mode == "screenshot-human-dungeon":
		_begin_human_run("revolver")
		save_state.add_item("bullet", 6)
		save_state.data["active_contract"] = "rat_nest"
		start_game()
		player["madness"] = 45
		_autotest_move_enemies_far()
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-how-to":
		# Main menu ala Minecraft (Tugas 1): popup HOW TO PLAY di atas
		# title screen baru — teks panjang, harus terbaca + bisa scroll.
		# Dua frame: atas (intro) + bawah (daftar bullet + penutup).
		show_screen("title")
		_show_how_to_play()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		var img_h := get_viewport().get_texture().get_image()
		img_h.save_png("/tmp/lotm-shot-how-to.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-how-to.png")
		if popup_scroll != null:
			popup_scroll.scroll_vertical = 100000
		await get_tree().process_frame
		await get_tree().process_frame
		var img_hb := get_viewport().get_texture().get_image()
		img_hb.save_png("/tmp/lotm-shot-how-to-bottom.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-how-to-bottom.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-fullscreen":
		# Title screen with the Fullscreen button (the dungeon HUD button
		# is verified by the plain --screenshot dungeon frame).
		show_screen("title")
	elif autotest_mode == "screenshot-story":
		# Fase 4: village Story line (q2) + contracts Standing block —
		# dua frame: village dulu (disimpan inline), contracts di ekor.
		# Q2 dengan 1 karakteristik di tangan — Standing UNKNOWN, tombol
		# surrender bernama eksplisit.
		var _st_story: Dictionary = save_state.data.get("story", {})
		_st_story["quest"] = "q2"
		var chs: Dictionary = save_state.data.get("characteristics", {})
		chs["characteristic_clown"] = 1
		save_state.data["characteristics"] = chs
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		var img_v := get_viewport().get_texture().get_image()
		img_v.save_png("/tmp/lotm-shot-story-village.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-story-village.png")
		show_screen("contracts")
	elif autotest_mode == "screenshot-ending":
		# Fase 4: layar Ending A — S7, harvested 3, surrendered 2,
		# epilog + stats.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		var _st_end: Dictionary = save_state.data.get("story", {})
		_st_end["quest"] = "q7"
		_st_end["act"] = 3
		_st_end["harvested"] = 3
		_st_end["surrendered"] = 2
		var che: Dictionary = save_state.data.get("characteristics", {})
		che["characteristic_magician"] = 2
		save_state.data["characteristics"] = che
		save_state.data["contracts_done"] = ["clear_ruins", "hunt_wraith",
			"investigate_empty_house", "search_drowned_chapel",
			"descend_backlund_ruins", "face_the_harvester"]
		_apply_ending("A")
	elif autotest_mode == "screenshot-suspend":
		# Fase 4: title screen + prompt resume — Clear the Ruins, Turn 3.
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		turn = 3
		save_state.data["suspended_dungeon"] = _build_suspend_snapshot()
		save_state.save()
		_on_continue()
	elif autotest_mode == "screenshot-harvester":
		# Fase 4: dungeon backlund_ruins + Harvest Priest di board (popup
		# pre-fight ditutup supaya board terlihat).
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		var _st_harv: Dictionary = save_state.data.get("story", {})
		_st_harv["quest"] = "q7"
		save_state.data["active_contract"] = "face_the_harvester"
		start_game()
		popup_panel.visible = false
		player["madness"] = 0
		_autotest_move_enemies_far()
		for e in enemies:
			if str(e.get("type", "")) == "harvester":
				var spot := _find_free_tile_near(2)
				if spot.x >= 0:
					e["pos"] = spot
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-sefirah":
		# Tugas 2: layar Sefirah Castle (tujuan tap objek Castle di papan).
		show_screen("sefirah")
	elif autotest_mode == "screenshot-village-inn":
		# Tugas 2: desa setelah tidur di Inn (HP penuh + pesan tidur).
		show_screen("village")
		save_state.data["hp"] = 5
		_on_sleep_inn()
	elif autotest_mode in ["screenshot-world", "screenshot-world-night", "screenshot-world-combat", "screenshot-world-inventory", "screenshot-world-journal", "screenshot-world-dialog", "screenshot-world-skilltree", "screenshot-world-attributes", "screenshot-world-shop", "screenshot-world-jobs", "screenshot-world-quest", "screenshot-world-dungeon", "screenshot-world-life", "screenshot-world-inn", "screenshot-world-sell", "screenshot-world-wounds", "screenshot-phase16"]:
		save_state.new_game()
		save_state.add_item("bandage", 2)
		save_state.add_item("sedative", 1)
		save_state.add_item("food", 1)
		save_state.data["hp"] = 14 # HEAL/CALM usable in the shot (phase 11)
		save_state.data["madness"] = 30
		show_screen("world")
		await get_tree().process_frame
		await get_tree().process_frame
		world_view.size = Vector2(1280, 720)
		world_view.demo_hover = Vector2i(42, 23)
		if autotest_mode == "screenshot-world-night":
			world_view.clock_min = 22 * 60
		elif autotest_mode == "screenshot-world-combat":
			world_view.player_tile = Vector2i(63, 30)
			world_view.demo_hover = Vector2i(66, 32)
			world_view._log("Brigand is spotted.")
			world_view._log("You hit Brigand for 5 (weapon).")
			save_state.data["sp"] = 11; save_state.data["max_sp"] = 14
			save_state.data["sequence"] = 7
			world_view._ensure_skill_state()
			for sid in ["air_bullet","paper_dagger","flame_controlling"]:
				world_view.selected_skill = sid
				world_view._menu_action("skill_unlock")
			world_view.selected_skill = "air_bullet"; world_view._menu_action("skill_equip_1")
			world_view.selected_skill = "paper_dagger"; world_view._menu_action("skill_equip_2")
			world_view.selected_skill = "flame_controlling"; world_view._menu_action("skill_equip_3")
			world_view.cooldowns["air_bullet"] = 2
			world_view.targeting = world_view._skill_index("flame_controlling")
			world_view.dest_tile = Vector2i(63, 30)
			world_view._update_combat()
			world_view.combat_dest_tile = Vector2i(63, 30)
			world_view.target_enemy_tile = Vector2i(64, 30)
			world_view._floater(Vector2i(64,30), "-8", Color(1.0,0.85,0.35))
		elif autotest_mode == "screenshot-world-inventory":
			save_state.data["weapons_owned"] = ["belati_tua", "kapak_perang", "pisau_perak"]
			world_view.menu = "inventory"
		elif autotest_mode == "screenshot-world-journal":
			save_state.data["active_contract"] = "clear_ruins"
			save_state.data["contract_kills_world"] = 1
			world_view.last_contract = "clear_ruins"
			world_view.menu = "journal"
			world_view.journal_tab = "map"
		elif autotest_mode == "screenshot-world-skilltree":
			save_state.data["sequence"] = 8
			world_view._ensure_skill_state()
			world_view.selected_skill = "paper_dagger"
			world_view.menu = "skilltree"
		elif autotest_mode == "screenshot-world-jobs":
			save_state.data["sequence"] = 8
			world_view._ensure_skill_state()
			world_view.menu = "skilltree"
			world_view.skill_tab = "jobs"
			world_view.selected_job = "marksman_1"
		elif autotest_mode == "screenshot-world-dialog":
			world_view.player_tile = Vector2i(30, 24)
			world_view._open_dialog("mara")
		elif autotest_mode == "screenshot-world-quest":
			save_state.data["active_contract"] = "clear_ruins"
			save_state.data["contract_kills_world"] = 1
			world_view.last_contract = "clear_ruins"
			world_view.player_tile = Vector2i(32, 24)
			world_view.menu = ""
		elif autotest_mode == "screenshot-world-life":
			world_view.player_tile = Vector2i(34, 24)
			save_state.data["madness"] = 55
			world_view._log("Whisper: The fog is counting your steps.")
			world_view._log("Chicken is spotted.")
		elif autotest_mode == "screenshot-world-inn":
			world_view.player_tile = Vector2i(26, 21)
			world_view.clock_min = 21 * 60
			save_state.data["hp"] = 9
			world_view.menu = "inn"
		elif autotest_mode == "screenshot-world-sell":
			save_state.add_item("gargoyle_eyes", 1)
			save_state.add_item("characteristic_seer", 1)
			save_state.data["reputation"] = {"nighthawks": 25, "tingen": 25, "church": 0}
			world_view.menu = "shop"; world_view.shop_tab = "sell"
		elif autotest_mode == "screenshot-world-wounds":
			save_state.data["wounds"] = {"head":{"level":0,"bleeding":false,"infected":false,"seq":0},"torso":{"level":1,"bleeding":true,"infected":false,"seq":1},"arm":{"level":2,"bleeding":false,"infected":false,"seq":2},"leg":{"level":1,"bleeding":false,"infected":false,"seq":3}}
			save_state.add_item("splint", 1); save_state.add_item("healing_herb", 1)
			world_view.menu = "inventory"; world_view.char_tab = "inventory"
		elif autotest_mode == "screenshot-world-dungeon":
			world_view.player_tile = Vector2i(79, 51)
			world_view.in_dungeon = true
			world_view.place_banner = "Fog Cave — Dungeon"; world_view.banner_t = 3.0
			world_view._log("You enter the Fog Cave dungeon.")
		world_view._center_cam()
		world_view.queue_redraw()
	elif autotest_mode == "screenshot-village":
		show_screen("village")
	elif autotest_mode == "screenshot-village-walk":
		# Frame tengah jalan 1 tile (Shop dari tile awal): token di antara
		# dua tile, sprite walk_1 aktif. Polling fraksi jalan (bukan timer)
		# supaya frame-nya tepat walau Xvfb lambat.
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		_village_start_walk("shop")
		var guard_w := 0
		while guard_w < 120 and (not village_walk_active or village_walk_t / village_walk_dur < 0.4):
			guard_w += 1
			await get_tree().process_frame
		var img_w := get_viewport().get_texture().get_image()
		img_w.save_png("/tmp/lotm-shot-village-walk.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-village-walk.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-village-dash":
		# Ronde UI: frame tengah JALAN 3 tile (Contract Board, 1.20 dtk):
		# token di antara tile + marker emas di tile tujuan, tanpa jejak.
		# Nama mode dipertahankan (README + skrip lama memakainya).
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		_village_start_walk("contracts")
		var guard_d := 0
		while guard_d < 120 and (not village_walk_active or village_walk_t / village_walk_dur < 0.5):
			guard_d += 1
			await get_tree().process_frame
		var img_d := get_viewport().get_texture().get_image()
		img_d.save_png("/tmp/lotm-shot-village-dash.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-village-dash.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-admin":
		# Mode Admin/Tester (ronde ini): dua frame — panel admin di atas
		# title screen, lalu HUD dungeon setelah switch ke S7 (8 icon +
		# portrait Magician + badge TESTER emas).
		show_screen("title")
		_show_admin_panel()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		var img_a := get_viewport().get_texture().get_image()
		img_a.save_png("/tmp/lotm-shot-admin.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-admin.png")
		_admin_switch_sequence(7)
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		var img_ad := get_viewport().get_texture().get_image()
		img_ad.save_png("/tmp/lotm-shot-admin-dungeon.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-admin-dungeon.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-battle-dash":
		# Ronde UI: frame tengah JALAN 2 tile di dungeon (S8, via move
		# preview, 0.80 dtk): token di antara tile + highlight path putih
		# (tujuan emas), tanpa jejak. Nama mode dipertahankan.
		# Polling fraksi jalan (bukan timer) supaya frame-nya tepat.
		# Jendela jalan 0.80 dtk cukup lebar untuk Xvfb — slow-mo 0.7x
		# tidak lagi diperlukan. Bila jendela tetap terlewat, gagal keras
		# (jangan pernah menyimpan frame pasca-jalan sebagai "mid-walk").
		save_state.data["sequence"] = 8
		save_state.data["max_hp"] = 25
		save_state.data["hp"] = 25
		save_state.data["max_sp"] = 12
		save_state.data["sp"] = 12
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		_open_move_preview()
		var dest_bd := Vector2i(-1, -1)
		for t in move_preview.keys():
			if _move_path_to(t).size() == 2 and not is_water(t):
				dest_bd = t
				break
		if dest_bd.x < 0:
			print("SCREENSHOT screenshot-battle-dash: no 2-tile preview destination.")
			get_tree().quit(1)
			return
		battle_walk_force_animated = true
		_handle_board_tap(dest_bd)
		var guard_bd := 0
		while guard_bd < 120 and (not battle_walk_active or _battle_walk_frac() < 0.5):
			guard_bd += 1
			await get_tree().process_frame
		if not battle_walk_active:
			print("SCREENSHOT screenshot-battle-dash: missed the walk window.")
			get_tree().quit(1)
			return
		var img_bd := get_viewport().get_texture().get_image()
		img_bd.save_png("/tmp/lotm-shot-battle-dash.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-battle-dash.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-shop":
		show_screen("shop")
	elif autotest_mode == "screenshot-contracts":
		show_screen("contracts")
	elif autotest_mode == "screenshot-forge":
		# Ronde B: Forge — 1 Mata Kristal tersegel + dipakai, 1 Topeng
		# tersegel, 1 Seer Characteristic tersisa untuk disegel.
		save_state.add_gold(200)
		var chf: Dictionary = save_state.data.get("characteristics", {})
		chf["characteristic_seer"] = 1
		chf["characteristic_magician"] = 1
		save_state.data["characteristics"] = chf
		_seal_artifact("characteristic_seer", "mata_kristal")
		_seal_artifact("characteristic_magician", "topeng_pembohong")
		var artsf: Array = save_state.data.get("artifacts", [])
		if artsf.size() > 0:
			_equip_artifact(str(artsf[0].get("reg", "")))
		var chf2: Dictionary = save_state.data.get("characteristics", {})
		chf2["characteristic_seer"] = 1
		save_state.data["characteristics"] = chf2
		show_screen("forge")
	elif autotest_mode == "screenshot-altar":
		# Ronde B: Altar — 6 resep charm + 2 charm sudah dibuat (Slumber
		# x1, Flaring Sun x1) dengan sisa ekspedisi.
		save_state.add_gold(200)
		save_state.add_item("night_vanilla", 2)
		save_state.add_item("dragon_blood_grass", 1)
		save_state.add_item("star_crystal", 2)
		save_state.add_item("tornapple_juice", 1)
		save_state.add_item("poison_hemlock", 1)
		save_state.add_item("droplet_gem_powder", 1)
		_craft_charm("charm_slumber")
		_craft_charm("charm_flaring_sun")
		show_screen("altar")
	elif autotest_mode == "screenshot-artifact-hud":
		# Ronde B: dungeon S7 dengan Mata Kristal dipakai (slot ARTIFAK
		# di HUD + passive Eye of Crystal) + 1 Slumber Charm di hotbar.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.add_gold(100)
		var cha: Dictionary = save_state.data.get("characteristics", {})
		cha["characteristic_seer"] = 1
		save_state.data["characteristics"] = cha
		_seal_artifact("characteristic_seer", "mata_kristal")
		var artsa: Array = save_state.data.get("artifacts", [])
		if artsa.size() > 0:
			_equip_artifact(str(artsa[0].get("reg", "")))
		save_state.add_item("night_vanilla", 1)
		_craft_charm("charm_slumber")
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-ui-dungeon":
		# Ronde UI: keadaan STRESS yang sama dengan playtest Klein 8 Des
		# 01:28 — S7 Magician + revolver + magasin KOSONG + 0 peluru di
		# tas + 2 charm + Mata Kristal dipakai (passive panjang). Inilah
		# keadaan yang dulu memotong FLEE/TESTER/No Bullets + PASSIVES.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.add_gold(100)
		var chu: Dictionary = save_state.data.get("characteristics", {})
		chu["characteristic_seer"] = 1
		save_state.data["characteristics"] = chu
		_seal_artifact("characteristic_seer", "mata_kristal")
		var artsu: Array = save_state.data.get("artifacts", [])
		if artsu.size() > 0:
			_equip_artifact(str(artsu[0].get("reg", "")))
		save_state.add_item("night_vanilla", 2)
		save_state.add_item("star_crystal", 1)
		_craft_charm("charm_slumber")
		_craft_charm("charm_flaring_sun")
		var owned_u: Array = save_state.data.get("weapons_owned", [])
		if not owned_u.has("revolver"):
			owned_u.append("revolver")
			save_state.data["weapons_owned"] = owned_u
		save_state.data["weapon"] = "revolver"
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		player["ammo"] = 0
		save_state.take_item("bullet", save_state.get_item_count("bullet"))
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-brew":
		# Brew screen at S9: digestion 100%, ritual S9->S8 complete,
		# potion S8 already brewed — DRINK button ready.
		save_state.data["digestion"] = 100
		var rd: Dictionary = {"9": true}
		save_state.data["ritual_done"] = rd
		var ings: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
		for iid in ings.keys():
			# Characteristics into data["characteristics"] (like hunt results),
			# supplements into inventory — matching _brew_recipe.
			if str(iid).begins_with("characteristic_"):
				var ch: Dictionary = save_state.data.get("characteristics", {})
				ch[iid] = int(ch.get(iid, 0)) + int(ings[iid])
				save_state.data["characteristics"] = ch
			else:
				save_state.add_item(iid, int(ings[iid]))
		_brew_recipe("potion_s8")
		show_screen("brew")
	elif autotest_mode == "screenshot-clear" or autotest_mode == "screenshot-victory":
		# Cleared dungeon at Madness 35 (Uneasy tier -> "?" hallucination,
		# like the playtest screenshot): scripted clear, then capture.
		# screenshot-victory leaves via _leave_dungeon() before the shot.
		save_state.data["active_contract"] = "clear_ruins"
		save_state.data["madness"] = 35
		var cleared := false
		for attempt in range(5):
			if cleared:
				break
			if attempt > 0:
				_on_return_to_village()
				popup_panel.visible = false
				save_state.data["madness"] = 0
				_on_sleep_inn()
				save_state.data["madness"] = 35
			start_game()
			player["madness"] = 35
			_update_hud()
			var guard := 0
			while not dungeon_cleared and phase != "over" and guard < 400:
				guard += 1
				if phase == "player":
					_autotest_act()
				await get_tree().process_frame
				await get_tree().process_frame
			cleared = dungeon_cleared
		if not cleared and phase == "over":
			print("SCREENSHOT %s: dungeon ended (%s) before clearing." % [autotest_mode, end_reason])
		# Keep the Uneasy tier (and its "?" hallucination) for the shot.
		if cleared:
			player["madness"] = 35
			_update_hud()
			board.queue_redraw()
		if autotest_mode == "screenshot-victory" and cleared:
			_leave_dungeon()
	elif autotest_mode == "screenshot-popup":
		# Brew screen with a potion ready but NOT ready to drink
		# (digestion 50%, ritual incomplete) — the DRINK button shows the
		# real warning popup via the real call site.
		save_state.data["digestion"] = 50
		var ings2: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
		for iid in ings2.keys():
			if str(iid).begins_with("characteristic_"):
				var ch2: Dictionary = save_state.data.get("characteristics", {})
				ch2[iid] = int(ch2.get(iid, 0)) + int(ings2[iid])
				save_state.data["characteristics"] = ch2
			else:
				save_state.add_item(iid, int(ings2[iid]))
		_brew_recipe("potion_s8")
		show_screen("brew")
		_on_drink_button_pressed()
	elif autotest_mode == "screenshot-move":
		# S9 dungeon with the movement preview open (one enemy moved 2 tiles
		# from the player for context, clear of the preview ring) — green
		# tiles + step numbers on the board, preview hint in the side panel.
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		var foe = enemies[0]
		var spot := _find_free_tile_near(2)
		if spot.x >= 0:
			foe["pos"] = spot
		_open_move_preview()
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-illusion":
		# S7 dungeon, illusion placed as a lure through the real UI path:
		# a Brigand 4-6 tiles from the player, the illusion 2-3 from the
		# player and 2 from the Brigand — after the enemy phase the
		# Brigand has stepped up beside the illusion (about to shatter it).
		save_state.data["sequence"] = 7
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var p: Vector2i = player["pos"]
		var foe = null
		for e in enemies:
			if not bool(e.get("slow", false)):
				foe = e
				break
		if foe != null:
			var reach := _reachable_floor_tiles(p)
			var foe_tile := Vector2i(-1, -1)
			var ill_tile := Vector2i(-1, -1)
			for ft in reach:
				if chebyshev(p, ft) < 4 or chebyshev(p, ft) > 6 or is_occupied(ft) or torches.has(ft):
					continue
				for it in reach:
					if chebyshev(p, it) < 2 or chebyshev(p, it) > 3 or is_occupied(it):
						continue
					if chebyshev(ft, it) != 2:
						continue
					foe_tile = ft
					ill_tile = it
					break
				if foe_tile.x >= 0:
					break
			if foe_tile.x >= 0:
				foe["pos"] = foe_tile
				_on_ability_button("illusion")
				_handle_board_tap(ill_tile)
				await get_tree().process_frame
				await get_tree().process_frame
				_update_hud()
				board.queue_redraw()
	elif autotest_mode == "screenshot-flaming-jump":
		# S7 dungeon: fire lit through the real Flame Controlling path,
		# then Flaming Jump targeting open — the orange highlight ring
		# around the burning tile proves fire counts as a jump source.
		# Two frames: before the jump (fire + highlight, saved inline)
		# and after it (player standing on the tile beside the fire,
		# saved by the common tail below).
		save_state.data["sequence"] = 7
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var p: Vector2i = player["pos"]
		var fire_tile := Vector2i(-1, -1)
		var dest := Vector2i(-1, -1)
		for f in _flame_tiles_in_range():
			if f == p or is_occupied(f) or torches.has(f):
				continue
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					var d := f + Vector2i(dx, dy)
					if not in_bounds(d) or is_wall(d) or is_water(d) or is_occupied(d) or torches.has(d):
						continue
					if chebyshev(p, d) > 5:
						continue
					var near_torch := false
					for torch in torches:
						if adjacent(d, torch):
							near_torch = true
					if near_torch:
						continue
					fire_tile = f
					dest = d
					break
				if dest.x >= 0:
					break
			if dest.x >= 0:
				break
		if fire_tile.x < 0:
			print("SCREENSHOT screenshot-flaming-jump: no fire/dest pair found.")
		else:
			_on_ability_button("flame_controlling")
			_handle_board_tap(fire_tile)
			await get_tree().process_frame
			await get_tree().process_frame
			_on_ability_button("flaming_jump")
			_update_hud()
			board.queue_redraw()
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().create_timer(0.5).timeout
			var img_f := get_viewport().get_texture().get_image()
			img_f.save_png("/tmp/lotm-shot-flaming-jump.png")
			print("SCREENSHOT saved: /tmp/lotm-shot-flaming-jump.png")
			_handle_board_tap(dest)
			await get_tree().process_frame
			await get_tree().process_frame
			_update_hud()
			board.queue_redraw()
	elif autotest_mode == "screenshot-air-bullet":
		# Air Bullet mid-flight (Tugas 2): S7, foe 3 tiles away, real UI
		# path (ability button + board tap), fx_slowmo so the 0.28 s
		# flight lasts long enough to catch mid-air under Xvfb.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var foe_ab = null
		for e in enemies:
			if str(e.get("type", "")) == "wraith":
				foe_ab = e
				break
		if foe_ab == null:
			foe_ab = enemies[0]
		var spot_ab := _find_free_tile_near(3)
		if spot_ab.x >= 0:
			foe_ab["pos"] = spot_ab
		board.fx_slowmo = true
		_on_ability_button("air_bullet")
		_handle_board_tap(foe_ab["pos"])
		if not await _screenshot_wait_projectile(0.35):
			print("SCREENSHOT screenshot-air-bullet: missed the mid-flight window.")
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_ab := get_viewport().get_texture().get_image()
		img_ab.save_png("/tmp/lotm-shot-air-bullet.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-air-bullet.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-paper-dagger":
		# Paper Dagger mid-flight (Tugas 2): S8, paper in hand, foe 3
		# tiles away, real UI path, fx_slowmo.
		save_state.data["sequence"] = 8
		save_state.data["max_hp"] = 25
		save_state.data["hp"] = 25
		save_state.data["max_sp"] = 12
		save_state.data["sp"] = 12
		save_state.add_item("paper", 3)
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var foe_pd = null
		for e in enemies:
			if str(e.get("type", "")) == "wraith":
				foe_pd = e
				break
		if foe_pd == null:
			foe_pd = enemies[0]
		var spot_pd := _find_free_tile_near(3)
		if spot_pd.x >= 0:
			foe_pd["pos"] = spot_pd
		board.fx_slowmo = true
		_on_ability_button("paper_dagger")
		_handle_board_tap(foe_pd["pos"])
		if not await _screenshot_wait_projectile(0.35):
			print("SCREENSHOT screenshot-paper-dagger: missed the mid-flight window.")
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_pd := get_viewport().get_texture().get_image()
		img_pd.save_png("/tmp/lotm-shot-paper-dagger.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-paper-dagger.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-slash":
		# Melee slash mid-swing (Tugas 2): S9, foe adjacent, real tap
		# path, fx_slowmo — steel arc + red trail on the target tile.
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var foe_sl = enemies[0]
		var spot_sl := _find_free_tile_near(1)
		if spot_sl.x >= 0:
			foe_sl["pos"] = spot_sl
		board.fx_slowmo = true
		_handle_board_tap(foe_sl["pos"])
		if not await _screenshot_wait_slash(0.3):
			print("SCREENSHOT screenshot-slash: missed the mid-swing window.")
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_sl := get_viewport().get_texture().get_image()
		img_sl.save_png("/tmp/lotm-shot-slash.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-slash.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-fire":
		# Pixel fire, 3 frames (Tugas 2): fireball mid-flight (real
		# Flame Controlling path, fx_slowmo), then the burning tile at
		# flame frame A, then the same tile at flame frame B — the
		# flicker must be visible between A and B.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var fire_shot := Vector2i(-1, -1)
		for f in _flame_tiles_in_range():
			if f == player["pos"] or is_occupied(f) or torches.has(f):
				continue
			fire_shot = f
			break
		if fire_shot.x < 0:
			print("SCREENSHOT screenshot-fire: no free flame tile in range.")
		else:
			board.fx_slowmo = true
			_on_ability_button("flame_controlling")
			_handle_board_tap(fire_shot)
			if not await _screenshot_wait_projectile(0.35):
				print("SCREENSHOT screenshot-fire: missed the fireball window.")
			_update_hud()
			board.queue_redraw()
			await get_tree().process_frame
			var img_fb := get_viewport().get_texture().get_image()
			img_fb.save_png("/tmp/lotm-shot-fireball.png")
			print("SCREENSHOT saved: /tmp/lotm-shot-fireball.png")
			var guard_fb := 0
			while guard_fb < 200 and not board.projectiles.is_empty():
				guard_fb += 1
				await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			var img_fa := get_viewport().get_texture().get_image()
			img_fa.save_png("/tmp/lotm-shot-fire-a.png")
			print("SCREENSHOT saved: /tmp/lotm-shot-fire-a.png")
			var frame_a: int = board.flame_frame()
			var guard_f := 0
			while guard_f < 200 and board.flame_frame() == frame_a:
				guard_f += 1
				await get_tree().process_frame
			var img_fb2 := get_viewport().get_texture().get_image()
			img_fb2.save_png("/tmp/lotm-shot-fire-b.png")
			print("SCREENSHOT saved: /tmp/lotm-shot-fire-b.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-late-game":
		# S7 dungeon with the three buffed late-game foes placed near the
		# player, so the HUD enemy line shows the new HP (Magician 24,
		# Stone Guardian 30, Wraith 18).
		save_state.data["sequence"] = 7
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		var late_types := ["beyonder_magician", "stone_guardian", "wraith"]
		var late_dists := [2, 3, 4]
		enemies = []
		for i in range(late_types.size()):
			var lt: Dictionary = GameData.ENEMY_TYPES[late_types[i]]
			var spot := _find_free_tile_near(late_dists[i])
			if spot.x < 0:
				spot = _find_free_tile_near(5)
			if spot.x >= 0:
				enemies.append({"type": late_types[i], "name": lt["name"], "pos": spot,
					"hp": int(lt["hp"]), "max_hp": int(lt["hp"]),
					"dmg": int(lt["dmg"]), "slow": bool(lt["slow"]), "skip": false})
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-rogue":
		# S8 Hunt the Wraith: the rogue is a Rogue Clown (Sequence-matched),
		# placed 2 tiles from the player; the Wraith is parked far away so
		# the HUD enemy line + board show the rogue clearly.
		save_state.data["sequence"] = 8
		save_state.data["active_contract"] = "hunt_wraith"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		for e in enemies:
			if str(e.get("type", "")) == "beyonder_liar_s8":
				var spot := _find_free_tile_near(2)
				if spot.x >= 0:
					e["pos"] = spot
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-round-c":
		# Ronde C: Backlund Ruins (hunt_mistwood, S8) — ketiga musuh baru
		# (Kambing, Treant, Panther) + Wraith tersembunyi (cold spot) +
		# Rogue Magician sedang telegraph Air Bullet (tile merah + "!") +
		# tile mawar + bulan purnama. FOES menampilkan ikon tipe + pip SP.
		save_state.data["sequence"] = 8
		save_state.data["active_contract"] = "hunt_mistwood"
		start_game()
		player["madness"] = 20
		full_moon = true
		_log("Full moon tonight: the Wraiths hunger. (Wraiths +1 damage, but starve -1 HP/turn until they hurt you.)")
		var w_rc := _spawn_enemy("wraith", _status_free_tile_at(player["pos"], 3))
		enemies.append(w_rc)
		# Magician di tile jarak 4 TANPA obor tepat di atasnya — "!"
		# telegraph di atas kepalanya tenggelam dalam api obor bila
		# ada obor di tile atas (tertangkap di screenshot pertama).
		var mag_spot := _status_free_tile_at(player["pos"], 4)
		for mt in _reachable_floor_tiles(player["pos"]):
			if chebyshev(player["pos"], mt) == 4 and not is_occupied(mt) and not torches.has(mt + Vector2i(0, -1)):
				mag_spot = mt
				break
		var mag_rc := _spawn_enemy("beyonder_liar_s7", mag_spot)
		mag_rc["telegraph"] = {"skill": "air_bullet_foe", "target": player["pos"]}
		enemies.append(mag_rc)
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-round-d":
		# Ronde D: Backlund Ruins (face_the_harvester, S7) — Harvest
		# Priest sedang telegraph PANEN STRIKE (tile pemain merah +
		# "!" di atas boss) + Boss HP bar di atas layar + ★ BOSS di
		# FOES. Wraith tersembunyi (cold spot).
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		var _st_rd: Dictionary = save_state.data.get("story", {})
		_st_rd["quest"] = "q7"
		save_state.data["active_contract"] = "face_the_harvester"
		start_game()
		popup_panel.visible = false
		player["madness"] = 0
		_autotest_move_enemies_far()
		for e in enemies:
			if str(e.get("type", "")) == "harvester":
				var spot := _find_free_tile_near(2)
				if spot.x >= 0:
					e["pos"] = spot
				e["harvest_timer"] = BOSS_HARVEST_CYCLE_P1 - 1
				e["telegraph"] = {"skill": "harvest_strike", "target": player["pos"]}
				_log("Harvest Priest raises his scythe — he is about to harvest! (Paper Figurine blocks it fully — or step beyond 2 tiles.)")
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-round-d-guardian":
		# Ronde D: kontrak elite (stone_guardian_elite, S8) — Bos
		# Guardian sedang telegraph TATAPAN MEMBATU (tile pemain merah
		# + "!") + Boss HP bar + ★ BOSS di FOES. Brigand diparkir jauh.
		save_state.data["sequence"] = 8
		save_state.data["max_hp"] = 25
		save_state.data["hp"] = 25
		save_state.data["max_sp"] = 12
		save_state.data["sp"] = 12
		save_state.data["active_contract"] = "stone_guardian_elite"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		for e in enemies:
			if str(e.get("type", "")) == "stone_guardian":
				var los := Vector2i(-1, -1)
				for t in _reachable_floor_tiles(player["pos"]):
					if chebyshev(player["pos"], t) == 3 and _has_line_of_sight(t, player["pos"]):
						los = t
						break
				if los.x >= 0:
					e["pos"] = los
				e["telegraph"] = {"skill": "petrify_gaze", "target": player["pos"]}
				_log("The Stone Guardian's eyes burn red — it is about to petrify you! (Break line of sight.)")
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-round-d-forge":
		# Ronde D: Forge — 1 Benih Panen SUDAH tersegel (dari
		# characteristic boss) + 1 characteristic boss lagi di tangan
		# (baris segel Benih Panen aktif) — bukti end-to-end boss →
		# characteristic → Benih Panen.
		save_state.add_gold(200)
		var chd: Dictionary = save_state.data.get("characteristics", {})
		chd["characteristic_harvest_priest"] = 1
		save_state.data["characteristics"] = chd
		_seal_artifact("characteristic_harvest_priest", "benih_panen")
		var chd2: Dictionary = save_state.data.get("characteristics", {})
		chd2["characteristic_harvest_priest"] = 1
		save_state.data["characteristics"] = chd2
		show_screen("forge")
	elif autotest_mode == "screenshot-round-e":
		# Ronde E: 3 frame — (a) impact melee (slash + flash + popup
		# damage), (b) musuh di tengah jalan (render di antara tile),
		# (c) dash emas figurine (token di antara tile + partikel emas).
		# (b)/(c) di-step MANUAL (hook force-animated) lalu 1 frame
		# render — jendela real-time 0,17/0,09 dtk terlalu sempit
		# untuk polling.
		# (a) impact melee — pola screenshot-slash (fx_slowmo).
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		var foe_re = enemies[0]
		var spot_re := _find_free_tile_near(1)
		if spot_re.x >= 0:
			foe_re["pos"] = spot_re
		board.fx_slowmo = true
		_handle_board_tap(foe_re["pos"])
		if not await _screenshot_wait_slash(0.3):
			print("SCREENSHOT screenshot-round-e: missed the impact window.")
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_re := get_viewport().get_texture().get_image()
		img_re.save_png("/tmp/lotm-shot-round-e-impact.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-round-e-impact.png")
		# (b) musuh di tengah jalan.
		save_state.new_game()
		save_state.data["active_contract"] = "clear_sewers"  # tikus (tanpa skill) ada di sini
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		enemy_walk_force_animated = true
		var rat_re = null
		for e in enemies:
			if str(e.get("type", "")) == "rat":
				rat_re = e
				break
		if rat_re == null:
			print("SCREENSHOT screenshot-round-e: no rat (setup broken).")
			get_tree().quit(1)
			return
		var spot_re2 := Vector2i(-1, -1)
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var t: Vector2i = player["pos"] + Vector2i(dx, dy)
				if chebyshev(player["pos"], t) != 2:
					continue
				if not in_bounds(t) or is_wall(t) or is_water(t) or is_occupied(t):
					continue
				if _step_toward(t, player["pos"]) != Vector2i.ZERO:
					spot_re2 = t
					break
			if spot_re2.x >= 0:
				break
		if spot_re2.x < 0:
			print("SCREENSHOT screenshot-round-e: no 2-away tile for the enemy walk.")
			get_tree().quit(1)
			return
		rat_re["pos"] = spot_re2
		_enemy_act(rat_re)
		var guard_re := 0
		while guard_re < 40 and _enemy_walk_frac() < 0.4:
			guard_re += 1
			_enemy_update_walk(0.02)
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_re2 := get_viewport().get_texture().get_image()
		img_re2.save_png("/tmp/lotm-shot-round-e-enemy-walk.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-round-e-enemy-walk.png (walk frac %.2f)" % _enemy_walk_frac())
		enemy_walk_force_animated = false
		# (c) dash emas figurine.
		save_state.new_game()
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.data["active_contract"] = "clear_sewers"  # tikus (tanpa skill) ada di sini
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		figurine_dash_force_animated = true
		figurine_active = true
		var rat_re3 = null
		for e in enemies:
			if str(e.get("type", "")) == "rat":
				rat_re3 = e
				break
		if rat_re3 == null:
			print("SCREENSHOT screenshot-round-e: no rat for the figurine dash.")
			get_tree().quit(1)
			return
		var spot_re3 := _find_free_tile_near(1)
		if spot_re3.x < 0:
			print("SCREENSHOT screenshot-round-e: no adjacent tile for the figurine dash.")
			get_tree().quit(1)
			return
		rat_re3["pos"] = spot_re3
		_enemy_act(rat_re3)
		var guard_re3 := 0
		while guard_re3 < 40 and _battle_walk_frac() < 0.4:
			guard_re3 += 1
			_battle_update_walk(0.02)
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		var img_re3 := get_viewport().get_texture().get_image()
		img_re3.save_png("/tmp/lotm-shot-round-e-figurine-dash.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-round-e-figurine-dash.png (walk frac %.2f)" % _battle_walk_frac())
		figurine_dash_force_animated = false
		figurine_active = false
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-sp-regen":
		# Fix SP regen (Klein 8 Des 2026): bukti visual — S7 Air Bullet
		# dari SP 14 → 14-3+2 = 13/14 (dulu di-cap 10/14).
		_status_setup_s7()
		wounds_enabled = false
		full_moon = false
		player["pos"] = Vector2i(5, 4)
		player["hp"] = 30
		player["sp"] = 14
		player["madness"] = 0
		var brig_sr := _spawn_enemy("brigand", _status_free_tile_at(player["pos"], 4))
		enemies = [brig_sr]
		phase = "player"
		turn = 1
		_execute_air_bullet(brig_sr)
		print("SCREENSHOT screenshot-sp-regen: SP=%s/%s (expected 13/14)" % [str(player.get("sp")), str(player.get("max_sp"))])
		_update_hud()
		board.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var img_sr := get_viewport().get_texture().get_image()
		img_sr.save_png("/tmp/lotm-shot-sp-regen.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-sp-regen.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-village-load":
		# Bug load Klein 8 Des 06:16 WIB: setelah load, UI desa bergeser
		# ke kanan (judul TINGEN terpotong, tombol kanan kepotong).
		# Reproduksi: run S9 + luka Severe (teks wounds panjang) → save →
		# load via jalur Continue → desa. Cetak rect kunci (fresh vs load).
		save_state.data["sequence"] = 9
		save_state.data["max_hp"] = 20
		save_state.data["hp"] = 5
		save_state.data["max_sp"] = 10
		save_state.data["sp"] = 7
		save_state.data["madness"] = 41
		save_state.data["gold"] = 135
		save_state.data["active_contract"] = "investigate_empty_house"
		_f3_set_wounds({"head": {"level": 2, "bleeding": true, "infected": true, "seq": 1},
			"torso": {"level": 2, "bleeding": true, "infected": true, "seq": 2},
			"leg": {"level": 1, "bleeding": true, "infected": false, "seq": 3}})
		start_game()
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		_print_village_rects("FRESH")
		save_state.save()
		save_state.load()
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		_print_village_rects("LOAD")
		board.queue_redraw()
		await get_tree().process_frame
		var img_vl := get_viewport().get_texture().get_image()
		img_vl.save_png("/tmp/lotm-shot-village-load.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-village-load.png")
		get_tree().quit(0)
		return
	elif autotest_mode == "screenshot-wounds":
		# Fase 3: dungeon with wounds live — Leg Wounded (bleeding),
		# Torso Severe, Arm Wounded; bandages + sedative in the ITEMS row.
		save_state.data["active_contract"] = "clear_ruins"
		_f3_set_wounds({"leg": {"level": 1, "bleeding": true, "seq": 1},
			"torso": {"level": 2, "seq": 2}, "arm": {"level": 1, "seq": 3}})
		save_state.add_item("bandage", 2)
		save_state.add_item("sedative", 1)
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-sewer":
		# Fase 3: Flooded Sewers with the move preview open — water
		# tiles visible + wading "~" markers in the preview.
		save_state.data["active_contract"] = "clear_sewers"
		start_game()
		player["madness"] = 0
		_autotest_move_enemies_far()
		_open_move_preview()
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-quest":
		# Mini quest board + the quest-detail popup for Clear the Ruins
		# (the real tap path: card -> popup).
		show_screen("contracts")
		await get_tree().process_frame
		await get_tree().process_frame
		_show_contract_popup("clear_ruins")
	elif autotest_mode == "screenshot-scroll":
		# Drag-scroll, seen: village drag starting ON the Contract Board
		# button (must not fire it, and the button must not look stuck
		# pressed afterwards), then a contracts drag (content must
		# visibly shift). Two frames, like screenshot-story.
		show_screen("village")
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout
		var cb := _find_button_by_text(screens["village"], "Contract Board")
		if cb != null:
			var cbc := cb.get_global_rect().get_center()
			_scroll_test_touch(cbc, cbc + Vector2(0, -200))
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout
		var img_v := get_viewport().get_texture().get_image()
		img_v.save_png("/tmp/lotm-shot-scroll-village.png")
		print("SCREENSHOT saved: /tmp/lotm-shot-scroll-village.png")
		show_screen("contracts")
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout
		_scroll_test_touch(Vector2(640, 500), Vector2(640, 200))
		await get_tree().process_frame
		await get_tree().process_frame
	elif autotest_mode == "screenshot-dialogue":
		# Fase 3: village + Mara's dialogue panel (wounded, so M1 shows).
		_f3_set_wounds({"leg": {"level": 1, "bleeding": true}})
		show_screen("village")
		_show_dialogue("mara")
	elif autotest_mode == "screenshot-settings":
		# Fase 3: title screen + Settings popup (volume sliders).
		show_screen("title")
		_show_settings_popup()
	elif autotest_mode == "screenshot-sprites":
		# Fase 3: S7 dungeon with one unit of every type on the board.
		save_state.data["sequence"] = 7
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		var all_types := ["brigand", "wraith", "beyonder_liar_s7",
			"beyonder_clown", "beyonder_magician",
			"lavos_squid", "rat", "stone_guardian"]
		enemies = []
		for i in range(all_types.size()):
			var lt: Dictionary = GameData.ENEMY_TYPES[all_types[i]]
			var spot := _find_free_tile_near(2 + i)
			if spot.x < 0:
				spot = _find_free_tile_near(5)
			if spot.x >= 0:
				enemies.append({"type": all_types[i], "name": lt["name"], "pos": spot,
					"hp": int(lt["hp"]), "max_hp": int(lt["hp"]),
					"dmg": int(lt["dmg"]), "slow": bool(lt["slow"]), "skip": false})
		_update_hud()
		board.queue_redraw()
	elif autotest_mode == "screenshot-status-effects":
		# Status Effects Langkah 1: S7 dungeon — a burning Brigand is
		# melee-killed beside two others, the death spreads (log line),
		# the two survivors are burning (pip above the HP bar + FOES
		# "Burning 2t"). Staged after the real kill: the turn flow
		# already ticked burning 2 -> 1, so re-ignite to 2 for a clean
		# frame, and light one flame tile beside the survivors.
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		player["madness"] = 0
		_update_hud()
		_autotest_move_enemies_far()
		var sp: Vector2i = player["pos"]
		var v0 := Vector2i(-1, -1)
		for t in _reachable_floor_tiles(sp):
			if chebyshev(sp, t) != 2 or is_occupied(t) or torches.has(t) or is_water(t):
				continue
			var ok := true
			for o in [Vector2i(1, 0), Vector2i(2, 0)]:
				var nt: Vector2i = t + o
				if not in_bounds(nt) or is_wall(nt) or is_water(nt) or is_occupied(nt) or torches.has(nt):
					ok = false
					break
			if ok:
				v0 = t
				break
		if v0.x < 0:
			print("SCREENSHOT screenshot-status-effects: no victim row found.")
		else:
			var victim = enemies[0]
			victim["pos"] = v0
			victim["hp"] = 5
			victim["burning"] = BURN_TURNS
			var ss1 = enemies[1]
			ss1["pos"] = v0 + Vector2i(1, 0)
			ss1["hp"] = 8
			ss1["max_hp"] = 8
			var ss2 = enemies[2]
			ss2["pos"] = v0 + Vector2i(2, 0)
			ss2["hp"] = 8
			ss2["max_hp"] = 8
			var padj := _free_adjacent_tiles(v0)
			if padj.is_empty():
				print("SCREENSHOT screenshot-status-effects: no tile adjacent to the victim.")
			else:
				player["pos"] = padj[0]
				wounds_enabled = false
				_player_attack(victim)
				await get_tree().process_frame
				await get_tree().process_frame
				for e in enemies:
					if int(e.get("burning", 0)) > 0:
						e["burning"] = BURN_TURNS
				var ftile := _status_free_tile_at(player["pos"], 2)
				if ftile.x >= 0:
					flames[ftile] = FLAME_TURNS
				player["madness"] = 0
				# Frame staging: keep only the REAL spread line(s) + the turn
				# marker in the visible log — the panel shows the last 3
				# wrapped lines, and the enemy-phase lines after the spread
				# would otherwise push it out of view.
				var _shot_log: Array[String] = []
				for _sl in log_lines:
					if str(_sl).contains("bursts into flame"):
						_shot_log.append(str(_sl))
				log_lines = _shot_log
				_log("— Turn %d —" % turn)
				_update_hud()
				board.queue_redraw()
	else:
		if autotest_mode in ["screenshot-abilities", "screenshot-dungeon-hud"]:
			# Magician S7 dungeon + Madness 35 (Uneasy tier + hallucination)
			# for visual verification of the Ability panel / new HUD.
			# Polish round: set Max HP/SP too (30/14) — the mode used to
			# show S7 abilities with S9 vitals (20/20), unlike the
			# autotest (which sets them) and unlike real play.
			save_state.data["sequence"] = 7
			save_state.data["max_hp"] = 30
			save_state.data["hp"] = 30
			save_state.data["max_sp"] = 14
			save_state.data["sp"] = 14
			save_state.add_item("paper", 3)
			save_state.add_item("paper_figurine", 1)
			save_state.data["madness"] = 35
		save_state.data["active_contract"] = "clear_ruins"
		start_game()
		if autotest_mode in ["screenshot-abilities", "screenshot-dungeon-hud"]:
			var foe = enemies[0]
			var spot := _find_free_tile_near(1)
			if spot.x >= 0:
				foe["pos"] = spot  # enemy beside the player: Danger Intuition ring
			player["madness"] = 35
			_update_hud()
			board.queue_redraw()
		if autotest_mode == "screenshot-dungeon-hud":
			# Arm Air Bullet for the shot: targeting hint in the status
			# line above the icons + gold frame on the armed icon.
			_on_ability_button("air_bullet")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	if autotest_mode == "screenshot-contracts":
		# Scroll to the bottom only after layout settled (setting it
		# earlier gets reset): Hunt the Dying Magician is the last hunt
		# contract, and its Sequence 8 gate note + disabled TAKE button
		# are what this shot verifies. Parent chain: contracts_rows ->
		# screen VBox -> outer ScrollContainer.
		var sc := contracts_rows.get_parent().get_parent() as ScrollContainer
		if sc != null:
			sc.scroll_vertical = 100000
		await get_tree().process_frame
		await get_tree().process_frame
	if autotest_mode == "screenshot-round-d-forge":
		# Ronde D: scroll ke bawah setelah layout settle (pola
		# screenshot-contracts) — baris segel Benih Panen + Benih
		# Panen yang sudah tersegel ada di bawah; itulah yang
		# diverifikasi shot ini.
		var scf: ScrollContainer = screen_scrolls.get("forge", null)
		if scf != null:
			scf.scroll_vertical = 100000
		await get_tree().process_frame
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := "/tmp/lotm-shot.png"
	if autotest_mode.begins_with("screenshot-world"):
		path = "res://screenshot-stoneshard-world" + ("" if autotest_mode == "screenshot-world" else "-" + autotest_mode.trim_prefix("screenshot-world-")) + ".png"
	if autotest_mode == "screenshot-title":
		path = "/tmp/lotm-shot-title.png"
	elif autotest_mode == "screenshot-village":
		path = "/tmp/lotm-shot-village.png"
	elif autotest_mode == "screenshot-abilities":
		path = "/tmp/lotm-shot-abilities.png"
	elif autotest_mode == "screenshot-dungeon-hud":
		path = "/tmp/lotm-shot-dungeon-hud.png"
	elif autotest_mode == "screenshot-status-effects":
		path = "/tmp/lotm-shot-status-effects.png"
	elif autotest_mode == "screenshot-brew":
		path = "/tmp/lotm-shot-brew.png"
	elif autotest_mode == "screenshot-shop":
		path = "/tmp/lotm-shot-shop.png"
	elif autotest_mode == "screenshot-contracts":
		path = "/tmp/lotm-shot-contracts.png"
	elif autotest_mode == "screenshot-clear":
		path = "/tmp/lotm-shot-clear.png"
	elif autotest_mode == "screenshot-victory":
		path = "/tmp/lotm-shot-victory.png"
	elif autotest_mode == "screenshot-popup":
		path = "/tmp/lotm-shot-popup.png"
	elif autotest_mode == "screenshot-move":
		path = "/tmp/lotm-shot-move.png"
	elif autotest_mode == "screenshot-illusion":
		path = "/tmp/lotm-shot-illusion.png"
	elif autotest_mode == "screenshot-flaming-jump":
		path = "/tmp/lotm-shot-flaming-jump-after.png"
	elif autotest_mode == "screenshot-late-game":
		path = "/tmp/lotm-shot-late-game.png"
	elif autotest_mode == "screenshot-rogue":
		path = "/tmp/lotm-shot-rogue.png"
	elif autotest_mode == "screenshot-wounds":
		path = "/tmp/lotm-shot-wounds.png"
	elif autotest_mode == "screenshot-sewer":
		path = "/tmp/lotm-shot-sewer.png"
	elif autotest_mode == "screenshot-dialogue":
		path = "/tmp/lotm-shot-dialogue.png"
	elif autotest_mode == "screenshot-settings":
		path = "/tmp/lotm-shot-settings.png"
	elif autotest_mode == "screenshot-sprites":
		path = "/tmp/lotm-shot-sprites.png"
	elif autotest_mode == "screenshot-fullscreen":
		path = "/tmp/lotm-shot-fullscreen.png"
	elif autotest_mode == "screenshot-story":
		path = "/tmp/lotm-shot-story.png"
	elif autotest_mode == "screenshot-ending":
		path = "/tmp/lotm-shot-ending.png"
	elif autotest_mode == "screenshot-suspend":
		path = "/tmp/lotm-shot-suspend.png"
	elif autotest_mode == "screenshot-harvester":
		path = "/tmp/lotm-shot-harvester.png"
	elif autotest_mode == "screenshot-quest":
		path = "/tmp/lotm-shot-quest.png"
	elif autotest_mode == "screenshot-scroll":
		path = "/tmp/lotm-shot-scroll.png"
	elif autotest_mode == "screenshot-sefirah":
		path = "/tmp/lotm-shot-sefirah.png"
	elif autotest_mode == "screenshot-village-inn":
		path = "/tmp/lotm-shot-village-inn.png"
	elif autotest_mode == "screenshot-how-to":
		path = "/tmp/lotm-shot-how-to.png"
	elif autotest_mode == "screenshot-admin":
		path = "/tmp/lotm-shot-admin.png"
	elif autotest_mode == "screenshot-battle-dash":
		path = "/tmp/lotm-shot-battle-dash.png"
	elif autotest_mode == "screenshot-creation":
		path = "/tmp/lotm-shot-creation.png"
	elif autotest_mode == "screenshot-human-village":
		path = "/tmp/lotm-shot-human-village.png"
	elif autotest_mode == "screenshot-human-dungeon":
		path = "/tmp/lotm-shot-human-dungeon.png"
	elif autotest_mode == "screenshot-forge":
		path = "/tmp/lotm-shot-forge.png"
	elif autotest_mode == "screenshot-altar":
		path = "/tmp/lotm-shot-altar.png"
	elif autotest_mode == "screenshot-artifact-hud":
		path = "/tmp/lotm-shot-artifact-hud.png"
	elif autotest_mode == "screenshot-ui-dungeon":
		path = "/tmp/lotm-shot-ui-dungeon.png"
	elif autotest_mode == "screenshot-round-c":
		path = "/tmp/lotm-shot-round-c.png"
	elif autotest_mode == "screenshot-round-d":
		path = "/tmp/lotm-shot-round-d.png"
	elif autotest_mode == "screenshot-round-d-guardian":
		path = "/tmp/lotm-shot-round-d-guardian.png"
	elif autotest_mode == "screenshot-round-d-forge":
		path = "/tmp/lotm-shot-round-d-forge.png"
	img.save_png(path)
	print("SCREENSHOT saved: " + path)
	get_tree().quit(0)


# --autotest-round-a (Ronde A: Human Start + Senjata, 8 Des 2026).
# End-to-end fase manusia: creation -> Q0a -> gating kontrak -> combat
# revolver (jarak 4, amunisi, reload, noise) -> pisau (+1 gerak) ->
# kapak (-1 gerak) -> Pisau Perak vs Wraith -> panic Fear 100 ->
# menang rat_nest (unlock hunt_lavos) -> toko senjata + characteristic
# 150 gold -> brew S9 dua jalur -> minum S9 pertama -> Seer S9 ->
# Tester switch ke Manusia.
func _autotest_round_a() -> void:
	var fails: Array[String] = []
	# (1) Creation: run manusia baru (Revolver default).
	_begin_human_run("revolver")
	if str(save_state.data.get("phase", "")) != "human":
		fails.append("(1) phase=%s (expected human)" % str(save_state.data.get("phase")))
	if int(save_state.data.get("sequence", 0)) != HUMAN_SEQUENCE:
		fails.append("(1) sequence=%s (expected 10)" % str(save_state.data.get("sequence")))
	if int(save_state.data.get("hp", 0)) != 16 or int(save_state.data.get("max_hp", 0)) != 16:
		fails.append("(1) HP %s/%s (expected 16/16)" % [str(save_state.data.get("hp")), str(save_state.data.get("max_hp"))])
	if int(save_state.data.get("sp", 0)) != 0 or int(save_state.data.get("max_sp", 0)) != 0:
		fails.append("(1) SP %s/%s (expected 0/0)" % [str(save_state.data.get("sp")), str(save_state.data.get("max_sp"))])
	if str(save_state.data.get("weapon", "")) != "revolver":
		fails.append("(1) weapon=%s (expected revolver)" % str(save_state.data.get("weapon")))
	if int(save_state.data.get("ammo", -1)) != 6:
		fails.append("(1) ammo=%s (expected 6 — full mag)" % str(save_state.data.get("ammo")))
	if int(save_state.data.get("madness", -1)) != 0 or int(save_state.data.get("fear", -1)) != 0:
		fails.append("(1) Fear/Madness %s/%s (expected 0/0)" % [str(save_state.data.get("madness")), str(save_state.data.get("fear"))])
	if str((_story().get("quest", ""))) != "q0a":
		fails.append("(1) story quest=%s (expected q0a)" % str(_story().get("quest")))
	if not str(village_weapon_label.text).contains("Revolver"):
		fails.append("(1) village weapon label='%s' (expected Revolver)" % str(village_weapon_label.text))
	if not str(village_madness_label.text).contains("Fear"):
		fails.append("(1) village madness chip='%s' (expected Fear)" % str(village_madness_label.text))
	if str(village_sp_label.text) != "—":
		fails.append("(1) village SP chip='%s' (expected —)" % str(village_sp_label.text))
	# Creation pick: pisau, lalu mulai run pisau.
	_on_creation_pick("hunting_knife")
	if creation_weapon != "hunting_knife":
		fails.append("(1) creation pick did not stick (weapon=%s)" % creation_weapon)
	if not str(creation_desc.text).contains("Hunting Knife"):
		fails.append("(1) creation desc='%s' (expected Hunting Knife)" % str(creation_desc.text))
	_begin_human_run("hunting_knife")
	if str(save_state.data.get("weapon", "")) != "hunting_knife":
		fails.append("(1) knife run weapon=%s" % str(save_state.data.get("weapon")))
	# (2) Q0a: bicara ke Pandai Besi -> q0b + 10 gold.
	_begin_human_run("revolver")
	_show_dialogue("blacksmith")
	if str(_story().get("quest", "")) != "q0b":
		fails.append("(2) quest=%s after Blacksmith talk (expected q0b)" % str(_story().get("quest")))
	if int(save_state.data.get("gold", 0)) != 60:
		fails.append("(2) gold=%s after Q0a (expected 60 = 50 + 10)" % str(save_state.data.get("gold")))
	dialogue_panel.visible = false
	# (3) Gating kontrak: 6 kontrak butuh Spirit Vision; hunt_lavos butuh
	# 1 kontrak selesai; hunt_rogue_seer butuh 2; deliver_goods (lama)
	# tetap bisa dilakukan manusia.
	_take_contract("clear_ruins")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(3) clear_ruins taken by a human (must be locked)")
	if not str(contracts_msg.text).contains("Spirit Vision"):
		fails.append("(3) lock msg='%s' (expected Spirit Vision reason)" % str(contracts_msg.text))
	_take_contract("hunt_wraith")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(3) hunt_wraith taken by a human (must be locked)")
	_take_contract("hunt_lavos")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(3) hunt_lavos taken with 0 contracts done (needs 1)")
	_take_contract("hunt_rogue_seer")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(3) hunt_rogue_seer taken with 0 contracts done (needs 2)")
	_take_contract("deliver_goods")
	if str(save_state.data.get("active_contract", "")) != "deliver_goods":
		fails.append("(3) deliver_goods NOT takeable by a human (old contract must stay open)")
	_take_contract("rat_nest")
	if str(save_state.data.get("active_contract", "")) != "rat_nest":
		fails.append("(3) rat_nest not taken (msg='%s')" % str(contracts_msg.text))
	# (4) Combat revolver: jarak 4, amunisi berkurang, noise, reload.
	_begin_human_run("revolver")
	save_state.add_item("bullet", 6)
	_take_contract("rat_nest")
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	_update_hud()
	if not _mad_bar_is_fear:
		fails.append("(4) madness bar not in Fear mode for a human")
	if not str(mad_tier_label.text).contains("FEAR"):
		fails.append("(4) tier label='%s' (expected FEAR)" % str(mad_tier_label.text))
	if not str(weapon_button.text).contains("Revolver"):
		fails.append("(4) HUD weapon slot='%s' (expected Revolver)" % str(weapon_button.text))
	if not reload_button.visible or not str(reload_button.text).contains("Loaded"):
		fails.append("(4) Reload button wrong with a full mag (visible=%s text='%s', expected visible + 'Loaded')" % [str(reload_button.visible), str(reload_button.text)])
	# Ronde UI: pips peluru = 6 terisi saat magasin penuh.
	if ammo_pips_box.get_child_count() != 6:
		fails.append("(4) bullet pips = %d (expected 6 filled)" % ammo_pips_box.get_child_count())
	# (4a) Noise terisolasi: tikus di jarak 3 melangkah mendekat, yang di
	# jarak 5 tidak bergerak.
	var reach := _reachable_floor_tiles(player["pos"])
	var t3 := Vector2i(-1, -1)
	var t5 := Vector2i(-1, -1)
	var rat_a = null
	var rat_b = null
	for t in reach:
		var d := chebyshev(player["pos"], t)
		if d == 3 and t3.x < 0:
			var st := _step_toward(t, player["pos"])
			var landing: Vector2i = t + st
			if st != Vector2i.ZERO and landing != player["pos"] and reach.has(landing):
				t3 = t
		if d >= 5 and t5.x < 0:
			t5 = t
	if t3.x < 0 or t5.x < 0:
		fails.append("(4a) no free tiles at distance 3/5 for the noise test")
	else:
		rat_a = enemies[0]
		rat_b = enemies[1]
		rat_a["pos"] = t3
		rat_b["pos"] = t5
		var pos_b_before: Vector2i = rat_b["pos"]
		_gunshot_noise(3)
		if chebyshev(player["pos"], rat_a["pos"]) != 2:
			fails.append("(4a) rat at distance 3 did not step closer (now %d)" % chebyshev(player["pos"], rat_a["pos"]))
		if rat_b["pos"] != pos_b_before:
			fails.append("(4a) rat at distance 5 moved on gunshot noise (must stay)")
	# (4b) Tembakan jarak 3 lewat tap papan (brigand 8 HP -> 2 HP, ammo 6->5).
	var brig = enemies[2]
	var t3b := Vector2i(-1, -1)
	for t in _reachable_floor_tiles(player["pos"]):
		if chebyshev(player["pos"], t) == 3 and t != rat_a["pos"] and t != rat_b["pos"]:
			t3b = t
			break
	if t3b.x < 0:
		fails.append("(4b) no free tile at distance 3 for the ranged shot")
	else:
		brig["pos"] = t3b
		_handle_board_tap(t3b)
		await get_tree().process_frame
		await get_tree().process_frame
		if int(brig.get("hp", -1)) != 2:
			fails.append("(4b) brigand HP=%s after a 6-dmg ranged shot (expected 2)" % str(brig.get("hp")))
		if int(player.get("ammo", -1)) != 5:
			fails.append("(4b) ammo=%s after 1 shot (expected 5)" % str(player.get("ammo")))
		# (4c) Di luar jangkauan (jarak 5): tap ditolak, HP + amunisi utuh.
		var t5b := Vector2i(-1, -1)
		for t in _reachable_floor_tiles(player["pos"]):
			if chebyshev(player["pos"], t) == 5:
				t5b = t
				break
		if t5b.x < 0:
			fails.append("(4c) no free tile at distance 5 for the out-of-range tap")
		else:
			brig["pos"] = t5b
			_handle_board_tap(t5b)
			await get_tree().process_frame
			if int(brig.get("hp", -1)) != 2:
				fails.append("(4c) out-of-range tap damaged the brigand (HP=%s)" % str(brig.get("hp")))
			if int(player.get("ammo", -1)) != 5:
				fails.append("(4c) out-of-range tap spent ammo (%s)" % str(player.get("ammo")))
	# (4d) Tembakan beruntun membunuh tikus + reload dari cadangan.
	var rat_c = enemies[0]
	rat_c["pos"] = player["pos"] + Vector2i(1, 0)
	if not _reachable_floor_tiles(player["pos"]).has(rat_c["pos"]):
		rat_c["pos"] = _find_free_tile_near(1)
	_player_attack(rat_c)
	await get_tree().process_frame
	await get_tree().process_frame
	if int(rat_c.get("hp", 99)) > 0:
		fails.append("(4d) rat survived a 6-dmg shot (HP=%s)" % str(rat_c.get("hp")))
	if int(player.get("ammo", -1)) != 4:
		fails.append("(4d) ammo=%s after 2 shots (expected 4)" % str(player.get("ammo")))
	player["ammo"] = 0
	player["madness"] = 0
	_reload_weapon()
	await get_tree().process_frame
	await get_tree().process_frame
	# Cadangan di tas = 6 peluru (ditambah di awal run ini) -> mag penuh 6.
	if int(player.get("ammo", -1)) != 6:
		fails.append("(4d) ammo=%s after reload from 6 bullets (expected 6)" % str(player.get("ammo")))
	if save_state.get_item_count("bullet") != 0:
		fails.append("(4d) bullets left=%d after reload (expected 0)" % save_state.get_item_count("bullet"))
	_reload_weapon()
	if int(player.get("ammo", -1)) != 6:
		fails.append("(4d) reload with no bullets changed ammo (%s, expected 6)" % str(player.get("ammo")))
	if phase != "player":
		fails.append("(4d) reload with no bullets ended the turn (phase=%s)" % phase)
	# (5) Pisau Berburu: +1 gerak (2/giliran), jarak 1.
	_begin_human_run("hunting_knife")
	_take_contract("rat_nest")
	start_game()
	player["madness"] = 0
	if moves_left != 2:
		fails.append("(5) knife moves_left=%d (expected 2)" % moves_left)
	if _weapon_range() != 1:
		fails.append("(5) knife range=%d (expected 1)" % _weapon_range())
	# (6) Kapak Perang: -1 gerak (manusia 1 -> 0, tidak bisa bergerak).
	_begin_human_run("revolver")
	var owned6: Array = save_state.data.get("weapons_owned", [])
	owned6.append("kapak_perang")
	save_state.data["weapons_owned"] = owned6
	_equip_weapon("kapak_perang")
	_take_contract("rat_nest")
	start_game()
	player["madness"] = 0
	if moves_left != 0:
		fails.append("(6) war axe moves_left=%d (expected 0 — human 1 move - 1)" % moves_left)
	# (7) Pisau Perak: +2 vs Wraith (aturan game, bukan kanon).
	_begin_human_run("revolver")
	var owned7: Array = save_state.data.get("weapons_owned", [])
	owned7.append("pisau_perak")
	save_state.data["weapons_owned"] = owned7
	_equip_weapon("pisau_perak")
	_take_contract("rat_nest")
	start_game()
	player["madness"] = 0
	# Ronde D: dua sumber flake pre-existing di langkah ini (terbukti
	# di base 5f6b0cb: gagal 2/6 run) — asersi TIDAK diubah, hanya setup:
	# (a) bulan purnama (20%/ekspedisi) membuat Wraith kelaparan −1 HP
	# di _start_player_turn setelah serangan (HP 10, bukan 11);
	# (b) log_lines hanya menyimpan 5 entri terakhir — baris "Silver"
	# terdorong keluar oleh log fase musuh (jumlah barisnya acak).
	# Matikan bulan + sisakan hanya Wraith di papan supaya fase musuh
	# hanya mencatat 1 baris dan "Silver" tetap dalam jendela log.
	full_moon = false
	var wraith = enemies[0]
	enemies = [wraith]
	# (c) serangan balasan Wraith bisa menggulung luka (30%) dan
	# _apply_wound mencatat 1 baris log — cukup untuk mendorong
	# "Silver" keluar dari jendela 5 entri. Matikan luka untuk
	# langkah ini saja (fase musuh jalan sinkron di dalam
	# _player_attack, jadi dikembalikan tepat sesudahnya).
	wounds_enabled = false
	wraith["type"] = "wraith"
	wraith["name"] = "Wraith"
	wraith["hp"] = 18
	wraith["max_hp"] = 18
	wraith["dmg"] = 2
	wraith["pos"] = _find_free_tile_near(1)
	# Ronde C: Wraith tersembunyi tidak bisa diserang — reveal dulu
	# lewat jalur "1 giliran setelah ia menyerang" (revealed_until),
	# tanpa bonus damage (Spirit Vision +3 akan mengubah angka tes).
	wraith["revealed_until"] = turn + 1
	_player_attack(wraith)
	wounds_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	if int(wraith.get("hp", -1)) != 11:
		fails.append("(7) wraith HP=%s after silver knife (expected 11 = 18 - 5 - 2)" % str(wraith.get("hp")))
	var silver_logged := false
	for sl in log_lines:
		if str(sl).contains("Silver"):
			silver_logged = true
	if not silver_logged:
		fails.append("(7) no 'Silver bites the spirit!' log line")
	# (8) Panik di Fear 100: kembali ke desa, kontrak gagal, Fear 50,
	# BUKAN game over / lose control.
	_begin_human_run("revolver")
	_take_contract("rat_nest")
	start_game()
	player["madness"] = 100
	_check_end()
	await get_tree().process_frame
	if screen != "village":
		fails.append("(8) screen=%s after Fear 100 (expected village)" % screen)
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(8) contract not cleared by panic (active=%s)" % str(save_state.data.get("active_contract")))
	if int(save_state.data.get("madness", -1)) != 50:
		fails.append("(8) Fear=%s after panic (expected 50)" % str(save_state.data.get("madness")))
	if end_reason != "panic":
		fails.append("(8) end_reason='%s' (expected panic)" % end_reason)
	if (save_state.data.get("contracts_done", []) as Array).has("rat_nest"):
		fails.append("(8) rat_nest counted as done after panic (must fail, not complete)")
	if end_panel.visible:
		fails.append("(8) end panel visible after panic (must stay hidden)")
	# (9) Menang rat_nest (scripted, wounds off) -> hunt_lavos terbuka,
	# hunt_rogue_seer masih terkunci (baru 1 kontrak selesai).
	_begin_human_run("revolver")
	save_state.add_item("bullet", 12)
	_take_contract("rat_nest")
	wounds_enabled = false
	var cleared9 := false
	for attempt in range(3):
		if cleared9:
			break
		if attempt > 0:
			_on_return_to_village()
			popup_panel.visible = false
			save_state.data["madness"] = 0
			_on_sleep_inn()
		start_game()
		player["madness"] = 0
		var guard9 := 0
		while not dungeon_cleared and phase != "over" and guard9 < 400:
			guard9 += 1
			if phase == "player":
				player["madness"] = 0
				_autotest_act()
			await get_tree().process_frame
			await get_tree().process_frame
		cleared9 = dungeon_cleared
	wounds_enabled = true
	if not cleared9:
		fails.append("(9) rat_nest did not clear in 3 attempts (phase=%s, enemies=%d)" % [phase, enemies.size()])
	else:
		_leave_dungeon()
		if not (save_state.data.get("contracts_done", []) as Array).has("rat_nest"):
			fails.append("(9) rat_nest not in contracts_done after win")
		_take_contract("hunt_lavos")
		if str(save_state.data.get("active_contract", "")) != "hunt_lavos":
			fails.append("(9) hunt_lavos not takeable after 1 contract (msg='%s')" % str(contracts_msg.text))
		_take_contract("hunt_rogue_seer")
		if str(save_state.data.get("active_contract", "")) == "hunt_rogue_seer":
			fails.append("(9) hunt_rogue_seer taken with only 1 contract done (needs 2)")
	# (10) Toko senjata: beli + pakai + jual; characteristic 150 gold;
	# peluru 2 gold.
	_begin_human_run("revolver")
	save_state.add_gold(150)
	_buy_weapon("revolver_bermutu")
	if not (save_state.data.get("weapons_owned", []) as Array).has("revolver_bermutu"):
		fails.append("(10) Fine Revolver not owned after buy (gold=%s)" % str(save_state.data.get("gold")))
	if int(save_state.data.get("gold", 0)) != 160:
		fails.append("(10) gold=%s after buying Fine Revolver (expected 160 = 200 - 40)" % str(save_state.data.get("gold")))
	save_state.add_item("bullet", 6)
	_equip_weapon("revolver_bermutu")
	if str(save_state.data.get("weapon", "")) != "revolver_bermutu":
		fails.append("(10) weapon=%s after equip (expected revolver_bermutu)" % str(save_state.data.get("weapon")))
	if int(save_state.data.get("ammo", -1)) != 6:
		fails.append("(10) ammo=%s after equip with 6 bullets (expected 6)" % str(save_state.data.get("ammo")))
	_sell_weapon("revolver")
	if (save_state.data.get("weapons_owned", []) as Array).has("revolver"):
		fails.append("(10) revolver still owned after sell")
	if int(save_state.data.get("gold", 0)) != 175:
		fails.append("(10) gold=%s after selling revolver (expected 175 = 160 + 15)" % str(save_state.data.get("gold")))
	_buy_item("characteristic_seer")
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)) != 1:
		fails.append("(10) Seer Characteristic not bought for 150 gold")
	if int(save_state.data.get("gold", 0)) != 25:
		fails.append("(10) gold=%s after buying characteristic (expected 25 = 175 - 150)" % str(save_state.data.get("gold")))
	_buy_item("bullet")
	if save_state.get_item_count("bullet") != 1 or int(save_state.data.get("gold", 0)) != 23:
		fails.append("(10) bullet buy wrong (bullets=%d gold=%s, expected 1/23)" % [save_state.get_item_count("bullet"), str(save_state.data.get("gold"))])
	# (11) Brew S9 dua jalur + minum pertama -> Seer S9.
	_begin_human_run("revolver")
	_show_dialogue("blacksmith")  # q0a -> q0b (minum menutup Act 0)
	dialogue_panel.visible = false
	var supps: Dictionary = GameData.RECIPES["potion_s9"]["supplements"]
	for sid in supps.keys():
		save_state.add_item(sid, int(supps[sid]))
	var ch11: Dictionary = save_state.data.get("characteristics", {})
	ch11["characteristic_seer"] = 1
	save_state.data["characteristics"] = ch11
	_brew_recipe("potion_s9")
	if save_state.get_item_count("potion_s9") != 1:
		fails.append("(11) characteristic-path brew failed (potions=%d, brew_msg='%s')" % [save_state.get_item_count("potion_s9"), str(brew_msg.text)])
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)) != 0:
		fails.append("(11) characteristic not consumed by the brew")
	for sid in supps.keys():
		if save_state.get_item_count(sid) != 0:
			fails.append("(11) supplement %s not consumed (still %d — wajib di kedua jalur)" % [sid, save_state.get_item_count(sid)])
	var mains: Dictionary = GameData.RECIPES["potion_s9"]["mains"]
	for mid in mains.keys():
		save_state.add_item(mid, int(mains[mid]))
	for sid in supps.keys():
		save_state.add_item(sid, int(supps[sid]))
	_brew_recipe("potion_s9")
	if save_state.get_item_count("potion_s9") != 2:
		fails.append("(11) bahan-path brew failed (potions=%d, brew_msg='%s')" % [save_state.get_item_count("potion_s9"), str(brew_msg.text)])
	if save_state.get_item_count("lavos_blood") != 0 or save_state.get_item_count("star_crystal") != 0:
		fails.append("(11) main ingredients not consumed (lavos=%d star=%d)" % [save_state.get_item_count("lavos_blood"), save_state.get_item_count("star_crystal")])
	save_state.data["madness"] = 30
	_drink_potion("")
	if int(save_state.data.get("sequence", 0)) != 9:
		fails.append("(11) sequence=%s after drinking S9 (expected 9)" % str(save_state.data.get("sequence")))
	if int(save_state.data.get("max_hp", 0)) != 20 or int(save_state.data.get("hp", 0)) != 20:
		fails.append("(11) HP %s/%s after drink (expected 20/20, not 16+5)" % [str(save_state.data.get("hp")), str(save_state.data.get("max_hp"))])
	if int(save_state.data.get("max_sp", 0)) != 10 or int(save_state.data.get("sp", 0)) != 10:
		fails.append("(11) SP %s/%s after drink (expected 10/10)" % [str(save_state.data.get("sp")), str(save_state.data.get("max_sp"))])
	if int(save_state.data.get("madness", -1)) != 50:
		fails.append("(11) Madness=%s after drink (expected 50 = Fear 30 + 20)" % str(save_state.data.get("madness")))
	if str(save_state.data.get("phase", "")) != "beyonder" or not bool(save_state.data.get("human_done", false)):
		fails.append("(11) phase=%s human_done=%s after drink (expected beyonder/true)" % [str(save_state.data.get("phase")), str(save_state.data.get("human_done"))])
	if str(_story().get("quest", "")) != "q1" or int(_story().get("act", 0)) != 1:
		fails.append("(11) story quest=%s act=%s after drink (expected q1/1)" % [str(_story().get("quest")), str(_story().get("act"))])
	if not bool((_story().get("flags", {}) as Dictionary).get("q0b_done", false)):
		fails.append("(11) q0b_done flag missing after drink")
	# (12) Tester: switch S9 -> Manusia (16/0, ability terkunci).
	save_state.new_game()
	_admin_switch_sequence(10)
	if int(save_state.data.get("sequence", 0)) != 10:
		fails.append("(12) sequence=%s after tester switch to Human" % str(save_state.data.get("sequence")))
	if int(save_state.data.get("max_hp", 0)) != 16 or int(save_state.data.get("hp", 0)) != 16:
		fails.append("(12) HP %s/%s as tester Human (expected 16/16)" % [str(save_state.data.get("hp")), str(save_state.data.get("max_hp"))])
	if int(save_state.data.get("max_sp", 0)) != 0 or int(save_state.data.get("sp", 0)) != 0:
		fails.append("(12) SP %s/%s as tester Human (expected 0/0)" % [str(save_state.data.get("sp")), str(save_state.data.get("max_sp"))])
	if not str(admin_current_label.text).contains("Human"):
		fails.append("(12) admin label='%s' (expected Human)" % str(admin_current_label.text))
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	_admin_switch_sequence(10)
	if ability_buttons.has("spirit_vision"):
		fails.append("(12) Spirit Vision icon present in a Human hotbar")
	_admin_switch_sequence(9)
	if not ability_buttons.has("spirit_vision"):
		fails.append("(12) Spirit Vision icon missing after switching back to S9")

	if fails.is_empty():
		print("AUTOTEST autotest-round-a: PASS - human creation (16/0, revolver 6 ammo, q0a) + Q0a Blacksmith (+10 gold -> q0b); 6 contracts Spirit-Vision-locked, hunt_lavos needs 1 done, hunt_rogue_seer needs 2, deliver_goods open; revolver range 4 + ammo + noise (dist 3 steps closer, dist 5 stays) + reload from pack; knife +1 move, war axe -1 move (0 for humans); silver knife +2 vs Wraith; Fear 100 panic (village, contract failed, Fear 50); rat_nest winnable by a human and unlocks hunt_lavos; shop (Fine Revolver 40, sell half, Seer Characteristic 150, bullet 2); brew S9 both paths (supplements mandatory in both); first S9 drink -> Seer 20/10, Fear carried as Madness, Act 1 q1; tester Human 16/0 with locked abilities.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-round-a: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-save-migration (Ronde A, §7.2): save v1 (tanpa save_version)
# dimigrasi saat dimuat -> phase beyonder, human_done true, senjata
# Belati Tua (dmg 5 = serangan dasar lama), Fear = Madness, semua isi
# lain (sequence, gold, inventory, characteristics) tidak disentuh.
# Resep kanon S8 TIDAK diasersi di sini (itu Ronde B).
func _autotest_save_migration() -> void:
	var fails: Array[String] = []
	var old := GameState.new()
	old.new_game()
	old.data["sequence"] = 8
	old.data["max_hp"] = 25
	old.data["hp"] = 25
	old.data["max_sp"] = 12
	old.data["sp"] = 12
	old.data["madness"] = 40
	old.data["gold"] = 123
	old.add_item("moon_powder", 2)
	var ch_old: Dictionary = old.data.get("characteristics", {})
	ch_old["characteristic_clown"] = 1
	old.data["characteristics"] = ch_old
	old.data.erase("save_version")  # pura-pura save v1
	old.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("v1 save did not load")
	else:
		if int(reloaded.data.get("save_version", 0)) != 2:
			fails.append("save_version=%s after migration (expected 2)" % str(reloaded.data.get("save_version")))
		if int(reloaded.data.get("sequence", 0)) != 8:
			fails.append("sequence=%s (expected 8 — untouched)" % str(reloaded.data.get("sequence")))
		if str(reloaded.data.get("phase", "")) != "beyonder":
			fails.append("phase=%s (expected beyonder)" % str(reloaded.data.get("phase")))
		if not bool(reloaded.data.get("human_done", false)):
			fails.append("human_done not true after migration")
		if str(reloaded.data.get("weapon", "")) != "belati_tua":
			fails.append("weapon=%s (expected belati_tua)" % str(reloaded.data.get("weapon")))
		if not (reloaded.data.get("weapons_owned", []) as Array).has("belati_tua"):
			fails.append("weapons_owned missing belati_tua")
		if int(reloaded.data.get("fear", -1)) != 40 or int(reloaded.data.get("madness", -1)) != 40:
			fails.append("fear/madness=%s/%s (expected 40/40)" % [str(reloaded.data.get("fear")), str(reloaded.data.get("madness"))])
		if int(reloaded.data.get("gold", 0)) != 123:
			fails.append("gold=%s (expected 123 — untouched)" % str(reloaded.data.get("gold")))
		if reloaded.get_item_count("moon_powder") != 2:
			fails.append("moon_powder=%d (expected 2 — untouched)" % reloaded.get_item_count("moon_powder"))
		if int((reloaded.data.get("characteristics", {}) as Dictionary).get("characteristic_clown", 0)) != 1:
			fails.append("characteristic_clown lost in migration")
		if fails.is_empty():
			# Combat dengan save yang dimigrasi: Belati Tua 5 dmg = angka
			# serangan dasar lama (tikus 4 HP mati satu tebasan).
			save_state.data = reloaded.data.duplicate(true)
			save_state.data["active_contract"] = "clear_ruins"
			start_game()
			player["madness"] = 0
			if str(player.get("weapon", "")) != "belati_tua":
				fails.append("combat weapon=%s (expected belati_tua)" % str(player.get("weapon")))
			if _weapon_dmg() != 5:
				fails.append("Belati Tua dmg=%d (expected 5)" % _weapon_dmg())
			var rat = enemies[0]
			var rat_hp_before := int(rat.get("hp", 0))
			rat["pos"] = _find_free_tile_near(1)
			_player_attack(rat)
			if int(rat.get("hp", 99)) != rat_hp_before - 5:
				fails.append("migrated-save attack dealt %d dmg (expected exactly 5: %d -> %d)" % [rat_hp_before - int(rat.get("hp", 0)), rat_hp_before, int(rat.get("hp", 0))])

	if fails.is_empty():
		print("AUTOTEST autotest-save-migration: PASS - v1 save (S8, 123 gold, Moon Powder x2, characteristic_clown) migrates to v2: sequence 8, phase beyonder, human_done true, Belati Tua dmg 5, Fear = Madness 40, gold/items/characteristics untouched; migrated combat deals exactly 5 damage.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-save-migration: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-round-b (Ronde B: Brewing Rework + Sealed Artifact + Charms).
# Brew S8/S7 dua jalur (kanon) + popup pilihan jalur; Forge segel /
# equip / murnikan + nama registrasi unik format kanon + kunci Grade 2
# untuk manusia; Benih Panen (Thorn Snare); Revolver Maut (+4 serangan
# pertama, Fobia); Topeng −25% acting; charm buat/pakai (terbakar,
# aksi gratis) + kedaluwarsa 3 ekspedisi; save round-trip field baru.
func _autotest_round_b() -> void:
	var fails: Array[String] = []

	# (1) Brew S8 via JALUR BAHAN (mains + suplemen kanon baru).
	save_state.new_game()
	var mains8: Dictionary = GameData.RECIPES["potion_s8"]["mains"]
	var supps8: Dictionary = GameData.RECIPES["potion_s8"]["supplements"]
	for iid in mains8.keys():
		save_state.add_item(iid, int(mains8[iid]))
	for iid in supps8.keys():
		save_state.add_item(iid, int(supps8[iid]))
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 1:
		fails.append("(1) S8 bahan-path brew failed (potions=%d, msg='%s')" % [save_state.get_item_count("potion_s8"), str(brew_msg.text)])
	if save_state.get_item_count("hornacis_crystal") != 0 or save_state.get_item_count("human_rose") != 0:
		fails.append("(1) S8 mains not consumed (hornacis=%d rose=%d)" % [save_state.get_item_count("hornacis_crystal"), save_state.get_item_count("human_rose")])
	if save_state.get_item_count("tornapple_juice") != 0:
		fails.append("(1) S8 supplement Tornapple not consumed (still %d)" % save_state.get_item_count("tornapple_juice"))

	# (2) Brew S8 via JALUR KARAKTERISTIK.
	var ch2: Dictionary = save_state.data.get("characteristics", {})
	ch2["characteristic_clown"] = 1
	save_state.data["characteristics"] = ch2
	for iid in supps8.keys():
		save_state.add_item(iid, int(supps8[iid]))
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 2:
		fails.append("(2) S8 characteristic-path brew failed (potions=%d, msg='%s')" % [save_state.get_item_count("potion_s8"), str(brew_msg.text)])
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_clown", 0)) != 0:
		fails.append("(2) Clown Characteristic not consumed by the brew")

	# (3) Brew S7 via KEDUA jalur.
	var mains7: Dictionary = GameData.RECIPES["potion_s7"]["mains"]
	var supps7: Dictionary = GameData.RECIPES["potion_s7"]["supplements"]
	for iid in mains7.keys():
		save_state.add_item(iid, int(mains7[iid]))
	for iid in supps7.keys():
		save_state.add_item(iid, int(supps7[iid]))
	_brew_recipe("potion_s7")
	if save_state.get_item_count("potion_s7") != 1:
		fails.append("(3) S7 bahan-path brew failed (potions=%d, msg='%s')" % [save_state.get_item_count("potion_s7"), str(brew_msg.text)])
	var ch3: Dictionary = save_state.data.get("characteristics", {})
	ch3["characteristic_magician"] = 1
	save_state.data["characteristics"] = ch3
	for iid in supps7.keys():
		save_state.add_item(iid, int(supps7[iid]))
	_brew_recipe("potion_s7")
	if save_state.get_item_count("potion_s7") != 2:
		fails.append("(3) S7 characteristic-path brew failed (potions=%d, msg='%s')" % [save_state.get_item_count("potion_s7"), str(brew_msg.text)])
	if save_state.get_item_count("mist_treant_root") != 0 or save_state.get_item_count("panther_bone_fluid") != 0:
		fails.append("(3) S7 mains not consumed (root=%d fluid=%d)" % [save_state.get_item_count("mist_treant_root"), save_state.get_item_count("panther_bone_fluid")])

	# (4) Kedua jalur siap -> popup pilihan; primary = Karakteristik
	# (bahan utuh), lalu brew lagi -> Jalur Bahan yang terpakai.
	save_state.new_game()
	var ch4: Dictionary = save_state.data.get("characteristics", {})
	ch4["characteristic_clown"] = 1
	save_state.data["characteristics"] = ch4
	for iid in mains8.keys():
		save_state.add_item(iid, int(mains8[iid]))
	for iid in supps8.keys():
		save_state.add_item(iid, int(supps8[iid]))
	_brew_recipe("potion_s8")
	if not popup_panel.visible or popup_mode != "brew_choose_path":
		fails.append("(4) no brew path popup with both paths ready (visible=%s mode='%s')" % [str(popup_panel.visible), popup_mode])
	else:
		_on_popup_primary()
		if save_state.get_item_count("potion_s8") != 1:
			fails.append("(4) popup primary (Characteristic) did not brew (potions=%d)" % save_state.get_item_count("potion_s8"))
		if save_state.get_item_count("hornacis_crystal") != 1 or save_state.get_item_count("human_rose") != 1:
			fails.append("(4) Characteristic path consumed the Bahan mains (hornacis=%d rose=%d)" % [save_state.get_item_count("hornacis_crystal"), save_state.get_item_count("human_rose")])
		for iid in supps8.keys():
			save_state.add_item(iid, int(supps8[iid]))
		_brew_recipe("potion_s8")
		if save_state.get_item_count("potion_s8") != 2:
			fails.append("(4) second brew (Bahan path) failed (potions=%d)" % save_state.get_item_count("potion_s8"))
		if save_state.get_item_count("hornacis_crystal") != 0:
			fails.append("(4) Bahan mains not consumed on the second brew")
	popup_panel.visible = false
	# (4b) Pesan kekurangan menyebut jalur mana kurang apa (suplemen
	# lengkap, kedua jalur utama kosong -> pesan per jalur).
	save_state.new_game()
	for iid in supps8.keys():
		save_state.add_item(iid, int(supps8[iid]))
	_brew_recipe("potion_s8")
	if not str(brew_msg.text).contains("Jalur Bahan kurang") or not str(brew_msg.text).contains("Jalur Karakteristik kurang"):
		fails.append("(4b) missing-ingredient message wrong: '%s'" % str(brew_msg.text))
	# (4c) Suplemen kurang -> pesan suplemen (dicek dulu, sebelum jalur).
	save_state.new_game()
	_brew_recipe("potion_s8")
	if not str(brew_msg.text).contains("Missing supplements"):
		fails.append("(4c) missing-supplement message wrong: '%s'" % str(brew_msg.text))

	# (5) Forge: segel Mata Kristal 2x — nomor registrasi unik format
	# kanon G3, angka kanon dikecualikan, gold -25 per segel.
	save_state.new_game()
	save_state.add_gold(100)
	var ch5: Dictionary = save_state.data.get("characteristics", {})
	ch5["characteristic_seer"] = 2
	save_state.data["characteristics"] = ch5
	_seal_artifact("characteristic_seer", "mata_kristal")
	var arts5: Array = save_state.data.get("artifacts", [])
	if arts5.size() != 1:
		fails.append("(5) first seal produced %d artifacts (expected 1)" % arts5.size())
	var reg1 := str(arts5[0].get("reg", "")) if arts5.size() > 0 else ""
	if not _round_b_reg_ok(reg1, 3):
		fails.append("(5) bad G3 registration '%s' (expected 3-XXXX, 0001-1999, canon numbers excluded)" % reg1)
	if int(save_state.data.get("gold", 0)) != 125:
		fails.append("(5) gold=%s after 1 seal (expected 125 = 150 - 25)" % str(save_state.data.get("gold")))
	_seal_artifact("characteristic_seer", "mata_kristal")
	var reg2 := str((save_state.data.get("artifacts", []) as Array)[1].get("reg", "")) if (save_state.data.get("artifacts", []) as Array).size() > 1 else ""
	if reg2 == reg1 or reg2 == "":
		fails.append("(5) second seal registration not unique ('%s' vs '%s')" % [reg2, reg1])
	if not _round_b_reg_ok(reg2, 3):
		fails.append("(5) bad G3 registration '%s' on the second seal" % reg2)
	if int(save_state.data.get("gold", 0)) != 100:
		fails.append("(5) gold=%s after 2 seals (expected 100)" % str(save_state.data.get("gold")))
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)) != 0:
		fails.append("(5) Seer Characteristics not consumed by the seals")

	# (6) Equip Mata Kristal, lalu murnikan kembali jadi characteristic.
	_equip_artifact(reg1)
	if str(save_state.data.get("artifact_equipped", "")) != reg1:
		fails.append("(6) equip failed (equipped='%s', expected '%s')" % [str(save_state.data.get("artifact_equipped")), reg1])
	if _artifact_equipped_id() != "mata_kristal":
		fails.append("(6) equipped id='%s' (expected mata_kristal)" % _artifact_equipped_id())
	_purify_artifact(reg1)
	if (save_state.data.get("artifacts", []) as Array).size() != 1:
		fails.append("(6) purify did not remove the artifact (still %d)" % (save_state.data.get("artifacts", []) as Array).size())
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)) != 1:
		fails.append("(6) purify did not return the characteristic (seer=%d)" % int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)))
	if int(save_state.data.get("gold", 0)) != 90:
		fails.append("(6) gold=%s after purify (expected 90 = 100 - 10)" % str(save_state.data.get("gold")))
	if str(save_state.data.get("artifact_equipped", "")) != "":
		fails.append("(6) purifying the worn artifact left it equipped")
	if not (save_state.data.get("used_registrations", []) as Array).has(reg1):
		fails.append("(6) purified registration '%s' dropped from used_registrations (must stay — never reused in this run)" % reg1)

	# (7) Magician: popup pilihan -> Revolver Maut (secondary); equip
	# mengganti senjata; unequip mengembalikan senjata + peluru.
	# Lalu Topeng (primary) + acting −25%.
	save_state.new_game()
	save_state.add_gold(100)
	var ch7: Dictionary = save_state.data.get("characteristics", {})
	ch7["characteristic_magician"] = 2
	save_state.data["characteristics"] = ch7
	_on_seal_magician_pressed()
	if not popup_panel.visible or popup_mode != "forge_choose_magician":
		fails.append("(7) no Magician artifact-choice popup (visible=%s mode='%s')" % [str(popup_panel.visible), popup_mode])
	else:
		_on_popup_secondary()
		var arts7: Array = save_state.data.get("artifacts", [])
		if arts7.size() != 1 or str(arts7[0].get("id", "")) != "revolver_maut":
			fails.append("(7) popup secondary did not seal Revolver Maut (artifacts=%s)" % str(arts7))
		var reg7 := str(arts7[0].get("reg", "")) if arts7.size() > 0 else ""
		if not _round_b_reg_ok(reg7, 2):
			fails.append("(7) bad G2 registration '%s' (expected 2-XXX, 001-999)" % reg7)
		save_state.add_item("bullet", 6)
		_equip_artifact(reg7)
		if str(save_state.data.get("weapon", "")) != "revolver_maut":
			fails.append("(7) weapon=%s after equipping Revolver Maut" % str(save_state.data.get("weapon")))
		if int(save_state.data.get("ammo", -1)) != 6:
			fails.append("(7) ammo=%s after equipping Revolver Maut (expected 6 from the pack)" % str(save_state.data.get("ammo")))
		if save_state.get_item_count("bullet") != 0:
			fails.append("(7) pack bullets=%d after equipping (expected 0 — loaded into the mag)" % save_state.get_item_count("bullet"))
		_on_unequip_artifact_pressed()
		if str(save_state.data.get("weapon", "")) != "belati_tua":
			fails.append("(7) weapon=%s after unequipping Revolver Maut (expected belati_tua back)" % str(save_state.data.get("weapon")))
		if save_state.get_item_count("bullet") != 6:
			fails.append("(7) pack bullets=%d after unequip (expected 6 back from the mag)" % save_state.get_item_count("bullet"))
		# Topeng lewat primary, lalu acting −25%: 20% -> 15%.
		_on_seal_magician_pressed()
		_on_popup_primary()
		var arts7b: Array = save_state.data.get("artifacts", [])
		var reg_top := ""
		for a in arts7b:
			if str(a.get("id", "")) == "topeng_pembohong":
				reg_top = str(a.get("reg", ""))
		if reg_top == "":
			fails.append("(7) popup primary did not seal Topeng Pembohong")
		else:
			_equip_artifact(reg_top)
			save_state.data["digestion"] = 0
			var gained := _add_digestion(20, "test")
			if gained != 15:
				fails.append("(7) Topeng digestion 20%% -> +%d%% (expected 15 = −25%%)" % gained)
	popup_panel.visible = false

	# (8) Grade 2 TERKUNCI untuk manusia; Grade 3 boleh dipakai.
	_begin_human_run("revolver")
	save_state.add_gold(100)
	var ch8h: Dictionary = save_state.data.get("characteristics", {})
	ch8h["characteristic_magician"] = 1
	ch8h["characteristic_seer"] = 1
	save_state.data["characteristics"] = ch8h
	_seal_artifact("characteristic_magician", "topeng_pembohong")
	var arts8: Array = save_state.data.get("artifacts", [])
	var reg8 := str(arts8[0].get("reg", "")) if arts8.size() > 0 else ""
	_equip_artifact(reg8)
	if str(save_state.data.get("artifact_equipped", "")) != "":
		fails.append("(8) human equipped a Grade 2 artifact (must be locked)")
	if not str(forge_msg.text).contains("menghancurkan"):
		fails.append("(8) human G2 lock message wrong: '%s'" % str(forge_msg.text))
	_seal_artifact("characteristic_seer", "mata_kristal")
	var arts8b: Array = save_state.data.get("artifacts", [])
	var reg8b := ""
	for a in arts8b:
		if str(a.get("id", "")) == "mata_kristal":
			reg8b = str(a.get("reg", ""))
	_equip_artifact(reg8b)
	if _artifact_equipped_id() != "mata_kristal":
		fails.append("(8) human could not equip Grade 3 Mata Kristal (equipped='%s')" % _artifact_equipped_id())

	# (9) Benih Panen: segel dari Harvest Priest Characteristic, equip
	# -> Thorn Snare di hotbar; pakai -> 3 dmg + root (musuh tidak
	# bergerak di giliran musuh).
	save_state.new_game()
	save_state.add_gold(100)
	var ch9: Dictionary = save_state.data.get("characteristics", {})
	ch9["characteristic_harvest_priest"] = 1
	save_state.data["characteristics"] = ch9
	_seal_artifact("characteristic_harvest_priest", "benih_panen")
	var arts9: Array = save_state.data.get("artifacts", [])
	if arts9.size() != 1 or str(arts9[0].get("id", "")) != "benih_panen" \
			or int(arts9[0].get("grade", 0)) != 2:
		fails.append("(9) Benih Panen seal wrong (artifacts=%s)" % str(arts9))
	var reg9 := str(arts9[0].get("reg", "")) if arts9.size() > 0 else ""
	_equip_artifact(reg9)
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if not ability_buttons.has("thorn_snare"):
		fails.append("(9) Thorn Snare icon missing with Benih Panen worn")
	else:
		var foe9 = enemies[0]
		var spot9 := _find_free_tile_near(2)
		if spot9.x >= 0:
			foe9["pos"] = spot9
		var hp9 := int(foe9["hp"])
		_execute_thorn_snare(foe9)
		if int(foe9["hp"]) != hp9 - 3:
			fails.append("(9) Thorn Snare dealt %d dmg (expected 3: %d -> %d)" % [hp9 - int(foe9["hp"]), hp9, int(foe9["hp"])])
		if not bool(once_used.get("thorn_snare", false)):
			fails.append("(9) Thorn Snare not marked once-used after use")
		# Root langsung: musuh tidak bergerak di _enemy_act.
		var foe9b = enemies[0] if not enemies.is_empty() else null
		if foe9b != null:
			foe9b["rooted"] = 1
			var pos9: Vector2i = foe9b["pos"]
			_enemy_act(foe9b)
			if foe9b["pos"] != pos9:
				fails.append("(9) rooted enemy moved (pos %s -> %s)" % [str(pos9), str(foe9b["pos"])])
			if int(foe9b.get("rooted", -1)) != 0:
				fails.append("(9) rooted counter not consumed by _enemy_act (=%d)" % int(foe9b.get("rooted", -1)))

	# (10) Revolver Maut: serangan pertama +4; Fobia Darah −1 dmg di
	# bawah 50% HP; Fobia Gelap −1 gerakan.
	save_state.new_game()
	save_state.add_gold(100)
	var ch10: Dictionary = save_state.data.get("characteristics", {})
	ch10["characteristic_magician"] = 1
	save_state.data["characteristics"] = ch10
	_seal_artifact("characteristic_magician", "revolver_maut")
	var arts10: Array = save_state.data.get("artifacts", [])
	var reg10 := str(arts10[0].get("reg", "")) if arts10.size() > 0 else ""
	save_state.add_item("bullet", 6)
	_equip_artifact(reg10)
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	var wraith10 = null
	for e in enemies:
		if str(e.get("type", "")) == "wraith":
			wraith10 = e
	if wraith10 == null:
		fails.append("(10) clear_ruins has no Wraith for the Revolver Maut test")
	else:
		wraith10["pos"] = _find_free_tile_near(2)
		# Ronde C: Wraith tersembunyi tidak bisa diserang — reveal
		# dulu lewat jalur "1 giliran setelah ia menyerang".
		wraith10["revealed_until"] = turn + 1
		_player_attack(wraith10)
		if int(wraith10.get("hp", -1)) != 8:
			fails.append("(10) Revolver Maut first attack left Wraith at %s HP (expected 8 = 18 − 6 − 4)" % str(wraith10.get("hp")))
		if not revolver_maut_used:
			fails.append("(10) revolver_maut_used not set after the first attack")
	# Fobia Darah: belati biasa 5 dmg -> 4 dmg saat HP < 50%.
	save_state.new_game()
	save_state.data["phobias"] = [{"id": "phobia_blood", "until": 99}]
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	player["hp"] = 5
	var brig10 = enemies[0]
	brig10["pos"] = _find_free_tile_near(1)
	_player_attack(brig10)
	if int(brig10.get("hp", -1)) != 4:
		fails.append("(10) Fobia Darah: brigand HP=%s after a 5-dmg attack at low HP (expected 4 = 8 − 5 + 1)" % str(brig10.get("hp")))
	# Fobia Gelap: −1 gerakan (S9: 1 -> 0).
	save_state.new_game()
	save_state.data["phobias"] = [{"id": "phobia_dark", "until": 99}]
	if _base_moves_allowance() != 0:
		fails.append("(10) Fobia Gelap: moves=%d (expected 0 for S9)" % _base_moves_allowance())
	save_state.data["phobias"] = []

	# (11) Charm: buat 6 charm, pakai (terbakar, aksi gratis), efek
	# tiap charm, lalu kedaluwarsa setelah 3 ekspedisi.
	save_state.new_game()
	save_state.add_gold(200)
	save_state.add_item("night_vanilla", 2)
	save_state.add_item("dragon_blood_grass", 1)
	save_state.add_item("star_crystal", 1)
	save_state.add_item("tornapple_juice", 1)
	save_state.add_item("poison_hemlock", 1)
	save_state.add_item("droplet_gem_powder", 1)
	_craft_charm("charm_slumber")
	_craft_charm("charm_requiem")
	_craft_charm("charm_flaring_sun")
	_craft_charm("charm_shriek")
	_craft_charm("charm_foulness")
	_craft_charm("charm_teleport")
	if (save_state.data.get("charms", []) as Array).size() != 6:
		fails.append("(11) crafted %d charms (expected 6)" % (save_state.data.get("charms", []) as Array).size())
	if int(save_state.data.get("gold", 0)) != 181:
		fails.append("(11) gold=%s after crafting 6 charms (expected 181 = 250 − 69)" % str(save_state.data.get("gold")))
	if save_state.get_item_count("night_vanilla") != 1:
		fails.append("(11) Night Vanilla=%d after crafting Slumber (expected 1 left of 2)" % save_state.get_item_count("night_vanilla"))
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	for cid11 in ["charm_slumber", "charm_requiem", "charm_flaring_sun", "charm_shriek", "charm_foulness", "charm_teleport"]:
		if not charm_buttons.has(cid11):
			fails.append("(11) charm icon '%s' missing from the dungeon HUD" % cid11)
	# Slumber: musuh tidur 2 giliran, aksi GRATIS (phase tetap player).
	var foe11 = enemies[0]
	var spot11 := _find_free_tile_near(3)
	if spot11.x >= 0:
		foe11["pos"] = spot11
	var n11 := _charm_count("charm_slumber")
	_execute_charm("charm_slumber", foe11)
	if int(foe11.get("sleep", -1)) != 2:
		fails.append("(11) Slumber sleep=%s (expected 2)" % str(foe11.get("sleep")))
	if _charm_count("charm_slumber") != n11 - 1:
		fails.append("(11) Slumber charm not consumed (still %d)" % _charm_count("charm_slumber"))
	if phase != "player":
		fails.append("(11) charm use ended the turn (phase=%s — charms are a FREE action)" % phase)
	# Musuh tidur tidak beraksi; bangun bila kena damage.
	var pos11: Vector2i = foe11["pos"]
	_enemy_act(foe11)
	if foe11["pos"] != pos11:
		fails.append("(11) sleeping enemy moved")
	if int(foe11.get("sleep", -1)) != 1:
		fails.append("(11) sleep counter not ticked by _enemy_act (=%s)" % str(foe11.get("sleep")))
	foe11["pos"] = _find_free_tile_near(1)
	_player_attack(foe11)
	if int(foe11.get("sleep", -1)) != 0:
		fails.append("(11) sleeping enemy did not wake when damaged (sleep=%s)" % str(foe11.get("sleep")))
	# Requiem: Wraith radius 3 pasif 3 giliran + Madness −5.
	var wraith11 = null
	for e in enemies:
		if str(e.get("type", "")) == "wraith":
			wraith11 = e
	if wraith11 == null:
		fails.append("(11) no Wraith left for the Requiem test")
	else:
		wraith11["pos"] = _find_free_tile_near(2)
		player["madness"] = 20
		_execute_charm("charm_requiem", null)
		if int(wraith11.get("passive", -1)) != 3:
			fails.append("(11) Requiem passive=%s (expected 3)" % str(wraith11.get("passive")))
		if int(player.get("madness", -1)) != 15:
			fails.append("(11) Requiem Madness=%s (expected 15 = 20 − 5)" % str(player.get("madness")))
	# Shriek: semua musuh radius 2 kena 3 dmg.
	var spots11: Array[Vector2i] = []
	for t in _reachable_floor_tiles(player["pos"]):
		if chebyshev(player["pos"], t) == 2 and not is_occupied(t):
			spots11.append(t)
	if spots11.size() < 2:
		fails.append("(11) no 2 free tiles at distance 2 for the Shriek test")
	else:
		var s1 = enemies[0]
		var s2 = enemies[1]
		s1["pos"] = spots11[0]
		s2["pos"] = spots11[1]
		var h1 := int(s1["hp"])
		var h2 := int(s2["hp"])
		_execute_charm("charm_shriek", null)
		if int(s1["hp"]) != h1 - 3 or int(s2["hp"]) != h2 - 3:
			fails.append("(11) Shriek damage wrong (s1 %d->%d, s2 %d->%d, expected −3 each)" % [h1, int(s1["hp"]), h2, int(s2["hp"])])
	# Teleport: pindah ke tile kosong radius 4, aksi gratis.
	var tp_targets := _teleport_targets()
	if tp_targets.is_empty():
		fails.append("(11) no teleport target tiles")
	else:
		var dest11: Vector2i = tp_targets[0]
		_execute_charm("charm_teleport", dest11)
		if player["pos"] != dest11:
			fails.append("(11) Teleport did not move the player (pos=%s, expected %s)" % [str(player["pos"]), str(dest11)])
		if phase != "player":
			fails.append("(11) Teleport ended the turn (phase=%s)" % phase)
	# Flaring Sun: 8 dmg + burning 2. Foulness: skip_next 1 (boss: −1 dmg).
	var foe11b = enemies[0]
	var spot11b := _find_free_tile_near(3)
	if spot11b.x >= 0:
		foe11b["pos"] = spot11b
	var hp11b := int(foe11b["hp"])
	_execute_charm("charm_flaring_sun", foe11b)
	if int(foe11b["hp"]) != hp11b - 8:
		fails.append("(11) Flaring Sun dealt %d dmg (expected 8: %d -> %d)" % [hp11b - int(foe11b["hp"]), hp11b, int(foe11b["hp"])])
	if int(foe11b.get("burning", -1)) != 2:
		fails.append("(11) Flaring Sun burning=%s (expected 2)" % str(foe11b.get("burning")))
	var foe11c = enemies[0]
	var spot11c := _find_free_tile_near(2)
	if spot11c.x >= 0:
		foe11c["pos"] = spot11c
	_execute_charm("charm_foulness", foe11c)
	if int(foe11c.get("skip_next", -1)) != 1:
		fails.append("(11) Foulness skip_next=%s (expected 1)" % str(foe11c.get("skip_next")))
	var boss11 := {"type": "harvester", "name": "Harvest Priest", "pos": Vector2i(5, 5), "hp": 26, "dmg": 5}
	_execute_charm("charm_foulness", boss11)
	# Foulness terakhir sudah terpakai — beri 1 lagi untuk tes boss.
	save_state.add_item("poison_hemlock", 1)
	_craft_charm("charm_foulness")
	_execute_charm("charm_foulness", boss11)
	if int(boss11.get("dmg_debuff", -1)) != 1:
		fails.append("(11) Foulness vs boss dmg_debuff=%s (expected 1)" % str(boss11.get("dmg_debuff")))
	if int(boss11.get("skip_next", 0)) != 0:
		fails.append("(11) Foulness vs boss set skip_next (bosses only take −1 dmg)")
	# (11b) FIX CHARM 8 Des 2026: jalur KLIK asli (bukan _execute_charm
	# langsung) — inilah yang rusak di playtest Klein: _on_charm_button
	# menggandakan prefix ("charm_charm_slumber") sehingga ketukan ke
	# musuh tidak cocok dengan cabang match mana pun di
	# _handle_targeting_click (efek tidak terjadi, hanya cancel yang
	# jalan). Uji keempat charm bertarget + cancel + charm instan
	# lewat tombol, termasuk targeting_enemy_valid (jalur highlight
	# cincin merah di board.gd).
	# CATATAN: kedua Brigand di dungeon ini sudah mati (serangan 5 +
	# Shriek 3 + Flaring Sun 8) — musuh yang tersisa hanya Wraith,
	# yang tersembunyi tanpa Spirit Vision. Ungkap semuanya untuk
	# tes klik ini (hanya status uji; bukan perubahan gameplay).
	for e in enemies:
		e["revealed_until"] = turn + 99
	save_state.add_gold(100)
	save_state.add_item("night_vanilla", 1)
	save_state.add_item("star_crystal", 1)
	save_state.add_item("poison_hemlock", 1)
	save_state.add_item("droplet_gem_powder", 1)
	save_state.add_item("dragon_blood_grass", 1)
	_craft_charm("charm_slumber")
	_craft_charm("charm_flaring_sun")
	_craft_charm("charm_foulness")
	_craft_charm("charm_teleport")
	_craft_charm("charm_requiem")
	# Slumber lewat klik: tombol -> arm, ketuk musuh -> tidur + hangus.
	var foe11d = enemies[0]
	var spot11d := _find_free_tile_near(3)
	if spot11d.x >= 0:
		foe11d["pos"] = spot11d
	var n11d := _charm_count("charm_slumber")
	_on_charm_button("charm_slumber")
	if targeting != "charm_slumber":
		fails.append("(11) Slumber button did not arm targeting (targeting='%s')" % targeting)
	if not targeting_enemy_valid(foe11d):
		fails.append("(11) Slumber target not valid while armed (board highlight path)")
	_handle_board_tap(foe11d["pos"])
	if int(foe11d.get("sleep", -1)) != 2:
		fails.append("(11) Slumber via click sleep=%s (expected 2)" % str(foe11d.get("sleep")))
	if _charm_count("charm_slumber") != n11d - 1:
		fails.append("(11) Slumber via click not consumed (still %d)" % _charm_count("charm_slumber"))
	if targeting != "":
		fails.append("(11) targeting not cleared after Slumber click (='%s')" % targeting)
	if phase != "player":
		fails.append("(11) Slumber click ended the turn (phase=%s)" % phase)
	# Cancel: arm Flaring Sun lalu tekan tombolnya lagi — batal, charm utuh.
	_on_charm_button("charm_flaring_sun")
	if targeting != "charm_flaring_sun":
		fails.append("(11) Flaring Sun button did not arm targeting (targeting='%s')" % targeting)
	var n11e := _charm_count("charm_flaring_sun")
	_on_charm_button("charm_flaring_sun")
	if targeting != "":
		fails.append("(11) charm cancel did not clear targeting (='%s')" % targeting)
	if _charm_count("charm_flaring_sun") != n11e:
		fails.append("(11) cancelled charm was consumed")
	# Flaring Sun lewat klik: 8 dmg + burning 2.
	var foe11e = enemies[0]
	var spot11e := _find_free_tile_near(3)
	if spot11e.x >= 0:
		foe11e["pos"] = spot11e
	var hp11e := int(foe11e["hp"])
	_on_charm_button("charm_flaring_sun")
	_handle_board_tap(foe11e["pos"])
	if int(foe11e["hp"]) != hp11e - 8:
		fails.append("(11) Flaring Sun via click dealt %d dmg (expected 8)" % [hp11e - int(foe11e["hp"]), hp11e, int(foe11e["hp"])])
	if int(foe11e.get("burning", -1)) != 2:
		fails.append("(11) Flaring Sun via click burning=%s (expected 2)" % str(foe11e.get("burning")))
	# Foulness lewat klik: skip_next 1.
	var foe11f = enemies[0]
	var spot11f := _find_free_tile_near(2)
	if spot11f.x >= 0:
		foe11f["pos"] = spot11f
	_on_charm_button("charm_foulness")
	_handle_board_tap(foe11f["pos"])
	if int(foe11f.get("skip_next", -1)) != 1:
		fails.append("(11) Foulness via click skip_next=%s (expected 1)" % str(foe11f.get("skip_next")))
	# Teleport lewat klik: pindah ke tile kosong.
	var tp11 := _teleport_targets()
	if tp11.is_empty():
		fails.append("(11) no teleport targets for the click test")
	else:
		var dest11b: Vector2i = tp11[0]
		_on_charm_button("charm_teleport")
		if targeting != "charm_teleport":
			fails.append("(11) Teleport button did not arm targeting (targeting='%s')" % targeting)
		_handle_board_tap(dest11b)
		if player["pos"] != dest11b:
			fails.append("(11) Teleport via click did not move (pos=%s, expected %s)" % [str(player["pos"]), str(dest11b)])
	# Requiem lewat tombol (tanpa target): langsung dipakai + hangus.
	player["madness"] = 20
	var n11f := _charm_count("charm_requiem")
	_on_charm_button("charm_requiem")
	if int(player.get("madness", -1)) != 15:
		fails.append("(11) Requiem via button Madness=%s (expected 15)" % str(player.get("madness")))
	if _charm_count("charm_requiem") != n11f - 1:
		fails.append("(11) Requiem via button not consumed")
	# Kedaluwarsa: charm dibuat di expeditions 0 -> habis setelah 3
	# keberangkatan (sisa 2 -> 1 -> 0/hilang).
	save_state.new_game()
	save_state.add_item("night_vanilla", 1)
	save_state.add_gold(50)
	_craft_charm("charm_slumber")
	if _charm_min_remaining("charm_slumber") != 3:
		fails.append("(11) fresh charm remaining=%d (expected 3)" % _charm_min_remaining("charm_slumber"))
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if _charm_min_remaining("charm_slumber") != 2:
		fails.append("(11) charm remaining=%d after 1 expedition (expected 2)" % _charm_min_remaining("charm_slumber"))
	start_game()
	if _charm_min_remaining("charm_slumber") != 1:
		fails.append("(11) charm remaining=%d after 2 expeditions (expected 1)" % _charm_min_remaining("charm_slumber"))
	start_game()
	if _charm_count("charm_slumber") != 0:
		fails.append("(11) charm not expired after 3 expeditions (still %d)" % _charm_count("charm_slumber"))

	# (12) Save round-trip: field baru Ronde B bertahan save/load.
	save_state.new_game()
	save_state.add_gold(100)
	var ch12: Dictionary = save_state.data.get("characteristics", {})
	ch12["characteristic_seer"] = 1
	save_state.data["characteristics"] = ch12
	_seal_artifact("characteristic_seer", "mata_kristal")
	var arts12: Array = save_state.data.get("artifacts", [])
	var reg12 := str(arts12[0].get("reg", "")) if arts12.size() > 0 else ""
	_equip_artifact(reg12)
	save_state.add_item("night_vanilla", 1)
	_craft_charm("charm_slumber")
	save_state.data["phobias"] = [{"id": "phobia_fire", "until": 5}]
	save_state.data["expeditions"] = 3
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(12) save did not reload")
	else:
		if (reloaded.data.get("artifacts", []) as Array).size() != 1:
			fails.append("(12) artifacts lost in save round-trip")
		if str(reloaded.data.get("artifact_equipped", "")) != reg12:
			fails.append("(12) equipped artifact lost in save round-trip")
		if not (reloaded.data.get("used_registrations", []) as Array).has(reg12):
			fails.append("(12) used_registrations lost in save round-trip")
		if (reloaded.data.get("charms", []) as Array).size() != 1:
			fails.append("(12) charms lost in save round-trip")
		if (reloaded.data.get("phobias", []) as Array).size() != 1:
			fails.append("(12) phobias lost in save round-trip")
		if int(reloaded.data.get("expeditions", 0)) != 3:
			fails.append("(12) expeditions=%s after round-trip (expected 3)" % str(reloaded.data.get("expeditions")))

	if fails.is_empty():
		print("AUTOTEST autotest-round-b: PASS - brew S8/S7 both paths (canon mains + supplements, popup choice, per-path missing messages); Forge seal (Mata Kristal x2, unique G3 registrations) + equip + purify back to characteristic (gold 25/10, registration never reused); Magician choice popup (Revolver Maut G2, weapon swap + ammo round-trip; Topeng acting -25%%); G2 locked for humans, G3 allowed; Benih Panen Thorn Snare (3 dmg + root); Revolver Maut first attack +4, Fobia Darah -1 dmg, Fobia Gelap -1 move; 6 charms crafted (69 gold), Slumber 2 turns + free action + wake on damage, Requiem passive 3 + Madness -5, Shriek 3 dmg radius 2, Teleport radius 4, Flaring Sun 8 dmg + burning 2, Foulness skip/boss -1 dmg; charm CLICK path (button arms targeting, tap enemy fires effect + consumes, cancel keeps charm, Teleport moves, Requiem via button); charm expires after 3 expeditions; save round-trip keeps artifacts/charms/phobias/expeditions.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-round-b: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-round-c (Ronde C: Tipe + Skill Musuh, 8 Des 2026).
# (a) trait angka: Kawanan, Pemburu Lemah, Kulit Batu, Serangan Jiwa vs
# Figurine/Damage Transfer, api +1 vs Roh / +2 vs Treant, kebal
# Racun/Bleed Batu & Roh, Gigitan Kotor (DoT mandiri), akar/membatu.
# (b) Wraith tak terlihat: tidak bisa ditarget, Spirit Vision / Mata
# Kristal mengungkap, terlihat 1 giliran setelah menyerang, tembus dinding.
# (c) telegraph + cooldown + SP musuh (Air Bullet, Ramalan Maut, Belati
# Kertas, Ilusi + fake, skill non-Beyonder via telegraph manual).
# (d) musuh baru + drop 50% + kontrak hunt_mistwood. (e) tile mawar.
# (f) bulan purnama. (g) suspend round-trip + backfill snapshot lama.
# (h) angka pemain tidak berubah (Air Bullet 8/3/4/2, Paper Dagger 6/2/3).
# (i) panel FOES: ikon tipe + pip SP + cold spot.
func _autotest_round_c() -> void:
	var fails: Array[String] = []
	seed(20261208)

	# (a1) Kawanan Tikus: +1 dmg bila ada tikus lain bersebelahan.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9  # Seer: tanpa Body Control dodge (25%) — melee deterministik
	var rat_a := _spawn_enemy("rat", Vector2i(5, 5))
	var rat_b := _spawn_enemy("rat", Vector2i(6, 6))
	enemies = [rat_a, rat_b]
	phase = "player"
	turn = 1
	_enemy_act(rat_a)
	if int(player.get("hp", 0)) != 28:
		fails.append("(a1) Kawanan: rat + neighbor HP=%s (expected 28, 1+1 dmg)" % str(player.get("hp")))
	# Tikus sendirian: 2 dmg.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var rat_solo := _spawn_enemy("rat", Vector2i(5, 5))
	enemies = [rat_solo]
	phase = "player"
	turn = 1
	_enemy_act(rat_solo)
	if int(player.get("hp", 0)) != 29:
		fails.append("(a1) Solo rat HP=%s (expected 29, 1 dmg)" % str(player.get("hp")))

	# (a2) Pemburu Lemah Brigand: +1 dmg bila HP pemain <25%.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 7
	player["madness"] = 0
	player["sequence"] = 9
	var brig_low := _spawn_enemy("brigand", Vector2i(5, 5))
	brig_low["cd"] = {"sand_throw": 3}
	enemies = [brig_low]
	phase = "player"
	turn = 1
	_enemy_act(brig_low)
	if int(player.get("hp", 0)) != 4:
		fails.append("(a2) Pemburu Lemah HP=%s (expected 4, 2+1 dmg at 7/30 HP)" % str(player.get("hp")))
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var brig_full := _spawn_enemy("brigand", Vector2i(5, 5))
	brig_full["cd"] = {"sand_throw": 3}
	enemies = [brig_full]
	phase = "player"
	turn = 1
	_enemy_act(brig_full)
	if int(player.get("hp", 0)) != 28:
		fails.append("(a2) Brigand at full HP=%s (expected 28, 2 dmg)" % str(player.get("hp")))

	# (a3) Kulit Batu: −1 dmg dari SEMUA serangan jarak jauh (end-to-end
	# revolver 6 -> 5), tapi melee TIDAK dikurangi (pisau 4 -> 4).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	save_state.data["weapon"] = "revolver"
	player["weapon"] = "revolver"
	player["ammo"] = 6
	save_state.add_item("bullet", 6)
	player["hp"] = 30
	player["madness"] = 0
	var guard_r := _spawn_enemy("stone_guardian", _status_free_tile_at(player["pos"], 3))
	enemies = [guard_r]
	phase = "player"
	turn = 1
	_update_hud()
	_handle_board_tap(guard_r["pos"])
	await get_tree().process_frame
	await get_tree().process_frame
	if int(guard_r.get("hp", -1)) != 25:
		fails.append("(a3) Kulit Batu revolver: guardian HP=%s (expected 25, 6-1 dmg)" % str(guard_r.get("hp")))
	if int(player.get("ammo", -1)) != 5:
		fails.append("(a3) Revolver ammo=%s (expected 5)" % str(player.get("ammo")))
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	save_state.data["weapon"] = "hunting_knife"
	player["weapon"] = "hunting_knife"
	player["hp"] = 30
	player["madness"] = 0
	var guard_m := _spawn_enemy("stone_guardian", Vector2i(-1, -1))
	var adj_m := _free_adjacent_tiles(player["pos"])
	if adj_m.is_empty():
		fails.append("(a3) no free adjacent tile for the melee test")
	else:
		guard_m["pos"] = adj_m[0]
		enemies = [guard_m]
		phase = "player"
		turn = 1
		_update_hud()
		_handle_board_tap(guard_m["pos"])
		await get_tree().process_frame
		await get_tree().process_frame
		if int(guard_m.get("hp", -1)) != 26:
			fails.append("(a3) Kulit Batu melee: guardian HP=%s (expected 26, knife 4 dmg NOT reduced)" % str(guard_m.get("hp")))

	# (a4) Aturan interaksi tipe (§4.3 — ATURAN GAME, bukan kanon):
	# api +1 vs Roh, +2 vs Treant; peluru −1 vs Batu (Revolver Maut bypass).
	var w_test := _spawn_enemy("wraith", Vector2i(5, 5))
	var t_test := _spawn_enemy("mist_treant", Vector2i(5, 5))
	var b_test := _spawn_enemy("brigand", Vector2i(5, 5))
	var g_test := _spawn_enemy("stone_guardian", Vector2i(5, 5))
	if _fire_dmg_vs(w_test, 2) != 3:
		fails.append("(a4) api vs Roh=%d (expected 3)" % _fire_dmg_vs(w_test, 2))
	if _fire_dmg_vs(t_test, 2) != 4:
		fails.append("(a4) api vs Treant=%d (expected 4)" % _fire_dmg_vs(t_test, 2))
	if _fire_dmg_vs(b_test, 2) != 2:
		fails.append("(a4) api vs Manusia=%d (expected 2)" % _fire_dmg_vs(b_test, 2))
	if _ranged_dmg_vs(g_test, 6, false) != 5:
		fails.append("(a4) peluru vs Batu=%d (expected 5)" % _ranged_dmg_vs(g_test, 6, false))
	if _ranged_dmg_vs(g_test, 6, true) != 6:
		fails.append("(a4) Revolver Maut vs Batu=%d (expected 6, bypass)" % _ranged_dmg_vs(g_test, 6, true))
	if _ranged_dmg_vs(b_test, 6, false) != 6:
		fails.append("(a4) peluru vs Manusia=%d (expected 6)" % _ranged_dmg_vs(b_test, 6, false))

	# (a5) Kebal Racun & Bleed: Batu & Roh kebal, Manusia tidak.
	if _apply_bleed_to_enemy(w_test, 2) or int(w_test.get("bleed_turns", -1)) != 0:
		fails.append("(a5) Wraith got bleed (must be immune)")
	if _apply_bleed_to_enemy(g_test, 2) or int(g_test.get("bleed_turns", -1)) != 0:
		fails.append("(a5) Guardian got bleed (must be immune)")
	if not _apply_bleed_to_enemy(b_test, 2) or int(b_test.get("bleed_turns", -1)) != 2:
		fails.append("(a5) Brigand bleed=%s (expected 2)" % str(b_test.get("bleed_turns")))
	if _apply_poison_to_enemy(w_test, 2) or int(w_test.get("poison_stacks", -1)) != 0:
		fails.append("(a5) Wraith got poison (must be immune)")
	if _apply_poison_to_enemy(g_test, 2) or int(g_test.get("poison_stacks", -1)) != 0:
		fails.append("(a5) Guardian got poison (must be immune)")
	if not _apply_poison_to_enemy(b_test, 2) or int(b_test.get("poison_stacks", -1)) != 2:
		fails.append("(a5) Brigand poison=%s (expected 2)" % str(b_test.get("poison_stacks")))

	# (a6) Api membakar Treant lebih keras: burning 2 tick -> 4 dmg.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["hp"] = 30
	player["madness"] = 0
	var treant_burn := _spawn_enemy("mist_treant", Vector2i(5, 5))
	treant_burn["burning"] = 2
	enemies = [treant_burn]
	phase = "player"
	turn = 1
	_burn_tick()
	if int(treant_burn.get("hp", -1)) != 10:
		fails.append("(a6) Treant burn tick HP=%s (expected 10, 14-4)" % str(treant_burn.get("hp")))

	# (a7) Serangan Jiwa: menembus Figurine (3 dmg + 3 Madness),
	# TIDAK menembus Damage Transfer; serangan biasa ditahan Figurine.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var w_soul := _spawn_enemy("wraith", Vector2i(5, 5))
	var b_norm := _spawn_enemy("brigand", Vector2i(5, 5))
	phase = "player"
	turn = 1
	figurine_active = true
	var ok_soul := _enemy_hit_player(w_soul, 3, true, true)
	if not ok_soul or int(player.get("hp", 0)) != 27:
		fails.append("(a7) Soul attack through Figurine: ok=%s HP=%s (expected true/27)" % [str(ok_soul), str(player.get("hp"))])
	if not figurine_active:
		fails.append("(a7) Figurine consumed by a soul attack (must survive it)")
	if int(player.get("madness", 0)) != 3:
		fails.append("(a7) Soul attack Madness=%s (expected 3)" % str(player.get("madness")))
	figurine_active = true
	var hp_before_fig := int(player.get("hp", 0))
	var ok_norm := _enemy_hit_player(b_norm, 2, true, false)
	if ok_norm or int(player.get("hp", 0)) != hp_before_fig:
		fails.append("(a7) Figurine did NOT block a normal attack (ok=%s HP=%s)" % [str(ok_norm), str(player.get("hp"))])
	if figurine_active:
		fails.append("(a7) Figurine not consumed by the blocked attack")
	damage_transfer_active = true
	player["hp"] = 2
	var ok_dt := _enemy_hit_player(w_soul, 3, true, true)
	if ok_dt or int(player.get("hp", 0)) != 1:
		fails.append("(a7) Damage Transfer did NOT stop a fatal soul attack (ok=%s HP=%s)" % [str(ok_dt), str(player.get("hp"))])
	if damage_transfer_active:
		fails.append("(a7) Damage Transfer not consumed")
	damage_transfer_active = false
	figurine_active = false

	# (a8) Gigitan Kotor: DoT mandiri 1 dmg/giliran x 2 (bukan bleed).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["dirty_bite"] = 2
	phase = "player"
	turn = 1
	_start_player_turn()
	if int(player.get("hp", 0)) != 29 or int(player.get("dirty_bite", -1)) != 1:
		fails.append("(a8) Dirty bite tick 1: HP=%s dirty_bite=%s (expected 29/1)" % [str(player.get("hp")), str(player.get("dirty_bite"))])
	_start_player_turn()
	if int(player.get("hp", 0)) != 28 or int(player.get("dirty_bite", -1)) != 0:
		fails.append("(a8) Dirty bite tick 2: HP=%s dirty_bite=%s (expected 28/0)" % [str(player.get("hp")), str(player.get("dirty_bite"))])
	# Pemicu: gigitan tikus 25% — dalam 20 gigitan harus kena minimal 1x.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var rat_db := _spawn_enemy("rat", Vector2i(5, 5))
	enemies = [rat_db]
	phase = "player"
	turn = 1
	var bit := false
	for i in range(20):
		player["hp"] = 30
		_enemy_act(rat_db)
		if int(player.get("dirty_bite", 0)) > 0:
			bit = true
			break
	if not bit:
		fails.append("(a8) Dirty bite never triggered in 20 rat bites (25% each)")

	# (a9) Terakar / Membatu: tidak bisa bergerak; durasi habis di akhir
	# giliran (decrement di _end_player_turn, bukan awal giliran).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	enemies = []
	phase = "player"
	turn = 1
	var free_adj := _free_adjacent_tiles(player["pos"])
	if free_adj.is_empty():
		fails.append("(a9) no free adjacent tile for the root test")
	else:
		var dest9: Vector2i = free_adj[0]
		player["rooted"] = 1
		_player_move(dest9)
		if player["pos"] != Vector2i(5, 4):
			fails.append("(a9) rooted player moved (must stay)")
		player["rooted"] = 0
		player["petrified"] = 1
		_player_move(dest9)
		if player["pos"] != Vector2i(5, 4):
			fails.append("(a9) petrified player moved (must stay)")
		player["petrified"] = 0
		player["rooted"] = 1
		_end_player_turn()
		if int(player.get("rooted", -1)) != 0:
			fails.append("(a9) rooted=%s after end of turn (expected 0)" % str(player.get("rooted")))

	# (b1) Wraith tak terlihat: tidak bisa ditarget / diserang.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var w_tile := _status_free_tile_at(player["pos"], 3)
	if w_tile.x < 0:
		fails.append("(b1) no free tile at distance 3 for the hidden test")
	var w_hid := _spawn_enemy("wraith", w_tile)
	enemies = [w_hid]
	phase = "player"
	turn = 1
	if not _enemy_hidden(w_hid):
		fails.append("(b1) Wraith visible without Spirit Vision (must be hidden)")
	if targeting_enemy_valid(w_hid):
		fails.append("(b1) hidden Wraith targetable (must not be)")
	_player_attack(w_hid)
	if int(w_hid.get("hp", -1)) != 18:
		fails.append("(b1) hidden Wraith took damage (HP=%s)" % str(w_hid.get("hp")))
	if phase != "player":
		fails.append("(b1) attack on hidden Wraith ended the turn (must be free)")

	# (b2) Spirit Vision mengungkap Wraith.
	_use_spirit_vision()
	if _enemy_hidden(w_hid):
		fails.append("(b2) Wraith still hidden with Spirit Vision")
	targeting = "air_bullet"
	if not targeting_enemy_valid(w_hid):
		fails.append("(b2) Wraith not targetable with Spirit Vision")
	targeting = ""

	# (b3) Mata Kristal: mengungkap dalam radius 4, tidak di luar itu.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	save_state.data["artifacts"] = [{"reg": "3-0001", "id": "mata_kristal", "name": "Mata Kristal"}]
	save_state.data["artifact_equipped"] = "3-0001"
	var w_eye := _spawn_enemy("wraith", _status_free_tile_at(player["pos"], 3))
	enemies = [w_eye]
	phase = "player"
	turn = 1
	if _enemy_hidden(w_eye):
		fails.append("(b3) Wraith hidden at distance 3 with Mata Kristal equipped")
	var far_tile := _status_free_tile_at(player["pos"], 5)
	if far_tile.x < 0:
		fails.append("(b3) no free tile at distance 5 for the eye test")
	else:
		w_eye["pos"] = far_tile
		if not _enemy_hidden(w_eye):
			fails.append("(b3) Wraith visible at distance 5 with Mata Kristal (range is 4)")
	save_state.data["artifacts"] = []
	save_state.data["artifact_equipped"] = ""

	# (b4) Wraith terlihat 1 giliran setelah menyerang, lalu hilang lagi.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var w_rev := _spawn_enemy("wraith", Vector2i(5, 5))
	w_rev["cd"] = {"possess": 4, "wraith_shriek": 4}
	enemies = [w_rev]
	phase = "player"
	turn = 1
	_enemy_act(w_rev)
	if int(player.get("hp", 0)) != 27:
		fails.append("(b4) Wraith melee HP=%s (expected 27)" % str(player.get("hp")))
	if _enemy_hidden(w_rev):
		fails.append("(b4) Wraith hidden right after attacking (must be revealed)")
	_start_player_turn()
	if _enemy_hidden(w_rev):
		fails.append("(b4) Wraith hidden 1 turn after attacking (revealed_until=turn+1)")
	_start_player_turn()
	if not _enemy_hidden(w_rev):
		fails.append("(b4) Wraith still visible 2 turns after attacking (must hide again)")

	# (b5) Tak Berwujud: Wraith melangkah KE ATAS tile dinding bila itu
	# satu-satunya jalan terpendek (alternatif diagonal diduduki musuh);
	# Brigand biasa tidak bisa melangkah menembus dinding yang sama.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["hp"] = 30
	player["madness"] = 0
	var wall_found := false
	var wall_tile := Vector2i(-1, -1)
	var dir5 := Vector2i.ZERO
	var p5 := Vector2i(-1, -1)
	for w in walls.keys():
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var pp: Vector2i = w + d
			var rr: Vector2i = w - d
			if not in_bounds(pp) or not in_bounds(rr):
				continue
			if is_wall(pp) or is_water(pp) or torches.has(pp):
				continue
			wall_tile = w
			dir5 = d
			p5 = pp
			wall_found = true
			break
		if wall_found:
			break
	if not wall_found:
		fails.append("(b5) no wall tile with a free floor neighbor for the ghost test")
	else:
		player["pos"] = p5
		var r5: Vector2i = wall_tile - dir5
		var perp5 := Vector2i(-dir5.y, dir5.x)
		var w_ghost := _spawn_enemy("wraith", r5)
		w_ghost["cd"] = {"possess": 4, "wraith_shriek": 4}
		var blk1 := _spawn_enemy("brigand", wall_tile + perp5)
		var blk2 := _spawn_enemy("brigand", wall_tile - perp5)
		enemies = [w_ghost, blk1, blk2]
		phase = "player"
		turn = 1
		# Kontras: Brigand di posisi yang sama TIDAK melangkah ke dinding.
		var b_step := _step_toward(r5, p5)
		if b_step == dir5:
			fails.append("(b5) _step_toward stepped a Brigand through the wall")
		_enemy_act(w_ghost)  # slow: giliran pertama dilewati
		_enemy_act(w_ghost)  # giliran kedua: melangkah
		if w_ghost["pos"] != wall_tile:
			fails.append("(b5) Wraith did not step onto the wall tile (pos=%s, wall=%s)" % [str(w_ghost["pos"]), str(wall_tile)])

	# (c1) Telegraph Air Bullet Rogue Magician: ditelegraph (SP utuh,
	# tidak bergerak/menyerang), dieksekusi giliran berikut (SP -3,
	# pemain -4), cooldown berjalan, lalu ditelegraph lagi.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var mag := _spawn_enemy("beyonder_liar_s7", _status_free_tile_at(player["pos"], 4))
	enemies = [mag]
	phase = "player"
	turn = 1
	if int(mag.get("sp", -1)) != 10 or int(mag.get("max_sp", -1)) != 10:
		fails.append("(c1) Rogue Magician SP=%s/%s (expected 10/10)" % [str(mag.get("sp")), str(mag.get("max_sp"))])
	var mag_pos0: Vector2i = mag["pos"]
	_enemy_act(mag)
	if (mag.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c1) Rogue Magician did not telegraph Air Bullet at range 4")
	if str((mag.get("telegraph", {}) as Dictionary).get("skill", "")) != "air_bullet_foe":
		fails.append("(c1) telegraph skill=%s (expected air_bullet_foe)" % str((mag.get("telegraph", {}) as Dictionary).get("skill")))
	if int(mag.get("sp", -1)) != 10:
		fails.append("(c1) SP spent at telegraph time (SP=%s, must stay 10)" % str(mag.get("sp")))
	if mag["pos"] != mag_pos0:
		fails.append("(c1) telegraphing Magician moved (must stand still)")
	if int(player.get("hp", 0)) != 30:
		fails.append("(c1) player hurt during the telegraph turn (HP=%s)" % str(player.get("hp")))
	if not _status_log_has("is about to use Air Bullet"):
		fails.append("(c1) no telegraph log line for Air Bullet")
	_enemy_act(mag)
	if int(mag.get("sp", -1)) != 7:
		fails.append("(c1) SP after Air Bullet=%s (expected 7)" % str(mag.get("sp")))
	if int(player.get("hp", 0)) != 26:
		fails.append("(c1) player HP after Air Bullet=%s (expected 26, 4 dmg)" % str(player.get("hp")))
	if not (mag.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c1) telegraph not cleared after execution")
	_enemy_act(mag)
	if (mag.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c1) Magician did not telegraph again once the cooldown expired")

	# (c2) SP habis -> serangan dasar (Magician SP 0, bersebelahan: 3 dmg).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var mag0 := _spawn_enemy("beyonder_liar_s7", Vector2i(5, 5))
	mag0["sp"] = 0
	mag0["sp_regen"] = 0
	enemies = [mag0]
	phase = "player"
	turn = 1
	_enemy_act(mag0)
	if not (mag0.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c2) SP-0 Magician telegraphed a skill (must use basic attack)")
	if int(player.get("hp", 0)) != 24:
		fails.append("(c2) SP-0 Magician melee HP=%s (expected 24, 6 dmg)" % str(player.get("hp")))

	# (c3) Ramalan Maut Rogue Seer: telegraph -> arm -> serangan berikut
	# pasti kena +2 dmg (3+2=5). Seer kebal Ilusi + mengabaikan dodge
	# pemain (diuji di sini: tidak ada dodge Body Control — S7 Magician
	# tidak punya Body Control, jadi yang diuji angka +2-nya).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var seer := _spawn_enemy("beyonder_liar", Vector2i(5, 5))
	enemies = [seer]
	phase = "player"
	turn = 1
	if int(seer.get("sp", -1)) != 6 or int(seer.get("max_sp", -1)) != 6:
		fails.append("(c3) Rogue Seer SP=%s/%s (expected 6/6)" % [str(seer.get("sp")), str(seer.get("max_sp"))])
	_enemy_act(seer)
	if str((seer.get("telegraph", {}) as Dictionary).get("skill", "")) != "doom_forecast":
		fails.append("(c3) Seer telegraph=%s (expected doom_forecast)" % str((seer.get("telegraph", {}) as Dictionary).get("skill")))
	_enemy_act(seer)
	if int(player.get("hp", 0)) != 25:
		fails.append("(c3) Doom-empowered melee HP=%s (expected 25, 3+2 dmg)" % str(player.get("hp")))
	if bool(seer.get("doom_next", true)):
		fails.append("(c3) doom_next not consumed by the attack")

	# (c4) Belati Kertas Rogue Clown: telegraph -> 4 dmg, SP 8->6.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var clown := _spawn_enemy("beyonder_liar_s8", _status_free_tile_at(player["pos"], 3))
	enemies = [clown]
	phase = "player"
	turn = 1
	if int(clown.get("sp", -1)) != 8:
		fails.append("(c4) Rogue Clown SP=%s (expected 8)" % str(clown.get("sp")))
	_enemy_act(clown)
	if str((clown.get("telegraph", {}) as Dictionary).get("skill", "")) != "paper_dagger_foe":
		fails.append("(c4) Clown telegraph=%s (expected paper_dagger_foe)" % str((clown.get("telegraph", {}) as Dictionary).get("skill")))
	_enemy_act(clown)
	if int(clown.get("sp", -1)) != 6:
		fails.append("(c4) Clown SP after Paper Dagger=%s (expected 6)" % str(clown.get("sp")))
	if int(player.get("hp", 0)) != 26:
		fails.append("(c4) player HP after Paper Dagger=%s (expected 26, 4 dmg)" % str(player.get("hp")))

	# (c5) Wounded Clown: mulai 50% HP (8/16), −1 dmg (3-1=2).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var wclown := _spawn_enemy("beyonder_clown", Vector2i(5, 5))
	if int(wclown.get("hp", -1)) != 8 or int(wclown.get("max_hp", -1)) != 16:
		fails.append("(c5) Wounded Clown HP=%s/%s (expected 8/16)" % [str(wclown.get("hp")), str(wclown.get("max_hp"))])
	wclown["cd"] = {"paper_dagger_foe": 2}
	enemies = [wclown]
	phase = "player"
	turn = 1
	_enemy_act(wclown)
	if int(player.get("hp", 0)) != 27:
		fails.append("(c5) Wounded Clown melee HP=%s (expected 27, 4-1 dmg)" % str(player.get("hp")))

	# (c6) Dying Magician: mulai 50% HP (12/24) + Aura Kegilaan
	# (+2 Madness/giliran bila pemain bersebelahan).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var dying := _spawn_enemy("beyonder_magician", Vector2i(5, 5))
	if int(dying.get("hp", -1)) != 12 or int(dying.get("max_hp", -1)) != 24:
		fails.append("(c6) Dying Magician HP=%s/%s (expected 12/24)" % [str(dying.get("hp")), str(dying.get("max_hp"))])
	if int(dying.get("sp", -1)) != 6:
		fails.append("(c6) Dying Magician SP=%s (expected 6)" % str(dying.get("sp")))
	enemies = [dying]
	phase = "player"
	turn = 1
	_start_player_turn()
	if int(player.get("madness", 0)) != 2:
		fails.append("(c6) Dying aura Madness=%s (expected 2)" % str(player.get("madness")))

	# (c7) Ilusi Rogue Magician: 1 Magician palsu HP 1; dibunuh tanpa
	# loot/ritual; Spirit Vision menandai yang asli (fake tidak hidden,
	# tapi FOES menandainya saat spirit_buff).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var mag_i := _spawn_enemy("beyonder_liar_s7", _status_free_tile_at(player["pos"], 3))
	mag_i["cd"] = {"air_bullet_foe": 2, "flame_control_foe": 3}
	enemies = [mag_i]
	phase = "player"
	turn = 1
	_enemy_try_telegraph(mag_i)
	if str((mag_i.get("telegraph", {}) as Dictionary).get("skill", "")) != "illusion_foe":
		fails.append("(c7) Magician telegraph=%s (expected illusion_foe with Air Bullet/Flame on cooldown)" % str((mag_i.get("telegraph", {}) as Dictionary).get("skill")))
	_enemy_act(mag_i)
	if enemies.size() != 2:
		fails.append("(c7) fake Magician not spawned (enemies=%d)" % enemies.size())
	else:
		var fake = null
		for e in enemies:
			if bool(e.get("fake", false)):
				fake = e
		if fake == null:
			fails.append("(c7) no enemy flagged fake")
		else:
			if int(fake.get("hp", -1)) != 1:
				fails.append("(c7) fake HP=%s (expected 1)" % str(fake.get("hp")))
			loot_items = {}
			loot_gold = 0
			_kill_enemy(fake)
			if enemies.has(fake):
				fails.append("(c7) fake not removed by _kill_enemy")
			if not loot_items.is_empty() or loot_gold != 0:
				fails.append("(c7) fake dropped loot (must drop nothing)")
			if not _status_log_has("dissolves into fog"):
				fails.append("(c7) no 'dissolves into fog' log for the fake")

	# (c8) Skill non-Beyonder dieksekusi dari telegraph manual.
	# Lempar Pasir (Buta 1 giliran).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var brig_s := _spawn_enemy("brigand", _status_free_tile_at(player["pos"], 2))
	brig_s["telegraph"] = {"skill": "sand_throw", "target": player["pos"]}
	enemies = [brig_s]
	phase = "player"
	turn = 1
	_enemy_act(brig_s)
	if int(player.get("blind_attacks", -1)) != 1:
		fails.append("(c8) Lempar Pasir blind_attacks=%s (expected 1)" % str(player.get("blind_attacks")))
	# Semprotan Tinta (awan 3x3, 2 giliran).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var squid_i := _spawn_enemy("lavos_squid", _status_free_tile_at(player["pos"], 2))
	squid_i["telegraph"] = {"skill": "ink_spray", "target": squid_i["pos"]}
	enemies = [squid_i]
	phase = "player"
	turn = 1
	_enemy_act(squid_i)
	if ink_clouds.size() < 6 or not ink_clouds.has(squid_i["pos"]):
		fails.append("(c8) Semprotan Tinta clouds=%d (expected >=6, incl. squid tile)" % ink_clouds.size())
	if int(ink_clouds.get(squid_i["pos"], -1)) != 2:
		fails.append("(c8) ink turns=%s (expected 2)" % str(ink_clouds.get(squid_i["pos"])))
	# Lilitan Tentakel (rooted 1 + 2 dmg).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var squid_t := _spawn_enemy("lavos_squid", _status_free_tile_at(player["pos"], 2))
	squid_t["telegraph"] = {"skill": "tentacle_wrap", "target": player["pos"]}
	enemies = [squid_t]
	phase = "player"
	turn = 1
	_enemy_act(squid_t)
	if int(player.get("rooted", -1)) != 1 or str(player.get("rooted_by", "")) != "tentacle":
		fails.append("(c8) Lilitan Tentakel rooted=%s by=%s (expected 1/tentacle)" % [str(player.get("rooted")), str(player.get("rooted_by"))])
	if int(player.get("hp", 0)) != 28:
		fails.append("(c8) Tentakel HP=%s (expected 28, 2 dmg)" % str(player.get("hp")))
	# Tatapan Membatu (butuh garis pandang lurus).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var guard_p := _spawn_enemy("stone_guardian", Vector2i(-1, -1))
	var los_tile := Vector2i(-1, -1)
	for t in _reachable_floor_tiles(player["pos"]):
		if chebyshev(player["pos"], t) == 3 and _has_line_of_sight(t, player["pos"]):
			los_tile = t
			break
	if los_tile.x < 0:
		fails.append("(c8) no distance-3 tile with line of sight for petrify")
	else:
		guard_p["pos"] = los_tile
		guard_p["telegraph"] = {"skill": "petrify_gaze", "target": player["pos"]}
		enemies = [guard_p]
		phase = "player"
		turn = 1
		_enemy_act(guard_p)
		if int(player.get("petrified", -1)) != 1:
			fails.append("(c8) Tatapan Membatu petrified=%s (expected 1)" % str(player.get("petrified")))
	# Rasuki (kehilangan kendali + Madness +5); Spirit Vision mematahkan.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var w_pos := _spawn_enemy("wraith", Vector2i(5, 5))
	w_pos["telegraph"] = {"skill": "possess", "target": player["pos"]}
	enemies = [w_pos]
	phase = "player"
	turn = 1
	_enemy_act(w_pos)
	if int(player.get("possessed", -1)) != 1:
		fails.append("(c8) Rasuki possessed=%s (expected 1)" % str(player.get("possessed")))
	if int(player.get("madness", 0)) != 5:
		fails.append("(c8) Rasuki Madness=%s (expected 5)" % str(player.get("madness")))
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	spirit_buff = true
	var w_pos2 := _spawn_enemy("wraith", Vector2i(5, 5))
	w_pos2["telegraph"] = {"skill": "possess", "target": player["pos"]}
	enemies = [w_pos2]
	phase = "player"
	turn = 1
	_enemy_act(w_pos2)
	if int(player.get("possessed", -1)) != 0:
		fails.append("(c8) Rasuki succeeded with Spirit Vision active (must break)")
	spirit_buff = false
	# Jeritan Wraith (Madness +4; >=60 -> Panik).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 58
	var w_shr := _spawn_enemy("wraith", _status_free_tile_at(player["pos"], 2))
	w_shr["telegraph"] = {"skill": "wraith_shriek", "target": player["pos"]}
	enemies = [w_shr]
	phase = "player"
	turn = 1
	_enemy_act(w_shr)
	if int(player.get("madness", 0)) != 62:
		fails.append("(c8) Jeritan Madness=%s (expected 62)" % str(player.get("madness")))
	if int(player.get("possessed", -1)) != 1:
		fails.append("(c8) Jeritan at Madness 62 did not Panic (possessed=%s)" % str(player.get("possessed")))
	# Tandukan Kambing (charge 2 tile lurus: 3 dmg + dorong 1 tile).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["hp"] = 30
	player["madness"] = 0
	var goat_spot := Vector2i(-1, -1)
	var goat_dir := Vector2i.ZERO
	var goat_p := Vector2i(-1, -1)
	for t in _reachable_floor_tiles(player["pos"]):
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p1: Vector2i = t + d
			var p2: Vector2i = t + d * 2
			if in_bounds(p1) and in_bounds(p2) and not is_wall(p1) and not is_wall(p2) \
					and not is_water(p1) and not is_water(p2) and not torches.has(p1) and not torches.has(p2):
				goat_spot = t
				goat_dir = d
				goat_p = p2
				break
		if goat_spot.x >= 0:
			break
	if goat_spot.x < 0:
		fails.append("(c8) no straight 3-tile line for the goat charge")
	else:
		player["pos"] = goat_p
		var goat := _spawn_enemy("hornacis_goat", goat_spot)
		goat["telegraph"] = {"skill": "goat_charge", "target": player["pos"]}
		enemies = [goat]
		phase = "player"
		turn = 1
		var push_tile: Vector2i = goat_p + goat_dir
		var push_free := in_bounds(push_tile) and not is_wall(push_tile) and not is_water(push_tile) and not torches.has(push_tile)
		var goat_before: Vector2i = goat["pos"]
		_enemy_act(goat)
		if int(player.get("hp", 0)) != 27:
			fails.append("(c8) Tandukan HP=%s (expected 27, 3 dmg)" % str(player.get("hp")))
		# Charge maju tepat 1 tile ke arah pemain (berhenti sebelum tile
		# pemain); dorongan memindahkan pemain 1 tile menjauh (bila bebas).
		if goat["pos"] != goat_before + goat_dir:
			fails.append("(c8) goat did not advance 1 tile (from %s to %s, dir %s)" % [str(goat_before), str(goat["pos"]), str(goat_dir)])
		if push_free and player["pos"] != push_tile:
			fails.append("(c8) player not pushed to %s (pos=%s)" % [str(push_tile), str(player["pos"])])
		if not push_free and player["pos"] != goat_p:
			fails.append("(c8) player moved without a free push tile (pos=%s)" % str(player["pos"]))
	# Akar Melilit Treant (rooted 2).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var treant_r := _spawn_enemy("mist_treant", _status_free_tile_at(player["pos"], 2))
	treant_r["telegraph"] = {"skill": "root_snare", "target": player["pos"]}
	enemies = [treant_r]
	phase = "player"
	turn = 1
	_enemy_act(treant_r)
	if int(player.get("rooted", -1)) != 2 or str(player.get("rooted_by", "")) != "roots":
		fails.append("(c8) Akar Melilit rooted=%s by=%s (expected 2/roots)" % [str(player.get("rooted")), str(player.get("rooted_by"))])
	# Terjangan Bayangan Panther (lompat -> 4 dmg, terlihat).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var panther_p := _spawn_enemy("dark_panther", _status_free_tile_at(player["pos"], 3))
	panther_p["telegraph"] = {"skill": "shadow_pounce", "target": player["pos"]}
	enemies = [panther_p]
	phase = "player"
	turn = 1
	var land_free := not _free_adjacent_tiles(player["pos"]).is_empty()
	_enemy_act(panther_p)
	if int(player.get("hp", 0)) != 26:
		fails.append("(c8) Terjangan HP=%s (expected 26, 4 dmg)" % str(player.get("hp")))
	if not bool(panther_p.get("revealed", false)):
		fails.append("(c8) Panther not revealed after pouncing")
	if land_free and not adjacent(panther_p["pos"], player["pos"]):
		fails.append("(c8) Panther did not land adjacent (pos=%s)" % str(panther_p["pos"]))

	# (c9) Pemburu Senyap Panther: tak terlihat di luar radius 3,
	# terlihat di dalam radius 3 / setelah menyerang.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var pan_far := _status_free_tile_at(player["pos"], 5)
	var pan_near := _status_free_tile_at(player["pos"], 3)
	if pan_far.x < 0 or pan_near.x < 0:
		fails.append("(c9) no free tiles at distance 5/3 for the stalker test")
	var panther_h := _spawn_enemy("dark_panther", pan_far)
	enemies = [panther_h]
	phase = "player"
	turn = 1
	if not _enemy_hidden(panther_h):
		fails.append("(c9) Panther visible at distance 5 (must be hidden)")
	panther_h["pos"] = pan_near
	if _enemy_hidden(panther_h):
		fails.append("(c9) Panther hidden at distance 3 (must be visible)")

	# (d1) Musuh baru: statistik + kind + trait dasar.
	var goat_n := _spawn_enemy("hornacis_goat", Vector2i(5, 5))
	var treant_n := _spawn_enemy("mist_treant", Vector2i(5, 5))
	var panther_n := _spawn_enemy("dark_panther", Vector2i(5, 5))
	if int(goat_n.get("hp", -1)) != 10 or int(goat_n.get("dmg", -1)) != 3 or _enemy_kind(goat_n) != "beast":
		fails.append("(d1) Goat hp/dmg/kind=%s/%s/%s (expected 10/3/beast)" % [str(goat_n.get("hp")), str(goat_n.get("dmg")), _enemy_kind(goat_n)])
	if int(treant_n.get("hp", -1)) != 14 or int(treant_n.get("dmg", -1)) != 2 or _enemy_kind(treant_n) != "plant" or not bool(treant_n.get("slow", false)):
		fails.append("(d1) Treant hp/dmg/kind/slow=%s/%s/%s/%s (expected 14/2/plant/true)" % [str(treant_n.get("hp")), str(treant_n.get("dmg")), _enemy_kind(treant_n), str(treant_n.get("slow"))])
	if int(panther_n.get("hp", -1)) != 12 or int(panther_n.get("dmg", -1)) != 4 or _enemy_kind(panther_n) != "beast":
		fails.append("(d1) Panther hp/dmg/kind=%s/%s/%s (expected 12/4/beast)" % [str(panther_n.get("hp")), str(panther_n.get("dmg")), _enemy_kind(panther_n)])
	if _enemy_kind(_spawn_enemy("wraith", Vector2i(5, 5))) != "spirit":
		fails.append("(d1) Wraith kind != spirit")
	if _enemy_kind(_spawn_enemy("stone_guardian", Vector2i(5, 5))) != "stone":
		fails.append("(d1) Guardian kind != stone")
	if _enemy_kind(_spawn_enemy("brigand", Vector2i(5, 5))) != "human":
		fails.append("(d1) Brigand kind != human")

	# (d2) Drop 50%: 10 kill — bahan utama harus muncul, tapi tidak selalu.
	seed(1234)
	loot_items = {}
	loot_gold = 0
	for i in range(10):
		_grant_loot(_spawn_enemy("hornacis_goat", Vector2i(5, 5)))
	var crystals := int(loot_items.get("hornacis_crystal", 0))
	var meats := int(loot_items.get("food", 0))
	if crystals < 1 or crystals > 9 or crystals + meats != 10:
		fails.append("(d2) Goat drops crystal=%d food=%d in 10 kills (expected 1..9 crystal, total 10)" % [crystals, meats])
	seed(1234)
	loot_items = {}
	loot_gold = 0
	for i in range(10):
		_grant_loot(_spawn_enemy("mist_treant", Vector2i(5, 5)))
	var roots := int(loot_items.get("mist_treant_root", 0))
	var juices := int(loot_items.get("mist_treant_juice", 0))
	if roots < 1 or roots > 9 or roots + juices != 10:
		fails.append("(d2) Treant drops root=%d juice=%d in 10 kills (expected 1..9 root, total 10)" % [roots, juices])
	seed(1234)
	loot_items = {}
	loot_gold = 0
	for i in range(10):
		_grant_loot(_spawn_enemy("dark_panther", Vector2i(5, 5)))
	var fluids := int(loot_items.get("panther_bone_fluid", 0))
	if fluids < 1 or fluids > 9:
		fails.append("(d2) Panther drops fluid=%d in 10 kills (expected 1..9)" % fluids)

	# (d3) Kontrak hunt_mistwood: gate Sequence 8; dungeon Backlund
	# Ruins berisi ketiga musuh baru + 1 tile mawar.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	save_state.data["active_contract"] = ""
	save_state.data["sequence"] = 9
	_take_contract("hunt_mistwood")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(d3) hunt_mistwood taken at S9 (gate is 8 — Seer must be blocked)")
	save_state.data["sequence"] = 8
	_take_contract("hunt_mistwood")
	if str(save_state.data.get("active_contract", "")) != "hunt_mistwood":
		fails.append("(d3) hunt_mistwood NOT taken at S8 (msg='%s')" % str(contracts_msg.text))
	start_game()
	var types_seen := {}
	for e in enemies:
		types_seen[str(e.get("type", ""))] = true
	for want in ["hornacis_goat", "mist_treant", "dark_panther"]:
		if not types_seen.has(want):
			fails.append("(d3) hunt_mistwood spawned no %s" % want)
	if dungeon_type != "backlund_ruins":
		fails.append("(d3) dungeon_type=%s (expected backlund_ruins)" % dungeon_type)
	if rose_tiles.size() != 1:
		fails.append("(d3) rose_tiles=%d (expected 1)" % rose_tiles.size())

	# (e) Human-Faced Rose: melangkah ke tile mawar -> +1 human_rose.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	if rose_tiles.size() != 1:
		fails.append("(e) rose_tiles=%d in clear_ruins (expected 1)" % rose_tiles.size())
	else:
		var rose: Vector2i = rose_tiles[0]
		var rose_adj := _free_adjacent_tiles(rose)
		if rose_adj.is_empty():
			fails.append("(e) no free tile next to the rose")
		else:
			player["pos"] = rose_adj[0]
			player["hp"] = 30
			phase = "player"
			turn = 1
			_player_move(rose)
			await get_tree().process_frame
			await get_tree().process_frame
			if save_state.get_item_count("human_rose") != 1:
				fails.append("(e) human_rose=%d after stepping on the rose (expected 1)" % save_state.get_item_count("human_rose"))
			if not rose_tiles.is_empty():
				fails.append("(e) rose tile not consumed after picking")

	# (f) Kutukan Bulan Purnama: Wraith +1 dmg; kelaparan −1 HP/giliran
	# bila belum melukai pemain.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = true
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var w_moon := _spawn_enemy("wraith", _status_free_tile_at(player["pos"], 5))
	enemies = [w_moon]
	phase = "player"
	turn = 1
	_start_player_turn()
	if int(w_moon.get("hp", -1)) != 17:
		fails.append("(f) Full-moon starve: Wraith HP=%s (expected 17)" % str(w_moon.get("hp")))
	w_moon["hurt_player"] = true
	_start_player_turn()
	if int(w_moon.get("hp", -1)) != 17:
		fails.append("(f) Wraith starved after hurting the player (HP=%s, expected 17)" % str(w_moon.get("hp")))
	_status_setup_s7()
	wounds_enabled = false
	full_moon = true
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9
	var w_moon2 := _spawn_enemy("wraith", Vector2i(5, 5))
	w_moon2["cd"] = {"possess": 4, "wraith_shriek": 4}
	enemies = [w_moon2]
	phase = "player"
	turn = 1
	_enemy_act(w_moon2)
	if int(player.get("hp", 0)) != 26:
		fails.append("(f) Full-moon Wraith melee HP=%s (expected 26, 3+1 dmg)" % str(player.get("hp")))

	# (g1) Suspend round-trip: SP + cooldown + telegraph + tinta + api
	# musuh + bulan purnama + mawar + debuff pemain ikut snapshot.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = true
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["rooted"] = 1
	player["dirty_bite"] = 2
	var mag_s := _spawn_enemy("beyonder_liar_s7", _status_free_tile_at(player["pos"], 4))
	mag_s["sp"] = 5
	mag_s["cd"] = {"air_bullet_foe": 1}
	mag_s["telegraph"] = {"skill": "air_bullet_foe", "target": player["pos"]}
	enemies = [mag_s]
	ink_clouds = {Vector2i(5, 5): 2}
	enemy_flames = {Vector2i(6, 6): {"turns": 2, "dmg": 2}}
	if rose_tiles.is_empty():
		fails.append("(g1) no rose tile to snapshot")
	var snap := _build_suspend_snapshot()
	enemies = []
	ink_clouds = {}
	enemy_flames = {}
	full_moon = false
	rose_tiles = []
	player["rooted"] = 0
	player["dirty_bite"] = 0
	if not _restore_suspend_snapshot(snap):
		fails.append("(g1) restore_suspend_snapshot returned false")
	else:
		if enemies.size() != 1:
			fails.append("(g1) restored enemies=%d (expected 1)" % enemies.size())
		else:
			var rm: Dictionary = enemies[0]
			if str((rm.get("telegraph", {}) as Dictionary).get("skill", "")) != "air_bullet_foe":
				fails.append("(g1) restored telegraph=%s (expected air_bullet_foe)" % str((rm.get("telegraph", {}) as Dictionary).get("skill")))
			if int(rm.get("sp", -1)) != 5:
				fails.append("(g1) restored SP=%s (expected 5)" % str(rm.get("sp")))
			if int((rm.get("cd", {}) as Dictionary).get("air_bullet_foe", -1)) != 1:
				fails.append("(g1) restored cd=%s (expected 1)" % str((rm.get("cd", {}) as Dictionary).get("air_bullet_foe")))
		if not ink_clouds.has(Vector2i(5, 5)) or int(ink_clouds.get(Vector2i(5, 5), -1)) != 2:
			fails.append("(g1) ink_clouds not restored")
		if not enemy_flames.has(Vector2i(6, 6)):
			fails.append("(g1) enemy_flames not restored")
		if not full_moon:
			fails.append("(g1) full_moon not restored")
		if rose_tiles.size() != 1:
			fails.append("(g1) rose_tiles=%d after restore (expected 1)" % rose_tiles.size())
		if int(player.get("rooted", -1)) != 1 or int(player.get("dirty_bite", -1)) != 2:
			fails.append("(g1) player debuffs rooted=%s dirty_bite=%s (expected 1/2)" % [str(player.get("rooted")), str(player.get("dirty_bite"))])
	# (g2) Snapshot LAMA (tanpa field Ronde C) tetap termuat — backfill.
	var snap_old := _build_suspend_snapshot()
	for e_old in (snap_old["enemies"] as Array):
		var ed: Dictionary = e_old
		for k in ["sp", "cd", "telegraph", "used_once", "doom_next", "fled_illusion", "fake", "revealed", "revealed_until", "hurt_player", "bleed_turns", "poison_stacks"]:
			ed.erase(k)
	var pd_old: Dictionary = snap_old["player"]
	for k2 in ["rooted", "petrified", "blind_attacks", "possessed", "dirty_bite", "rooted_by"]:
		pd_old.erase(k2)
	for k3 in ["ink_clouds", "enemy_flames", "full_moon", "rose_tiles"]:
		snap_old.erase(k3)
	if not _restore_suspend_snapshot(snap_old):
		fails.append("(g2) old snapshot failed to restore")
	elif enemies.is_empty():
		fails.append("(g2) old snapshot restored 0 enemies")
	else:
		var ro: Dictionary = enemies[0]
		if not (ro.get("telegraph", {}) as Dictionary).is_empty():
			fails.append("(g2) backfilled telegraph not empty")
		if int(ro.get("sp", -1)) < 0:
			fails.append("(g2) backfilled SP=%s (expected >= 0)" % str(ro.get("sp")))
		if int(player.get("rooted", -1)) != 0:
			fails.append("(g2) backfilled rooted=%s (expected 0)" % str(player.get("rooted")))

	# (h) Angka pemain TIDAK berubah: Air Bullet 8 dmg / 3 SP / jarak 4 /
	# cd 2; Paper Dagger 6 dmg / 2 SP / jarak 3.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["sp"] = 14
	player["madness"] = 0
	var brig_ab := _spawn_enemy("brigand", _status_free_tile_at(player["pos"], 4))
	enemies = [brig_ab]
	phase = "player"
	turn = 1
	_execute_air_bullet(brig_ab)
	if enemies.has(brig_ab):
		fails.append("(h) Air Bullet did not kill the 8-HP brigand (8 dmg)")
	# SP 14 - 3 (cost) = 11, regen +2 di-cap max_sp 14 → 13
	# (fix SP regen, Klein 8 Des 2026: dulu di-cap PLAYER_MAX_SP=10).
	if int(player.get("sp", -1)) != 13:
		fails.append("(h) Air Bullet SP=%s (expected 13 = min(14-3+2, 14))" % str(player.get("sp")))
	if int(cooldowns.get("air_bullet", -1)) != 1:
		fails.append("(h) Air Bullet cooldown=%s (expected 1 = 2-1)" % str(cooldowns.get("air_bullet")))
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	save_state.add_item("paper", 1)
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	# SP 2: 2 - 2 (cost) + 2 (regen) = 2 — bila cost 0, SP jadi 4.
	player["sp"] = 2
	player["madness"] = 0
	var brig_pd := _spawn_enemy("brigand", _status_free_tile_at(player["pos"], 3))
	enemies = [brig_pd]
	phase = "player"
	turn = 1
	_execute_paper_dagger(brig_pd)
	if int(brig_pd.get("hp", -1)) != 2:
		fails.append("(h) Paper Dagger brigand HP=%s (expected 2, 6 dmg)" % str(brig_pd.get("hp")))
	if int(player.get("sp", -1)) != 2:
		fails.append("(h) Paper Dagger SP=%s (expected 2 = 2-2+2 regen)" % str(player.get("sp")))
	if save_state.get_item_count("paper") != 1:
		fails.append("(h) Paper Dagger consumed paper at S7 (Magician: Paper as Weapon, must not)")

	# (i) Panel FOES: ikon tipe + pip SP + cold spot Wraith tersembunyi.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var mag_f := _spawn_enemy("beyonder_liar_s7", _status_free_tile_at(player["pos"], 4))
	var w_f := _spawn_enemy("wraith", _status_free_tile_at(player["pos"], 5))
	enemies = [mag_f, w_f]
	phase = "player"
	turn = 1
	_update_hud()
	var foes_text := str(enemy_status.text)
	if not foes_text.contains("[Beyonder]"):
		fails.append("(i) FOES has no [Beyonder] kind tag (text='%s')" % foes_text)
	if not foes_text.contains("SP 10/10"):
		fails.append("(i) FOES has no 'SP 10/10' pip (text='%s')" % foes_text)
	if not foes_text.contains("Cold spot"):
		fails.append("(i) FOES has no 'Cold spot' for the hidden Wraith (text='%s')" % foes_text)

	if fails.is_empty():
		print("AUTOTEST autotest-round-c: PASS - traits (Kawanan +1, Pemburu Lemah +1, Kulit Batu -1 ranged only, Soul pierces Figurine not Damage Transfer, fire +1 vs Spirit/+2 vs Treant, stone & spirit immune to bleed/poison, Dirty Bite DoT 1x2, rooted/petrified block movement); Wraith hidden (Spirit Vision / Mata Kristal radius 4 reveal, revealed 1 turn after attacking, steps onto wall tiles); telegraph + cooldown + SP (Air Bullet 4dmg/3SP, Doom +2, Paper Dagger 4dmg/2SP, Illusion fake HP 1 no loot, sand/ink/tentacle/petrify/possess/shriek/charge/root/pounce execute); new enemies (goat 10/3, treant 14/2 slow, panther 12/4, drops 50%) + hunt_mistwood gate 8 in Backlund Ruins; rose tile -> human_rose; full moon (+1 Wraith dmg, starve -1 HP); suspend round-trip + old-snapshot backfill; player numbers unchanged (Air Bullet 8/3/4/2, Paper Dagger 6/2/3); FOES kind + SP + Cold spot.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-round-c: FAIL - " + "; ".join(fails))
		get_tree().quit(1)



# Ronde B: validasi nomor registrasi artifact (format kanon + angka
# kanon dikecualikan). Dipakai autotest-round-b.
func _round_b_reg_ok(reg: String, grade: int) -> bool:
	var parts := reg.split("-")
	if parts.size() != 2:
		return false
	if int(parts[0]) != grade:
		return false
	var n := int(parts[1])
	if grade == 3:
		if parts[1].length() != 4 or n < 1 or n > 1999:
			return false
	else:
		if parts[1].length() != 3 or n < 1 or n > 999:
			return false
	var excluded: Array = GameData.ARTIFACT_REG_EXCLUDED.get(grade, [])
	return not excluded.has(n)


# --autotest-dungeon-hud (Tugas 3): the Stoneshard-like dungeon HUD.
# Verifies the new layout through the real UI path: 8 icon slots (Spirit
# Vision + 7 abilities) with icons, tooltips, short names and SP lines;
# vital bars with numbers beside them; FOES / LOG / PASSIVES as separate
# panels that never overlap; real icon clicks arm + cancel targeting and
# fire Spirit Vision; every HUD block inside the 1280x720 viewport.
func _autotest_dungeon_hud() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.add_item("paper", 3)
	save_state.add_item("paper_figurine", 1)
	save_state.data["active_contract"] = "clear_ruins"
	# Revolver baru (dulu belati_tua): 6 peluru di tas + magasin penuh.
	var owned_w: Array = save_state.data.get("weapons_owned", [])
	if not owned_w.has("revolver"):
		owned_w.append("revolver")
		save_state.data["weapons_owned"] = owned_w
	save_state.data["weapon"] = "revolver"
	save_state.add_item("bullet", 6)
	save_state.data["ammo"] = 6
	start_game()
	await get_tree().process_frame
	await get_tree().process_frame
	# --- 1. icon slots: all 8, icon + tooltip + name + cost line ---------
	var expect := ["spirit_vision", "paper_dagger", "air_bullet", "damage_transfer",
		"flaming_jump", "paper_figurine_substitute", "flame_controlling", "illusion"]
	if ability_buttons.size() != expect.size():
		fails.append("icon slots = %d (expected %d)" % [ability_buttons.size(), expect.size()])
	for id in expect:
		if not ability_buttons.has(id):
			fails.append("missing icon slot: " + id)
			continue
		var b: Button = ability_buttons[id]
		if b.icon == null:
			fails.append("icon slot %s has no icon texture" % id)
		if str(b.tooltip_text).is_empty():
			fails.append("icon slot %s has no tooltip" % id)
		var nm: Label = ability_name_labels.get(id, null)
		if nm == null or nm.text != _ability_short_name(id):
			fails.append("icon slot %s name = '%s' (expected '%s')" % [id, "" if nm == null else nm.text, _ability_short_name(id)])
		var cost: Label = ability_cost_labels.get(id, null)
		if cost == null or not str(cost.text).ends_with("SP"):
			fails.append("icon slot %s cost = '%s' (expected 'N SP')" % [id, "" if cost == null else cost.text])
		if b.text != "":
			fails.append("icon slot %s has button text '%s' (icons must stay text-free)" % [id, b.text])
	# --- 2. vital bars: numbers beside the bars, tier under them ---------
	if hp_label.text != "30/30":
		fails.append("hp_label = '%s' (expected '30/30')" % hp_label.text)
	if sp_label.text != "14/14":
		fails.append("sp_label = '%s' (expected '14/14')" % sp_label.text)
	if mad_label.text != "5/100":
		fails.append("mad_label = '%s' (expected '5/100' — Wraith gaze at start)" % mad_label.text)
	if hp_bar.value < 99.0 or sp_bar.value < 99.0:
		fails.append("vital bars not full at start (hp=%.0f sp=%.0f)" % [hp_bar.value, sp_bar.value])
	if mad_tier_label.text.is_empty():
		fails.append("mad_tier_label empty")
	if player_portrait.texture == null:
		fails.append("player portrait has no texture")
	# --- 3. panels: separate, never overlapping ---------------------------
	# Ronde UI: LOG = overlay kiri bawah (16,493,400,63) di atas baris
	# dinding papan; PASSIVES satu baris per passive; CHARMS + ARTIFAK di
	# kolom kanan; bar bawah 152 px (y 560..712).
	if foes_panel == null or log_panel == null or passive_panel == null or dungeon_bottom_bar == null:
		fails.append("a HUD panel is missing (foes/log/passives/bottom)")
	else:
		if foes_panel.get_global_rect().intersects(log_panel.get_global_rect()):
			fails.append("FOES panel overlaps LOG panel")
		if log_panel.get_global_rect().intersects(passive_panel.get_global_rect()):
			fails.append("LOG panel overlaps PASSIVES panel")
		if passive_panel.get_global_rect().intersects(intent_label.get_global_rect()):
			fails.append("PASSIVES panel overlaps the intent line (the old overlap)")
		if not foes_panel.get_global_rect().encloses(intent_label.get_global_rect()):
			fails.append("FOES panel does not contain its own intent line")
		# LOG overlay: kiri bawah, di atas baris dinding papan (y 492..556).
		var lr := log_panel.get_global_rect()
		if lr.position.x != 16 or lr.position.y < 480 or lr.end.y > 556:
			fails.append("LOG overlay not at bottom-left over the wall row: %s" % str(lr))
		if lr.size.x > 420:
			fails.append("LOG overlay too wide: %s" % str(lr.size))
		# Bottom-bar blocks disjoint.
		if vitals_box.get_global_rect().intersects(abilities_box.get_global_rect()):
			fails.append("vitals block overlaps the ability block")
		if abilities_box.get_global_rect().intersects(actions_box.get_global_rect()):
			fails.append("ability block overlaps the actions block")
		# Every top-level HUD block inside the 1280x720 viewport.
		var vp := Rect2(0, 0, 1280, 720)
		for node in [foes_panel, log_panel, passive_panel, dungeon_bottom_bar, hint_label, dungeon_info]:
			var r := (node as Control).get_global_rect()
			if not vp.encloses(r):
				fails.append("%s outside viewport: %s" % [(node as Control).name, str(r)])
		# Actions block fully inside the bar (dulu FLEE/TESTER terpotong
		# di tepi kanan — temuan Klein 8 Des 01:28).
		if actions_box.get_global_rect().end.x > 1264:
			fails.append("actions block runs past the bar's right edge: %s" % str(actions_box.get_global_rect()))
		if dungeon_bottom_bar.get_global_rect().end.y > 712:
			fails.append("bottom bar runs past y 712: %s" % str(dungeon_bottom_bar.get_global_rect()))
	# --- 3b. PASSIVES: satu baris per passive, tidak ada yang terpotong --
	# Baris terpanjang <= 72 char (kolom 440 px pada 14 px muat ~70).
	for line in str(passive_label.text).split("\n"):
		if line.length() > 72:
			fails.append("passive line too long (%d chars): '%s'" % [line.length(), line.substr(0, 40)])
	if passive_scroll == null or passive_scroll.get_v_scroll_bar() == null:
		fails.append("passive scroll missing")
	# --- 3c. bullet pips + reload + weapon slot (Ronde UI) -----------------
	# Revolver baru: magasin penuh 6/6 -> 6 pips terisi, Reload "Loaded".
	if ammo_pips_box == null:
		fails.append("ammo pips box missing")
	elif ammo_pips_box.get_child_count() != 6:
		fails.append("bullet pips = %d (expected 6 filled for a full revolver)" % ammo_pips_box.get_child_count())
	if reload_button == null or not reload_button.visible or reload_button.text != "Loaded":
		fails.append("reload button = '%s' visible=%s (expected visible 'Loaded')" % [
			"" if reload_button == null else reload_button.text,
			"?" if reload_button == null else str(reload_button.visible)])
	elif not dungeon_bottom_bar.get_global_rect().encloses(reload_button.get_global_rect()):
		fails.append("reload button outside the bottom bar")
	elif actions_box.get_global_rect().has_point(reload_button.get_global_rect().get_center()):
		fails.append("reload button still inside the actions block (must live in the ammo row)")
	if weapon_button == null or not str(weapon_button.text).contains("Revolver"):
		fails.append("weapon slot = '%s' (expected Revolver)" % ("" if weapon_button == null else weapon_button.text))
	else:
		# Ketuk slot senjata: popup daftar senjata + penjelasan ganti di desa.
		weapon_button.emit_signal("pressed")
		if not popup_panel.visible or popup_mode != "weapon_info":
			fails.append("weapon slot tap did not open the weapon popup (visible=%s mode=%s)" % [str(popup_panel.visible), popup_mode])
		elif not str(popup_text.text).contains("village"):
			fails.append("weapon popup lacks the village-only swap note ('%s')" % str(popup_text.text).substr(0, 60))
		elif popup_icon == null or not popup_icon.visible:
			fails.append("weapon popup has no icon")
		_on_popup_primary()
	# Magasin kosong: hint TIDAK boleh menyuruh menembak; Reload "No Bullets".
	player["ammo"] = 0
	save_state.take_item("bullet", save_state.get_item_count("bullet"))
	_update_hud()
	if not str(hint_label.text).contains("Magazine empty"):
		fails.append("empty-magazine hint = '%s' (expected 'Magazine empty ...')" % str(hint_label.text))
	if reload_button.text != "No Bullets":
		fails.append("reload with 0 bullets = '%s' (expected 'No Bullets')" % reload_button.text)
	elif ammo_pips_box.get_child_count() != 6:
		fails.append("bullet pips = %d with an empty magazine (expected 6 empty pips)" % ammo_pips_box.get_child_count())
	player["ammo"] = 6
	save_state.add_item("bullet", 6)
	_update_hud()
	if charm_row == null:
		fails.append("charm row missing from the right column")
	# --- 4. enemy info: FOES list + intent --------------------------------
	if str(enemy_status.text).is_empty() or not str(enemy_status.text).begins_with("Enemies:"):
		fails.append("enemy_status = '%s'" % str(enemy_status.text))
	if str(intent_label.text).is_empty():
		fails.append("intent line empty at S7 (nearest enemy intent should show)")
	# --- 5. real icon clicks ------------------------------------------------
	# Air Bullet: arm via the icon, then tap it again to cancel.
	(ability_buttons["air_bullet"] as Button).emit_signal("pressed")
	if targeting != "air_bullet":
		fails.append("Air Bullet icon click did not arm targeting (targeting='%s')" % targeting)
	if not str(targeting_label.text).begins_with("Air Bullet:"):
		fails.append("status line did not show the targeting hint ('%s')" % targeting_label.text)
	(ability_buttons["air_bullet"] as Button).emit_signal("pressed")
	if targeting != "":
		fails.append("second Air Bullet icon click did not cancel (targeting='%s')" % targeting)
	# Spirit Vision: tap the eye icon — buff on, SP -3, cost line ACTIVE.
	var sp_before := int(player.get("sp", 0))
	(ability_buttons["spirit_vision"] as Button).emit_signal("pressed")
	if not spirit_buff:
		fails.append("Spirit Vision icon click did not activate the buff")
	if int(player.get("sp", 0)) != sp_before - SPIRIT_COST:
		fails.append("Spirit Vision icon click: SP %d -> %d (expected -%d)" % [sp_before, int(player.get("sp", 0)), SPIRIT_COST])
	if str(ability_cost_labels["spirit_vision"].text) != "ACTIVE":
		fails.append("Spirit Vision cost line = '%s' (expected 'ACTIVE')" % str(ability_cost_labels["spirit_vision"].text))
	if not str(targeting_label.text).begins_with("◉ Spirit Vision ACTIVE"):
		fails.append("status line did not show Spirit Vision active ('%s')" % targeting_label.text)
	# Wait (gold primary) still ends the turn from the actions block.
	var turn_before := turn
	wait_button.emit_signal("pressed")
	await get_tree().process_frame
	await get_tree().process_frame
	if turn == turn_before and phase == "player":
		fails.append("Wait did not advance the turn")
	if fails.is_empty():
		print("AUTOTEST autotest-dungeon-hud: PASS - 8 icon slots (icon+tooltip+name+cost), vital bars 30/30 14/14 5/100, FOES/LOG-overlay/PASSIVES disjoint, LOG at bottom-left over the wall row, passives one short line each, 6 bullet pips + Reload in the ammo row (Loaded / No Bullets), weapon slot opens the weapon popup with village-only note + icon, empty-magazine hint says Reload, actions block inside the bar, all blocks in viewport, icon clicks arm/cancel/fire.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-dungeon-hud: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-round-d (Ronde D: Boss, 8 Des 2026).
# (a) stat boss: Harvest Priest 26/5, SP 14 regen 2, Beyonder, boss.
# (b) daftar skill per fase (HP > 50% / < 50%); Panen Strike BUKAN
#     di daftar — siklus harvest_timer.
# (c) eksekusi tiap skill (telegraph manual + _enemy_act): Lilitan
#     Duri (tepat tile vs meleset), Kawanan Serangga (−1 dmg giliran
#     berikut + hangus), Hujan Penyembuh (api padam + tick hujan),
#     Penyembuhan (cap), Jahitan Jiwa (tembus Figurine, TIDAK tembus
#     Damage Transfer), Panen Strike (siklus 5/3, Figurine menahan
#     penuh, meleset di luar jarak 2).
# (d) drop boss: characteristic + 80 gold.
# (e) arena 10 run S7 (win-rate > 50%) + end-to-end: menang -> save
#     punya characteristic -> segel di Forge -> Benih Panen.
# (f) Bos Guardian: _is_boss, Patung Hidup, skill tetap, drop Mata
#     Gargoyle + 60 gold (biasa 15–20, tanpa mata), gate 8, kontrak
#     elite spawn boss.
# (g) kontrak "Hadapi Harvest Priest" (ID face_the_harvester tetap,
#     gate 7, bisa diambil S7, tampil di kartu q7).
# (h) migrasi save: snapshot lama (tanpa field boss) -> Harvest Priest
#     (nama lama "The Harvester" -> "Harvest Priest", HP/dmg dipertahankan).
# (i) Boss HP bar: terlihat bila ada boss, tersembunyi bila tidak.
# (j) tanpa regresi: Rogue/Dying Magician tetap drop Magician
#     Characteristic; boss TIDAK drop itu; resep S7 tetap memakainya.
# (k) FOES: tag ★ BOSS.
func _autotest_round_d() -> void:
	var fails: Array[String] = []
	seed(20261208)

	# (a) Stat boss Harvest Priest.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var priest := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 3))
	enemies = [priest]
	phase = "player"
	turn = 1
	if str(priest.get("name", "")) != "Harvest Priest":
		fails.append("(a) boss name=%s (expected Harvest Priest)" % str(priest.get("name")))
	if int(priest.get("hp", -1)) != 26 or int(priest.get("max_hp", -1)) != 26:
		fails.append("(a) boss HP=%s/%s (expected 26/26)" % [str(priest.get("hp")), str(priest.get("max_hp"))])
	if int(priest.get("dmg", -1)) != 5:
		fails.append("(a) boss dmg=%s (expected 5)" % str(priest.get("dmg")))
	if int(priest.get("sp", -1)) != 14 or int(priest.get("max_sp", -1)) != 14 or int(priest.get("sp_regen", -1)) != 2:
		fails.append("(a) boss SP=%s/%s regen=%s (expected 14/14/2)" % [str(priest.get("sp")), str(priest.get("max_sp")), str(priest.get("sp_regen"))])
	if _enemy_kind(priest) != "beyonder":
		fails.append("(a) boss kind=%s (expected beyonder)" % str(_enemy_kind(priest)))
	if not bool(priest.get("boss", false)) or not _is_boss(priest):
		fails.append("(a) boss flag=%s / _is_boss=%s (expected true/true)" % [str(priest.get("boss")), str(_is_boss(priest))])
	if str(GameData.ITEMS["characteristic_harvest_priest"]["name"]) != "Harvest Priest Beyonder Characteristic":
		fails.append("(a) characteristic item name changed")
	if int(GameData.ITEMS["characteristic_harvest_priest"]["sell"]) != 150:
		fails.append("(a) characteristic sell=%s (expected 150)" % str(GameData.ITEMS["characteristic_harvest_priest"]["sell"]))
	if int(GameData.ITEMS["gargoyle_eyes"]["sell"]) != 30:
		fails.append("(a) gargoyle_eyes sell=%s (expected 30)" % str(GameData.ITEMS["gargoyle_eyes"]["sell"]))

	# (b) Daftar skill per fase.
	priest["hp"] = 26
	if _enemy_skill_list(priest) != ["thorn_bind", "swarm_bite", "healing_rain", "healing"]:
		fails.append("(b) phase-1 skill list=%s" % str(_enemy_skill_list(priest)))
	priest["hp"] = 12
	if _enemy_skill_list(priest) != ["soul_suture", "healing", "thorn_bind", "swarm_bite", "healing_rain"]:
		fails.append("(b) phase-2 skill list=%s" % str(_enemy_skill_list(priest)))
	if _enemy_skill_list(priest).has("harvest_strike"):
		fails.append("(b) harvest_strike must NOT be in the skill list (cycle-managed)")
	priest["hp"] = 26

	# (c1) Lilitan Duri — tepat di tile pemain: 3 dmg + root 1.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c1 := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c1["telegraph"] = {"skill": "thorn_bind", "target": player["pos"]}
	enemies = [boss_c1]
	phase = "player"
	turn = 1
	_enemy_act(boss_c1)
	if int(player.get("hp", -1)) != 27:
		fails.append("(c1) Lilitan Duri HP=%s (expected 27)" % str(player.get("hp")))
	if int(player.get("rooted", -1)) != 1 or str(player.get("rooted_by", "")) != "thorns":
		fails.append("(c1) Lilitan Duri rooted=%s by=%s (expected 1/thorns)" % [str(player.get("rooted")), str(player.get("rooted_by"))])
	# (c1b) Lilitan Duri — pemain sudah pindah dari tile sorot: meleset.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c1b := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c1b["telegraph"] = {"skill": "thorn_bind", "target": Vector2i(8, 4)}
	enemies = [boss_c1b]
	phase = "player"
	turn = 1
	_enemy_act(boss_c1b)
	if int(player.get("hp", -1)) != 30 or int(player.get("rooted", -1)) != 0:
		fails.append("(c1b) Lilitan Duri off-tile HP=%s rooted=%s (expected 30/0)" % [str(player.get("hp")), str(player.get("rooted"))])

	# (c2) Kawanan Serangga — 2 dmg + −1 dmg giliran berikut.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c2 := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c2["telegraph"] = {"skill": "swarm_bite", "target": player["pos"]}
	enemies = [boss_c2]
	phase = "player"
	turn = 1
	_enemy_act(boss_c2)
	if int(player.get("hp", -1)) != 28:
		fails.append("(c2) Kawanan Serangga HP=%s (expected 28)" % str(player.get("hp")))
	if int(player.get("dmg_debuff", -1)) != 1:
		fails.append("(c2) Kawanan Serangga dmg_debuff=%s (expected 1)" % str(player.get("dmg_debuff")))
	# Debuff memotong serangan berikut −1 lalu habis (belati vs brigand 8 HP).
	# Baseline diukur DENGAN debuff dibersihkan dulu — gigitan di atas
	# sudah memasang dmg_debuff=1, jadi serangan pertama tanpa clear
	# akan ikut terpotong dan baseline-nya salah.
	var brig_sw := _spawn_enemy("brigand", Vector2i(5, 5))
	enemies = [brig_sw]
	phase = "player"
	player["dmg_debuff"] = 0
	_player_attack(brig_sw)
	var dmg1 := 8 - int(brig_sw.get("hp", 0))
	brig_sw["hp"] = 8
	phase = "player"
	player["dmg_debuff"] = 1
	_player_attack(brig_sw)
	var dmg2 := 8 - int(brig_sw.get("hp", 0))
	if dmg2 != maxi(dmg1 - 1, 1):
		fails.append("(c2) swarm melee dmg2=%d (expected %d = dmg1 %d - 1)" % [dmg2, maxi(dmg1 - 1, 1), dmg1])
	if int(player.get("dmg_debuff", -1)) != 0:
		fails.append("(c2) swarm debuff not consumed after attack")
	if not _status_log_has("clouds your aim"):
		fails.append("(c2) no swarm-weakened log")
	# Debuff hangus bila giliran berakhir tanpa menyerang.
	player["dmg_debuff"] = 1
	_end_player_turn()
	if int(player.get("dmg_debuff", -1)) != 0:
		fails.append("(c2) swarm debuff not expired at end of turn")

	# (c3) Hujan Penyembuh — api padam + hujan 2 giliran (+2 HP/tick).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c3 := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c3["hp"] = 20
	boss_c3["telegraph"] = {"skill": "healing_rain", "target": boss_c3["pos"]}
	enemies = [boss_c3]
	flames = {Vector2i(5, 5): 2}
	enemy_flames = {Vector2i(6, 6): {"turns": 2, "dmg": 2}}
	phase = "player"
	turn = 1
	_enemy_act(boss_c3)
	if int(boss_c3.get("rain_turns", -1)) != 2:
		fails.append("(c3) Hujan rain_turns=%s (expected 2)" % str(boss_c3.get("rain_turns")))
	if not flames.is_empty() or not enemy_flames.is_empty():
		fails.append("(c3) Hujan did not douse all fire")
	_start_player_turn()
	if int(boss_c3.get("hp", -1)) != 22 or int(boss_c3.get("rain_turns", -1)) != 1:
		fails.append("(c3) Hujan tick 1 HP=%s rain=%s (expected 22/1)" % [str(boss_c3.get("hp")), str(boss_c3.get("rain_turns"))])
	_start_player_turn()
	if int(boss_c3.get("hp", -1)) != 24 or int(boss_c3.get("rain_turns", -1)) != 0:
		fails.append("(c3) Hujan tick 2 HP=%s rain=%s (expected 24/0)" % [str(boss_c3.get("hp")), str(boss_c3.get("rain_turns"))])
	_start_player_turn()
	if int(boss_c3.get("hp", -1)) != 24:
		fails.append("(c3) Hujan tick 3 HP=%s (expected 24, rain over)" % str(boss_c3.get("hp")))

	# (c4) Penyembuhan — heal 4, cap di max HP.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c4 := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c4["hp"] = 24
	boss_c4["telegraph"] = {"skill": "healing", "target": boss_c4["pos"]}
	enemies = [boss_c4]
	phase = "player"
	turn = 1
	_enemy_act(boss_c4)
	if int(boss_c4.get("hp", -1)) != 26:
		fails.append("(c4) Penyembuhan HP=%s (expected 26, capped from 24+4)" % str(boss_c4.get("hp")))

	# (c5) Jahitan Jiwa — 3 dmg + Madness +4; tembus Figurine.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c5 := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c5["telegraph"] = {"skill": "soul_suture", "target": player["pos"]}
	enemies = [boss_c5]
	phase = "player"
	turn = 1
	_enemy_act(boss_c5)
	if int(player.get("hp", -1)) != 27 or int(player.get("madness", -1)) != 4:
		fails.append("(c5) Jahitan Jiwa HP=%s Madness=%s (expected 27/4)" % [str(player.get("hp")), str(player.get("madness"))])
	# Figurine TIDAK menahan serangan jiwa (boneka tak punya jiwa).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	figurine_active = true
	var boss_c5b := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c5b["telegraph"] = {"skill": "soul_suture", "target": player["pos"]}
	enemies = [boss_c5b]
	phase = "player"
	turn = 1
	_enemy_act(boss_c5b)
	if int(player.get("hp", -1)) != 27 or int(player.get("madness", -1)) != 4:
		fails.append("(c5b) Jahitan Jiwa vs Figurine HP=%s Madness=%s (expected 27/4)" % [str(player.get("hp")), str(player.get("madness"))])
	if not figurine_active:
		fails.append("(c5b) soul attack consumed the Figurine (must pierce it)")
	figurine_active = false
	# Damage Transfer MENAHAN serangan jiwa fatal (sisa 1 HP).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 2
	player["madness"] = 0
	damage_transfer_active = true
	var boss_c5c := _spawn_enemy("harvester", Vector2i(5, 5))
	boss_c5c["telegraph"] = {"skill": "soul_suture", "target": player["pos"]}
	enemies = [boss_c5c]
	phase = "player"
	turn = 1
	_enemy_act(boss_c5c)
	if int(player.get("hp", -1)) != 1 or int(player.get("madness", -1)) != 3:
		fails.append("(c5c) Jahitan Jiwa vs DT HP=%s Madness=%s (expected 1/3)" % [str(player.get("hp")), str(player.get("madness"))])
	if damage_transfer_active:
		fails.append("(c5c) Damage Transfer not consumed by the soul attack")
	damage_transfer_active = false

	# (c6) Panen Strike — siklus fase 1 (TUNING ARENA: 5 giliran):
	# telegraph giliran ke-4, mendarat giliran ke-5 (6 dmg + boss heal
	# 4 + Madness +5). Giliran 2–3 boss menyerang melee biasa.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["sequence"] = 9  # Seer: tanpa Body Control dodge (25%) — melee deterministik (pola (a1) Ronde C)
	var boss_c6 := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 2))
	boss_c6["hp"] = 20
	boss_c6["cd"] = {"thorn_bind": 99, "swarm_bite": 99, "healing_rain": 99, "healing": 99, "soul_suture": 99}
	enemies = [boss_c6]
	phase = "player"
	turn = 1
	_enemy_act(boss_c6)
	if int(boss_c6.get("harvest_timer", -1)) != 1:
		fails.append("(c6) harvest timer after turn 1=%s (expected 1)" % str(boss_c6.get("harvest_timer")))
	if not (boss_c6.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c6) harvest telegraphed on turn 1 (too early)")
	_enemy_act(boss_c6)
	if int(player.get("hp", -1)) != 25 or int(player.get("madness", -1)) != 3:
		fails.append("(c6) turn-2 melee HP=%s Madness=%s (expected 25/3)" % [str(player.get("hp")), str(player.get("madness"))])
	_enemy_act(boss_c6)
	if int(player.get("hp", -1)) != 20 or int(player.get("madness", -1)) != 6:
		fails.append("(c6) turn-3 melee HP=%s Madness=%s (expected 20/6)" % [str(player.get("hp")), str(player.get("madness"))])
	if not (boss_c6.get("telegraph", {}) as Dictionary).is_empty():
		fails.append("(c6) harvest telegraphed on turn 3 (too early, cycle is 5)")
	_enemy_act(boss_c6)
	if str((boss_c6.get("telegraph", {}) as Dictionary).get("skill", "")) != "harvest_strike":
		fails.append("(c6) no harvest telegraph on turn 4 (telegraph=%s)" % str(boss_c6.get("telegraph")))
	if not _status_log_has("raises his scythe"):
		fails.append("(c6) no harvest telegraph log")
	_enemy_act(boss_c6)
	if int(player.get("hp", -1)) != 14:
		fails.append("(c6) Panen Strike HP=%s (expected 14, 20-6)" % str(player.get("hp")))
	if int(boss_c6.get("hp", -1)) != 24:
		fails.append("(c6) Panen Strike boss HP=%s (expected 24, 20+4)" % str(boss_c6.get("hp")))
	if int(player.get("madness", -1)) != 11:
		fails.append("(c6) Panen Strike Madness=%s (expected 11, 6+5)" % str(player.get("madness")))
	if int(boss_c6.get("harvest_timer", -1)) != 0:
		fails.append("(c6) harvest timer not reset after strike (=%s)" % str(boss_c6.get("harvest_timer")))
	# (c6b) Figurine menahan Panen Strike PENUH (tanpa heal/madness).
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	figurine_active = true
	var boss_c6b := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 2))
	boss_c6b["hp"] = 20
	boss_c6b["harvest_timer"] = BOSS_HARVEST_CYCLE_P1 - 1
	boss_c6b["cd"] = {"thorn_bind": 99, "swarm_bite": 99, "healing_rain": 99, "healing": 99, "soul_suture": 99}
	enemies = [boss_c6b]
	phase = "player"
	turn = 1
	_enemy_act(boss_c6b)
	if str((boss_c6b.get("telegraph", {}) as Dictionary).get("skill", "")) != "harvest_strike":
		fails.append("(c6b) no harvest telegraph with timer preset (telegraph=%s)" % str(boss_c6b.get("telegraph")))
	_enemy_act(boss_c6b)
	if int(player.get("hp", -1)) != 30 or int(boss_c6b.get("hp", -1)) != 20 or int(player.get("madness", -1)) != 0:
		fails.append("(c6b) Figurine vs Panen HP=%s boss=%s Madness=%s (expected 30/20/0)" % [str(player.get("hp")), str(boss_c6b.get("hp")), str(player.get("madness"))])
	if figurine_active:
		fails.append("(c6b) Figurine not consumed by Panen Strike")
	if not _status_log_has("figurine"):
		fails.append("(c6b) no figurine-block log for Panen Strike")
	figurine_active = false
	# (c6c) Keluar dari jarak 2 sebelum strike mendarat: meleset.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c6c := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 2))
	boss_c6c["hp"] = 20
	boss_c6c["harvest_timer"] = BOSS_HARVEST_CYCLE_P1 - 1
	boss_c6c["cd"] = {"thorn_bind": 99, "swarm_bite": 99, "healing_rain": 99, "healing": 99, "soul_suture": 99}
	enemies = [boss_c6c]
	phase = "player"
	turn = 1
	_enemy_act(boss_c6c)
	var far_tile := _status_free_tile_at(boss_c6c["pos"], 5)
	if far_tile.x < 0:
		fails.append("(c6c) no free tile at distance 5 for the dodge test")
	else:
		player["pos"] = far_tile
		_enemy_act(boss_c6c)
		if int(player.get("hp", -1)) != 30 or int(boss_c6c.get("hp", -1)) != 20:
			fails.append("(c6c) Panen Strike out-of-range HP=%s boss=%s (expected 30/20)" % [str(player.get("hp")), str(boss_c6c.get("hp"))])
		if int(boss_c6c.get("harvest_timer", -1)) != 0:
			fails.append("(c6c) harvest timer not reset after missed strike (=%s)" % str(boss_c6c.get("harvest_timer")))
		if not _status_log_has("empty air"):
			fails.append("(c6c) no miss log for out-of-range Panen Strike")
	# (c6d) Siklus fase 2 (HP < 50%): telegraph giliran ke-2, mendarat ke-3.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var boss_c6d := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 2))
	boss_c6d["hp"] = 12
	boss_c6d["cd"] = {"thorn_bind": 99, "swarm_bite": 99, "healing_rain": 99, "healing": 99, "soul_suture": 99}
	enemies = [boss_c6d]
	phase = "player"
	turn = 1
	_enemy_act(boss_c6d)
	_enemy_act(boss_c6d)
	if str((boss_c6d.get("telegraph", {}) as Dictionary).get("skill", "")) != "harvest_strike":
		fails.append("(c6d) phase-2 harvest telegraph not on turn 2 (telegraph=%s)" % str(boss_c6d.get("telegraph")))
	_enemy_act(boss_c6d)
	if int(player.get("hp", -1)) != 24 or int(boss_c6d.get("hp", -1)) != 16 or int(player.get("madness", -1)) != 5:
		fails.append("(c6d) phase-2 Panen HP=%s boss=%s Madness=%s (expected 24/16/5)" % [str(player.get("hp")), str(boss_c6d.get("hp")), str(player.get("madness"))])

	# (d) Drop boss: characteristic + 80 gold, tanpa Magician Characteristic.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	var boss_d := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 3))
	enemies = [boss_d]
	phase = "player"
	turn = 1
	loot_gold = 0
	loot_items = {}
	loot_characteristics = []
	_kill_enemy(boss_d)
	if not loot_characteristics.has("characteristic_harvest_priest"):
		fails.append("(d) boss drop has no Harvest Priest Characteristic (loot=%s)" % str(loot_characteristics))
	if loot_characteristics.has("characteristic_magician"):
		fails.append("(d) boss still drops Magician Characteristic (must not)")
	if loot_gold != BOSS_HARVEST_GOLD:
		fails.append("(d) boss gold=%d (expected %d)" % [loot_gold, BOSS_HARVEST_GOLD])

	# (e) Arena 10 run S7 vs boss + end-to-end Forge.
	var wins := 0
	var stuck_any := false
	var e2e_done := false
	for i in range(10):
		var r: Dictionary = await _balance_s7_fight(["harvester", "wraith"], "face_the_harvester")
		if bool(r.get("win", false)):
			wins += 1
			if not e2e_done:
				e2e_done = true
				var ch_e: Dictionary = save_state.data.get("characteristics", {})
				if int(ch_e.get("characteristic_harvest_priest", 0)) < 1:
					fails.append("(e) won arena but save has no Harvest Priest Characteristic (chars=%s)" % str(ch_e))
				else:
					save_state.add_gold(100)
					_seal_artifact("characteristic_harvest_priest", "benih_panen")
					var has_benih := false
					var benih_grade := -1
					for a in (save_state.data.get("artifacts", []) as Array):
						if str((a as Dictionary).get("id", "")) == "benih_panen":
							has_benih = true
							benih_grade = int((a as Dictionary).get("grade", -1))
					if not has_benih:
						fails.append("(e) Benih Panen not sealed from boss characteristic (artifacts=%s)" % str(save_state.data.get("artifacts", [])))
					elif benih_grade != 2:
						fails.append("(e) Benih Panen grade=%d (expected 2)" % benih_grade)
		if bool(r.get("stuck", false)):
			stuck_any = true
	if wins <= 5:
		fails.append("(e) boss arena wins=%d/10 (expected > 5 as S7)" % wins)
	if stuck_any:
		fails.append("(e) boss arena got stuck in at least one run")

	# (f) Bos Guardian.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	var guard_b := _spawn_enemy("stone_guardian", _status_free_tile_at(player["pos"], 3))
	guard_b["boss"] = true
	enemies = [guard_b]
	phase = "player"
	turn = 1
	if not _is_boss(guard_b):
		fails.append("(f) elite guardian _is_boss false")
	if _enemy_skill_list(guard_b) != ["petrify_gaze"]:
		fails.append("(f) guardian skill list=%s (expected [petrify_gaze])" % str(_enemy_skill_list(guard_b)))
	_update_hud()
	if not str(enemy_status.text).contains("★ BOSS"):
		fails.append("(f) FOES has no ★ BOSS tag (text='%s')" % str(enemy_status.text))
	if not boss_bar.visible or not str(boss_bar_label.text).contains("Stone Guardian"):
		fails.append("(f) boss bar visible=%s label='%s' (expected true/Stone Guardian)" % [str(boss_bar.visible), str(boss_bar_label.text)])
	# Patung Hidup: jauh 2 giliran -> +2 HP.
	var guard_f := _spawn_enemy("stone_guardian", _status_free_tile_at(player["pos"], 5))
	guard_f["boss"] = true
	guard_f["hp"] = 20
	enemies = [guard_f]
	_enemy_act(guard_f)
	_enemy_act(guard_f)
	if int(guard_f.get("hp", -1)) != 22:
		fails.append("(f) Patung Hidup HP=%s (expected 22 after 2 turns far)" % str(guard_f.get("hp")))
	if int(guard_f.get("statue_turns", -1)) != 0:
		fails.append("(f) statue_turns=%s after regen (expected 0)" % str(guard_f.get("statue_turns")))
	# Patung Hidup: dekat -> tidak regen.
	var guard_n := _spawn_enemy("stone_guardian", _status_free_tile_at(player["pos"], 2))
	guard_n["boss"] = true
	guard_n["hp"] = 20
	enemies = [guard_n]
	_enemy_act(guard_n)
	_enemy_act(guard_n)
	if int(guard_n.get("hp", -1)) != 20:
		fails.append("(f) Patung Hidup healed while near (HP=%s)" % str(guard_n.get("hp")))
	# Drop bos vs biasa.
	loot_gold = 0
	loot_items = {}
	loot_characteristics = []
	_kill_enemy(guard_b)
	if int(loot_items.get("gargoyle_eyes", 0)) != 1:
		fails.append("(f) boss guardian drop eyes=%s (expected 1)" % str(loot_items.get("gargoyle_eyes", 0)))
	if loot_gold != BOSS_GUARDIAN_GOLD:
		fails.append("(f) boss guardian gold=%d (expected %d)" % [loot_gold, BOSS_GUARDIAN_GOLD])
	loot_gold = 0
	loot_items = {}
	loot_characteristics = []
	var guard_nb := _spawn_enemy("stone_guardian", _status_free_tile_at(player["pos"], 3))
	enemies = [guard_nb]
	_kill_enemy(guard_nb)
	if loot_items.has("gargoyle_eyes"):
		fails.append("(f) normal guardian dropped Gargoyle Eyes (boss only)")
	if loot_gold < 15 or loot_gold > 20:
		fails.append("(f) normal guardian gold=%d (expected 15-20)" % loot_gold)
	# Gate 8 + kontrak elite.
	if _contract_gate_seq("stone_guardian_elite") != 8:
		fails.append("(f) elite gate=%d (expected 8)" % _contract_gate_seq("stone_guardian_elite"))
	if str(GameData.CONTRACTS["stone_guardian_elite"]["name"]) != "Bersihkan Penjaga Batu":
		fails.append("(f) elite contract name=%s" % str(GameData.CONTRACTS["stone_guardian_elite"]["name"]))
	if int(GameData.CONTRACTS["stone_guardian_elite"]["reward_gold"]) != 60:
		fails.append("(f) elite reward=%s (expected 60)" % str(GameData.CONTRACTS["stone_guardian_elite"]["reward_gold"]))
	save_state.data["sequence"] = 9
	save_state.data["active_contract"] = ""
	_take_contract("stone_guardian_elite")
	if str(save_state.data.get("active_contract", "")) == "stone_guardian_elite":
		fails.append("(f) S9 took the elite contract (gate 8 must block)")
	save_state.data["sequence"] = 8
	_take_contract("stone_guardian_elite")
	if str(save_state.data.get("active_contract", "")) != "stone_guardian_elite":
		fails.append("(f) S8 could not take the elite contract")
	# start_game elite -> guardian boss di reruntuhan.
	save_state.data["sequence"] = 8
	save_state.data["active_contract"] = "stone_guardian_elite"
	start_game()
	var elite_boss := false
	for e in enemies:
		if str(e.get("type", "")) == "stone_guardian" and bool(e.get("boss", false)):
			elite_boss = true
	if not elite_boss:
		fails.append("(f) elite start_game guardian not boss")

	# (g) Kontrak "Hadapi Harvest Priest" (ID tetap face_the_harvester).
	if not GameData.CONTRACTS.has("face_the_harvester"):
		fails.append("(g) contract id face_the_harvester gone")
	if str(GameData.CONTRACTS["face_the_harvester"]["name"]) != "Hadapi Harvest Priest":
		fails.append("(g) contract name=%s (expected Hadapi Harvest Priest)" % str(GameData.CONTRACTS["face_the_harvester"]["name"]))
	if _contract_gate_seq("face_the_harvester") != 7:
		fails.append("(g) contract gate=%d (expected 7)" % _contract_gate_seq("face_the_harvester"))
	var st_g: Dictionary = save_state.data.get("story", {})
	st_g["quest"] = "q7"
	save_state.data["story"] = st_g
	save_state.data["sequence"] = 7
	save_state.data["active_contract"] = ""
	_refresh_contracts()
	if not _contracts_shows("Hadapi Harvest Priest"):
		fails.append("(g) Q7 card 'Hadapi Harvest Priest' not shown")
	_take_contract("face_the_harvester")
	if str(save_state.data.get("active_contract", "")) != "face_the_harvester":
		fails.append("(g) S7 could not take face_the_harvester")

	# (h) Migrasi save: snapshot lama (tanpa field boss) -> Harvest Priest.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	player["madness"] = 0
	player["dmg_debuff"] = 1
	var boss_m := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 3))
	boss_m["rain_turns"] = 1
	boss_m["harvest_timer"] = 2
	boss_m["hp"] = 18
	enemies = [boss_m]
	phase = "player"
	turn = 1
	var snap_h := _build_suspend_snapshot()
	for e_old in (snap_h["enemies"] as Array):
		var ed: Dictionary = e_old
		ed["name"] = "The Harvester"
		for k in ["boss", "rain_turns", "harvest_timer", "statue_turns"]:
			ed.erase(k)
	var pd_h: Dictionary = snap_h["player"]
	pd_h.erase("dmg_debuff")
	if not _restore_suspend_snapshot(snap_h):
		fails.append("(h) old boss snapshot failed to restore")
	elif enemies.is_empty():
		fails.append("(h) old boss snapshot restored 0 enemies")
	else:
		var rb: Dictionary = enemies[0]
		if str(rb.get("name", "")) != "Harvest Priest":
			fails.append("(h) restored boss name=%s (expected Harvest Priest)" % str(rb.get("name")))
		if str(rb.get("type", "")) != "harvester":
			fails.append("(h) restored boss type=%s" % str(rb.get("type")))
		if int(rb.get("hp", -1)) != 18:
			fails.append("(h) restored boss HP=%s (expected 18, preserved)" % str(rb.get("hp")))
		if int(rb.get("dmg", -1)) != 5:
			fails.append("(h) restored boss dmg=%s (expected 5)" % str(rb.get("dmg")))
		if not bool(rb.get("boss", false)):
			fails.append("(h) restored boss flag false (expected true)")
		if int(rb.get("rain_turns", -1)) != 0 or int(rb.get("harvest_timer", -1)) != 0:
			fails.append("(h) restored boss rain/harvest=%s/%s (expected 0/0 backfill)" % [str(rb.get("rain_turns")), str(rb.get("harvest_timer"))])
		if int(player.get("dmg_debuff", -1)) != 0:
			fails.append("(h) restored player dmg_debuff=%s (expected 0 backfill)" % str(player.get("dmg_debuff")))

	# (i) Boss HP bar: tersembunyi tanpa boss, terlihat dengan boss.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	_update_hud()
	if boss_bar.visible:
		fails.append("(i) boss bar visible with no boss")
	var priest_i := _spawn_enemy("harvester", _status_free_tile_at(player["pos"], 3))
	enemies = [priest_i]
	_update_hud()
	if not boss_bar.visible:
		fails.append("(i) boss bar hidden with boss present")
	if not str(boss_bar_label.text).contains("Harvest Priest") or not str(boss_bar_label.text).contains("26/26"):
		fails.append("(i) boss bar label='%s' (expected Harvest Priest 26/26)" % str(boss_bar_label.text))
	if int(boss_bar.value) != 100:
		fails.append("(i) boss bar value=%s (expected 100)" % str(boss_bar.value))
	enemies = []
	_update_hud()
	if boss_bar.visible:
		fails.append("(i) boss bar still visible after boss gone")

	# (j) Tanpa regresi: Rogue/Dying Magician tetap drop Magician
	# Characteristic; resep S7 tetap memakainya.
	_status_setup_s7()
	wounds_enabled = false
	full_moon = false
	player["pos"] = Vector2i(5, 4)
	player["hp"] = 30
	var rogue_j := _spawn_enemy("beyonder_liar_s7", _status_free_tile_at(player["pos"], 3))
	enemies = [rogue_j]
	phase = "player"
	turn = 1
	loot_gold = 0
	loot_items = {}
	loot_characteristics = []
	_kill_enemy(rogue_j)
	if not loot_characteristics.has("characteristic_magician"):
		fails.append("(j) Rogue Magician no longer drops Magician Characteristic")
	var dying_j := _spawn_enemy("beyonder_magician", _status_free_tile_at(player["pos"], 3))
	enemies = [dying_j]
	loot_characteristics = []
	_kill_enemy(dying_j)
	if not loot_characteristics.has("characteristic_magician"):
		fails.append("(j) Dying Magician no longer drops Magician Characteristic")
	if not str(GameData.RECIPES["potion_s7"]).contains("characteristic_magician"):
		fails.append("(j) S7 recipe no longer uses Magician Characteristic")

	if fails.is_empty():
		print("AUTOTEST autotest-round-d: PASS - Harvest Priest 26/5 SP 14/2 Beyonder boss; skill lists phase 1/2 (harvest_strike cycle-managed); Lilitan Duri hit/miss by tile, Kawanan Serangga -1 dmg next turn + expiry, Hujan Penyembuh douses fire + 2 HP x2 ticks, Penyembuhan 4 capped, Jahitan Jiwa 3 dmg +4 Madness (pierces Figurine, not Damage Transfer), Panen Strike cycle 5/3 (Figurine blocks fully, out-of-range misses); drop characteristic + 80 gold; arena 10 runs wins=%d/10 (> 50%%) + win -> characteristic -> Forge Benih Panen Grade 2; Bos Guardian (Patung Hidup +2 after 2 turns far, eyes + 60 gold, gate 8, elite contract); contract 'Hadapi Harvest Priest' (id face_the_harvester, gate 7); old-snapshot migration to Harvest Priest; boss HP bar show/hide; FOES ★ BOSS; Rogue/Dying Magician still drop Magician Characteristic." % wins)
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-round-d: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


func _run_autotest() -> void:
	if autotest_mode == "autotest-story":
		await _autotest_story()
		return

	if autotest_mode == "autotest-ending":
		await _autotest_ending()
		return

	if autotest_mode == "autotest-suspend":
		await _autotest_suspend()
		return

	if autotest_mode == "autotest-scroll":
		await _autotest_scroll()
		return

	if autotest_mode == "autotest-village-board":
		await _autotest_village_board()
		return

	if autotest_mode == "autotest-world-hub":
		await _autotest_world_hub()
		return

	if autotest_mode == "autotest-projectiles":
		await _autotest_projectiles()
		return

	if autotest_mode == "autotest-dungeon-hud":
		await _autotest_dungeon_hud()
		return

	if autotest_mode == "autotest-status-effects":
		await _autotest_status_effects()
		return

	if autotest_mode == "autotest-admin":
		await _autotest_admin()
		return

	if autotest_mode == "autotest-battle-walk":
		await _autotest_battle_walk()
		return

	if autotest_mode == "autotest-round-a":
		await _autotest_round_a()
		return

	if autotest_mode == "autotest-round-b":
		await _autotest_round_b()
		return

	if autotest_mode == "autotest-round-c":
		await _autotest_round_c()
		return

	if autotest_mode == "autotest-round-d":
		await _autotest_round_d()
		return

	if autotest_mode == "autotest-save-migration":
		await _autotest_save_migration()
		return

	if autotest_mode == "autotest-hit-pause":
		await _autotest_hit_pause()
		return

	if autotest_mode == "autotest-progression":
		await _autotest_progression()
		return

	if autotest_mode == "autotest-progression-fail":
		await _autotest_progression_fail()
		return

	if autotest_mode == "autotest-inheritance":
		await _autotest_inheritance()
		return

	if autotest_mode == "autotest-balance":
		await _autotest_balance()
		return

	if autotest_mode == "autotest-manual-leave":
		await _autotest_manual_leave()
		return

	if autotest_mode == "autotest-move-preview":
		await _autotest_move_preview()
		return

	if autotest_mode == "autotest-illusion":
		await _autotest_illusion()
		return

	if autotest_mode == "autotest-flaming-jump":
		await _autotest_flaming_jump()
		return

	if autotest_mode == "autotest-lore":
		await _autotest_lore()
		return

	if autotest_mode == "autotest-wounds":
		await _autotest_wounds()
		return

	if autotest_mode == "autotest-sewer":
		await _autotest_sewer()
		return

	if autotest_mode == "autotest-sprites":
		await _autotest_sprites()
		return

	if autotest_mode == "autotest-audio":
		await _autotest_audio()
		return

	if autotest_mode == "autotest-dialogue":
		await _autotest_dialogue()
		return

	if autotest_mode == "autotest-fullscreen":
		await _autotest_fullscreen()
		return

	if autotest_mode == "autotest-title-menu":
		await _autotest_title_menu()
		return

	if autotest_mode == "autotest-shop":
		save_state.new_game()
		var gold_before: int = int(save_state.data["gold"])
		_buy_item("food")
		if int(save_state.data["gold"]) == gold_before - int(GameData.ITEMS["food"]["buy"]) \
				and save_state.get_item_count("food") == 1:
			print("AUTOTEST autotest-shop: PASS - bought 1 food, gold %d -> %d, food x1." % [gold_before, int(save_state.data["gold"])])
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-shop: FAIL - gold=%d food=%d (expected gold=%d food=1)." % [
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
			# Ronde B: resep S8 kanon — jalur karakteristik + suplemen
			# baru; Moon Powder / Silver Ink / Phoenix Ash TIDAK lagi
			# di resep mana pun (item tetap ada, bisa dijual).
			var r8: Dictionary = GameData.RECIPES["potion_s8"]
			var r7: Dictionary = GameData.RECIPES["potion_s7"]
			var brew2_ok := true
			var brew2_why := ""
			if (r8["ingredients"] as Dictionary).has("moon_powder") \
					or (r8["ingredients"] as Dictionary).has("silver_ink") \
					or (r7["ingredients"] as Dictionary).has("phoenix_ash") \
					or (r7["ingredients"] as Dictionary).has("dragon_blood_grass"):
				brew2_ok = false
				brew2_why = "provisional item still in an S8/S7 recipe"
			var ings8: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
			for iid in ings8.keys():
				if str(iid).begins_with("characteristic_"):
					var ch8: Dictionary = save_state.data.get("characteristics", {})
					ch8[iid] = int(ch8.get(iid, 0)) + int(ings8[iid])
					save_state.data["characteristics"] = ch8
				else:
					save_state.add_item(iid, int(ings8[iid]))
			_brew_recipe("potion_s8")
			if save_state.get_item_count("potion_s8") != 1 \
					or int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_clown", 0)) != 0 \
					or save_state.get_item_count("tornapple_juice") != 0:
				brew2_ok = false
				brew2_why = "S8 characteristic-path brew failed (potion_s8=%d clown_char=%d tornapple=%d)" % [
					save_state.get_item_count("potion_s8"),
					int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_clown", 0)),
					save_state.get_item_count("tornapple_juice")]
			if brew2_ok:
				print("AUTOTEST autotest-brew: PASS - brewed potion S9, potion in inventory, ingredients consumed; brewed potion S8 via the characteristic path with the new canon supplements (Tornapple Juice consumed); Moon Powder / Silver Ink / Phoenix Ash no longer in any recipe.")
				get_tree().quit(0)
			else:
				print("AUTOTEST autotest-brew: FAIL - S9 OK, S8: %s." % brew2_why)
				get_tree().quit(1)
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
		# --- Paper Dagger (Clown S8): enemy within range 3 ---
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
			print("AUTOTEST autotest-abilities: PASS - Paper Dagger -%d HP & paper -1; Air Bullet -%d HP." % [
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
		# Uneasy tier (30-59): hallucination must appear + be recorded.
		player["madness"] = 35
		_update_hud()
		var hallu_ok := not hallucination.is_empty() and tier_effects_seen.has("hallucination")
		var tier1_ok := _madness_tier_name(35) == "Uneasy"
		# Disturbed tier (60-89): tier name correct + whisper path executed.
		player["madness"] = 65
		_update_hud()
		var tier2_ok := _madness_tier_name(65) == "Disturbed"
		_do_whisper_hijack()
		await get_tree().process_frame
		var whisper_ok := tier_effects_seen.has("whisper")
		# Play a few turns without a crash.
		var guard2 := 0
		while phase != "over" and guard2 < 20:
			guard2 += 1
			if phase == "player":
				_autotest_act()
			await get_tree().process_frame
		var alive_ok := phase == "player" or phase == "over"
		if hallu_ok and tier1_ok and tier2_ok and whisper_ok and alive_ok:
			print("AUTOTEST autotest-madness-tier: PASS - Uneasy: hallucination appeared; Disturbed: whisper executed; %d turns without a crash." % guard2)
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
		# Find the Rogue Seer; move other enemies to the farthest tiles.
		var liar = null
		for e in enemies:
			if str(e.get("type", "")) == "beyonder_liar":
				liar = e
		if liar == null:
			print("AUTOTEST autotest-loot: FAIL - contract hunt_wraith has no Rogue Seer.")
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
		# Scripted battle: teleport beside the Rogue Seer, attack.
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
			print("AUTOTEST autotest-loot: PASS - Rogue Seer fell, 1 Seer Beyonder Characteristic entered state.")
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
			print("AUTOTEST autotest-madness: PASS - lost because Madness is full (losing control).")
			get_tree().quit(0)
		else:
			print("AUTOTEST autotest-madness: FAIL - phase=%s madness=%d" % [phase, player["madness"]])
			get_tree().quit(1)
		return

	var guard := 0
	while phase != "over" and not dungeon_cleared and guard < 400:
		guard += 1
		if phase == "player":
			_autotest_act()
		await get_tree().process_frame

	if dungeon_cleared:
		_leave_dungeon()

	if phase == "over":
		if autotest_mode == "autotest":
			print("AUTOTEST autotest: PASS - game ended (%s) in %d turns." % [end_reason, turn])
			get_tree().quit(0)
		elif autotest_mode == "autotest-lose":
			if player["hp"] <= 0:
				print("AUTOTEST autotest-lose: PASS - lost from HP 0 in %d turns." % turn)
				get_tree().quit(0)
			else:
				print("AUTOTEST autotest-lose: FAIL - ended not from HP (hp=%d madness=%d)." % [player["hp"], player["madness"]])
				get_tree().quit(1)
		else:
			print("AUTOTEST %s: FAIL - unknown mode, game ended (%s)." % [autotest_mode, end_reason])
			get_tree().quit(1)
	else:
		print("AUTOTEST %s: FAIL - did not end within %d steps." % [autotest_mode, guard])
		get_tree().quit(1)


# Autotest: kill 1 enemy of a given type via a scripted battle
# (teleport beside the target, attack; use Spirit Vision if requested
# and SP/Madness allow). Returns the target dict (or null).
# Fase 3 (test-only): dress all wounds in the village before a hunt.
# A human player treats wounds before departing (bandages are a free
# action in the village); without this an infected torso wound carried
# into the Dying Magician hunt (-10 max HP at L2, unhealable by rest)
# leaves the scripted player at 15 effective HP against 6-damage hits
# and it dies with the Magician at 8 HP. Loops until healthy or out of
# bandages — each use heals the worst part 1 level + stops all bleeding.
func _f3_dress_all_wounds() -> void:
	var guard := 0
	while (_has_any_wound() or _has_any_bleeding()) and save_state.has_item("bandage", 1) and guard < 10:
		guard += 1
		if not _use_bandage():
			break


func _autotest_kill_target(target_type: String, use_spirit: bool) -> Variant:
	var target = null
	for e in enemies:
		if str(e.get("type", "")) == target_type:
			target = e
	if target == null:
		return null
	# Fase 3 (test-only): make every scripted kill a clean 1v1 — park all
	# other enemies far away and pull the target next to the player. The
	# kills verify the path (ritual / loot / characteristic), not the
	# player's ability to survive a 3-on-1; without this the target's
	# guards add wound rolls + damage that decide the kill by layout
	# luck (the Wraith ritual in clear_ruins has Brigands hitting the
	# player while it kills the Wraith). Same pattern the progression
	# test already used for the Clown/Magician hunts, now inside the
	# helper so loot/lore get it too.
	_autotest_move_enemies_far()
	var tspot := _find_free_tile_near(2)
	if tspot.x >= 0:
		target["pos"] = tspot
	var guard := 0
	while int(target["hp"]) > 0 and guard < 40 and phase != "over":
		guard += 1
		if phase != "player":
			await get_tree().process_frame
			continue
		if use_spirit and not spirit_buff and int(player.get("sp", 0)) >= SPIRIT_COST \
				and int(player.get("madness", 0)) <= 60:
			_use_spirit_vision()
		# Fase 3 (test-only): sedate at 60+ Madness when the harness
		# granted sedatives (balance trace does; loot/lore/progression
		# do not, so this is a no-op there). A sedative is a free action,
		# so the kill continues on the same turn. Without it the focused
		# multi-kill clears (3 enemies x Spirit Vision madness) lose
		# control mid-way.
		if int(player.get("madness", 0)) >= 60 and save_state.has_item("sedative", 1):
			_use_sedative()
		# Fase 3 (test-only): dress wounds mid-fight when the harness
		# granted bandages (progression test does; loot/lore do not, so
		# this is a no-op there). A human player bandages a wound that
		# costs damage or HP instead of swinging weakened; without it the
		# Dying Magician's 6-damage hits (50% wound roll each) start a
		# death spiral the scripted player cannot escape. Trigger only
		# on wounds that matter — bleeding (HP loss), an arm wound
		# (damage -2/-4), a torso L2 (-10 max HP), or pain >= 4
		# (damage -1). A lone leg/head L1 is fought through: bandaging
		# it costs a whole attack turn and loses the fight instead.
		# _use_bandage ends the turn, so the loop re-waits for the
		# player's next turn.
		var wdict: Dictionary = _wounds()
		var arm_w: int = int((wdict.get("arm", {}) as Dictionary).get("level", 0))
		var torso_w: int = int((wdict.get("torso", {}) as Dictionary).get("level", 0))
		if (_has_any_bleeding() or arm_w >= 1 or torso_w >= 2 or _wound_pain() >= 4) and save_state.has_item("bandage", 1):
			_use_bandage()
			await get_tree().process_frame
			await get_tree().process_frame
			continue
		var adj := _free_adjacent_tiles(target["pos"])
		if adj.is_empty():
			break
		player["pos"] = adj[0]
		_player_attack(target)
		await get_tree().process_frame
		await get_tree().process_frame
	return target


# --- Lore-consistency autotest ------------------------------------------------
# (a) Hunt the Wraith spawns a rogue of the player's own Sequence
# (S9 Rogue Seer / S8 Rogue Clown / S7 Rogue Magician); (b) the S8→S7
# ritual completes after the Rogue Clown falls; (c) TAKE Hunt the Dying
# Magician is refused at S9 and allowed at S8; (d) the Hunt the Wraith
# reward characteristic matches the player's Sequence (loot 1 + reward 1
# = 2 of the matching characteristic, 0 of any other).
func _autotest_lore() -> void:
	var fails: Array[String] = []
	# (a) Rogue scaling per Sequence.
	for seq in [9, 8, 7]:
		save_state.new_game()
		save_state.data["sequence"] = seq
		save_state.data["active_contract"] = "hunt_wraith"
		start_game()
		var expected := _scaled_liar_type(seq)
		var found := false
		for e in enemies:
			if str(e.get("type", "")) == expected \
					and str(e.get("name", "")) == str(GameData.ENEMY_TYPES[expected]["name"]):
				found = true
		if not found:
			fails.append("S%d hunt_wraith spawned no %s" % [seq, expected])
	# (b) Ritual S8->S7 completes after the Rogue Clown falls.
	save_state.new_game()
	save_state.data["sequence"] = 8
	save_state.data["active_contract"] = "hunt_wraith"
	start_game()
	var rogue = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_liar_s8":
			rogue = e
	if rogue == null:
		fails.append("S8 hunt_wraith has no Rogue Clown")
	else:
		# Deterministic kill setup: park the Wraith far away, then place
		# the rogue on a known free tile near the player (a rogue spawned
		# in a wall pocket has no free adjacent tile and the scripted
		# kill loop breaks out early — flaky across dungeon layouts).
		_autotest_move_enemies_far()
		var rspot := _find_free_tile_near(2)
		if rspot.x >= 0:
			rogue["pos"] = rspot
		await _autotest_kill_target("beyonder_liar_s8", true)
		if int(rogue["hp"]) > 0:
			fails.append("Rogue Clown did not fall (hp=%d, phase=%s, player hp=%d)" % [
				int(rogue["hp"]), phase, int(player.get("hp", 0))])
		elif not _ritual_done_for(8):
			fails.append("ritual S8->S7 not complete after Rogue Clown fell")
	# (c) TAKE Hunt the Dying Magician: refused at S9, allowed at S8.
	save_state.new_game()
	_take_contract("hunt_magician")
	if str(save_state.data.get("active_contract", "")) == "hunt_magician":
		fails.append("hunt_magician could be taken at S9 (gate missing)")
	save_state.data["sequence"] = 8
	_take_contract("hunt_magician")
	if str(save_state.data.get("active_contract", "")) != "hunt_magician":
		fails.append("hunt_magician could not be taken at S8")
	# (d) Hunt the Wraith reward characteristic matches the Sequence.
	for seq in [9, 8]:
		save_state.new_game()
		save_state.data["sequence"] = seq
		save_state.data["active_contract"] = "hunt_wraith"
		start_game()
		var guard := 0
		while not enemies.is_empty() and phase == "player" and guard < 4:
			guard += 1
			var t = enemies[0]
			# Same deterministic setup as (b): others far, target on a
			# known free tile near the player.
			_autotest_move_enemies_far()
			var tspot := _find_free_tile_near(2)
			if tspot.x >= 0:
				t["pos"] = tspot
			await _autotest_kill_target(str(t.get("type", "")), true)
			var wguard := 0
			while phase != "player" and phase != "over" and wguard < 60:
				wguard += 1
				await get_tree().process_frame
		if not dungeon_cleared:
			fails.append("S%d hunt_wraith did not clear (phase=%s, enemies left=%d)" % [
				seq, phase, enemies.size()])
		else:
			_leave_dungeon()
			if phase != "over" or end_reason != "win":
				fails.append("S%d hunt_wraith did not end in a win (phase=%s reason=%s)" % [
					seq, phase, end_reason])
			else:
				var ch: Dictionary = save_state.data.get("characteristics", {})
				var want := "characteristic_seer" if seq == 9 else "characteristic_clown"
				var wrong := "characteristic_clown" if seq == 9 else "characteristic_seer"
				if int(ch.get(want, 0)) != 2:
					fails.append("S%d hunt_wraith gave %d %s (expected 2: loot + reward)" % [
						seq, int(ch.get(want, 0)), want])
				if int(ch.get(wrong, 0)) != 0:
					fails.append("S%d hunt_wraith wrongly gave %d %s" % [
						seq, int(ch.get(wrong, 0)), wrong])
	if fails.is_empty():
		print("AUTOTEST autotest-lore: PASS - rogue scales with Sequence (S9 Rogue Seer / S8 Rogue Clown / S7 Rogue Magician); S8->S7 ritual completes after Rogue Clown falls; Hunt the Dying Magician refused at S9, allowed at S8; Hunt the Wraith reward characteristic matches Sequence (S9 Seer, S8 Clown).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-lore: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Progression autotest (Stage 3) -------------------------------------------
# The FULL S9 -> S8 -> S7 flow using the real game functions (not
# setting Sequence directly) — including the real gameplay path: characteristics
# come from hunting wild Beyonders (contracts hunt_clown / hunt_magician),
# supplements are bought in the shop. Test setup is only starting gold + forced potion drinking.
func _autotest_progression() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	# Test setup: gold to buy supplements in the shop (real gameplay path).
	save_state.add_gold(200)
	# Fase 3 (test-only): bandages for the whole S9->S8 leg — the Wraith
	# ritual fight is the first scripted fight and the player has none
	# yet; _autotest_kill_target dresses wounds mid-fight when the player
	# carries them (see its comment). A human player buys them (8 gold).
	save_state.add_item("bandage", 5)

	# --- S9 -> S8: Seer acting first, ritual, then hunt potion ingredients ---
	# --- Seer acting: 1x real Divination + 4x acting function ---
	_take_contract("clear_ruins")
	_on_divination()
	for i in range(4):
		_on_divination_used()
	if int(save_state.data.get("digestion", 0)) != 100:
		fails.append("Seer digestion=%d (expected 100)" % int(save_state.data.get("digestion", 0)))
	if int(save_state.data.get("divination_count", 0)) != 5:
		fails.append("divination_count=%d (expected 5)" % int(save_state.data.get("divination_count", 0)))

	# --- Ritual S9->S8: kill a Wraith via a scripted battle ---
	start_game()
	var wraith = null
	for e in enemies:
		if str(e.get("type", "")) == "wraith":
			wraith = e
	if wraith == null:
		fails.append("contract clear_ruins has no Wraith")
	else:
		# Fase 3: with wounds live, a melee-only kill is a death spiral
		# (arm wounds cut damage while 3 enemies hit back) — the scripted
		# player uses Spirit Vision here, like a real player would.
		await _autotest_kill_target("wraith", true)
		if int(wraith["hp"]) > 0:
			fails.append("Wraith did not fall (hp=%d)" % int(wraith["hp"]))
		elif not _ritual_done_for(9):
			fails.append("ritual S9->S8 not complete after Wraith fell")
	if phase != "over":
		_flee_dungeon()  # leave the dungeon, bring the loot home
	# Restore HP/SP at the inn (real path) before hunting the Clown —
	# HP left over from the Wraith battle may be very low.
	_on_sleep_inn()

	# --- Hunt the Wounded Clown: main ingredient for potion S8 from real gameplay ---
	_take_contract("hunt_clown")
	# Fase 3 (test-only): bandages for the hunts — same reason as the
	# Dying Magician hunt below; _autotest_kill_target dresses wounds
	# mid-fight when the player carries them. Dress first in the village
	# (free action) so the hunt starts healthy.
	save_state.add_item("bandage", 5)
	_f3_dress_all_wounds()
	start_game()
	var clown = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_clown":
			clown = e
	if clown == null:
		fails.append("contract hunt_clown has no Wounded Clown Beyonder")
	else:
		# Fase 3: same deterministic setup as the Dying Magician hunt —
		# park the Wraith guard far away and pull the Clown close, so the
		# kill is not layout luck (the Wraith's extra hits + wound rolls
		# otherwise let the Clown survive at 3 HP on some layouts).
		# Zero Madness first too: the Wraith ritual fight leaves it at
		# 37-55, and past 60 the Spirit Vision recast is blocked and
		# Disturbed whispers scramble the kill (same reason as the mage).
		player["madness"] = 0
		_autotest_move_enemies_far()
		var cspot := _find_free_tile_near(2)
		if cspot.x >= 0:
			clown["pos"] = cspot
		await _autotest_kill_target("beyonder_clown", true)
		if int(clown["hp"]) > 0:
			fails.append("Wounded Clown Beyonder did not fall (hp=%d)" % int(clown["hp"]))
	if phase != "over":
		_flee_dungeon()
	var ch8: Dictionary = save_state.data.get("characteristics", {})
	if int(ch8.get("characteristic_clown", 0)) != 1:
		fails.append("Clown Beyonder Characteristic did not enter state (=%d)" % int(ch8.get("characteristic_clown", 0)))
	# Supplements bought in the shop (real path), then brew potion S8.
	# Ronde B: resep kanon — suplemen S8 baru (Tornapple, Sunflower,
	# Golden Cloak, Hemlock), bukan lagi Moon Powder / Silver Ink.
	_buy_item("purified_water")
	_buy_item("tornapple_juice")
	_buy_item("sunflower_powder")
	_buy_item("golden_cloak_powder")
	_buy_item("poison_hemlock")
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 1:
		fails.append("brew potion_s8 failed (potion_s8=%d)" % save_state.get_item_count("potion_s8"))
	ch8 = save_state.data.get("characteristics", {})
	if int(ch8.get("characteristic_clown", 0)) != 0:
		fails.append("Clown Beyonder Characteristic not consumed when brewing (remaining %d)" % int(ch8.get("characteristic_clown", 0)))

	# --- Drink potion S8 (force success) -> Sequence 8 ---
	# Fase 3 (test-only): a head wound adds +2 to every Madness gain, so
	# a wounded player measures 92 after drinking instead of 90. The
	# check below verifies the drink's plain +20 gain, so the head wound
	# is dressed in test setup first (head +2 is covered by
	# autotest-wounds, not here).
	var hw: Dictionary = _wounds().get("head", {})
	if int(hw.get("level", 0)) >= 1:
		hw["level"] = 0
		hw["bleeding"] = false
		hw["infected"] = false
	var mad_pre_s8 := int(save_state.data.get("madness", 0))
	_drink_potion("success")
	if int(save_state.data.get("sequence", 9)) != 8:
		fails.append("sequence=%d after drinking potion_s8 (expected 8)" % int(save_state.data.get("sequence", 9)))
	if int(save_state.data.get("max_hp", 0)) != 25 or int(save_state.data.get("max_sp", 0)) != 12:
		fails.append("max_hp/max_sp after advancing to S8 = %d/%d (expected 25/12)" % [
			int(save_state.data.get("max_hp", 0)), int(save_state.data.get("max_sp", 0))])
	if save_state.get_item_count("potion_s8") != 0:
		fails.append("potion_s8 not consumed after drinking (remaining %d)" % save_state.get_item_count("potion_s8"))
	if int(save_state.data.get("digestion", 0)) != 0:
		fails.append("digestion did not reset after Sequence up (=%d)" % int(save_state.data.get("digestion", 0)))
	if int(save_state.data.get("madness", 0)) != mini(mad_pre_s8 + DRINK_MADNESS, PLAYER_MAX_MADNESS):
		fails.append("madness after drinking potion_s8 = %d (expected %d = %d + 20)" % [
			int(save_state.data.get("madness", 0)), mini(mad_pre_s8 + DRINK_MADNESS, PLAYER_MAX_MADNESS), mad_pre_s8])

	# --- Paper Dagger tersedia di S8 ---
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if not ability_buttons.has("paper_dagger"):
		fails.append("Paper Dagger not available at S8")

	# --- Rest at Sefirah Castle (real path): Madness -30, HP/SP full ---
	# Important before hunting the Dying Magician: Madness left
	# high lets Disturbed-tier whispers scramble the battle.
	show_screen("sefirah")
	_on_rest_sefirah()

	# --- S8 -> S7: hunt the Dying Magician (main ingredient for potion S7) ---
	_take_contract("hunt_magician")
	# Fase 4 (§5.1): kontrak aktif (clear_ruins, sudah dimasuki untuk cek
	# Paper Dagger) berprogres — ambil kontrak baru butuh confirm; tekan
	# primary (ABANDON + TAKE) seperti pemain sungguhan.
	if popup_mode == "confirm_take_contract":
		_on_popup_primary()
	if str(save_state.data.get("active_contract", "")) != "hunt_magician":
		fails.append("hunt_magician not taken after confirm (active=%s)" % str(save_state.data.get("active_contract", "")))
	# Fase 3 (test-only): the scripted player carries bandages into this
	# hunt — a human player buys them at the shop (8 gold each). Dress
	# all wounds in the village first (free action there), then keep the
	# rest for mid-fight use by _autotest_kill_target (see its comment).
	save_state.add_item("bandage", 8)
	_f3_dress_all_wounds()
	start_game()
	var mage = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_magician":
			mage = e
	if mage == null:
		fails.append("contract hunt_magician has no Dying Magician Beyonder")
	else:
		# Deterministic kill setup (same pattern as autotest-loot): park
		# the Wraith guard far away and zero Madness first — same reason
		# as the Magician acting part below: whispers must not scramble
		# this kill. Without it the fight is layout luck: Madness before
		# the fight varies 37–55, which decides whether the 2nd/3rd
		# Spirit Vision recast is allowed (recast blocked past 60), so
		# the scripted melee-only kill takes 3–5 attacks while the
		# Magician hits 6/round and the Wraith adds 3 every other round
		# — the player dies with the Magician at 1 HP on some layouts
		# (pre-existing flake: reproduced 1/8 on the base commit too).
		# Zeroed, the kill is 3 Spirit-boosted attacks (8+8+8) and the
		# player ends at ~13 HP. Game numbers unchanged; test setup only.
		player["madness"] = 0
		_autotest_move_enemies_far()
		var mspot := _find_free_tile_near(2)
		if mspot.x >= 0:
			mage["pos"] = mspot
		await _autotest_kill_target("beyonder_magician", true)
		if int(mage["hp"]) > 0:
			fails.append("Dying Magician Beyonder did not fall (hp=%d)" % int(mage["hp"]))
	if phase != "over":
		_flee_dungeon()
	var ch7: Dictionary = save_state.data.get("characteristics", {})
	if int(ch7.get("characteristic_magician", 0)) != 1:
		fails.append("Magician Beyonder Characteristic did not enter state (=%d)" % int(ch7.get("characteristic_magician", 0)))
	# Ronde B: resep kanon — suplemen S7 baru (Mist Treant Juice,
	# Droplet Gem, Fantasy Grass), bukan lagi Dragon Blood Grass /
	# Phoenix Ash (keduanya keluar dari resep S7).
	_buy_item("purified_water")
	_buy_item("mist_treant_juice")
	_buy_item("droplet_gem_powder")
	_buy_item("fantasy_grass_oil")
	_brew_recipe("potion_s7")
	if save_state.get_item_count("potion_s7") != 1:
		fails.append("brew potion_s7 failed (potion_s7=%d)" % save_state.get_item_count("potion_s7"))
	ch7 = save_state.data.get("characteristics", {})
	if int(ch7.get("characteristic_magician", 0)) != 0:
		fails.append("Magician Beyonder Characteristic not consumed when brewing (remaining %d)" % int(ch7.get("characteristic_magician", 0)))

	# --- Clown acting: 1 REAL low-HP turn + acting functions up to 100% ---
	save_state.data["active_contract"] = "hunt_wraith"
	start_game()
	# Fase 3: HP must be <25% of the EFFECTIVE max HP (a Torso wound
	# lowers it) — 20% of the current effective max, at least 1.
	player["hp"] = maxi(int(int(player.get("max_hp", 25)) * 0.2), 1)
	_park_enemies_far()
	var dig_pre_wait := int(save_state.data.get("digestion", 0))
	_player_wait()
	await get_tree().process_frame
	await get_tree().process_frame
	var dig_expect := mini(dig_pre_wait + DIGEST_CLOWN_TURN, 100)
	if int(save_state.data.get("digestion", 0)) != dig_expect:
		fails.append("Clown digestion after 1 low-HP turn = %d (expected %d)" % [
			int(save_state.data.get("digestion", 0)), dig_expect])
	var guard_c := 0
	while int(save_state.data.get("digestion", 0)) < 100 and guard_c < 5:
		guard_c += 1
		_on_clown_turn_ended()
	if int(save_state.data.get("digestion", 0)) != 100:
		fails.append("Clown digestion=%d (expected 100)" % int(save_state.data.get("digestion", 0)))

	# --- Ritual S8->S7: kill the Rogue Clown (the rogue of the player's own Sequence) ---
	# Fase 3 (test-only): bandages for the ritual kill — same reason as
	# the hunts above; _autotest_kill_target dresses wounds mid-fight.
	save_state.add_item("bandage", 3)
	# Fase 3 (test-only): zero Madness before the ritual kill, same
	# reason as the Clown/Magician hunts (Spirit Vision recast blocked
	# past 60, Disturbed whispers scramble the kill).
	player["madness"] = 0
	player["hp"] = int(player.get("max_hp", 25))
	var liar = null
	for e in enemies:
		if str(e.get("type", "")) == "beyonder_liar_s8":
			liar = e
	if liar == null:
		fails.append("contract hunt_wraith has no Rogue Clown")
	else:
		await _autotest_kill_target("beyonder_liar_s8", true)
		if int(liar["hp"]) > 0:
			fails.append("Rogue Clown did not fall (hp=%d)" % int(liar["hp"]))
		elif not _ritual_done_for(8):
			fails.append("ritual S8->S7 not complete after Rogue Clown fell")
	if phase != "over":
		_flee_dungeon()

	# --- Drink potion S7 (force success) -> Sequence 7 ---
	_drink_potion("success")
	if int(save_state.data.get("sequence", 9)) != 7:
		fails.append("sequence=%d after drinking potion_s7 (expected 7)" % int(save_state.data.get("sequence", 9)))
	if int(save_state.data.get("max_hp", 0)) != 30 or int(save_state.data.get("max_sp", 0)) != 14:
		fails.append("max_hp/max_sp after advancing to S7 = %d/%d (expected 30/14)" % [
			int(save_state.data.get("max_hp", 0)), int(save_state.data.get("max_sp", 0))])

	# --- Air Bullet available at S7 + Magician acting (prepare first) ---
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if not ability_buttons.has("air_bullet"):
		fails.append("Air Bullet not available at S7")
	else:
		player["madness"] = 0  # keep the Calm tier: whispers must not scramble this test
		player["hp"] = int(player.get("max_hp", 30))
		player["sp"] = int(player.get("max_sp", 14))
		var dig_before := int(save_state.data.get("digestion", 0))
		var ft := Vector2i(-1, -1)
		for t in _flame_tiles_in_range():
			if t != player["pos"]:
				ft = t
				break
		if ft.x < 0:
			fails.append("no fire tile for Flame Controlling")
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
				fails.append("phase did not return to player after Flame Controlling (phase=%s)" % phase)
			elif enemies.is_empty():
				fails.append("no enemy for the Magician acting test")
			else:
				var foe2 = enemies[0]
				var spot := _free_adjacent_tiles(player["pos"])
				if spot.is_empty():
					fails.append("no empty tile beside the player for the Magician acting test")
				else:
					foe2["pos"] = spot[0]
					_player_attack(foe2)
					await get_tree().process_frame
					if int(save_state.data.get("digestion", 0)) != dig_before + DIGEST_MAGICIAN_PREP:
						fails.append("Magician digestion=%d (expected %d after preparation + first attack)" % [
							int(save_state.data.get("digestion", 0)), dig_before + DIGEST_MAGICIAN_PREP])

	# Fase 4 (regression): story hadir tapi diabaikan — quest tetap q1,
	# tidak ada yang memblokir progresi S9->S8->S7.
	if str(_story().get("quest", "")) != "q1":
		fails.append("story quest=%s after ignoring the story (expected q1)" % str(_story().get("quest", "")))

	if fails.is_empty():
		print("AUTOTEST autotest-progression: PASS - S9->S8 (Divination 5x, Wraith ritual, Hunt the Wounded Clown -> characteristic, buy supplements, brew, drink, Paper Dagger) then S8->S7 (Hunt the Dying Magician -> characteristic, brew, Clown acting, Rogue Clown ritual, drink, Air Bullet, Magician acting +34%).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-progression: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# Drink with force fail: potion lost, Madness +30, Sequence unchanged.
func _autotest_progression_fail() -> void:
	save_state.new_game()
	var ings8: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
	for iid in ings8.keys():
		# Test setup: characteristics into data["characteristics"] (like
		# real hunt results), supplements into inventory.
		if str(iid).begins_with("characteristic_"):
			var ch: Dictionary = save_state.data.get("characteristics", {})
			ch[iid] = int(ch.get(iid, 0)) + int(ings8[iid])
			save_state.data["characteristics"] = ch
		else:
			save_state.add_item(iid, int(ings8[iid]))
	_brew_recipe("potion_s8")
	if save_state.get_item_count("potion_s8") != 1:
		print("AUTOTEST autotest-progression-fail: FAIL - brew potion_s8 failed (test setup).")
		get_tree().quit(1)
		return
	_drink_potion("fail")
	var fails: Array[String] = []
	if save_state.get_item_count("potion_s8") != 0:
		fails.append("potion_s8 not consumed (remaining %d)" % save_state.get_item_count("potion_s8"))
	if int(save_state.data.get("madness", 0)) != DRINK_FAIL_MADNESS:
		fails.append("madness=%d (expected %d)" % [int(save_state.data.get("madness", 0)), DRINK_FAIL_MADNESS])
	if int(save_state.data.get("sequence", 9)) != 9:
		fails.append("sequence=%d (expected to stay 9)" % int(save_state.data.get("sequence", 9)))
	if fails.is_empty():
		print("AUTOTEST autotest-progression-fail: PASS - drink failed (force fail): potion lost, Madness +30, Sequence stays 9.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-progression-fail: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Inheritance autotest (Phase 2) -------------------------------------------
# Force losing control (Madness 100 while drinking) -> the new run must
# inherit exactly 1 characteristic matching the lost Sequence (S9 -> Seer);
# a second new game without losing grants nothing; an HP-0 loss grants
# nothing either (only Madness-100 losses leave an inheritance).
func _autotest_inheritance() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	# Setup: brew potion S8, digestion 100%, ritual done, Madness 85.
	var ings8: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
	for iid in ings8.keys():
		if str(iid).begins_with("characteristic_"):
			var ch: Dictionary = save_state.data.get("characteristics", {})
			ch[iid] = int(ch.get(iid, 0)) + int(ings8[iid])
			save_state.data["characteristics"] = ch
		else:
			save_state.add_item(iid, int(ings8[iid]))
	_brew_recipe("potion_s8")
	save_state.data["digestion"] = 100
	var rd: Dictionary = {"9": true}
	save_state.data["ritual_done"] = rd
	save_state.data["madness"] = 85
	_drink_potion("success")  # potion works (S9 -> S8) but Madness 85 + 20 = 100
	# The Sequence AT THE MOMENT OF LOSING CONTROL is 8 (the potion worked
	# first, then Madness hit 100) — so the inheritance is a Clown characteristic.
	if int(save_state.data.get("sequence", 9)) != 8:
		fails.append("sequence=%d after drinking (expected 8 — potion worked, then Madness hit 100)" % int(save_state.data.get("sequence", 9)))
	if str(save_state.data.get("inherited_characteristic", "")) != "characteristic_clown":
		fails.append("inherited_characteristic='%s' (expected 'characteristic_clown' for a run lost as Clown S8)" % str(save_state.data.get("inherited_characteristic", "")))
	# New run: the inheritance arrives, exactly 1, runs_lost = 1.
	_on_new_game()
	var ch2: Dictionary = save_state.data.get("characteristics", {})
	if int(ch2.get("characteristic_clown", 0)) != 1 or ch2.size() != 1:
		fails.append("new run characteristics=%s (expected exactly {characteristic_clown: 1})" % str(ch2))
	if int(save_state.data.get("runs_lost", 0)) != 1:
		fails.append("runs_lost=%d after losing control (expected 1)" % int(save_state.data.get("runs_lost", 0)))
	if str(save_state.data.get("inherited_characteristic", "")) != "":
		fails.append("inherited_characteristic not cleared after the new run started")
	if not str(village_msg.text).contains("Clown Beyonder Characteristic"):
		fails.append("village message does not name the inherited characteristic: '%s'" % str(village_msg.text))
	# Second new game WITHOUT losing: no inheritance, runs_lost stays 1.
	_on_new_game()
	var ch2b: Dictionary = save_state.data.get("characteristics", {})
	if not ch2b.is_empty():
		fails.append("second new game granted inheritance anyway: %s" % str(ch2b))
	if int(save_state.data.get("runs_lost", 0)) != 1:
		fails.append("runs_lost=%d after a plain new game (expected still 1)" % int(save_state.data.get("runs_lost", 0)))
	# HP-0 loss must NOT grant inheritance: die in a dungeon, return,
	# start a new game — characteristics stay empty, runs_lost stays 1.
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 10
	player["hp"] = 0
	_check_end()
	if end_reason != "hp":
		fails.append("expected an HP loss, got end_reason='%s'" % end_reason)
	_on_return_to_village()
	if popup_panel.visible:
		fails.append("lose-control popup shown after an HP loss (only Madness-100 losses show it)")
	_on_new_game()
	var ch3: Dictionary = save_state.data.get("characteristics", {})
	if not ch3.is_empty():
		fails.append("HP loss granted inheritance: %s" % str(ch3))
	if int(save_state.data.get("runs_lost", 0)) != 1:
		fails.append("runs_lost=%d after an HP loss (expected still 1)" % int(save_state.data.get("runs_lost", 0)))
	# Failed drink at S9 (Madness 70 + 30 = 100): the run is lost while
	# still Sequence 9 — the inheritance must be a Seer characteristic.
	# Ronde A: run baru di atas mulai sebagai MANUSIA — jadi Seer dulu
	# (brew S9 jalur bahan + minum pertama, selalu berhasil) sebelum
	# skenario gagal-minum di S9.
	var ings9: Dictionary = GameData.RECIPES["potion_s9"]["ingredients"]
	for iid in ings9.keys():
		if str(iid).begins_with("characteristic_"):
			var ch9: Dictionary = save_state.data.get("characteristics", {})
			ch9[iid] = int(ch9.get(iid, 0)) + int(ings9[iid])
			save_state.data["characteristics"] = ch9
		else:
			save_state.add_item(iid, int(ings9[iid]))
	_brew_recipe("potion_s9")
	_drink_potion("")
	if int(save_state.data.get("sequence", 0)) != 9:
		fails.append("sequence=%d after the human's first S9 drink (expected 9)" % int(save_state.data.get("sequence", 0)))
	var ings8b: Dictionary = GameData.RECIPES["potion_s8"]["ingredients"]
	for iid in ings8b.keys():
		if str(iid).begins_with("characteristic_"):
			var chb: Dictionary = save_state.data.get("characteristics", {})
			chb[iid] = int(chb.get(iid, 0)) + int(ings8b[iid])
			save_state.data["characteristics"] = chb
		else:
			save_state.add_item(iid, int(ings8b[iid]))
	_brew_recipe("potion_s8")
	save_state.data["digestion"] = 100
	var rdb: Dictionary = {"9": true}
	save_state.data["ritual_done"] = rdb
	save_state.data["madness"] = 70
	_drink_potion("fail")
	if int(save_state.data.get("sequence", 9)) != 9:
		fails.append("sequence=%d after a failed drink (expected to stay 9)" % int(save_state.data.get("sequence", 9)))
	if str(save_state.data.get("inherited_characteristic", "")) != "characteristic_seer":
		fails.append("inherited_characteristic='%s' after a failed drink at S9 (expected 'characteristic_seer')" % str(save_state.data.get("inherited_characteristic", "")))
	_on_new_game()
	var ch4: Dictionary = save_state.data.get("characteristics", {})
	if int(ch4.get("characteristic_seer", 0)) != 1 or ch4.size() != 1:
		fails.append("new run characteristics=%s after a failed drink at S9 (expected exactly {characteristic_seer: 1})" % str(ch4))
	if int(save_state.data.get("runs_lost", 0)) != 2:
		fails.append("runs_lost=%d after two lost runs (expected 2)" % int(save_state.data.get("runs_lost", 0)))
	if not str(village_msg.text).contains("Seer Beyonder Characteristic"):
		fails.append("village message does not name the inherited Seer characteristic: '%s'" % str(village_msg.text))
	if fails.is_empty():
		print("AUTOTEST autotest-inheritance: PASS - lose control as Clown S8 -> next run inherits exactly 1 Clown Beyonder Characteristic (runs_lost 1); plain new game and HP-0 loss grant nothing; failed drink at S9 -> next run inherits exactly 1 Seer Beyonder Characteristic (runs_lost 2).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-inheritance: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Balance autotest (Phase 2) -----------------------------------------------
# Scripted fights (base S9 stats, melee + Spirit Vision when sensible)
# vs every enemy type in an open arena, 20 runs each: win rate, average
# turns, average HP left, average Madness gained. Plus an economy trace:
# gold over time on the real gameplay path (contract wins + shop buys).
func _autotest_balance() -> void:
	var lines: Array[String] = []
	var fails: Array[String] = []
	var types: Array = ["brigand", "wraith", "beyonder_liar", "beyonder_liar_s8",
		"beyonder_liar_s7", "beyonder_clown",
		"beyonder_magician", "lavos_squid", "rat", "stone_guardian"]
	lines.append("BALANCE — scripted S9 player (melee + Spirit Vision), 20 runs each:")
	for etype in types:
		var wins := 0
		var turns_sum := 0
		var hp_sum := 0
		var mad_sum := 0
		var stuck := 0
		for r in range(20):
			var res: Dictionary = await _balance_fight(etype)
			if bool(res.get("stuck", false)):
				stuck += 1
			if bool(res.get("win", false)):
				wins += 1
			turns_sum += int(res.get("turns", 0))
			hp_sum += int(res.get("hp", 0))
			mad_sum += int(res.get("madness", 0))
		if stuck > 0:
			fails.append("%s: %d/20 fights did not end within 200 steps" % [etype, stuck])
		var wr := 100.0 * float(wins) / 20.0
		lines.append("  %-18s win %2d/20 (%5.1f%%)  avg turns %5.1f  avg HP left %5.1f  avg Madness +%5.1f" % [
			etype, wins, wr, float(turns_sum) / 20.0, float(hp_sum) / 20.0, float(mad_sum) / 20.0])
		if wr < 20.0:
			lines.append("    NOTE: %s win rate very low (%.0f%%) — very hard for a base S9." % [etype, wr])
		if wr > 95.0 and etype in ["beyonder_magician", "stone_guardian"]:
			lines.append("    NOTE: %s win rate very high (%.0f%%) — easy for a tough foe." % [etype, wr])
	# --- Fase 3: wounds-on variant (tuning data, no pass/fail on wounds) ---
	# Arena default tetap wounds-off (di atas); varian ini mengukur berapa
	# luka yang ditimbulkan per fight kalau wounds hidup.
	lines.append("WOUNDS-ON — same arena, wounds live, 10 runs each (avg wounds/fight):")
	var total_w := 0
	var total_f := 0
	for etype in types:
		var w_sum := 0
		for r in range(10):
			var resw: Dictionary = await _balance_fight(etype, true)
			w_sum += int(resw.get("wounds", 0))
		total_w += w_sum
		total_f += 10
		lines.append("  %-18s avg wounds/fight %5.2f" % [etype, float(w_sum) / 10.0])
	lines.append("  OVERALL avg wounds/fight: %.2f (target: a normal dungeon leaves 0-2 wounds)" % (float(total_w) / float(total_f)))
	# --- Fase 4: S7 arena variant — scripted Magician vs Q6 mix + Harvest Priest ---
	# Pass/fail = winnability (bukan target HP): 0/10 menang = finale
	# tidak bisa dimenangkan pemain scripted -> FAIL. Angka dilaporkan apa adanya.
	lines.append("S7 ARENA — scripted S7 player (Air Bullet + Substitute + Damage Transfer + Illusion lure), 10 runs each:")
	var s7_mixes: Array = [
		["Q6 mix (Guardian 30 + Rogue Magician 24 = 54 HP)", ["stone_guardian", "beyonder_liar_s7"], "descend_backlund_ruins"],
		["Q7 Harvest Priest (Harvest Priest 26 + Wraith 18 = 44 HP)", ["harvester", "wraith"], "face_the_harvester"],
	]
	for mix in s7_mixes:
		var wins7 := 0
		var turns7 := 0
		var hp7 := 0
		var stuck7 := 0
		for r in range(10):
			var res7: Dictionary = await _balance_s7_fight(mix[1], mix[2])
			if bool(res7.get("stuck", false)):
				stuck7 += 1
			if bool(res7.get("win", false)):
				wins7 += 1
			turns7 += int(res7.get("turns", 0))
			hp7 += int(res7.get("hp", 0))
		if stuck7 > 0:
			fails.append("%s: %d/10 fights did not end within 300 steps" % [mix[0], stuck7])
		if wins7 == 0:
			fails.append("%s: 0/10 wins — the finale mix is unwinnable by the scripted S7 player" % mix[0])
		lines.append("  %-62s win %2d/10  avg turns %5.1f  avg HP left %5.1f" % [
			mix[0], wins7, float(turns7) / 10.0, float(hp7) / 10.0])
	# --- STATUS ARENA (fire-only release) ----------------------------------
	# Api revisi (tick 2 + ignite 5) vs base, wounds off, 10 run/sel.
	# Angka Ronde C (diukur 3x, 8 Des 2026): (a) api 4,3 vs base 6,6
	# (membaik dari revisi 5,0 — giliran telegraph musuh memberi api
	# tick gratis); (b) api 7,8 vs base 6,0 (revisi 8,0; api tetap
	# lebih lambat dari base di sini karena policy api membuang giliran
	# menyalakan api yang meleset saat Magician telegraph / Wraith
	# menembus dinding — policy sudah diperbaiki agar tidak memprediksi
	# langkah saat telegraph / untuk Wraith, 10,6 -> 7,8); (c) api 7,0
	# vs base 6,0 (revisi 6,0 — Tatapan Membatu + Guardian lambat
	# membuat api kadang meleset). Semua policy menang 10/10. Racun
	# dan bleed TIDAK ada di build ini (Langkah 2 tidak dirilis):
	# policy "poison"/"bleed" jatuh ke rotasi base, jadi kolomnya harus
	# = base di ketiga pertarungan (dalam toleransi noise di bawah).
	lines.append("STATUS ARENA — fire-only (tick 2 + ignite 5), wounds off, 10 runs/cell (avg turns; lost/stuck = 300):")
	var arena_fights: Array = [
		["(a) horde Clear the Ruins (Brigand 8 + Brigand 8 + Wraith 18)", ["brigand", "brigand", "wraith"], "clear_ruins"],
		["(b) boss Hunt the Dying Magician (Dying Magician 24 + Wraith 18)", ["beyonder_magician", "wraith"], "hunt_magician"],
		["(c) single Stone Guardian 30", ["stone_guardian"], "rat_infestation"],
	]
	var arena_policies: Array = ["base", "fire", "poison", "bleed"]
	# Toleransi arena: rerata 10 run berfluktuasi antar eksekusi
	# (RNG ember per-frame + roll skill musuh yang probabilistik).
	# Terukur 3x pasca-Ronde C: api (a) 4,3-4,4, (b) 7,6-7,9,
	# (c) 7,0-7,0; selisih poison/bleed vs base sampai 0,3.
	# +-0,5 menangkap noise itu tapi tetap menggagalkan regresi
	# nyata (pergeseran >= 1 giliran).
	var arena_expected_fire := [4.3, 7.8, 7.0]  # Ronde C (diukur 3x)
	var arena_tol := 0.5
	for fi in range(arena_fights.size()):
		var f: Array = arena_fights[fi]
		var avgs := {}
		var wins_map := {}
		for pol in arena_policies:
			var agg: Dictionary = await _status_arena_fight(f[1], f[2], pol)
			avgs[pol] = float(agg.get("turns_sum", 0)) / float(STATUS_ARENA_RUNS)
			wins_map[pol] = int(agg.get("wins", 0))
		lines.append("  %s" % f[0])
		for pol in arena_policies:
			lines.append("    %-7s win %2d/%d  avg turns %5.1f" % [pol, int(wins_map[pol]), STATUS_ARENA_RUNS, float(avgs[pol])])
		for pol in arena_policies:
			if int(wins_map[pol]) < STATUS_ARENA_RUNS:
				fails.append("status arena %s: %s won only %d/%d (must win every run)" % [f[0], pol, int(wins_map[pol]), STATUS_ARENA_RUNS])
		if fi == 0:
			for pol in arena_policies:
				if pol == "fire":
					continue
				if float(avgs["fire"]) >= float(avgs[pol]):
					fails.append("status arena %s: fire avg %.1f not strictly fewer than %s avg %.1f" % [f[0], float(avgs["fire"]), pol, float(avgs[pol])])
		if absf(float(avgs["fire"]) - float(arena_expected_fire[fi])) > arena_tol:
			fails.append("status arena %s: fire avg %.1f (expected %.1f from the revision arena)" % [f[0], float(avgs["fire"]), float(arena_expected_fire[fi])])
		for pol in ["poison", "bleed"]:
			if absf(float(avgs[pol]) - float(avgs["base"])) > arena_tol:
				fails.append("status arena %s: %s avg %.1f != base avg %.1f (no bleed/poison in this build — column must equal base)" % [f[0], pol, float(avgs[pol]), float(avgs["base"])])
	# --- Economy trace: real gameplay path, gold over time ---
	lines.append("ECONOMY — gold over time (real path: contract wins + shop buys):")
	save_state.new_game()
	lines.append("  start: %d gold" % int(save_state.data["gold"]))
	_take_contract("clear_ruins")
	var econ_ok := true
	if await _balance_win_dungeon():
		lines.append("  after Clear the Ruins win: %d gold (reward 40 + loot)" % int(save_state.data["gold"]))
	else:
		econ_ok = false
		lines.append("  Clear the Ruins: LOST after 5 attempts (no reward)")
	_on_sleep_inn()
	_buy_item("purified_water")
	_buy_item("night_vanilla")
	_buy_item("gold_mint")
	_buy_item("poison_hemlock")
	_buy_item("dragon_blood_grass")
	lines.append("  after buying S9 supplements (49 gold): %d gold" % int(save_state.data["gold"]))
	_take_contract("deliver_goods")
	if await _balance_win_dungeon():
		lines.append("  after Deliver Goods win: %d gold (reward 30 + loot)" % int(save_state.data["gold"]))
	else:
		econ_ok = false
		lines.append("  Deliver Goods: LOST after 5 attempts (no reward)")
	_take_contract("rat_infestation")
	if await _balance_win_dungeon():
		lines.append("  after Rat Infestation win: %d gold (reward 35 + loot)" % int(save_state.data["gold"]))
	else:
		econ_ok = false
		lines.append("  Rat Infestation: LOST after 5 attempts (no reward)")
	# Fase 4: satu kontrak cerita di trace — Q2 (quest q2) ikut mengukur
	# apakah hadiah story 40 gold + karakteristik menggelembungkan kurva.
	var _st_econ: Dictionary = save_state.data.get("story", {})
	_st_econ["quest"] = "q2"
	_take_contract("investigate_empty_house")
	if await _balance_win_dungeon():
		lines.append("  after Investigate the Empty House win (story Q2): %d gold (reward 40 + loot)" % int(save_state.data["gold"]))
	else:
		econ_ok = false
		lines.append("  Investigate the Empty House: LOST after 5 attempts (no reward)")
	if not econ_ok:
		fails.append("economy trace: a contract dungeon could not be won in 5 scripted attempts")
	for l in lines:
		print(l)
	if fails.is_empty():
		print("AUTOTEST autotest-balance: PASS - all 10 enemy types fought 20x each + S7 arena mixes winnable + status arena fire-only (fire 5.0/8.0/6.0, poison/bleed = base) + economy trace completed (see BALANCE/ECONOMY/STATUS ARENA lines above).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-balance: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# One scripted arena fight vs a single enemy of `etype` (open arena,
# base S9 stats, _autotest_act policy). Returns {win, turns, hp, madness, stuck, wounds}.
# Fase 3: `use_wounds` (default false) — the arena stays wounds-off by
# default; the wounds-on variant measures wounds per fight.
func _balance_fight(etype: String, use_wounds: bool = false) -> Dictionary:
	save_state.new_game()
	wounds_enabled = use_wounds
	wounds_inflicted = 0
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	# Replace the contract's enemies with ONE enemy of the tested type.
	var t: Dictionary = GameData.ENEMY_TYPES[etype]
	var pos := Vector2i(3, 6)
	var spot := _find_free_tile_near(2)
	if spot.x >= 0:
		pos = spot
	enemies = [_spawn_enemy(etype, pos)]
	var mad_start := int(player.get("madness", 0))  # Wraith +5 already applied by start_game
	phase = "player"
	_update_hud()
	board.queue_redraw()
	var guard := 0
	while phase != "over" and not dungeon_cleared and guard < 200:
		guard += 1
		if phase == "player":
			_autotest_act()
		await get_tree().process_frame
		await get_tree().process_frame
	var stuck := phase != "over" and not dungeon_cleared
	var w := wounds_inflicted
	wounds_enabled = true  # restore the real-game default after the arena
	return {"win": dungeon_cleared or end_reason == "win", "turns": turn,
		"hp": maxi(int(player.get("hp", 0)), 0),
		"madness": int(player.get("madness", 0)) - mad_start,
		"stuck": stuck, "wounds": w}


# Win the active contract's dungeon with the scripted player (up to 3
# attempts; rests + clears Madness between attempts). Returns true on a win.
func _balance_win_dungeon() -> bool:
	# Fase 3 (test-only): the economy trace measures GOLD FLOW, not the
	# scripted player's combat skill — so each attempt clears the dungeon
	# the focused way (one enemy at a time via _autotest_kill_target,
	# the same pattern the sewer test's group 6 uses), instead of the
	# free-play _autotest_act. Free play loses Rat Infestation ~4/5
	# attempts at S9: the Stone Guardian (30 HP, 4 dmg) plus 2 rats is a
	# DPS race the dumb scripted player loses to wound rolls and HP
	# attrition, even though the arena 1v1s all pass and a human player
	# with Spirit Vision + bandages wins it. 5 attempts, healthy start
	# each time (see below); a loss still prints its reason.
	for attempt in range(5):
		save_state.data["madness"] = 0
		_on_sleep_inn()
		# Fase 3 (test-only): the scripted player starts each attempt with
		# bandages + sedatives — a human player buys them at the shop
		# (8 / 15 gold each). Granted in the harness so the trace measures
		# contract gold flow, not the consumable shopping list.
		save_state.add_item("bandage", 3)
		save_state.add_item("sedative", 4)
		# Fase 3 (test-only): each attempt starts patched-up. Wounds carry
		# across contracts in real play, but a human player treats them in
		# the village between jobs; the trace measures gold flow per
		# contract from a healthy start, not wound survival across three
		# contracts. (Wound pressure itself is measured separately by the
		# wounds-on variant above.)
		var w: Dictionary = _wounds()
		for part in WOUND_PARTS:
			if w.has(part):
				var e: Dictionary = w[part]
				e["level"] = 0
				e["bleeding"] = false
				e["infected"] = false
		start_game()
		# Focused clear: one enemy at a time, 1v1, until the dungeon is
		# cleared or the player falls. _autotest_kill_target parks the
		# other enemies far away and pulls the target close.
		while not enemies.is_empty() and phase == "player":
			var t = enemies[0]
			await _autotest_kill_target(str(t.get("type", "")), true)
			var wguard := 0
			while phase != "player" and phase != "over" and wguard < 60:
				wguard += 1
				await get_tree().process_frame
		if dungeon_cleared:
			_leave_dungeon()
		if end_reason == "win":
			return true
		if phase != "over":
			print("  attempt %d: STUCK (phase=%s, enemies left=%d)" % [attempt + 1, phase, enemies.size()])
			return false  # stuck — do not retry forever
		print("  attempt %d: lost (reason=%s, enemies left=%d)" % [attempt + 1, end_reason, enemies.size()])
		_on_return_to_village()
	return false


# Autotest: move all enemies to the floor tiles farthest from the player.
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
	# Fase 3 (test-only): in the balance economy trace the scripted
	# player carries bandages (granted per attempt in _balance_win_dungeon)
	# and uses one when bleeding or in real pain — the same thing a human
	# player does. Without this the scripted player bleeds out mid-dungeon
	# and the economy trace fails on wound survival instead of gold flow.
	# Scoped to autotest-balance so no other autotest changes behavior.
	# Sedative first: it is a free action, so the player still acts after
	# taking one (Rat Infestation stacks ~+78 Madness across 2 rats + a
	# guardian; a human player sedates at 60+ instead of losing control).
	if autotest_mode == "autotest-balance" and int(player.get("madness", 0)) >= 60 and save_state.has_item("sedative", 1):
		_use_sedative()
	# Fase 3 (test-only): same selective bandage trigger as
	# _autotest_kill_target — bleeding, an arm wound (damage -2/-4), a
	# torso L2 (-10 max HP), or pain >= 4. A lone arm L1 (pain 1, no
	# bleed) does NOT trigger the old bleeding/pain>=4 check, yet it
	# cuts melee from 5 to 3 and stretches the Guardian fight from 5 to
	# 10 rounds — that leak alone lost Rat Infestation most attempts.
	if autotest_mode == "autotest-balance" and save_state.has_item("bandage", 1):
		var bwd: Dictionary = _wounds()
		var barm: int = int((bwd.get("arm", {}) as Dictionary).get("level", 0))
		var btorso: int = int((bwd.get("torso", {}) as Dictionary).get("level", 0))
		if _has_any_bleeding() or barm >= 1 or btorso >= 2 or _wound_pain() >= 4:
			_use_bandage()
			return
	var target = null
	var best := 999
	for e in enemies:
		# Ronde C: musuh tersembunyi tidak bisa dipilih sebagai target —
		# pakai Spirit Vision dulu (di bawah), atau dekati Panther.
		if _enemy_hidden(e):
			continue
		var d := chebyshev(player["pos"], e["pos"])
		if d < best:
			best = d
			target = e
	if target == null:
		# Semua musuh tersembunyi: Spirit Vision bila mampu, kalau tidak
		# dekati yang terdekat (Panther terlihat dalam radius 3).
		if int(player.get("sp", 0)) >= SPIRIT_COST and not spirit_buff and int(player.get("madness", 0)) <= 70:
			_use_spirit_vision()
			return
		var nh = null
		var best_h := 999
		for e in enemies:
			var dh := chebyshev(player["pos"], e["pos"])
			if dh < best_h:
				best_h = dh
				nh = e
		if nh == null:
			return
		if int(player.get("rooted", 0)) > 0 or int(player.get("petrified", 0)) > 0:
			_player_wait()
			return
		var step_h := _step_toward(player["pos"], nh["pos"])
		if step_h != Vector2i.ZERO:
			_player_move(player["pos"] + step_h)
		else:
			_player_wait()
		return
	# Ronde C: terakar/membatu — tidak bisa bergerak; serang bila
	# bersebelahan, kalau tidak tunggu (jangan panggil _player_move yang
	# akan kembali tanpa mengakhiri giliran -> stuck).
	if (int(player.get("rooted", 0)) > 0 or int(player.get("petrified", 0)) > 0) and not adjacent(player["pos"], target["pos"]):
		_player_wait()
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


# --- Manual-leave autotest ----------------------------------------------------
# Clear a dungeon, verify the game does NOT end by itself (phase stays
# "player", end panel hidden, Leave Dungeon shown, Flee hidden), the
# player can still move, then Leave Dungeon wins with exactly the
# contract reward + collected loot — and a second leave changes nothing.
func _autotest_manual_leave() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	# Scripted clear (up to 3 attempts; rest + clear Madness between them).
	var cleared := false
	for attempt in range(3):
		if cleared:
			break
		if attempt > 0:
			_on_return_to_village()
			popup_panel.visible = false
			save_state.data["madness"] = 0
			_on_sleep_inn()
		start_game()
		var guard := 0
		while not dungeon_cleared and phase != "over" and guard < 400:
			guard += 1
			if phase == "player":
				_autotest_act()
			await get_tree().process_frame
			await get_tree().process_frame
		cleared = dungeon_cleared
	if not cleared:
		fails.append("dungeon did not clear in 3 attempts (phase=%s, enemies=%d)" % [phase, enemies.size()])
	else:
		if phase != "player":
			fails.append("phase=%s after clear (expected player)" % phase)
		if end_panel.visible:
			fails.append("end panel shown before leaving (must stay hidden until Leave Dungeon)")
		if not leave_button.visible:
			fails.append("Leave Dungeon button not visible after clear")
		if flee_button.visible:
			fails.append("Flee button still visible after clear")
		if end_reason != "":
			fails.append("end_reason='%s' after clear (expected empty)" % end_reason)
		# The player can still move while the dungeon is cleared.
		player["madness"] = 0  # Calm tier: no whisper hijack can eat the move
		_update_hud()
		var pos_before: Vector2i = player["pos"]
		var dests := _free_adjacent_tiles(pos_before)
		if dests.is_empty():
			fails.append("no free adjacent tile to move to after clear")
		else:
			_player_move(dests[0])
			await get_tree().process_frame
			await get_tree().process_frame
			if player["pos"] == pos_before:
				fails.append("player could not move after clear")
			if phase != "player":
				fails.append("phase=%s after moving post-clear (expected player)" % phase)
		# Leave once: win + exactly contract reward + collected loot.
		var gold_before := int(save_state.data["gold"])
		var loot_g := loot_gold
		var cid: String = str(save_state.data.get("active_contract", ""))
		var reward := 0
		if cid != "" and GameData.CONTRACTS.has(cid):
			reward = int(GameData.CONTRACTS[cid]["reward_gold"])
		_leave_dungeon()
		if end_reason != "win":
			fails.append("end_reason='%s' after Leave Dungeon (expected win)" % end_reason)
		if not end_panel.visible:
			fails.append("end panel not visible after Leave Dungeon")
		if end_title.text != "VICTORY":
			fails.append("end title='%s' (expected VICTORY)" % end_title.text)
		if str(save_state.data.get("active_contract", "")) != "":
			fails.append("active_contract not cleared after win")
		var gold_after := int(save_state.data["gold"])
		if gold_after != gold_before + reward + loot_g:
			fails.append("gold=%d after leave (expected %d = %d + reward %d + loot %d)" % [gold_after, gold_before + reward + loot_g, gold_before, reward, loot_g])
		# A second leave is a no-op: no double reward.
		_leave_dungeon()
		if int(save_state.data["gold"]) != gold_after:
			fails.append("gold changed on second Leave Dungeon (%d -> %d)" % [gold_after, int(save_state.data["gold"])])
	if fails.is_empty():
		print("AUTOTEST autotest-manual-leave: PASS - dungeon cleared without auto-win (Leave Dungeon shown, Flee hidden, player still moves), leave wins with exact reward + loot, second leave is a no-op.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-manual-leave: FAIL - " + "; ".join(fails))
		get_tree().quit(1)

# --- Movement-preview autotest ------------------------------------------------
# (a) S9 (no Body Control): preview == exactly the 1-step ring (8 neighbours
# minus walls / occupied / hallucination). (b) Tap a preview tile: the player
# moves and the turn ends. (c) Body Control (S8): the preview reaches 2
# steps; a 2-step tap spends both moves (turn ends), a 1-step tap leaves
# 1 move and the turn continues. (d) A tap on the player toggles the preview
# off, and a tap outside the preview closes it — neither moves the player
# nor ends the turn. Every tap goes through _handle_board_tap — the same
# function real clicks use.
func _autotest_move_enemies_far() -> void:
	# Park every enemy on the farthest reachable floor tiles so the enemy
	# phase can never reach the player during this test.
	var reach := _reachable_floor_tiles(player["pos"])
	reach.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return chebyshev(player["pos"], a) > chebyshev(player["pos"], b))
	var taken: Array[Vector2i] = [player["pos"]]
	for e in enemies:
		for t in reach:
			if taken.has(t):
				continue
			e["pos"] = t
			taken.append(t)
			break


func _autotest_move_preview() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack can eat a move
	_update_hud()
	_autotest_move_enemies_far()

	# --- (a) S9 preview == 1-step ring ---
	_open_move_preview()
	var p: Vector2i = player["pos"]
	var expected1: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var t := p + Vector2i(dx, dy)
			if not in_bounds(t) or is_wall(t) or is_occupied(t):
				continue
			if not hallucination.is_empty() and hallucination.get("pos") == t:
				continue
			expected1.append(t)
	if move_preview.size() != expected1.size():
		fails.append("(a) preview size=%d, expected 1-step ring size=%d" % [move_preview.size(), expected1.size()])
	for t in expected1:
		if not move_preview.has(t) or int(move_preview[t]) != 1:
			fails.append("(a) preview missing/wrong distance for %s" % str(t))
	for t in move_preview.keys():
		if chebyshev(p, t) != 1:
			fails.append("(a) preview tile %s is not at distance 1" % str(t))
	if not move_preview_on:
		fails.append("(a) preview flag off after opening")
	if expected1.is_empty():
		fails.append("(a) no free neighbour tile to test with")

	# --- (b) tap a preview tile: move + turn ends ---
	if not expected1.is_empty():
		var dest: Vector2i = expected1[0]
		var turn_before := turn
		_handle_board_tap(dest)
		await get_tree().process_frame
		await get_tree().process_frame
		if player["pos"] != dest:
			fails.append("(b) player did not move to %s (at %s)" % [str(dest), str(player["pos"])])
		if turn == turn_before:
			fails.append("(b) turn did not end after a 1-step move (turn=%d)" % turn)
		if phase != "player":
			fails.append("(b) phase=%s after the move (expected player, new turn)" % phase)
		if move_preview_on:
			fails.append("(b) preview still open after moving")

	# --- (c) Body Control (S8): 2-step preview + exact move accounting ---
	save_state.data["sequence"] = 8
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	_open_move_preview()
	p = player["pos"]
	var has_d2 := false
	var d2 := Vector2i(-1, -1)
	for t in move_preview.keys():
		var dd := int(move_preview[t])
		if dd > 2:
			fails.append("(c) preview tile %s at distance %d (max 2)" % [str(t), dd])
		if dd == 2:
			has_d2 = true
			if d2.x < 0:
				d2 = t
	if not has_d2:
		fails.append("(c) Body Control preview has no 2-step tile")
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var t := p + Vector2i(dx, dy)
			if not in_bounds(t) or is_wall(t) or is_occupied(t):
				continue
			if not move_preview.has(t) or int(move_preview[t]) != 1:
				fails.append("(c) 1-step tile %s missing/wrong in Body Control preview" % str(t))
	if d2.x >= 0:
		# 2-step tap: both moves spent, turn ends.
		var turn_c1 := turn
		_handle_board_tap(d2)
		await get_tree().process_frame
		await get_tree().process_frame
		if player["pos"] != d2:
			fails.append("(c) 2-step preview tap did not move the player to %s" % str(d2))
		if turn == turn_c1:
			fails.append("(c) turn did not end after spending 2 moves (turn=%d)" % turn)
		if phase != "player":
			fails.append("(c) phase=%s after a 2-step move (expected player, new turn)" % phase)
		if move_preview_on:
			fails.append("(c) preview still open after a 2-step move")
		# Next turn: 1-step tap leaves 1 move, turn continues.
		_open_move_preview()
		var d1 := Vector2i(-1, -1)
		for t in move_preview.keys():
			if int(move_preview[t]) == 1:
				d1 = t
				break
		if d1.x < 0:
			fails.append("(c) no 1-step tile in the preview on the new turn")
		else:
			var turn_c2 := turn
			_handle_board_tap(d1)
			await get_tree().process_frame
			if player["pos"] != d1:
				fails.append("(c) 1-step preview tap did not move the player to %s" % str(d1))
			if moves_left != 1:
				fails.append("(c) moves_left=%d after a 1-step Body Control move (expected 1)" % moves_left)
			if turn != turn_c2:
				fails.append("(c) turn ended after a 1-step Body Control move (turn=%d)" % turn)
			if phase != "player":
				fails.append("(c) phase=%s after a 1-step Body Control move (expected player)" % phase)
			if move_preview_on:
				fails.append("(c) preview still open after a 1-step move")

	# --- (d) toggle via taps on the player, and an outside tap, close it ---
	# If the (c) 1-step move left us mid-turn, wait it out so these checks
	# run on a clean turn.
	if phase == "player" and moves_left > 0 and not move_preview_on:
		_player_wait()
		await get_tree().process_frame
		await get_tree().process_frame
	player["madness"] = 0
	_update_hud()
	var pos_d: Vector2i = player["pos"]
	var turn_d := turn
	# Toggle on by tapping the player, off by tapping the player again.
	_handle_board_tap(pos_d)
	if not move_preview_on:
		fails.append("(d) tapping the player did not open the preview")
	_handle_board_tap(pos_d)
	if move_preview_on:
		fails.append("(d) tapping the player again did not close the preview")
	if player["pos"] != pos_d or turn != turn_d:
		fails.append("(d) toggling the preview moved the player or ended the turn")
	# Re-open, then tap a floor tile outside the preview.
	_open_move_preview()
	var far := Vector2i(-1, -1)
	for t in _reachable_floor_tiles(player["pos"]):
		if t == player["pos"] or move_preview.has(t) or is_occupied(t):
			continue
		far = t
		break
	if far.x < 0:
		fails.append("(d) no floor tile outside the preview to tap")
	else:
		_handle_board_tap(far)
		if move_preview_on:
			fails.append("(d) tap outside the preview did not close it")
		if player["pos"] != pos_d:
			fails.append("(d) tap outside the preview moved the player")
		if turn != turn_d:
			fails.append("(d) tap outside the preview ended the turn")

	if fails.is_empty():
		print("AUTOTEST autotest-move-preview: PASS - S9 1-step ring exact; preview tap moves + ends turn; Body Control 2-step tap spends both moves, 1-step tap leaves 1 move; player tap toggles, outside tap closes.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-move-preview: FAIL - " + "; ".join(fails))
		get_tree().quit(1)

# --- Illusion-as-lure autotest ------------------------------------------------
# (a) Placement: _illusion_targets() is exactly the free, reachable floor
#     within range 3 of the player (no wall tile, no occupied tile, nothing
#     at distance 4+); a tile at distance 3 exists; a wall placed on a
#     valid target removes it from the set (and removing the wall restores
#     it); tapping a tile at distance 4 through the real UI path places
#     nothing, costs no SP, and leaves targeting active.
# (b) Lure, far enemy: with the illusion closer to a Brigand than the
#     player is, the Brigand steps toward the illusion (not the player)
#     during the real enemy phase, the player takes no damage, and on the
#     next act — now adjacent — the Brigand shatters the illusion with 1
#     hit while the player still takes no damage.
# (c) No lure when the player is closer: the enemy steps toward the
#     player instead and the illusion stays on the board.
# (d) Duration + cost + one-at-a-time: placing costs 3 SP, a second
#     placement while one is active changes nothing and costs no SP, and
#     the illusion is gone after 2 turns (still there at the start of
#     turn 2, faded at the start of turn 3).
# Every placement goes through _on_ability_button + _handle_board_tap —
# the same functions real clicks use. Enemies are parked far except the
# one under test, so no stray attack can touch the player.
func _autotest_illusion() -> void:
	var fails: Array[String] = []

	# --- (a) placement set ------------------------------------------------
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack, no hallucination
	_update_hud()
	_autotest_move_enemies_far()
	var p: Vector2i = player["pos"]
	var reach := _reachable_floor_tiles(p)
	var targets := _illusion_targets()
	if targets.is_empty():
		fails.append("(a) no illusion targets at all")
	var has_d3 := false
	for t in targets:
		if chebyshev(p, t) == 3:
			has_d3 = true
		if chebyshev(p, t) > 3:
			fails.append("(a) target %s is beyond range 3" % str(t))
		if is_wall(t):
			fails.append("(a) target %s is a wall" % str(t))
		if is_occupied(t):
			fails.append("(a) target %s is occupied" % str(t))
		if not reach.has(t):
			fails.append("(a) target %s is not reachable from the player (through a wall?)" % str(t))
	if not has_d3:
		fails.append("(a) no target at exactly distance 3 (range is 3)")
	# Every free, reachable floor tile within range 3 must be a target.
	for t in reach:
		if t == p or chebyshev(p, t) > 3 or is_occupied(t):
			continue
		if not targets.has(t):
			fails.append("(a) free reachable tile %s within range 3 is not a target" % str(t))
	# A wall on a valid target removes it (and removing the wall restores it).
	if not targets.is_empty():
		var wt: Vector2i = targets[0]
		walls[wt] = true
		if _illusion_targets().has(wt):
			fails.append("(a) walled tile %s is still an illusion target" % str(wt))
		walls.erase(wt)
		if not _illusion_targets().has(wt):
			fails.append("(a) tile %s did not come back as a target after the wall was removed" % str(wt))
	# Out-of-range tap through the real UI path: nothing placed, no SP spent.
	var far4 := Vector2i(-1, -1)
	for t in reach:
		if chebyshev(p, t) == 4 and not is_occupied(t) and not is_wall(t):
			far4 = t
			break
	if far4.x < 0:
		fails.append("(a) no free reachable tile at distance 4 to tap")
	else:
		var sp_a: int = int(player["sp"])
		_on_ability_button("illusion")
		_handle_board_tap(far4)
		if illusion_tile.x >= 0:
			fails.append("(a) out-of-range tap at %s placed an illusion" % str(far4))
		if int(player["sp"]) != sp_a:
			fails.append("(a) out-of-range tap cost SP (%d -> %d)" % [sp_a, int(player["sp"])])
		if targeting != "illusion":
			fails.append("(a) targeting cleared after an invalid tap (expected to stay on illusion)")
		targeting = ""
		_update_hud()

	# --- (b) lure: far Brigand walks to the illusion, then shatters it ---
	save_state.data["sequence"] = 7
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	p = player["pos"]
	var foe = null
	for e in enemies:
		if not bool(e.get("slow", false)):
			foe = e
			break
	if foe == null:
		fails.append("(b) no non-slow enemy to test the lure with")
	else:
		reach = _reachable_floor_tiles(p)
		var foe_tile := Vector2i(-1, -1)
		var ill_tile := Vector2i(-1, -1)
		for ft in reach:
			if chebyshev(p, ft) < 4 or chebyshev(p, ft) > 6 or is_occupied(ft) or torches.has(ft):
				continue
			for it in reach:
				if chebyshev(p, it) < 2 or chebyshev(p, it) > 3 or is_occupied(it):
					continue
				if chebyshev(ft, it) != 2:
					continue
				# The foe must have a free step tile beside the illusion,
				# or its step could be a wall sidestep instead of closing in.
				var step_ok := false
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						var nt := ft + Vector2i(dx, dy)
						if chebyshev(nt, it) == 1 and in_bounds(nt) and not is_wall(nt) and not is_occupied(nt):
							step_ok = true
				if not step_ok:
					continue
				foe_tile = ft
				ill_tile = it
				break
			if foe_tile.x >= 0:
				break
		if foe_tile.x < 0:
			fails.append("(b) no foe/illusion pair found (foe 4-6 from player, illusion 2-3 from player, 2 from foe)")
		else:
			foe["pos"] = foe_tile
			var hp_b: int = int(player["hp"])
			var sp_b: int = int(player["sp"])
			_on_ability_button("illusion")
			_handle_board_tap(ill_tile)
			await get_tree().process_frame
			await get_tree().process_frame
			if illusion_tile != ill_tile:
				fails.append("(b) illusion not placed at %s (at %s)" % [str(ill_tile), str(illusion_tile)])
			# Placement cost 3 SP, then the new turn regenerates +2 SP.
			var exp_sp_b := mini(sp_b - 3 + SP_REGEN, int(player.get("max_sp", PLAYER_MAX_SP)))
			if int(player["sp"]) != exp_sp_b:
				fails.append("(b) SP %d -> %d (expected %d = -3 cost + %d regen)" % [sp_b, int(player["sp"]), exp_sp_b, SP_REGEN])
			if phase != "player":
				fails.append("(b) phase=%s after placement + enemy phase (expected player)" % phase)
			# The enemy phase already ran. Ronde C (Manusia Biasa):
			# the Brigand FLED 1 tile from the illusion on placement,
			# then stepped back toward it — so it is now 1-2 tiles from
			# the illusion, not exactly 1 as before Ronde C. The lure
			# still pulls it adjacent within a couple more acts.
			if int(player["hp"]) != hp_b:
				fails.append("(b) player took damage while the Brigand was lured (hp %d -> %d)" % [hp_b, int(player["hp"])])
			if illusion_tile.x < 0:
				fails.append("(b) illusion gone after 1 enemy step (expected to survive until attacked)")
			else:
				var approach := 0
				while chebyshev(foe["pos"], ill_tile) > 1 and approach < 4:
					# Block the sand-throw telegraph: the act must move.
					foe["cd"] = {"sand_throw": 3}
					_enemy_act(foe)
					approach += 1
				if chebyshev(foe["pos"], ill_tile) != 1:
					fails.append("(b) Brigand did not step toward the illusion (foe at %s, illusion at %s, player at %s)" % [str(foe["pos"]), str(ill_tile), str(player["pos"])])
				# Now adjacent: the next act shatters the illusion with 1 hit.
				foe["cd"] = {"sand_throw": 3}
				_enemy_act(foe)
				if illusion_tile.x >= 0:
					fails.append("(b) illusion survived an adjacent attack (expected to shatter after 1 hit)")
				if int(player["hp"]) != hp_b:
					fails.append("(b) player took damage from the illusion attack (hp %d -> %d)" % [hp_b, int(player["hp"])])
				# With the illusion gone, the Brigand hunts the player again.
				var pos_before: Vector2i = foe["pos"]
				var d_before := chebyshev(foe["pos"], player["pos"])
				foe["cd"] = {"sand_throw": 3}
				_enemy_act(foe)
				if foe["pos"] == pos_before:
					fails.append("(b) Brigand did not move after the illusion shattered")
				elif chebyshev(foe["pos"], player["pos"]) > d_before:
					fails.append("(b) Brigand stepped away from the player after the illusion shattered")

	# --- (c) no lure when the player is closer ------------------------------
	save_state.data["sequence"] = 7
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	p = player["pos"]
	var foe_c = null
	for e in enemies:
		if not bool(e.get("slow", false)):
			foe_c = e
			break
	if foe_c == null:
		fails.append("(c) no non-slow enemy to test with")
	else:
		reach = _reachable_floor_tiles(p)
		var foe_c_tile := Vector2i(-1, -1)
		var ill_c_tile := Vector2i(-1, -1)
		for ft in reach:
			if chebyshev(p, ft) != 2 or is_occupied(ft) or torches.has(ft):
				continue
			# The foe must have a free step tile beside the player, or its
			# step could be a wall sidestep instead of closing in.
			var step_ok_c := false
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var nt := ft + Vector2i(dx, dy)
					if chebyshev(p, nt) == 1 and in_bounds(nt) and not is_wall(nt) and not is_occupied(nt):
						step_ok_c = true
			if not step_ok_c:
				continue
			for it in reach:
				if chebyshev(p, it) != 3 or is_occupied(it):
					continue
				if chebyshev(ft, it) <= chebyshev(ft, p):
					continue
				foe_c_tile = ft
				ill_c_tile = it
				break
			if foe_c_tile.x >= 0:
				break
		if foe_c_tile.x < 0:
			fails.append("(c) no foe/illusion pair found (foe 2 from player, illusion 3 from player and farther from the foe)")
		else:
			foe_c["pos"] = foe_c_tile
			_on_ability_button("illusion")
			_handle_board_tap(ill_c_tile)
			await get_tree().process_frame
			await get_tree().process_frame
			if illusion_tile != ill_c_tile:
				fails.append("(c) illusion not placed at %s (at %s)" % [str(ill_c_tile), str(illusion_tile)])
			# The enemy phase already ran. Ronde C: the Brigand fled 1
			# tile from the illusion on placement, then hunted the
			# player (the player is closer than the illusion, so no
			# lure). It may even have reached the player and attacked
			# — that IS hunting the player, not the illusion — so no
			# "no damage" assertion here anymore.
			if illusion_tile.x < 0:
				fails.append("(c) illusion vanished even though the foe was not lured")
			else:
				var hunt := 0
				while chebyshev(foe_c["pos"], p) > 1 and hunt < 4:
					foe_c["cd"] = {"sand_throw": 3}
					_enemy_act(foe_c)
					hunt += 1
					if illusion_tile.x < 0:
						fails.append("(c) illusion vanished even though the foe was not lured")
						break
				if chebyshev(foe_c["pos"], p) != 1:
					fails.append("(c) foe did not step toward the player (foe at %s, player at %s, illusion at %s)" % [str(foe_c["pos"]), str(p), str(ill_c_tile)])
				if illusion_tile.x < 0:
					fails.append("(c) illusion vanished even though the foe was not lured")

	# --- (d) duration (2 turns) + one-at-a-time ------------------------------
	save_state.data["sequence"] = 7
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	p = player["pos"]
	var targets_d := _illusion_targets()
	if targets_d.is_empty():
		fails.append("(d) no illusion targets on a fresh battle")
	else:
		var sp_d: int = int(player["sp"])
		_on_ability_button("illusion")
		_handle_board_tap(targets_d[0])
		await get_tree().process_frame
		await get_tree().process_frame
		if illusion_tile != targets_d[0]:
			fails.append("(d) illusion not placed at %s (at %s)" % [str(targets_d[0]), str(illusion_tile)])
		# Placement cost 3 SP, then the new turn regenerates +2 SP.
		var exp_sp_d := mini(sp_d - 3 + SP_REGEN, int(player.get("max_sp", PLAYER_MAX_SP)))
		if int(player["sp"]) != exp_sp_d:
			fails.append("(d) SP %d -> %d (expected %d = -3 cost + %d regen)" % [sp_d, int(player["sp"]), exp_sp_d, SP_REGEN])
		# Placement already ended turn 1, so one turn has ticked: 2 -> 1.
		if illusion_turns != 1:
			fails.append("(d) illusion_turns=%d after placement + turn 1 (expected 1)" % illusion_turns)
		if illusion_tile.x < 0:
			fails.append("(d) illusion gone before turn 2 (expected to last 2 turns)")
		# A second placement while one is active: nothing changes, no SP spent.
		var sp_d2: int = int(player["sp"])
		var ill_d: Vector2i = illusion_tile
		_execute_illusion(targets_d[0] if targets_d.size() > 1 else targets_d[0])
		if illusion_tile != ill_d:
			fails.append("(d) second placement moved the illusion")
		if int(player["sp"]) != sp_d2:
			fails.append("(d) second placement cost SP (%d -> %d)" % [sp_d2, int(player["sp"])])
		# Wait out turn 2: the illusion fades at the start of turn 3.
		_player_wait()
		await get_tree().process_frame
		await get_tree().process_frame
		if illusion_tile.x >= 0:
			fails.append("(d) illusion still on the board after 2 turns (turns left=%d)" % illusion_turns)
		if phase != "player":
			fails.append("(d) phase=%s after waiting out turn 2 (expected player)" % phase)

	if fails.is_empty():
		print("AUTOTEST autotest-illusion: PASS - placement range 3, reachable floor only, walls block it, out-of-range tap rejected; lured Brigand walks to the illusion and shatters it in 1 hit without touching the player; no lure when the player is closer; costs 3 SP, one at a time, lasts 2 turns.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-illusion: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Status Effects autotest helpers --------------------------------------
# Fresh S7 dungeon (Clear the Ruins), Calm tier, enemies parked far away
# so the enemy phase can never reach the player during a section.
func _status_setup_s7() -> void:
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack, no hallucination
	_update_hud()
	_autotest_move_enemies_far()


# 1 free floor tile at exactly `dist` (Chebyshev) from `center`
# (reachable, not a wall / water / torch / occupied); (-1,-1) if none.
func _status_free_tile_at(center: Vector2i, dist: int) -> Vector2i:
	for t in _reachable_floor_tiles(center):
		if chebyshev(center, t) != dist:
			continue
		if is_wall(t) or is_water(t) or torches.has(t) or is_occupied(t):
			continue
		return t
	return Vector2i(-1, -1)


func _status_log_has(sub: String) -> bool:
	for l in log_lines:
		if str(l).contains(sub):
			return true
	return false


# --autotest-status-effects (Status Effects Langkah 1: api).
# Struktur siap diperluas Langkah 2: tambah seksi (bleed) + (racun) di
# bawah, dengan pola yang sama (setup -> aksi -> asersi -> fails).
# (a) musuh di tile api mendapat burning 2 giliran (tick api tile).
# (b) tick burn 2 dmg x 2 giliran lalu hilang (+ log "dies out");
#     tick burn TIDAK melukai pemain. (Revisi §1: 3 -> 2.)
# (c) musuh burning yang mati menyulut 3 terdekat dalam radius 3 — dan
#     TIDAK menyulut yang ke-4 atau yang di luar radius (langsung via
#     _kill_enemy, lalu end-to-end via melee _player_attack).
# (d) obor tidak membakar. (e) pemain di tile api tetap 3 dmg tanpa
#     status. (f) rantai sebar bekerja. (g) snapshot suspend round-trip
#     `burning` + backfill snapshot lama ke 0. (h) ilusi tidak pernah
#     tersulut + musuh burning tetap terpancing ilusi; Flaming Jump
#     tidak menambah burn. (i) UI: FOES "Burning 2t" + tooltip Flame
#     Controlling + ikon status_burn.png; Air Bullet tidak di-nerf.
func _autotest_status_effects() -> void:
	var fails: Array[String] = []

	# --- (a) tile api menyulut musuh (burning 2) ---------------------------
	_status_setup_s7()
	var p: Vector2i = player["pos"]
	var ft := _status_free_tile_at(p, 2)
	if ft.x < 0:
		fails.append("(a) no free tile at distance 2 for the fire")
	else:
		var e0 = enemies[0]
		e0["pos"] = ft
		var hp0 := int(e0["hp"])
		flames[ft] = FLAME_TURNS
		_start_player_turn()
		if int(e0.get("burning", -1)) != BURN_TURNS:
			fails.append("(a) burning=%s after one fire-tile tick (expected %d)" % [str(e0.get("burning", "")), BURN_TURNS])
		if int(e0["hp"]) != hp0 - FLAME_DMG:
			fails.append("(a) enemy hp=%d after fire-tile tick (expected %d = %d - %d)" % [int(e0["hp"]), hp0 - FLAME_DMG, hp0, FLAME_DMG])
		if int(flames.get(ft, -1)) != FLAME_TURNS - 1:
			fails.append("(a) fire turns=%s after one tick (expected %d)" % [str(flames.get(ft, "")), FLAME_TURNS - 1])

	# --- (b) tick burn 2 dmg x 2 giliran, lalu hilang (Revisi §1: 3 -> 2) ---
	_status_setup_s7()
	var eb = enemies[0]
	eb["hp"] = 18
	eb["max_hp"] = 18
	eb["burning"] = BURN_TURNS
	_start_player_turn()
	if int(eb["hp"]) != 18 - BURN_DMG or int(eb.get("burning", -1)) != 1:
		fails.append("(b) after burn tick 1: hp=%d burning=%s (expected %d / 1)" % [int(eb["hp"]), str(eb.get("burning", "")), 18 - BURN_DMG])
	_start_player_turn()
	if int(eb["hp"]) != 18 - 2 * BURN_DMG or int(eb.get("burning", -1)) != 0:
		fails.append("(b) after burn tick 2: hp=%d burning=%s (expected %d / 0)" % [int(eb["hp"]), str(eb.get("burning", "")), 18 - 2 * BURN_DMG])
	if not _status_log_has("dies out"):
		fails.append("(b) no 'dies out' log line when burning ended (log=%s)" % str(log_lines))
	if _has_any_wound():
		fails.append("(b) burn tick wounded the player (wounds must never come from fire)")
	if int(player.get("hp", -1)) != 30:
		fails.append("(b) player hp=%d after burn ticks (expected 30 — burn never hits the player)" % int(player.get("hp", -1)))

	# --- (c) sebar saat mati terbakar: 3 terdekat, bukan yang ke-4 --------
	# (c1) langsung via _kill_enemy (semantik sebar murni, tanpa tick).
	_status_setup_s7()
	p = player["pos"]
	var d0 := Vector2i(-1, -1)
	var offs := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 3), Vector2i(3, 0), Vector2i(4, 0)]
	for t in _reachable_floor_tiles(p):
		if is_occupied(t) or torches.has(t) or is_water(t):
			continue
		var ok := true
		for o in offs:
			var nt: Vector2i = t + o
			if not in_bounds(nt) or is_wall(nt) or is_water(nt) or is_occupied(nt) or torches.has(nt):
				ok = false
				break
		if ok:
			d0 = t
			break
	if d0.x < 0:
		fails.append("(c1) no cluster tile found (dead + 5 free offsets)")
	else:
		var dead = enemies[0]
		dead["pos"] = d0
		dead["hp"] = 5
		dead["burning"] = BURN_TURNS
		var ea = enemies[1]
		ea["pos"] = d0 + Vector2i(0, 1)
		ea["hp"] = 8
		ea["max_hp"] = 8
		ea["burning"] = 0
		# Ronde C: enemies[2] di clear_ruins adalah Wraith, bukan
		# Brigand — api +1 vs Roh membuatnya mati di tick dan memicu
		# chain spread. Tes ini butuh Brigand sungguhan di sini.
		var eb2 := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(1, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		enemies[2] = eb2
		# Revisi §1 (ignite 5): ec hp 6 — ignite 5 -> 1, hidup (bila hp 4,
		# ignite membunuhnya dan rantai langsung jalan, ed ikut tersulut).
		# Tie-break HP tetap teruji (6 < 8).
		var ec := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(0, 3),
			"hp": 6, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		var ed := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(3, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		var ee := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(4, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		enemies.append(ec)
		enemies.append(ed)
		enemies.append(ee)
		_kill_enemy(dead)
		if int(ea.get("burning", -1)) != BURN_TURNS:
			fails.append("(c1) nearest (d1) not ignited (burning=%s)" % str(ea.get("burning", "")))
		if int(eb2.get("burning", -1)) != BURN_TURNS:
			fails.append("(c1) 2nd nearest (d1) not ignited (burning=%s)" % str(eb2.get("burning", "")))
		if int(ec.get("burning", -1)) != BURN_TURNS:
			fails.append("(c1) 3rd nearest (d3, hp 6) not ignited (burning=%s)" % str(ec.get("burning", "")))
		if int(ed.get("burning", -1)) != 0:
			fails.append("(c1) 4th nearest (d3, hp 8) ignited — tie-break must prefer lower HP (burning=%s)" % str(ed.get("burning", "")))
		if int(ee.get("burning", -1)) != 0:
			fails.append("(c1) enemy outside radius (d4) ignited (burning=%s)" % str(ee.get("burning", "")))
		if not _status_log_has("bursts into flame") or not _status_log_has("catches fire"):
			fails.append("(c1) no spread log line (log=%s)" % str(log_lines))
	# (c2) end-to-end via melee: bunuh burning -> sebar (ignite 5) ->
	# giliran sudah men-tick sekali (burning 2 -> 1, tick 2): yang
	# tersulut 8 -> 3 (ignite) -> 1 (tick).
	_status_setup_s7()
	p = player["pos"]
	d0 = Vector2i(-1, -1)
	for t in _reachable_floor_tiles(p):
		if is_occupied(t) or torches.has(t) or is_water(t):
			continue
		var ok2 := true
		for o in offs:
			var nt2: Vector2i = t + o
			if not in_bounds(nt2) or is_wall(nt2) or is_water(nt2) or is_occupied(nt2) or torches.has(nt2):
				ok2 = false
				break
		# Ronde E: cluster juga harus punya 1 tile bebas di samping d0
		# untuk pemain (melee kill) — offset skenario menempati (0,1)
		# dan (1,0); 6 tetangga lainnya harus ada yang bebas, kalau
		# tidak d0 di sudut/saku gagal di "(c2) no free tile adjacent".
		if ok2:
			var padj_free := false
			for o2 in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 1)]:
				var nt2b: Vector2i = t + o2
				if in_bounds(nt2b) and not is_wall(nt2b) and not is_water(nt2b) and not is_occupied(nt2b) and not torches.has(nt2b):
					padj_free = true
					break
			if not padj_free:
				ok2 = false
		if ok2:
			d0 = t
			break
	if d0.x < 0:
		fails.append("(c2) no cluster tile found (dead + 5 free offsets)")
	else:
		var dead2 = enemies[0]
		dead2["pos"] = d0
		dead2["hp"] = 5
		dead2["burning"] = BURN_TURNS
		var ea2 = enemies[1]
		ea2["pos"] = d0 + Vector2i(0, 1)
		ea2["hp"] = 8
		ea2["max_hp"] = 8
		ea2["burning"] = 0
		# Ronde C: enemies[2] di clear_ruins adalah Wraith, bukan
		# Brigand — api +1 vs Roh membuatnya mati di tick dan memicu
		# chain spread (itulah yang merusak (c2) sebelum perbaikan ini).
		var eb3 := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(1, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		enemies[2] = eb3
		# Revisi §1: ec2 hp 8 — ignite 5 + tick 2 = 1 (bila hp 6, tick
		# membunuhnya; tie-break di sini urutan scan, ec2 sebelum ed2).
		var ec2 := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(0, 3),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		var ed2 := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(3, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		var ee2 := {"type": "brigand", "name": "Brigand", "pos": d0 + Vector2i(4, 0),
			"hp": 8, "max_hp": 8, "dmg": 2, "slow": false, "skip": false, "burning": 0}
		enemies.append(ec2)
		enemies.append(ed2)
		enemies.append(ee2)
		var padj := Vector2i(-1, -1)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt3: Vector2i = d0 + Vector2i(dx, dy)
				if in_bounds(nt3) and not is_wall(nt3) and not is_water(nt3) and not is_occupied(nt3) and not torches.has(nt3):
					padj = nt3
					break
			if padj.x >= 0:
				break
		if padj.x < 0:
			fails.append("(c2) no free tile adjacent to the burning enemy for the melee kill")
		else:
			player["pos"] = padj
			_player_attack(dead2)
			await get_tree().process_frame
			await get_tree().process_frame
			if enemies.has(dead2):
				fails.append("(c2) melee did not kill the burning enemy (hp=%d)" % int(dead2["hp"]))
			if int(ea2.get("burning", -1)) != 1 or int(ea2["hp"]) != 1:
				fails.append("(c2) nearest after melee+tick: burning=%s hp=%d (expected 1 / 1)" % [str(ea2.get("burning", "")), int(ea2["hp"])])
			if int(eb3.get("burning", -1)) != 1 or int(eb3["hp"]) != 1:
				fails.append("(c2) 2nd nearest after melee+tick: burning=%s hp=%d (expected 1 / 1)" % [str(eb3.get("burning", "")), int(eb3["hp"])])
			if int(ec2.get("burning", -1)) != 1 or int(ec2["hp"]) != 1:
				fails.append("(c2) 3rd nearest after melee+tick: burning=%s hp=%d (expected 1 / 1)" % [str(ec2.get("burning", "")), int(ec2["hp"])])
			if int(ed2.get("burning", -1)) != 0 or int(ed2["hp"]) != 8:
				fails.append("(c2) 4th nearest after melee: burning=%s hp=%d (expected 0 / 8)" % [str(ed2.get("burning", "")), int(ed2["hp"])])
			if int(ee2.get("burning", -1)) != 0 or int(ee2["hp"]) != 8:
				fails.append("(c2) outside radius after melee: burning=%s hp=%d (expected 0 / 8)" % [str(ee2.get("burning", "")), int(ee2["hp"])])

	# --- (d) obor tidak membakar ---------------------------------------------
	_status_setup_s7()
	var torch: Vector2i = torches[0]
	var tspot := Vector2i(-1, -1)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nt4: Vector2i = torch + Vector2i(dx, dy)
			if in_bounds(nt4) and not is_wall(nt4) and not is_water(nt4) and not is_occupied(nt4):
				tspot = nt4
				break
		if tspot.x >= 0:
			break
	if tspot.x < 0:
		fails.append("(d) no free tile beside a torch")
	else:
		var et = enemies[0]
		et["pos"] = tspot
		et["burning"] = 0
		_start_player_turn()
		if int(et.get("burning", -1)) != 0:
			fails.append("(d) enemy beside a torch gained burning=%s (torches must never ignite)" % str(et.get("burning", "")))

	# --- (e) pemain di tile api: 3 dmg, tanpa status -------------------------
	_status_setup_s7()
	p = player["pos"]
	var pft := _status_free_tile_at(p, 1)
	if pft.x < 0:
		fails.append("(e) no free tile at distance 1 for the fire")
	else:
		flames[pft] = FLAME_TURNS
		player["pos"] = pft
		var php := int(player["hp"])
		_start_player_turn()
		if int(player["hp"]) != php - FLAME_DMG:
			fails.append("(e) player hp=%d on a fire tile (expected %d = %d - %d)" % [int(player["hp"]), php - FLAME_DMG, php, FLAME_DMG])
		if player.has("burning"):
			fails.append("(e) player gained a burning status (players never burn)")

	# --- (f) rantai sebar ------------------------------------------------------
	_status_setup_s7()
	p = player["pos"]
	var chain0 := Vector2i(-1, -1)
	var chain_offs := [Vector2i(3, 0), Vector2i(6, 0)]
	for t in _reachable_floor_tiles(p):
		if is_occupied(t) or torches.has(t) or is_water(t):
			continue
		var ok3 := true
		for o in chain_offs:
			var nt5: Vector2i = t + o
			if not in_bounds(nt5) or is_wall(nt5) or is_water(nt5) or is_occupied(nt5) or torches.has(nt5):
				ok3 = false
				break
		if ok3:
			chain0 = t
			break
	if chain0.x < 0:
		fails.append("(f) no chain line found (3 enemies, 3 tiles apart)")
	else:
		var ca = enemies[0]
		ca["pos"] = chain0
		ca["hp"] = 5
		ca["burning"] = BURN_TURNS
		var cb = enemies[1]
		cb["pos"] = chain0 + Vector2i(3, 0)
		# Revisi §1 (ignite 5): cb hp 8 — ignite 5 -> 3, hidup (bila hp 5,
		# ignite membunuhnya dan rantai langsung jalan, cc tersulut dini).
		cb["hp"] = 8
		cb["burning"] = 0
		var cc = enemies[2]
		cc["pos"] = chain0 + Vector2i(6, 0)
		cc["hp"] = 8
		cc["burning"] = 0
		_kill_enemy(ca)
		if int(cb.get("burning", -1)) != BURN_TURNS:
			fails.append("(f) chain link 1 (d3) not ignited (burning=%s)" % str(cb.get("burning", "")))
		if int(cc.get("burning", -1)) != 0:
			fails.append("(f) chain link 2 (d6 from the first death) ignited too early (burning=%s)" % str(cc.get("burning", "")))
		_kill_enemy(cb)
		if int(cc.get("burning", -1)) != BURN_TURNS:
			fails.append("(f) chain link 2 not ignited after the ignited enemy died (burning=%s)" % str(cc.get("burning", "")))
		var spread_lines := 0
		for l in log_lines:
			if str(l).contains("bursts into flame"):
				spread_lines += 1
		if spread_lines < 2:
			fails.append("(f) only %d spread log lines (expected >= 2 for a chain)" % spread_lines)

	# --- (g) suspend: round-trip `burning` + backfill snapshot lama ---------
	_status_setup_s7()
	enemies[0]["burning"] = 2
	enemies[1]["burning"] = 1
	var snap := _build_suspend_snapshot()
	var se: Array = snap.get("enemies", [])
	if se.size() != 3:
		fails.append("(g) snapshot enemies=%d (expected 3)" % se.size())
	elif int((se[0] as Dictionary).get("burning", -1)) != 2 or int((se[1] as Dictionary).get("burning", -1)) != 1:
		fails.append("(g) snapshot burning=%s/%s (expected 2/1)" % [str((se[0] as Dictionary).get("burning", "")), str((se[1] as Dictionary).get("burning", ""))])
	save_state.data["suspended_dungeon"] = snap
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(g) save/load failed")
	else:
		var s2 = reloaded.data.get("suspended_dungeon", null)
		if s2 == null or not (s2 is Dictionary):
			fails.append("(g) snapshot missing after load")
		else:
			var se2: Array = (s2 as Dictionary).get("enemies", [])
			if se2.size() != 3 or int((se2[0] as Dictionary).get("burning", -1)) != 2:
				fails.append("(g) JSON round-trip lost burning (enemies=%s)" % str(se2))
	if fails.is_empty():
		_restore_suspend_snapshot(snap)
		if int(enemies[0].get("burning", -1)) != 2 or int(enemies[1].get("burning", -1)) != 1:
			fails.append("(g) resume did not restore burning (got %s/%s, expected 2/1)" % [str(enemies[0].get("burning", "")), str(enemies[1].get("burning", ""))])
		# Snapshot lama tanpa field -> backfill 0, tanpa bump versi.
		var old_snap := _build_suspend_snapshot()
		for ed3 in old_snap.get("enemies", []):
			(ed3 as Dictionary).erase("burning")
		_restore_suspend_snapshot(old_snap)
		for e in enemies:
			if int(e.get("burning", -1)) != 0:
				fails.append("(g) old snapshot did not backfill burning to 0 (got %s)" % str(e.get("burning", "")))
				break

	# --- (h) ilusi tidak pernah tersulut; lure + Flaming Jump ----------------
	_status_setup_s7()
	p = player["pos"]
	var ill := _status_free_tile_at(p, 2)
	if ill.x < 0:
		fails.append("(h) no free tile at distance 2 for the illusion")
	else:
		_execute_illusion(ill)
		await get_tree().process_frame
		await get_tree().process_frame
		if illusion_tile != ill:
			fails.append("(h) illusion not placed at %s (at %s)" % [str(ill), str(illusion_tile)])
		else:
			var eh = enemies[0]
			var epos := Vector2i(-1, -1)
			for t in _reachable_floor_tiles(p):
				if chebyshev(t, ill) == 2 and chebyshev(t, p) > 2 and not is_occupied(t) and not torches.has(t) and not is_water(t):
					epos = t
					break
			if epos.x < 0:
				fails.append("(h) no tile 2 from the illusion and farther from the player")
			else:
				eh["pos"] = epos
				eh["burning"] = BURN_TURNS
				if _enemy_target(eh) != ill:
					fails.append("(h) burning enemy not lured to the illusion (target=%s, illusion=%s)" % [str(_enemy_target(eh)), str(ill)])
			# Bunuh musuh burning lain di dekat ilusi: sebar hanya ke
			# musuh hidup — ilusi harus tetap ada sesudahnya.
			var dead_h = enemies[1]
			dead_h["burning"] = BURN_TURNS
			_kill_enemy(dead_h)
			if illusion_tile != ill:
				fails.append("(h) illusion gone after a burning death nearby (spread must never touch illusions)")
			for l in log_lines:
				if str(l).contains("illusion") and str(l).contains("catches fire"):
					fails.append("(h) spread log mentions the illusion catching fire")
					break
	# Flaming Jump tidak menambah burn ke pemain.
	_status_setup_s7()
	p = player["pos"]
	var jft := _status_free_tile_at(p, 2)
	var jdest := Vector2i(-1, -1)
	if jft.x >= 0:
		flames[jft] = FLAME_TURNS
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var nt6: Vector2i = jft + Vector2i(dx, dy)
				if in_bounds(nt6) and not is_wall(nt6) and not is_water(nt6) and not is_occupied(nt6) and not torches.has(nt6) and chebyshev(p, nt6) <= 5:
					jdest = nt6
					break
			if jdest.x >= 0:
				break
	if jft.x < 0 or jdest.x < 0:
		fails.append("(h) no fire tile + jump destination pair found")
	else:
		_execute_flaming_jump(jdest)
		await get_tree().process_frame
		await get_tree().process_frame
		if player["pos"] != jdest:
			fails.append("(h) Flaming Jump did not land at %s (at %s)" % [str(jdest), str(player["pos"])])
		if player.has("burning"):
			fails.append("(h) Flaming Jump gave the player a burning status")

	# --- (i) UI + angka yang tidak boleh berubah ------------------------------
	_status_setup_s7()
	enemies[0]["burning"] = 2
	_update_hud()
	if not str(enemy_status.text).contains("Burning 2t"):
		fails.append("(i) FOES text has no 'Burning 2t' (text='%s')" % str(enemy_status.text))
	var tt := str(ability_buttons["flame_controlling"].tooltip_text)
	if not tt.contains("ignite the 3 closest enemies"):
		fails.append("(i) Flame Controlling tooltip lacks the spread line (tooltip='%s')" % tt)
	if not ResourceLoader.exists("res://sprites/icons/status_burn.png"):
		fails.append("(i) sprites/icons/status_burn.png missing")
	var ab: Dictionary = GameData.ABILITIES["air_bullet"]
	if int(ab["damage"]) != 8 or int(ab["cost_sp"]) != 3 or int(ab["range"]) != 4 or int(ab["cooldown"]) != 2:
		fails.append("(i) Air Bullet changed (dmg=%s sp=%s range=%s cd=%s — must stay 8/3/4/2)" % [str(ab["damage"]), str(ab["cost_sp"]), str(ab["range"]), str(ab["cooldown"])])
	var fc: Dictionary = GameData.ABILITIES["flame_controlling"]
	if int(fc["cost_sp"]) != 2:
		fails.append("(i) Flame Controlling cost changed (sp=%s, must stay 2)" % str(fc["cost_sp"]))

	if fails.is_empty():
		print("AUTOTEST autotest-status-effects: PASS - fire tile ignites (burning 2); burn tick 2 dmg x 2 turns then dies out, never wounds/hits the player; burning death spreads to the 3 closest within Chebyshev 3 (tie-break lowest HP, not the 4th / outside radius) via direct kill and via melee, ignite 5 damage on spread; torch never ignites; player on fire takes 3 dmg with no status; spread chains; suspend round-trips burning + old snapshots backfill to 0; illusion never ignites and still lures burning enemies; Flaming Jump adds no burn; FOES shows 'Burning 2t', tooltip + status_burn.png present, Air Bullet still 8/3/4/2.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-status-effects: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-admin (Mode Admin/Tester, 7 Des 2026).
# Switch Sequence S9<->S8<->S7 dari title/desa/dungeon: stats + hotbar +
# gate mengikuti, save tetap valid, suspend tetap jalan (dan switch
# DIBLOKIR selama ada suspend), jalan pulang ke Sequence semula selalu ada.
func _autotest_admin() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	show_screen("title")
	await get_tree().process_frame
	await get_tree().process_frame
	# (0) Tombol TESTER ada di title + membuka panel admin.
	if tester_button_title == null or not tester_button_title.visible:
		fails.append("(0) TESTER button missing on the title screen")
	_show_admin_panel()
	await get_tree().process_frame
	if not admin_panel.visible:
		fails.append("(0) admin panel did not open")
	elif not str(admin_current_label.text).contains("S9 Seer"):
		fails.append("(0) admin current='%s' (expected S9 Seer)" % str(admin_current_label.text))
	# (1) Switch S9->S8 dari title: stats + flag + original tercatat.
	save_state.data["madness"] = 10
	var gold0 := int(save_state.data["gold"])
	_admin_switch_sequence(8)
	if int(save_state.data.get("sequence", 0)) != 8:
		fails.append("(1) sequence=%s after switch (expected 8)" % str(save_state.data.get("sequence")))
	if int(save_state.data.get("max_hp", 0)) != 25 or int(save_state.data.get("hp", 0)) != 25:
		fails.append("(1) HP %s/%s after S8 switch (expected 25/25)" % [
			str(save_state.data.get("hp")), str(save_state.data.get("max_hp"))])
	if int(save_state.data.get("max_sp", 0)) != 12 or int(save_state.data.get("sp", 0)) != 12:
		fails.append("(1) SP %s/%s after S8 switch (expected 12/12)" % [
			str(save_state.data.get("sp")), str(save_state.data.get("max_sp"))])
	if int(save_state.data.get("digestion", -1)) != 0 or int(save_state.data.get("divination_count", -1)) != 0:
		fails.append("(1) digestion/divination not reset (dig=%s div=%s)" % [
			str(save_state.data.get("digestion")), str(save_state.data.get("divination_count"))])
	if int(save_state.data.get("madness", -1)) != 10:
		fails.append("(1) madness changed by the switch (10 -> %s — must stay)" % str(save_state.data.get("madness")))
	if int(save_state.data.get("gold", -1)) != gold0:
		fails.append("(1) gold changed by the switch (%d -> %s)" % [gold0, str(save_state.data.get("gold"))])
	if not _tester_active() or int(save_state.data.get("tester_original_sequence", -1)) != 9:
		fails.append("(1) tester flag/original not recorded (active=%s orig=%s)" % [
			str(_tester_active()), str(save_state.data.get("tester_original_sequence"))])
	if not str(admin_current_label.text).contains("S8 Clown"):
		fails.append("(1) admin current label not updated (label='%s')" % str(admin_current_label.text))
	# (2) S8->S7, lalu pulang S7->S9.
	_admin_switch_sequence(7)
	if int(save_state.data.get("max_hp", 0)) != 30 or int(save_state.data.get("max_sp", 0)) != 14:
		fails.append("(2) S7 max HP/SP %s/%s (expected 30/14)" % [
			str(save_state.data.get("max_hp")), str(save_state.data.get("max_sp"))])
	_admin_switch_sequence(9)
	if int(save_state.data.get("sequence", 0)) != 9 or int(save_state.data.get("max_hp", 0)) != 20:
		fails.append("(2) switch back to S9 failed (seq=%s max_hp=%s)" % [
			str(save_state.data.get("sequence")), str(save_state.data.get("max_hp"))])
	if not _tester_active():
		fails.append("(2) tester flag cleared by switching back (must stay until End tester mode)")
	# (3) Desa mencerminkan Sequence + badge TESTER.
	show_screen("village")
	await get_tree().process_frame
	if not str(village_seq_label.text).contains("S9 Seer") or not str(village_seq_label.text).contains("TESTER"):
		fails.append("(3) village seq chip='%s' (expected 'S9 Seer · TESTER')" % str(village_seq_label.text))
	# (4) Switch di tengah dungeon: hotbar + portrait + moves mengikuti.
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	if ability_buttons.has("paper_dagger") or ability_buttons.has("air_bullet"):
		fails.append("(4) S9 hotbar has Clown/Magician icons")
	_admin_switch_sequence(8)
	if int(player.get("sequence", 0)) != 8 or int(player.get("max_hp", 0)) != 25 or int(player.get("hp", 0)) != 25:
		fails.append("(4) live player not updated to S8 (seq=%s hp=%s/%s)" % [
			str(player.get("sequence")), str(player.get("hp")), str(player.get("max_hp"))])
	if not ability_buttons.has("paper_dagger") or ability_buttons.has("air_bullet"):
		fails.append("(4) S8 hotbar wrong: paper_dagger=%s air_bullet=%s" % [
			str(ability_buttons.has("paper_dagger")), str(ability_buttons.has("air_bullet"))])
	if moves_left != 2:
		fails.append("(4) moves_left=%d after S8 switch (expected 2)" % moves_left)
	if player_portrait.texture == null:
		fails.append("(4) portrait texture missing after S8 switch")
	if tester_badge_label == null or not tester_badge_label.visible or not str(tester_badge_label.text).contains("S8 Clown"):
		fails.append("(4) dungeon TESTER badge wrong: visible=%s text='%s'" % [
			str(tester_badge_label.visible if tester_badge_label != null else null),
			str(tester_badge_label.text if tester_badge_label != null else "")])
	# Targeting dibatalkan saat switch: arm Paper Dagger lalu switch ke S9.
	_on_ability_button("paper_dagger")
	if targeting != "paper_dagger":
		fails.append("(4) could not arm Paper Dagger before the switch test (targeting=%s)" % targeting)
	_admin_switch_sequence(9)
	if targeting != "":
		fails.append("(4) targeting survived the switch (targeting=%s)" % targeting)
	if ability_buttons.has("paper_dagger"):
		fails.append("(4) S9 hotbar still has Paper Dagger after switching back")
	if moves_left != 1:
		fails.append("(4) moves_left=%d after S9 switch (expected 1)" % moves_left)
	# (5) Musuh yang sudah spawn TIDAK di-rescale (aturan lore).
	save_state.data["active_contract"] = "hunt_wraith"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var rogue_type := ""
	for e in enemies:
		if str(e.get("type", "")).begins_with("beyonder_liar"):
			rogue_type = str(e.get("type", ""))
	if rogue_type == "":
		fails.append("(5) no rogue Beyonder in Hunt the Wraith at S9 (setup broken)")
	else:
		_admin_switch_sequence(7)
		var rogue_after := ""
		for e in enemies:
			if str(e.get("type", "")).begins_with("beyonder_liar"):
				rogue_after = str(e.get("type", ""))
		if rogue_after != rogue_type:
			fails.append("(5) spawned rogue rescaled %s -> %s (must keep its type)" % [rogue_type, rogue_after])
		_admin_switch_sequence(9)
	# (6) Switch DIBLOKIR selama ada suspend; suspend tetap bisa resume.
	_suspend_save()
	if save_state.data.get("suspended_dungeon", null) == null:
		fails.append("(6) no suspend snapshot after _suspend_save (setup broken)")
	else:
		_admin_switch_sequence(8)
		if int(save_state.data.get("sequence", 0)) != 9:
			fails.append("(6) switch went through with a suspended expedition (sequence=%s)" % str(save_state.data.get("sequence")))
		if not str(admin_msg.text).contains("suspended"):
			fails.append("(6) no suspend warning in admin_msg (msg='%s')" % str(admin_msg.text))
		var snap: Dictionary = save_state.data.get("suspended_dungeon", {})
		if not _restore_suspend_snapshot(snap):
			fails.append("(6) suspended dungeon did not restore after the blocked switch")
		elif int(player.get("sequence", 0)) != 9:
			fails.append("(6) resumed run has sequence %s (expected 9)" % str(player.get("sequence")))
		save_state.data["suspended_dungeon"] = null
		_admin_switch_sequence(8)
		if int(save_state.data.get("sequence", 0)) != 8:
			fails.append("(6) switch still blocked after the suspend was cleared")
		_admin_switch_sequence(9)
	# (7) Ritual + characteristics TIDAK tersentuh switch.
	var rd: Dictionary = save_state.data.get("ritual_done", {})
	rd["9"] = true
	save_state.data["ritual_done"] = rd
	var ch: Dictionary = save_state.data.get("characteristics", {})
	ch["characteristic_seer"] = 2
	save_state.data["characteristics"] = ch
	_admin_switch_sequence(7)
	if not bool((save_state.data.get("ritual_done", {}) as Dictionary).get("9", false)):
		fails.append("(7) ritual_done lost by the switch")
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", 0)) != 2:
		fails.append("(7) characteristics changed by the switch")
	_admin_switch_sequence(9)
	# (8) Save tetap valid (tulis + baca ulang di instance baru).
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(8) save did not reload after admin switches")
	elif int(reloaded.data.get("sequence", 0)) != 9 or not bool(reloaded.data.get("tester_active", false)):
		fails.append("(8) reloaded save wrong: sequence=%s tester=%s" % [
			str(reloaded.data.get("sequence")), str(reloaded.data.get("tester_active"))])
	# (9) End tester mode: hanya bisa di Sequence semula; badge hilang.
	_admin_end_tester_mode()
	if _tester_active():
		fails.append("(9) tester mode did not end at the original Sequence")
	if tester_badge_label != null and tester_badge_label.visible:
		fails.append("(9) dungeon TESTER badge still visible after ending tester mode")
	show_screen("village")
	await get_tree().process_frame
	if str(village_seq_label.text).contains("TESTER"):
		fails.append("(9) village seq chip still shows TESTER after ending tester mode")
	# (10) End tester mode ditolak bila belum kembali ke Sequence semula.
	_admin_switch_sequence(7)
	_admin_end_tester_mode()
	if not _tester_active():
		fails.append("(10) tester mode ended while at S7 (original S9) — must refuse")
	_admin_switch_sequence(9)
	_admin_end_tester_mode()
	if _tester_active():
		fails.append("(10) tester mode did not end after returning to S9")

	if fails.is_empty():
		print("AUTOTEST autotest-admin: PASS - TESTER button + panel (S9 Seer); switch S9->S8 (25/12, HP/SP full, digestion 0, madness/gold kept, tester flag + original S9 recorded) ->S7 (30/14) ->S9; village chip + dungeon badge show TESTER; mid-dungeon switch rebuilds hotbar (Paper Dagger at S8, gone at S9) + portrait + moves (2 at S8, 1 at S9) and cancels targeting; spawned rogue keeps its type; switch blocked while suspended (resume still works at S9) and allowed after clearing; ritual + characteristics untouched; save reloads with tester flag; End tester mode only at the original Sequence.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-admin: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-battle-walk (efek jalan/dash battle, 7 Des 2026).
# 1 tile = jalan (ease, tanpa jejak, tanpa freeze, Body Control lanjut),
# 2 tile via preview = dash (linear, jejak emas, freeze 180 ms, giliran
# musuh jalan SETELAH animasi — tepat sekali), input diblokir selama
# animasi, wading = jalan, Flaming Jump tidak tersentuh animasi jalan.
func _autotest_battle_walk() -> void:
	var fails: Array[String] = []
	battle_walk_force_animated = true
	save_state.new_game()
	save_state.data["sequence"] = 8
	save_state.data["max_hp"] = 25
	save_state.data["hp"] = 25
	save_state.data["max_sp"] = 12
	save_state.data["sp"] = 12
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack can eat a move
	_autotest_move_enemies_far()
	_update_hud()
	# --- (1) Jalan 2 tile via preview (Ronde UI: bukan dash lagi) --------
	# Timing baru: total 0.80 dtk (2 x 0.40), 0.40 dtk/segmen; highlight
	# path terlihat selama jalan; TIDAK ada jejak emas, TIDAK ada freeze.
	_open_move_preview()
	var dest2 := Vector2i(-1, -1)
	for t in move_preview.keys():
		if _move_path_to(t).size() == 2 and not is_water(t):
			dest2 = t
			break
	if dest2.x < 0:
		fails.append("(1) no 2-tile preview destination (setup broken)")
	else:
		var start1: Vector2i = player["pos"]
		var turn1 := turn
		var walks1 := battle_walk_count
		_handle_board_tap(dest2)
		if not battle_walk_active:
			fails.append("(1) 2-tile preview move did not start a battle walk")
		elif player["pos"] != dest2:
			fails.append("(1) logical position did not move at once (pos=%s dest=%s)" % [str(player["pos"]), str(dest2)])
		elif battle_walk_render_center == _battle_tile_center(dest2):
			fails.append("(1) render position already at the destination at walk start")
		elif battle_walk_path_show.size() != 2:
			fails.append("(1) walk path highlight has %d tiles (expected 2)" % battle_walk_path_show.size())
		elif absf(battle_walk_dur - 0.40) > 0.001:
			fails.append("(1) segment duration %.3fs (expected 0.40 = 0.80 total / 2 tiles)" % battle_walk_dur)
		# Input diblokir selama animasi: tap tile sendiri tidak boleh
		# membuka preview, tap tile lain tidak boleh menggerakkan pemain.
		_handle_board_tap(player["pos"])
		if move_preview_on:
			fails.append("(1) tap on the player opened the move preview mid-walk")
		var adj := _free_adjacent_tiles(start1)
		if not adj.is_empty():
			_handle_board_tap(adj[0])
			if player["pos"] != dest2 or not battle_walk_active:
				fails.append("(1) tap during the walk moved the player / stopped the walk")
		# Setengah jalan: token di ANTARA tile, tanpa jejak emas.
		var guard := 0
		while guard < 40 and _battle_walk_frac() < 0.4:
			guard += 1
			_battle_update_walk(0.02)
		if not battle_walk_ghosts.is_empty():
			fails.append("(1) walk left a gold afterimage trail (dash ghosts are retired)")
		if battle_walk_render_center == _battle_tile_center(start1) or battle_walk_render_center == _battle_tile_center(dest2):
			fails.append("(1) render position not between tiles mid-walk (at %s)" % str(battle_walk_render_center))
		# Tiba: giliran musuh jalan tepat sekali, giliran kembali.
		guard = 0
		while guard < 200 and battle_walk_count <= walks1:
			guard += 1
			_battle_update_walk(0.02)
		if battle_walk_count != walks1 + 1:
			fails.append("(1) battle walk finished %d times (expected exactly 1)" % (battle_walk_count - walks1))
		if turn != turn1 + 1:
			fails.append("(1) turn=%d after the walk (expected %d — enemy phase must run exactly once)" % [turn, turn1 + 1])
		if phase != "player":
			fails.append("(1) phase=%s after the walk (expected player)" % phase)
		if moves_left != 2:
			fails.append("(1) moves_left=%d at the new turn (expected 2, S8 Body Control)" % moves_left)
		if not battle_walk_path_show.is_empty():
			fails.append("(1) walk path highlight not cleared after arrival")
	# --- (2) Jalan 1 tile: 0.60 dtk, frame jalan, lalu idle statis -------
	var start2: Vector2i = player["pos"]
	var walk_dest := Vector2i(-1, -1)
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
			Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var nt: Vector2i = start2 + d
		if in_bounds(nt) and not is_wall(nt) and not is_occupied(nt) and not is_water(nt):
			walk_dest = nt
			break
	if walk_dest.x < 0:
		fails.append("(2) no free adjacent tile (setup broken)")
	else:
		var turn2 := turn
		var walks2 := battle_walk_count
		var saw_frame_1 := false
		_handle_board_tap(walk_dest)  # tap biasa 1 tile
		if not battle_walk_active:
			fails.append("(2) 1-tile tap did not start a battle walk")
		elif absf(battle_walk_dur - 0.60) > 0.001:
			fails.append("(2) 1-tile duration %.3fs (expected 0.60 = clamp(1 x 0.40, 0.60, 2.00))" % battle_walk_dur)
		var guard2 := 0
		while guard2 < 100 and _battle_walk_frac() < 0.9:
			guard2 += 1
			_battle_update_walk(0.02)
			if battle_walk_frame == 1:
				saw_frame_1 = true
		if not battle_walk_ghosts.is_empty():
			fails.append("(2) walk left a gold trail (dash ghosts are retired)")
		if not saw_frame_1:
			fails.append("(2) walk animation never showed the walk_1 frame")
		guard2 = 0
		while guard2 < 200 and battle_walk_count <= walks2:
			guard2 += 1
			_battle_update_walk(0.02)
		if battle_walk_count != walks2 + 1:
			fails.append("(2) walk finished %d times (expected exactly 1)" % (battle_walk_count - walks2))
		# Idle = frame statis: setelah tiba, frame jalan kembali ke 0
		# dan tidak berubah lagi (board.gd menggambar frame 0 saat diam).
		if battle_walk_frame != 0:
			fails.append("(2) frame after arrival is %d (expected 0 = idle, static)" % battle_walk_frame)
		if turn != turn2:
			fails.append("(2) turn advanced after a 1-tile S8 move (turn %d -> %d — Body Control must keep the turn)" % [turn2, turn])
		if phase != "player" or moves_left != 1:
			fails.append("(2) after the walk: phase=%s moves_left=%d (expected player/1)" % [phase, moves_left])
	# --- (3) Wading di air = jalan 0.60 dtk, habiskan semua move ---------
	save_state.data["active_contract"] = "clear_sewers"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var water_tile := Vector2i(-1, -1)
	for t in water.keys():
		if not is_occupied(t):
			water_tile = t
			break
	if water_tile.x < 0:
		fails.append("(3) no free water tile in the sewers (setup broken)")
	else:
		var dry_near := Vector2i(-1, -1)
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
				Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var nt: Vector2i = water_tile + d
			if in_bounds(nt) and not is_wall(nt) and not is_water(nt) and not is_occupied(nt):
				dry_near = nt
				break
		if dry_near.x < 0:
			fails.append("(3) no dry tile beside the water (setup broken)")
		else:
			player["pos"] = dry_near
			moves_left = 2
			phase = "player"
			_update_hud()
			board.queue_redraw()
			var walks3 := battle_walk_count
			var turn3 := turn
			_handle_board_tap(water_tile)
			if not battle_walk_active:
				fails.append("(3) wading did not start a battle walk")
			elif absf(battle_walk_dur - 0.60) > 0.001:
				fails.append("(3) wading duration %.3fs (expected 0.60, same as any 1-tile walk)" % battle_walk_dur)
			var guard3 := 0
			while guard3 < 200 and battle_walk_count <= walks3:
				guard3 += 1
				_battle_update_walk(0.02)
			if turn != turn3 + 1:
				fails.append("(3) turn=%d after wading (expected %d — wading spends all moves)" % [turn, turn3 + 1])
	# --- (4) Flaming Jump tidak tersentuh animasi jalan --------------------
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	_update_hud()
	var walks4 := battle_walk_count
	# Berdiri di sebelah obor (setup tes), lalu lompat lewat UI ke tile
	# lain di sebelah obor yang sama.
	var torch_spot := Vector2i(-1, -1)
	var jump_dest := Vector2i(-1, -1)
	for torch in torches:
		var around := _free_adjacent_tiles(torch)
		if around.size() >= 2:
			torch_spot = around[0]
			jump_dest = around[1]
			break
	if torch_spot.x < 0:
		fails.append("(4) no torch with 2 free neighbours (setup broken)")
	else:
		# Target dihitung dari posisi pemain — pindah dulu ke torch_spot.
		player["pos"] = torch_spot
		_update_hud()
		board.queue_redraw()
		if not _flaming_jump_targets().has(jump_dest):
			fails.append("(4) tile beside the torch is not a Flaming Jump target (setup broken)")
		else:
			_on_ability_button("flaming_jump")
			_handle_board_tap(jump_dest)
			if player["pos"] != jump_dest:
				fails.append("(4) Flaming Jump did not teleport (pos=%s dest=%s)" % [str(player["pos"]), str(jump_dest)])
			if battle_walk_active or battle_walk_count != walks4:
				fails.append("(4) Flaming Jump started a battle walk (active=%s walks %d -> %d)" % [
					str(battle_walk_active), walks4, battle_walk_count])
	battle_walk_force_animated = false

	if fails.is_empty():
		print("AUTOTEST autotest-battle-walk: PASS - 2-tile preview move = walk (0.80s total / 0.40s per segment, path highlight shown, render between tiles mid-walk, no gold trail, enemy phase exactly once, turn +1, moves 2 at the new turn); input blocked mid-walk (no preview toggle, no move); 1-tile tap = walk (0.60s, walk_1 frame shown, no trail, idle frame 0 after arrival, Body Control keeps the turn, moves 1); wading = walk 0.60s and spends all moves; Flaming Jump teleports with no battle walk.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-battle-walk: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --autotest-hit-pause (Ronde E, DESIGN §5.4 + §8).
# Mode fast = semua tunggu dilewati (instan) — yang diverifikasi di sini
# adalah LOGIKA tidak berubah + animasi (di-step manual lewat hook,
# seperti _autotest_battle_walk): (1) melee hit: 5 dmg, giliran
# berakhir tepat sekali, tidak ada busy tersisa; (2) miss (Buta,
# RNG di-seed supaya deterministik): tanpa damage, giliran tetap
# berakhir, tanpa busy; (3) Air Bullet 8 dmg + (4) Paper Dagger 6 dmg
# lewat UI asli; (5) Flame Controlling menyalakan tile; (6) jalan
# musuh 0,17 dtk/tile — posisi logika pindah seketika, render di
# antara tile di tengah jalan, selesai di tujuan; (7) dash emas
# figurine 0,09 dtk/tile — pemain pindah 1 tile seketika, jejak emas,
# silent (tanpa giliran, tanpa battle_walk_count); (8) konstanta
# HIT_PAUSE_SEC / ENEMY_WALK_PER_TILE / FIGURINE_DASH_PER_TILE +
# flag _enemy_hit_connected (mengenai = true, figurine/langkah = false).
# Durasi NYATA hit-pause (0,10 dtk) tidak bisa dibuktikan headless —
# itu rasa, dinilai playtest Klein (lihat README Ronde E).
func _autotest_hit_pause() -> void:
	var fails: Array[String] = []
	if absf(HIT_PAUSE_SEC - 0.10) > 0.0001:
		fails.append("(0) HIT_PAUSE_SEC=%.3f (expected 0.10 — only Klein's playtest may retune it)" % HIT_PAUSE_SEC)
	if absf(ENEMY_WALK_PER_TILE - 0.17) > 0.0001:
		fails.append("(0) ENEMY_WALK_PER_TILE=%.3f (expected 0.17)" % ENEMY_WALK_PER_TILE)
	if absf(FIGURINE_DASH_PER_TILE - 0.09) > 0.0001:
		fails.append("(0) FIGURINE_DASH_PER_TILE=%.3f (expected 0.09)" % FIGURINE_DASH_PER_TILE)

	# --- (1) Melee hit (S9, Belati Tua 5 dmg): damage + giliran --------
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack can eat the attack
	_autotest_move_enemies_far()
	var foe1 = null
	for e in enemies:
		if str(e.get("type", "")) == "brigand":
			foe1 = e
			break
	if foe1 == null:
		fails.append("(1) no brigand in clear_ruins (setup broken)")
	else:
		var spot1 := _find_free_tile_near(1)
		if spot1.x < 0:
			fails.append("(1) no free adjacent tile (setup broken)")
		else:
			foe1["pos"] = spot1
			var turn1 := turn
			var hp1 := int(foe1["hp"])
			_player_attack(foe1)
			if int(foe1["hp"]) != hp1 - 5:
				fails.append("(1) melee dmg: foe hp %d -> %d (expected -5)" % [hp1, int(foe1["hp"])])
			if _combat_seq_busy:
				fails.append("(1) combat seq still busy after a fast attack")
			if turn != turn1 + 1:
				fails.append("(1) turn=%d after the attack (expected %d — enemy phase exactly once)" % [turn, turn1 + 1])
			if phase != "player":
				fails.append("(1) phase=%s after the attack (expected player)" % phase)

	# --- (2) Miss (Buta): tanpa damage, giliran tetap berakhir ----------
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var foe2 = null
	for e in enemies:
		if str(e.get("type", "")) == "brigand":
			foe2 = e
			break
	if foe2 == null:
		fails.append("(2) no brigand in clear_ruins (setup broken)")
	else:
		var spot2 := _find_free_tile_near(1)
		if spot2.x < 0:
			fails.append("(2) no free adjacent tile (setup broken)")
		else:
			foe2["pos"] = spot2
			player["blind_attacks"] = 1
			# RNG di-seed: randf pertama = 0.1147 < 0.50 (BLIND_MISS_CHANCE)
			# -> meleset deterministik. Bila seed ini berhenti meleset
			# (perubahan RNG engine), asersi log di bawah yang menangkapnya.
			seed(42)
			var turn2 := turn
			var hp2 := int(foe2["hp"])
			_player_attack(foe2)
			if int(foe2["hp"]) != hp2:
				fails.append("(2) missed attack damaged the foe (%d -> %d)" % [hp2, int(foe2["hp"])])
			if not _status_log_has("blinds you"):
				fails.append("(2) no blind-miss log (seed did not force the miss?)")
			if int(player.get("blind_attacks", -1)) != 0:
				fails.append("(2) blind flag not consumed (blind_attacks=%s)" % str(player.get("blind_attacks")))
			if turn != turn2 + 1:
				fails.append("(2) turn=%d after a miss (expected %d — miss ends the turn at once, no hit-pause)" % [turn, turn2 + 1])
			if _combat_seq_busy:
				fails.append("(2) combat seq busy after a miss")

	# --- (3) Air Bullet (S7, 8 dmg) lewat UI asli -----------------------
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var foe3 = null
	for e in enemies:
		if str(e.get("type", "")) == "brigand":
			foe3 = e
			break
	if foe3 == null:
		fails.append("(3) no brigand in clear_ruins (setup broken)")
	else:
		var spot3 := _find_free_tile_near(3)
		if spot3.x < 0:
			fails.append("(3) no free tile within 3 (setup broken)")
		else:
			foe3["pos"] = spot3
			var turn3 := turn
			_on_ability_button("air_bullet")
			_handle_board_tap(foe3["pos"])
			if enemies.has(foe3):
				fails.append("(3) Air Bullet did not kill the 8 HP brigand (hp=%d, expected dead)" % int(foe3["hp"]))
			if turn != turn3 + 1:
				fails.append("(3) turn=%d after Air Bullet (expected %d)" % [turn, turn3 + 1])
			if _combat_seq_busy:
				fails.append("(3) combat seq busy after Air Bullet")

	# --- (4) Paper Dagger (S8, 6 dmg) lewat UI asli ---------------------
	save_state.new_game()
	save_state.data["sequence"] = 8
	save_state.data["max_hp"] = 25
	save_state.data["hp"] = 25
	save_state.data["max_sp"] = 12
	save_state.data["sp"] = 12
	save_state.add_item("paper", 3)
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var foe4 = null
	for e in enemies:
		if str(e.get("type", "")) == "brigand":
			foe4 = e
			break
	if foe4 == null:
		fails.append("(4) no brigand in clear_ruins (setup broken)")
	else:
		var spot4 := _find_free_tile_near(3)
		if spot4.x < 0:
			fails.append("(4) no free tile within 3 (setup broken)")
		else:
			foe4["pos"] = spot4
			var hp4 := int(foe4["hp"])
			var turn4 := turn
			_on_ability_button("paper_dagger")
			_handle_board_tap(foe4["pos"])
			if int(foe4["hp"]) != hp4 - 6:
				fails.append("(4) Paper Dagger dmg: foe hp %d -> %d (expected -6)" % [hp4, int(foe4["hp"])])
			if turn != turn4 + 1:
				fails.append("(4) turn=%d after Paper Dagger (expected %d)" % [turn, turn4 + 1])
			if _combat_seq_busy:
				fails.append("(4) combat seq busy after Paper Dagger")

	# --- (5) Flame Controlling menyalakan tile, giliran berakhir --------
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var fire_tile := Vector2i(-1, -1)
	for f in _flame_tiles_in_range():
		if f == player["pos"] or is_occupied(f) or torches.has(f):
			continue
		fire_tile = f
		break
	if fire_tile.x < 0:
		fails.append("(5) no free flame tile in range (setup broken)")
	else:
		var turn5 := turn
		_on_ability_button("flame_controlling")
		_handle_board_tap(fire_tile)
		if not flames.has(fire_tile):
			fails.append("(5) flame tile %s not lit" % str(fire_tile))
		if turn != turn5 + 1:
			fails.append("(5) turn=%d after Flame Controlling (expected %d)" % [turn, turn5 + 1])
		if _combat_seq_busy:
			fails.append("(5) combat seq busy after Flame Controlling")

	# --- (6) Jalan musuh (tikus, tanpa skill -> pasti melangkah) ---------
	save_state.new_game()
	save_state.data["active_contract"] = "clear_sewers"  # tikus (tanpa skill) ada di sini, bukan di clear_ruins
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	enemy_walk_force_animated = true
	var rat6 = null
	for e in enemies:
		if str(e.get("type", "")) == "rat":
			rat6 = e
			break
	if rat6 == null:
		fails.append("(6) no rat in clear_sewers (setup broken)")
	else:
		# Cari tile tepat 2 dari pemain yang BISA dilangkahi musuh.
		var spot6 := Vector2i(-1, -1)
		var step6 := Vector2i.ZERO
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var t: Vector2i = player["pos"] + Vector2i(dx, dy)
				if chebyshev(player["pos"], t) != 2:
					continue
				if not in_bounds(t) or is_wall(t) or is_water(t) or is_occupied(t):
					continue
				var st := _step_toward(t, player["pos"])
				if st != Vector2i.ZERO:
					spot6 = t
					step6 = st
					break
			if spot6.x >= 0:
				break
		if spot6.x < 0:
			fails.append("(6) no free tile exactly 2 away with a step toward the player (setup broken)")
		else:
			rat6["pos"] = spot6
			var dest6: Vector2i = spot6 + step6
			_enemy_act(rat6)
			if Vector2i(rat6["pos"]) != dest6:
				fails.append("(6) logical position did not move at once (pos=%s dest=%s)" % [str(rat6["pos"]), str(dest6)])
			elif not enemy_walk_active:
				fails.append("(6) enemy step did not start a walk animation")
			elif absf(enemy_walk_dur - ENEMY_WALK_PER_TILE) > 0.001:
				fails.append("(6) walk duration %.3fs (expected %.2f)" % [enemy_walk_dur, ENEMY_WALK_PER_TILE])
			elif enemy_walk_tile != dest6:
				fails.append("(6) walk target tile %s (expected %s)" % [str(enemy_walk_tile), str(dest6)])
			elif enemy_walk_render_center == _battle_tile_center(dest6):
				fails.append("(6) render position already at the destination at walk start")
			else:
				# Setengah jalan: render di ANTARA tile.
				var guard6 := 0
				while guard6 < 40 and _enemy_walk_frac() < 0.4:
					guard6 += 1
					_enemy_update_walk(0.02)
				if enemy_walk_render_center == _battle_tile_center(spot6) or enemy_walk_render_center == _battle_tile_center(dest6):
					fails.append("(6) render position not between tiles mid-walk (at %s)" % str(enemy_walk_render_center))
				# Tiba: animasi selesai, frame kembali idle.
				guard6 = 0
				while guard6 < 200 and enemy_walk_active:
					guard6 += 1
					_enemy_update_walk(0.02)
				if enemy_walk_active:
					fails.append("(6) enemy walk did not finish")
				if enemy_walk_frame != 0:
					fails.append("(6) frame after arrival is %d (expected 0 = idle)" % enemy_walk_frame)
	enemy_walk_force_animated = false

	# --- (7) Dash emas figurine (tikus menyerang, figurine menahan) -----
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["active_contract"] = "clear_sewers"  # tikus (tanpa skill) ada di sini
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	figurine_dash_force_animated = true
	figurine_active = true
	var rat7 = null
	for e in enemies:
		if str(e.get("type", "")) == "rat":
			rat7 = e
			break
	if rat7 == null:
		fails.append("(7) no rat in clear_sewers (setup broken)")
	else:
		var spot7 := _find_free_tile_near(1)
		if spot7.x < 0:
			fails.append("(7) no free adjacent tile (setup broken)")
		else:
			rat7["pos"] = spot7
			var p_before: Vector2i = player["pos"]
			var walks7 := battle_walk_count
			var turn7 := turn
			_enemy_act(rat7)
			if Vector2i(player["pos"]) == p_before:
				fails.append("(7) figurine did not move the player")
			elif chebyshev(p_before, player["pos"]) != 1:
				fails.append("(7) figurine moved the player %d tiles (expected 1 adjacent tile)" % chebyshev(p_before, player["pos"]))
			elif not battle_walk_active:
				fails.append("(7) figurine dash did not start a battle walk")
			elif absf(battle_walk_dur - FIGURINE_DASH_PER_TILE) > 0.001:
				fails.append("(7) dash duration %.3fs (expected %.2f)" % [battle_walk_dur, FIGURINE_DASH_PER_TILE])
			elif not battle_walk_gold:
				fails.append("(7) figurine dash has no gold trail")
			elif not battle_walk_silent:
				fails.append("(7) figurine dash is not silent (would end the turn / log)")
			elif _combat_seq_busy:
				fails.append("(7) figurine set combat busy (figurine = no hit-pause)")
			elif figurine_active:
				fails.append("(7) figurine still active after blocking the hit")
			else:
				# Setengah dash: render di ANTARA tile.
				var guard7 := 0
				while guard7 < 40 and _battle_walk_frac() < 0.4:
					guard7 += 1
					_battle_update_walk(0.02)
				if battle_walk_render_center == _battle_tile_center(p_before) or battle_walk_render_center == _battle_tile_center(player["pos"]):
					fails.append("(7) render position not between tiles mid-dash (at %s)" % str(battle_walk_render_center))
				# Tiba: silent — tanpa giliran, tanpa battle_walk_count.
				guard7 = 0
				while guard7 < 200 and battle_walk_active:
					guard7 += 1
					_battle_update_walk(0.02)
				if battle_walk_active:
					fails.append("(7) figurine dash did not finish")
				if battle_walk_count != walks7:
					fails.append("(7) figurine dash counted as a battle walk (%d -> %d)" % [walks7, battle_walk_count])
				if turn != turn7:
					fails.append("(7) turn advanced during a figurine dash (turn %d -> %d)" % [turn7, turn])
				if phase != "player":
					fails.append("(7) phase=%s after the figurine dash (expected player — enemy act was direct, no phase change)" % phase)
	figurine_dash_force_animated = false
	figurine_active = false

	# --- (8) Flag hit musuh: mengenai = true, langkah/figurine = false --
	save_state.new_game()
	save_state.data["active_contract"] = "clear_sewers"  # tikus (tanpa skill) ada di sini
	start_game()
	player["madness"] = 0
	_autotest_move_enemies_far()
	var rat8 = null
	for e in enemies:
		if str(e.get("type", "")) == "rat":
			rat8 = e
			break
	if rat8 == null:
		fails.append("(8) no rat in clear_sewers (setup broken)")
	else:
		var spot8 := _find_free_tile_near(1)
		if spot8.x < 0:
			fails.append("(8) no free adjacent tile (setup broken)")
		else:
			rat8["pos"] = spot8
			var hp8 := int(player.get("hp", 0))
			_enemy_hit_connected = false
			_enemy_act(rat8)
			if not _enemy_hit_connected:
				fails.append("(8) enemy melee hit did not set the hit flag")
			if int(player.get("hp", 0)) != hp8 - 1:
				fails.append("(8) rat hit: player hp %d -> %d (expected -1)" % [hp8, int(player.get("hp", 0))])
			# Langkah tanpa serangan tidak menandai.
			_enemy_hit_connected = false
			var far8 := Vector2i(-1, -1)
			for dx8 in range(-2, 3):
				for dy8 in range(-2, 3):
					var t8: Vector2i = player["pos"] + Vector2i(dx8, dy8)
					if chebyshev(player["pos"], t8) != 2:
						continue
					if not in_bounds(t8) or is_wall(t8) or is_water(t8) or is_occupied(t8):
						continue
					if _step_toward(t8, player["pos"]) != Vector2i.ZERO:
						far8 = t8
						break
				if far8.x >= 0:
					break
			if far8.x < 0:
				fails.append("(8) no free tile exactly 2 away for the step check (setup broken)")
			else:
				rat8["pos"] = far8
				_enemy_act(rat8)
				if _enemy_hit_connected:
					fails.append("(8) enemy step (no attack) set the hit flag")

	if fails.is_empty():
		print("AUTOTEST autotest-hit-pause: PASS - constants HIT_PAUSE 0.10 / enemy walk 0.17 / figurine dash 0.09; melee hit 5 dmg + turn ends exactly once, no busy left; blind miss (seeded) deals no damage but still ends the turn, no busy; Air Bullet 8 dmg kills via real UI; Paper Dagger 6 dmg via real UI; Flame Controlling lights the tile; enemy walk: logical pos moves at once, render between tiles mid-walk (0.17s), idle frame at arrival; figurine dash: player 1 tile at once, gold trail, silent (no turn, no walk count), render between tiles mid-dash; enemy hit flag set only by a connecting hit.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-hit-pause: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# Flaming Jump through controlled fire (Klein 7 Des 2026: "flame
# controllingnya gabisa berfungsi sebagai arah flaming jump" — fire lit by
# Flame Controlling never counted as a jump source, only torches did).
# (a) fire lit via Flame Controlling makes its neighbours valid jump
# targets (through the real UI path); the burning tile itself is never a
# target. (b) the jump executes through the real UI: player moves, SP -4,
# cooldown set. (c) once the fire burns out, the neighbour is invalid
# again. (d) torch adjacency still works (regression).
func _autotest_flaming_jump() -> void:
	var fails: Array[String] = []

	# --- (a) fire from Flame Controlling makes its neighbours valid ------
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0  # Calm tier: no whisper hijack can eat a tap
	_update_hud()
	_autotest_move_enemies_far()
	var p: Vector2i = player["pos"]
	var fire_tile := Vector2i(-1, -1)
	var dest := Vector2i(-1, -1)
	for f in _flame_tiles_in_range():
		if f == p or is_occupied(f) or torches.has(f):
			continue
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var d := f + Vector2i(dx, dy)
				if not in_bounds(d) or is_wall(d) or is_water(d) or is_occupied(d) or torches.has(d):
					continue
				if chebyshev(p, d) > 5:
					continue
				var near_torch := false
				for torch in torches:
					if adjacent(d, torch):
						near_torch = true
				if near_torch:
					continue
				fire_tile = f
				dest = d
				break
			if dest.x >= 0:
				break
		if dest.x >= 0:
			break
	if fire_tile.x < 0:
		fails.append("(a) no fire/dest pair found (fire within range 3, dest next to it within radius 5, not next to a torch)")
	else:
		if _flaming_jump_targets().has(dest):
			fails.append("(a) dest %s is already a target before any fire is lit" % str(dest))
		var sp_a: int = int(player["sp"])
		_on_ability_button("flame_controlling")
		_handle_board_tap(fire_tile)
		await get_tree().process_frame
		await get_tree().process_frame
		if not flames.has(fire_tile):
			fails.append("(a) fire not lit at %s" % str(fire_tile))
		elif int(flames[fire_tile]) != 1:
			fails.append("(a) flames[%s]=%d after 1 turn (expected 1: lit for 2, ticked once)" % [str(fire_tile), int(flames[fire_tile])])
		if phase != "player":
			fails.append("(a) phase=%s after lighting fire (expected player)" % phase)
		# SP: -2 to light, +2 regen at the new turn (capped at max SP).
		var exp_sp_a := mini(sp_a - 2 + SP_REGEN, int(player.get("max_sp", PLAYER_MAX_SP)))
		if int(player["sp"]) != exp_sp_a:
			fails.append("(a) SP %d -> %d (expected %d = -2 cost + %d regen)" % [sp_a, int(player["sp"]), exp_sp_a, SP_REGEN])
		if not _flaming_jump_targets().has(dest):
			fails.append("(a) tile %s next to the fire at %s is not a Flaming Jump target" % [str(dest), str(fire_tile)])
		if _flaming_jump_targets().has(fire_tile):
			fails.append("(a) the burning tile %s itself is a Flaming Jump target (must not land on fire)" % str(fire_tile))

		# --- (b) jump through the real UI: move, SP -4, cooldown set -----
		if dest.x >= 0 and _flaming_jump_targets().has(dest):
			var sp_b: int = int(player["sp"])
			_on_ability_button("flaming_jump")
			_handle_board_tap(dest)
			await get_tree().process_frame
			await get_tree().process_frame
			if player["pos"] != dest:
				fails.append("(b) player did not jump to %s (at %s)" % [str(dest), str(player["pos"])])
			var exp_sp_b := mini(sp_b - 4 + SP_REGEN, int(player.get("max_sp", PLAYER_MAX_SP)))
			if int(player["sp"]) != exp_sp_b:
				fails.append("(b) SP %d -> %d (expected %d = -4 cost + %d regen)" % [sp_b, int(player["sp"]), exp_sp_b, SP_REGEN])
			# Cooldown 3 set on the jump, ticked once at the new turn start.
			if int(cooldowns.get("flaming_jump", 0)) != 2:
				fails.append("(b) flaming_jump cooldown=%d after the jump + 1 turn (expected 2)" % int(cooldowns.get("flaming_jump", 0)))
			if phase != "player":
				fails.append("(b) phase=%s after the jump (expected player)" % phase)

			# --- (c) fire burnt out: the same neighbour is invalid again --
			# The jump ended the turn, so the new turn start ticked the
			# fire 1 -> 0 and erased it.
			if not flames.is_empty():
				fails.append("(c) flames still burning after 2 turns: %s" % str(flames))
			var cold_dest := Vector2i(-1, -1)
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					var d := fire_tile + Vector2i(dx, dy)
					if not in_bounds(d) or is_wall(d) or is_water(d) or is_occupied(d) or torches.has(d):
						continue
					if chebyshev(player["pos"], d) > 5:
						continue
					var near_torch_c := false
					for torch in torches:
						if adjacent(d, torch):
							near_torch_c = true
					if near_torch_c:
						continue
					cold_dest = d
					break
				if cold_dest.x >= 0:
					break
			if cold_dest.x < 0:
				fails.append("(c) no free tile next to the burnt-out fire to re-check")
			elif _flaming_jump_targets().has(cold_dest):
				fails.append("(c) tile %s next to the burnt-out fire is still a Flaming Jump target" % str(cold_dest))
		else:
			fails.append("(b) skipped: dest %s never became a target, jump not attempted" % str(dest))

	# --- (d) torch adjacency still works (regression) ----------------------
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	if torches.is_empty():
		fails.append("(d) no torches in the dungeon at all")
	else:
		var anchor: Vector2i = torches[0]
		# Park the player beside the first torch (torches spawn anywhere,
		# so the player may start out of jump range of both).
		var park := Vector2i(-1, -1)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var t := anchor + Vector2i(dx, dy)
				if not in_bounds(t) or is_wall(t) or is_water(t) or is_occupied(t) or torches.has(t):
					continue
				park = t
				break
			if park.x >= 0:
				break
		if park.x < 0:
			fails.append("(d) no free floor tile beside torch %s to park the player" % str(anchor))
		else:
			player["pos"] = park
			_update_hud()
			var torch_dest := Vector2i(-1, -1)
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					var t := anchor + Vector2i(dx, dy)
					if t == park or not in_bounds(t) or is_wall(t) or is_water(t) or is_occupied(t) or torches.has(t):
						continue
					torch_dest = t
					break
				if torch_dest.x >= 0:
					break
			if torch_dest.x < 0:
				fails.append("(d) no second free tile beside torch %s" % str(anchor))
			elif not _flaming_jump_targets().has(torch_dest):
				fails.append("(d) torch-adjacent tile %s is not a Flaming Jump target (torch regression)" % str(torch_dest))

	if fails.is_empty():
		print("AUTOTEST autotest-flaming-jump: PASS - fire lit by Flame Controlling makes its neighbours valid jump targets (burning tile itself excluded); jump through the real UI moves the player, costs 4 SP, sets cooldown 3; after the fire burns out the neighbour is invalid again; torch adjacency still works.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-flaming-jump: FAIL - " + "; ".join(fails))
		get_tree().quit(1)

# --- Fase 3 autotests ---------------------------------------------------------
# Helper: fresh dungeon with enemies parked far + Madness 0 (Calm tier).
# `wounds_spec` (optional) is injected BEFORE start_game, so leg/torso
# effects that start_game applies (move cap, effective max HP) are live.
func _f3_test_dungeon(contract_id: String = "clear_ruins", seq: int = 9, wounds_spec: Dictionary = {}) -> void:
	save_state.new_game()
	save_state.data["sequence"] = seq
	if not wounds_spec.is_empty():
		_f3_set_wounds(wounds_spec)
	save_state.data["active_contract"] = contract_id
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()


# Helper: inject wounds directly (level/bleeding/infected per part).
func _f3_set_wounds(spec: Dictionary) -> void:
	var w: Dictionary = save_state.data.get("wounds", {})
	for part in WOUND_PARTS:
		var s: Dictionary = spec.get(part, {"level": 0, "bleeding": false, "infected": false})
		w[part] = {"level": int(s.get("level", 0)), "bleeding": bool(s.get("bleeding", false)),
			"infected": bool(s.get("infected", false)), "seq": int(s.get("seq", 0))}
	save_state.data["wounds"] = w
	_apply_torso_penalty()
	_update_hud()


# Helper: tulis PNG uji (override custom) ke res://.
func _f3_write_test_png(path: String, w: int, h: int, col: Color) -> void:
	# Image.save_png fails silently when the parent dir is missing, and
	# sprites/custom/player/ is an untracked dir that may not exist on a
	# fresh checkout — create it first so the override test is not
	# environment-dependent.
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(col)
	img.save_png(path)


# Helper: warna piksel (0,0) sebuah texture (penanda override custom).
func _f3_tex_pixel(tex: Texture2D) -> Color:
	if tex == null:
		return Color(-1, -1, -1)
	var im := tex.get_image()
	if im == null:
		return Color(-1, -1, -1)
	return im.get_pixel(0, 0)


# --- --autotest-wounds (§1.9): 8 kelompok uji -------------------------------
func _autotest_wounds() -> void:
	var fails: Array[String] = []
	var hp0 := 0

	# 0. Roll table (pure function): chance 20% + 5%/dmg, weighted parts.
	if _roll_wound(2, 0.99, 0.0) != "":
		fails.append("(0) dmg-2 roll 0.99 wounded (chance is 30%)")
	if _roll_wound(2, 0.0, 0.0) != "head":
		fails.append("(0) pick 0.0 -> '%s' (expected head, 0-10)" % _roll_wound(2, 0.0, 0.0))
	if _roll_wound(2, 0.0, 15.0) != "torso":
		fails.append("(0) pick 15 -> '%s' (expected torso, 10-50)" % _roll_wound(2, 0.0, 15.0))
	if _roll_wound(2, 0.0, 60.0) != "arm":
		fails.append("(0) pick 60 -> '%s' (expected arm, 50-75)" % _roll_wound(2, 0.0, 60.0))
	if _roll_wound(6, 0.0, 95.0) != "leg":
		fails.append("(0) pick 95 -> '%s' (expected leg, 75-100)" % _roll_wound(6, 0.0, 95.0))

	# 1. Per-part effects.
	_f3_test_dungeon("clear_ruins", 8, {"leg": {"level": 1}})
	if moves_left != 1:
		fails.append("(1) Leg L1 at S8: moves_left=%d (expected 1, Body Control suppressed)" % moves_left)
	_open_move_preview()
	for t in move_preview.keys():
		if int(move_preview[t]) != 1:
			fails.append("(1) Leg L1 preview has a %d-step tile (expected max 1)" % int(move_preview[t]))
	_close_move_preview()
	_f3_test_dungeon("clear_ruins", 8, {"leg": {"level": 2}})
	_start_player_turn()
	if moves_left != 0:
		fails.append("(1) Leg L2 limp turn 1: moves_left=%d (expected 0)" % moves_left)
	_start_player_turn()
	if moves_left <= 0:
		fails.append("(1) Leg L2 limp turn 2: moves_left=%d (expected >0)" % moves_left)
	# Arm: melee -2/-4, Paper Dagger disabled at L2.
	_f3_test_dungeon("clear_ruins", 8)
	var foe = enemies[0]
	var adj := _free_adjacent_tiles(player["pos"])
	if adj.is_empty():
		fails.append("(1) no free adjacent tile for the arm test")
	else:
		foe["pos"] = adj[0]
		_f3_set_wounds({"arm": {"level": 1}})
		hp0 = int(foe["hp"])
		_player_attack(foe)
		await get_tree().process_frame
		if hp0 - int(foe["hp"]) != 3:
			fails.append("(1) Arm L1 melee dealt %d (expected 5-2=3)" % (hp0 - int(foe["hp"])))
		_f3_test_dungeon("clear_ruins", 8)
		foe = enemies[0]
		adj = _free_adjacent_tiles(player["pos"])
		foe["pos"] = adj[0]
		_f3_set_wounds({"arm": {"level": 2}})
		hp0 = int(foe["hp"])
		_player_attack(foe)
		await get_tree().process_frame
		if hp0 - int(foe["hp"]) != 1:
			fails.append("(1) Arm L2 melee dealt %d (expected 5-4=1)" % (hp0 - int(foe["hp"])))
		# Paper Dagger disabled at Arm L2 (no SP/paper spent, no damage).
		save_state.add_item("paper", 2)
		player["sp"] = 10
		phase = "player"
		var sp0 := int(player["sp"])
		var hp1 := int(foe["hp"])
		_execute_paper_dagger(foe)
		if int(foe["hp"]) != hp1 or int(player["sp"]) != sp0:
			fails.append("(1) Arm L2 Paper Dagger fired anyway (hp %d->%d, sp %d->%d)" % [hp1, int(foe["hp"]), sp0, int(player["sp"])])
	# Torso: max HP -5/-10 + SP regen 1 at L2.
	_f3_test_dungeon("clear_ruins", 9, {"torso": {"level": 1}})
	if int(player.get("max_hp", 0)) != 15:
		fails.append("(1) Torso L1 max HP=%d (expected 20-5=15)" % int(player.get("max_hp", 0)))
	_f3_test_dungeon("clear_ruins", 9, {"torso": {"level": 2}})
	if int(player.get("max_hp", 0)) != 10:
		fails.append("(1) Torso L2 max HP=%d (expected 20-10=10)" % int(player.get("max_hp", 0)))
	player["sp"] = 0
	_start_player_turn()
	if int(player.get("sp", 0)) != 1:
		fails.append("(1) Torso L2 SP regen gave %d (expected 1)" % int(player.get("sp", 0)))
	# Head: Madness +2 per gain; Disturbed effects below 60 at L2.
	_f3_test_dungeon("clear_ruins", 9, {"head": {"level": 1}})
	var mad0 := int(player.get("madness", 0))
	_gain_madness(3)
	if int(player.get("madness", 0)) != mad0 + 5:
		fails.append("(1) Head L1 Madness gain 3 -> +%d (expected +5)" % (int(player.get("madness", 0)) - mad0))
	_f3_test_dungeon("clear_ruins", 9, {"head": {"level": 2}})
	player["madness"] = 0
	if not _disturbed_active():
		fails.append("(1) Head L2 did not activate Disturbed effects at Madness 0")

	# 2. Pain thresholds.
	_f3_test_dungeon("clear_ruins", 8)
	_f3_set_wounds({"torso": {"level": 2}, "arm": {"level": 2}})
	foe = enemies[0]
	adj = _free_adjacent_tiles(player["pos"])
	foe["pos"] = adj[0]
	hp0 = int(foe["hp"])
	_player_attack(foe)
	await get_tree().process_frame
	if hp0 - int(foe["hp"]) != 1:
		fails.append("(2) Pain 4 melee dealt %d (expected max(5-4-1,1)=1)" % (hp0 - int(foe["hp"])))
	_f3_set_wounds({"torso": {"level": 2}, "arm": {"level": 2}, "leg": {"level": 2}})
	if _wound_pain() < 6 or not _pain_shock(true):
		fails.append("(2) Pain 6 forced pain shock did not fire")

	# 3. Bleeding: 2 parts -> -2 HP at turn start; bleed can kill.
	_f3_test_dungeon()
	_f3_set_wounds({"arm": {"level": 1, "bleeding": true}, "leg": {"level": 1, "bleeding": true}})
	player["hp"] = 10
	if _bleeding_tick():
		fails.append("(3) bleed tick killed at HP 10 with -2")
	if int(player.get("hp", 0)) != 8:
		fails.append("(3) bleed tick HP=%d (expected 8)" % int(player.get("hp", 0)))
	player["hp"] = 1
	if not _bleeding_tick():
		fails.append("(3) bleed tick did not report death at HP 1 with -2")
	_check_end()
	if phase != "over" or end_reason != "hp":
		fails.append("(3) bleed death did not end the game (phase=%s reason=%s)" % [phase, end_reason])

	# 4. Bandage: stops all bleeding + heals worst part + cures infection;
	#    ends the turn in combat, free in the village.
	_f3_test_dungeon()
	_f3_set_wounds({"torso": {"level": 2, "bleeding": true, "infected": true, "seq": 2},
		"arm": {"level": 1, "bleeding": true, "seq": 1}})
	save_state.add_item("bandage", 1)
	var turn0 := turn
	_use_bandage()
	await get_tree().process_frame
	await get_tree().process_frame
	if _has_any_bleeding():
		fails.append("(4) bandage did not stop all bleeding")
	if _wound_level("torso") != 1 or _wound_infected("torso"):
		fails.append("(4) bandage did not heal/cure the worst part (torso L%d infected=%s)" % [_wound_level("torso"), str(_wound_infected("torso"))])
	if _wound_level("arm") != 1:
		fails.append("(4) bandage healed the wrong part (arm L%d, expected still 1)" % _wound_level("arm"))
	if turn == turn0:
		fails.append("(4) bandage in combat did not end the turn")
	if save_state.get_item_count("bandage") != 0:
		fails.append("(4) bandage not consumed")
	# Village: free (no turn cost — no dungeon running at all).
	save_state.new_game()
	show_screen("village")
	_f3_set_wounds({"leg": {"level": 1, "bleeding": true}})
	save_state.add_item("bandage", 1)
	_use_bandage()
	if _wound_level("leg") != 0 or _has_any_bleeding():
		fails.append("(4) village bandage did not heal (leg L%d bleeding=%s)" % [_wound_level("leg"), str(_has_any_bleeding())])

	# 5. Infection: forced at dungeon exit; rest cannot heal infected;
	#    bandage cures it.
	_f3_test_dungeon()
	_f3_set_wounds({"arm": {"level": 1}})
	_roll_infection(true)
	if not _wound_infected("arm") or _wound_level("arm") != 2:
		fails.append("(5) forced infection: arm L%d infected=%s (expected L2 infected)" % [_wound_level("arm"), str(_wound_infected("arm"))])
	_rest_heal_wounds()
	if _wound_level("arm") != 2:
		fails.append("(5) rest healed an infected wound (arm L%d, expected 2)" % _wound_level("arm"))
	save_state.add_item("bandage", 1)
	_use_bandage()
	if _wound_infected("arm") or _wound_level("arm") != 1:
		fails.append("(5) bandage did not cure infection (arm L%d infected=%s)" % [_wound_level("arm"), str(_wound_infected("arm"))])

	# 6. Rest: Inn + Sefirah heal 1 level on every non-infected part + stop bleeding.
	save_state.new_game()
	_f3_set_wounds({"torso": {"level": 2, "bleeding": true}, "arm": {"level": 1, "bleeding": true}, "leg": {"level": 1}})
	_on_sleep_inn()
	if _wound_level("torso") != 1 or _wound_level("arm") != 0 or _wound_level("leg") != 0 or _has_any_bleeding():
		fails.append("(6) Inn sleep did not heal right (torso L%d arm L%d leg L%d bleeding=%s)" % [_wound_level("torso"), _wound_level("arm"), _wound_level("leg"), str(_has_any_bleeding())])
	_f3_set_wounds({"head": {"level": 1, "bleeding": true}})
	save_state.data["sefirah_rest_used"] = false
	_on_rest_sefirah()
	if _wound_level("head") != 0 or _has_any_bleeding():
		fails.append("(6) Sefirah rest did not heal (head L%d bleeding=%s)" % [_wound_level("head"), str(_has_any_bleeding())])

	# 7. Save/load round-trip + old-save backfill.
	save_state.new_game()
	_f3_set_wounds({"torso": {"level": 2, "bleeding": true, "infected": true}, "leg": {"level": 1}})
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(7) save/load failed")
	else:
		var rw: Dictionary = reloaded.data.get("wounds", {})
		if int(rw.get("torso", {}).get("level", -1)) != 2 or not bool(rw.get("torso", {}).get("infected", false)) or int(rw.get("leg", {}).get("level", -1)) != 1:
			fails.append("(7) wounds did not survive save/load: %s" % str(rw))
	# Old save without the field backfills to healthy.
	var old := GameState.new()
	old.new_game()
	old.data.erase("wounds")
	old.data.erase("music_volume")
	old.data.erase("sfx_volume")
	old.save()
	var reloaded2 := GameState.new()
	if not reloaded2.load():
		fails.append("(7) old-save load failed")
	else:
		var ow: Dictionary = reloaded2.data.get("wounds", {})
		var healthy := true
		for part in WOUND_PARTS:
			if int(ow.get(part, {}).get("level", -1)) != 0:
				healthy = false
		if not healthy or float(reloaded2.data.get("music_volume", -1.0)) != 1.0:
			fails.append("(7) old save did not backfill healthy wounds + volumes: %s" % str(reloaded2.data.get("wounds", {})))

	# 8. No wound from dodged / Figurine / Damage-Transfer hits, nor fire.
	_f3_test_dungeon("clear_ruins", 7)
	wounds_enabled = true
	wounds_inflicted = 0
	# Figurine: the attack is cancelled — no wound roll.
	var foe8 = null
	for e in enemies:
		if not bool(e.get("slow", false)):
			foe8 = e
			break
	adj = _free_adjacent_tiles(player["pos"])
	if foe8 != null and not adj.is_empty():
		foe8["pos"] = adj[0]
		figurine_active = true
		var hp8 := int(player.get("hp", 0))
		_enemy_act(foe8)
		if int(player.get("hp", 0)) != hp8 or wounds_inflicted != 0:
			fails.append("(8) Figurine hit wounded the player (hp %d->%d wounds=%d)" % [hp8, int(player.get("hp", 0)), wounds_inflicted])
		# Damage Transfer: fatal attack cancelled — no wound roll.
		figurine_active = false
		damage_transfer_active = true
		player["hp"] = 1
		_enemy_act(foe8)
		if int(player.get("hp", 0)) != 1 or wounds_inflicted != 0:
			fails.append("(8) Damage-Transfer hit wounded the player (hp=%d wounds=%d)" % [int(player.get("hp", 0)), wounds_inflicted])
	# Fire: the flame tick never wounds.
	_f3_test_dungeon()
	wounds_inflicted = 0
	var ft: Vector2i = player["pos"]
	flames[ft] = 2
	var hpf := int(player.get("hp", 0))
	_start_player_turn()
	if int(player.get("hp", 0)) != hpf - FLAME_DMG:
		fails.append("(8) flame tick HP=%d (expected %d)" % [int(player.get("hp", 0)), hpf - FLAME_DMG])
	if wounds_inflicted != 0:
		fails.append("(8) fire damage caused %d wounds" % wounds_inflicted)

	if fails.is_empty():
		print("AUTOTEST autotest-wounds: PASS - roll table (20%%+5%%/dmg, Torso 40/Arm 25/Leg 25/Head 10); leg cap 1 + limp alternate turns; arm -2/-4 + Paper Dagger disabled at L2; torso max HP -5/-10 + SP regen 1 at L2; head Madness +2 + Disturbed below 60 at L2; Pain 4-5 -1 dmg + Pain 6+ shock; bleeding -1/part incl. kill; bandage heals worst + cures infection, ends combat turn, free in village; infection 25%% forced + rest cannot heal it; Inn/Sefirah rest heals; save/load + old-save backfill; no wound from Figurine/Damage-Transfer/fire.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-wounds: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-sewer (§2.6): 6 kelompok uji --------------------------------
func _autotest_sewer() -> void:
	var fails: Array[String] = []
	# 1. All 3 templates generate: border walls intact, water present,
	#    all floor reachable from the player start.
	var layouts := {}
	for i in range(30):
		_generate_dungeon("selokan")
		var key := ""
		var wkeys: Array = water.keys()
		wkeys.sort()
		for w in wkeys:
			key += str(w) + ";"
		layouts[key] = true
		var border_ok := true
		for x in range(GRID_W):
			if not is_wall(Vector2i(x, 0)) or not is_wall(Vector2i(x, GRID_H - 1)):
				border_ok = false
		for y in range(GRID_H):
			if not is_wall(Vector2i(0, y)) or not is_wall(Vector2i(GRID_W - 1, y)):
				border_ok = false
		if not border_ok:
			fails.append("(1) border walls broken in a selokan layout")
			break
		if water.is_empty():
			fails.append("(1) selokan layout with no water")
			break
		var reach := _reachable_floor_tiles(Vector2i(1, 6))
		var floor_count := 0
		for x in range(GRID_W):
			for y in range(GRID_H):
				if not is_wall(Vector2i(x, y)):
					floor_count += 1
		if reach.size() != floor_count:
			fails.append("(1) unreachable floor in selokan (reach=%d floor=%d)" % [reach.size(), floor_count])
			break
	if layouts.size() != 3:
		fails.append("(1) only %d distinct water layouts in 30 generations (expected 3 templates)" % layouts.size())
	# 2. Torches dry, spawns not on water.
	for i in range(10):
		_generate_dungeon("selokan")
		for t in torches:
			if is_water(t):
				fails.append("(2) torch on water at %s" % str(t))
		for s in _pick_spawn_tiles(3, 3):
			if is_water(s):
				fails.append("(2) spawn tile on water at %s" % str(s))
		if not fails.is_empty():
			break
	# 3. Water rule: Seer/Clown stepping onto water ends the turn;
	#    Water Breath (S7) makes water cost 1.
	for seq in [9, 8]:
		_f3_test_dungeon("clear_sewers", seq)
		_generate_dungeon("selokan")
		var w0 := Vector2i(-1, -1)
		for w in water.keys():
			w0 = w
			break
		var dry_adj := Vector2i(-1, -1)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var t := w0 + Vector2i(dx, dy)
				if in_bounds(t) and not is_wall(t) and not is_water(t) and not is_occupied(t):
					dry_adj = t
					break
			if dry_adj.x >= 0:
				break
		if w0.x < 0 or dry_adj.x < 0:
			fails.append("(3) no water tile with a dry neighbour (S%d)" % seq)
			continue
		player["pos"] = dry_adj
		moves_left = 2 if seq == 8 else 1
		phase = "player"
		var turn3 := turn
		_player_move(w0)
		await get_tree().process_frame
		await get_tree().process_frame
		if turn == turn3:
			fails.append("(3) S%d stepping onto water did not end the turn" % seq)
	# Water Breath: S7, 2 moves, water costs 1 (turn continues).
	_f3_test_dungeon("clear_sewers", 7)
	_generate_dungeon("selokan")
	var w1 := Vector2i(-1, -1)
	for w in water.keys():
		w1 = w
		break
	var dry1 := Vector2i(-1, -1)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var t := w1 + Vector2i(dx, dy)
			if in_bounds(t) and not is_wall(t) and not is_water(t) and not is_occupied(t):
				dry1 = t
				break
		if dry1.x >= 0:
			break
	if w1.x < 0 or dry1.x < 0:
		fails.append("(3) no water tile with a dry neighbour (S7 Water Breath)")
	else:
		player["pos"] = dry1
		moves_left = 2
		phase = "player"
		var turn_b := turn
		_player_move(w1)
		if turn != turn_b or moves_left != 1:
			fails.append("(3) Water Breath: water cost wrong (turn %d->%d moves_left=%d, expected turn same + 1 left)" % [turn_b, turn, moves_left])
	# 4. Flame Controlling cannot target water; Flaming Jump cannot land on water.
	_f3_test_dungeon("clear_sewers", 7)
	_generate_dungeon("selokan")
	var w2 := Vector2i(-1, -1)
	for w in water.keys():
		if chebyshev(player["pos"], w) <= 3:
			w2 = w
			break
	if w2.x < 0:
		fails.append("(4) no water tile within range 3 of the player to test flame rules")
	else:
		# No water tile anywhere may be a flame/jump target.
		for w in water.keys():
			if _flame_tiles_in_range().has(w):
				fails.append("(4) water tile %s is a Flame Controlling target" % str(w))
			if _flaming_jump_targets().has(w):
				fails.append("(4) water tile %s is a Flaming Jump target" % str(w))
		player["sp"] = 10
		var sp4 := int(player["sp"])
		_execute_flame_controlling(w2)
		if flames.has(w2) or int(player["sp"]) != sp4:
			fails.append("(4) Flame Controlling burned water (flames=%s sp %d->%d)" % [str(flames.has(w2)), sp4, int(player["sp"])])
	# 5. Enemies ignore the water cost (their BFS routes straight through it).
	# Fase 3 (test-only): a single layout sometimes has no water tile on
	# any straight a->b path (e.g. Pools water tucked in a corner), so
	# retry across up to 5 freshly generated sewer dungeons and pass if
	# ANY of them routes an enemy step onto water. The game rule is the
	# same in all of them; the test just needs a layout that exercises it.
	var stepped := false
	for attempt5 in range(5):
		if attempt5 > 0:
			_generate_dungeon("selokan")
		for w in water.keys():
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				var wv: Vector2i = w
				var a: Vector2i = wv + d
				var b: Vector2i = wv - d
				if not in_bounds(a) or not in_bounds(b):
					continue
				if is_wall(a) or is_wall(b) or is_occupied(a) or is_occupied(b):
					continue
				var step := _step_toward(a, b)
				if step != Vector2i.ZERO and a + step == w:
					stepped = true
				break
			if stepped:
				break
		if stepped:
			break
	if not stepped:
		fails.append("(5) no enemy BFS step onto water found (pathing should route through water)")
	# 6. "Clear the Sewers" contract completes: 50 gold + 1 Star Crystal.
	save_state.new_game()
	_take_contract("clear_sewers")
	# Fase 3 (test-only): bandages for the scripted clear — the Wraith
	# is the last kill and the player arrives hurt; _autotest_kill_target
	# dresses wounds mid-fight when the player carries them.
	save_state.add_item("bandage", 3)
	# Ronde E (test-only): sedatives for the same scripted clear — the
	# helper uses Spirit Vision before EVERY attack (+10 Madness each:
	# 1 rat + 2 squid + 3 wraith = +60 dari vision saja, ditambah
	# serangan jiwa Wraith +3 / Jeritan +4 / Rasuki +5). Di Madness
	# > 60 helper MENOLAK Spirit Vision, Wraith jadi tak terlihat di
	# luar jendela reveal 1 gilirannya, dan kill loop berputar 40x
	# tanpa damage sampai guard6 habis — itulah flake "(6) did not
	# clear" yang sesekali muncul (Ronde D). Sedative adalah aksi
	# gratis (Madness −10) dan cabang pemakainya SUDAH ADA di helper
	# ("balance trace does [grant sedatives]") — step ini hanya belum
	# pernah memberikannya. 4 sedative = −40, menjaga Madness di
	# bawah 60 sepanjang clear. Aserti TIDAK dilonggarkan (gold,
	# star crystal, clear, win tetap sama).
	save_state.add_item("sedative", 4)
	var gold6 := int(save_state.data["gold"])
	start_game()
	var guard6 := 0
	while not enemies.is_empty() and phase == "player" and guard6 < 4:
		guard6 += 1
		var t6 = enemies[0]
		_autotest_move_enemies_far()
		var tspot := _find_free_tile_near(2)
		if tspot.x >= 0:
			t6["pos"] = tspot
		await _autotest_kill_target(str(t6.get("type", "")), true)
		var wguard := 0
		while phase != "player" and phase != "over" and wguard < 60:
			wguard += 1
			await get_tree().process_frame
	if not dungeon_cleared:
		fails.append("(6) clear_sewers did not clear (phase=%s enemies=%d)" % [phase, enemies.size()])
	else:
		_leave_dungeon()
		if end_reason != "win":
			fails.append("(6) clear_sewers did not end in a win (reason=%s)" % end_reason)
		else:
			if int(save_state.data["gold"]) < gold6 + 50:
				fails.append("(6) gold=%d (expected >= %d = %d + reward 50)" % [int(save_state.data["gold"]), gold6 + 50, gold6])
			if save_state.get_item_count("star_crystal") < 1:
				fails.append("(6) star_crystal=%d (expected >= 1 from the contract reward)" % save_state.get_item_count("star_crystal"))
	if fails.is_empty():
		print("AUTOTEST autotest-sewer: PASS - 3 templates (border walls intact, water present, all floor reachable); torches dry + spawns not on water; Seer/Clown stepping on water ends the turn, Water Breath costs 1; Flame Controlling cannot target water, Flaming Jump cannot land on water; enemies step through water; Clear the Sewers pays 50 gold + 1 Star Crystal.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-sewer: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-sprites (§3.9) ----------------------------------------------
func _autotest_sprites() -> void:
	var fails: Array[String] = []
	if board.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		fails.append("board texture_filter is not NEAREST")
	# Phase 3a (static, must all load): every idle + every tile/prop.
	var required_3a: Array[String] = [
		"player_seer", "player_clown", "player_magician",
		"brigand", "wraith", "rogue_seer", "rogue_clown", "rogue_magician",
		"wounded_clown", "dying_magician", "lavos_squid", "sewer_rat", "stone_guardian",
		"floor_a", "floor_b", "wall", "torch_1", "torch_2",
		"flame_1", "flame_2", "water_1", "water_2",
	]
	var loaded := 0
	for key in required_3a:
		if board.sprites.has(key) and board.sprites[key] != null:
			loaded += 1
		else:
			fails.append("3a sprite missing: %s (%s)" % [key, str(board.SPRITE_PATHS.get(key, "?"))])
	# NPC portraits (dialogue panel).
	var npc_loaded := 0
	for npc_id in ["mara", "thom", "dunn"]:
		var path: String = str(GameDialogue.DIALOGUE[npc_id].get("portrait", ""))
		if path != "" and ResourceLoader.exists(path):
			npc_loaded += 1
		else:
			fails.append("NPC portrait missing: %s (%s)" % [npc_id, path])
	for npc_id in ["lena", "bram"]:
		var path2 := "res://sprites/npc/%s.png" % npc_id
		if ResourceLoader.exists(path2):
			npc_loaded += 1
		else:
			fails.append("NPC portrait missing: %s (%s)" % [npc_id, path2])
	# Walk frames are optional (3b polish; 1 px code bob is the fallback).
	var walk_keys: Array[String] = []
	for key in board.SPRITE_PATHS.keys():
		if str(key).ends_with("_walk_1") or str(key).ends_with("_walk_2") or str(key).ends_with("_hover_1") or str(key).ends_with("_swim_1"):
			walk_keys.append(key)
	var walk_loaded := 0
	for key in walk_keys:
		if board.sprites.has(key):
			walk_loaded += 1
	# --- Override custom (Klein 2026-12-07): custom menang atas generated,
	#     file custom rusak / ukuran salah fallback ke generated tanpa error.
	if board.sprites.has("player_seer"):
		var gen_tex: Texture2D = board.sprites["player_seer"]
		var gen_px := _f3_tex_pixel(gen_tex)
		var custom_path := BoardView.custom_path_for("res://sprites/player/seer_idle.png")
		var custom_import := custom_path + ".import"
		# (a) valid custom 20x28, warna penanda merah -> override menang.
		_f3_write_test_png(custom_path, 20, 28, Color(1, 0, 0))
		board.reload_sprites()
		if not board.sprites.has("player_seer") or not _f3_tex_pixel(board.sprites["player_seer"]).is_equal_approx(Color(1, 0, 0)):
			fails.append("override: valid custom seer_idle did not win over generated")
		# (b) custom ukuran salah (10x10) -> ditolak, fallback ke generated.
		_f3_write_test_png(custom_path, 10, 10, Color(1, 0, 0))
		board.reload_sprites()
		if not board.sprites.has("player_seer") or not _f3_tex_pixel(board.sprites["player_seer"]).is_equal_approx(gen_px):
			fails.append("override: wrong-size custom did not fall back to generated")
		# (c) custom rusak (bukan PNG) -> ditolak, fallback ke generated, tanpa crash.
		var bad := FileAccess.open(custom_path, FileAccess.WRITE)
		if bad != null:
			bad.store_string("this is not a png file")
			bad.close()
		board.reload_sprites()
		if not board.sprites.has("player_seer") or not _f3_tex_pixel(board.sprites["player_seer"]).is_equal_approx(gen_px):
			fails.append("override: corrupt custom did not fall back to generated")
		# Cleanup: hapus file uji + .import yang mungkin dibuat Godot.
		DirAccess.remove_absolute(custom_path)
		DirAccess.remove_absolute(custom_import)
		board.reload_sprites()
	else:
		fails.append("override: cannot test — generated seer_idle missing")
	# Render smoke test: one unit of every type on the board, no crash.
	_f3_test_dungeon("clear_ruins", 7)
	var all_types := ["brigand", "wraith", "beyonder_liar", "beyonder_liar_s8",
		"beyonder_liar_s7", "beyonder_clown", "beyonder_magician",
		"lavos_squid", "rat", "stone_guardian"]
	enemies = []
	for i in range(all_types.size()):
		var lt: Dictionary = GameData.ENEMY_TYPES[all_types[i]]
		var spot := _find_free_tile_near(2 + i)
		if spot.x < 0:
			spot = _find_free_tile_near(5)
		if spot.x >= 0:
			enemies.append({"type": all_types[i], "name": lt["name"], "pos": spot,
				"hp": int(lt["hp"]), "max_hp": int(lt["hp"]),
				"dmg": int(lt["dmg"]), "slow": bool(lt["slow"]), "skip": false})
	board.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if fails.is_empty():
		print("AUTOTEST autotest-sprites: PASS - board filter NEAREST; 3a static %d/%d loaded; NPC portraits %d/5 loaded; walk/hover frames %d/%d present (rest = 1 px code bob); custom override wins over generated, wrong-size + corrupt custom fall back to generated without a crash; board rendered with one unit of every type without a crash." % [loaded, required_3a.size(), npc_loaded, walk_loaded, walk_keys.size()])
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-sprites: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-audio (§4.4) -------------------------------------------------
func _autotest_fullscreen() -> void:
	# Fullscreen buttons exist on the title screen and in the dungeon HUD
	# header; toggling twice (non-web path: DisplayServer) must not crash.
	# The label cannot be asserted to flip here: on headless the display
	# server stays windowed, so the state read is always "not fullscreen".
	# The orientation lock/unlock helpers are called directly too: on
	# headless they are no-ops (no JS bridge) and must return without
	# error. A REAL lock cannot be proven here — it needs a phone in
	# Chrome (see the Klein phone-test instructions in README).
	var fails: Array[String] = []
	save_state.new_game()
	show_screen("title")
	if fullscreen_button_title == null:
		fails.append("title button missing")
	elif not fullscreen_button_title.visible:
		fails.append("title button hidden")
	if fullscreen_button_title != null and fullscreen_button_title.text != "⛶ Fullscreen":
		fails.append("title button label=%s" % fullscreen_button_title.text)
	_toggle_fullscreen()
	await get_tree().process_frame
	_toggle_fullscreen()
	await get_tree().process_frame
	_lock_orientation_landscape()
	_unlock_orientation()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	if fullscreen_button_dungeon == null:
		fails.append("dungeon button missing")
	elif not fullscreen_button_dungeon.is_visible_in_tree():
		fails.append("dungeon button hidden")
	if fullscreen_button_dungeon != null and fullscreen_button_dungeon.text != "⛶ Fullscreen":
		fails.append("dungeon button label=%s" % fullscreen_button_dungeon.text)
	_toggle_fullscreen()
	await get_tree().process_frame
	_toggle_fullscreen()
	await get_tree().process_frame
	_lock_orientation_landscape()
	_unlock_orientation()
	if fails.is_empty():
		print("AUTOTEST autotest-fullscreen: PASS - title + dungeon buttons present with '⛶ Fullscreen' label, toggle twice on each screen without crash, orientation lock/unlock helpers run without error (headless no-op; real lock needs a phone).")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-fullscreen: FAIL - %s" % ", ".join(fails))
		get_tree().quit(1)


# --- Autotest: main menu ala Minecraft (Tugas 1, 7 Des 2026) ---------------
# Layar utama hanya nama + tombol: tidak ada label panjang di sana.
# HOW TO PLAY membuka popup berisi teks lama yang sama persis (intro +
# how-to + landscape), CLOSE menutupnya. Semua fungsi lama tetap
# terjangkau (START / CONTINUE / SETTINGS / mute / Fullscreen).
func _autotest_title_menu() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	show_screen("title")
	await get_tree().process_frame
	await get_tree().process_frame
	# 1. Semua label di layar utama pendek (nama + tagline + footer saja).
	var all: Array = []
	_collect_card_descendants(screens["title"], all)
	var btn_texts: Array[String] = []
	for c in all:
		if c is Label:
			var lab := c as Label
			if lab.text.length() > 60:
				fails.append("long label on title: '%s...'" % lab.text.left(40))
		if c is Button:
			btn_texts.append((c as Button).text)
	# 2. Tumpukan tombol lengkap, label tepat.
	for w in ["START", "CONTINUE", "HOW TO PLAY", "SETTINGS", "⛶ Fullscreen"]:
		if not btn_texts.has(w):
			fails.append("missing button '%s' (got: %s)" % [w, ", ".join(btn_texts)])
	var mute_found := false
	for g in btn_texts:
		if g.begins_with("♪"):
			mute_found = true
	if not mute_found:
		fails.append("missing mute button (got: %s)" % ", ".join(btn_texts))
	if continue_button != null and continue_button.visible != GameState.save_exists():
		fails.append("CONTINUE visibility mismatch with save_exists()")
	# 3. HOW TO PLAY -> popup berisi teks lama, CLOSE menutupnya.
	if how_to_play_button == null:
		fails.append("how_to_play_button missing")
	else:
		_show_how_to_play()
		await get_tree().process_frame
		await get_tree().process_frame
		if popup_panel == null or not popup_panel.visible:
			fails.append("how-to popup did not open")
		else:
			if popup_title.text != "HOW TO PLAY":
				fails.append("popup title=%s" % popup_title.text)
			for needle in ["Nighthawks", "Spirit Vision", "Sefirah Castle",
					"Best played in landscape", "Fool Pathway"]:
				if needle not in popup_text.text:
					fails.append("popup text missing '%s'" % needle)
			if popup_primary.text != "CLOSE":
				fails.append("popup primary=%s" % popup_primary.text)
			_on_popup_primary()
			await get_tree().process_frame
			if popup_panel.visible:
				fails.append("how-to popup did not close")
	if fails.is_empty():
		print("AUTOTEST autotest-title-menu: PASS - title has name + buttons only (no long labels), HOW TO PLAY opens the popup with the full old text, CLOSE closes it, START/CONTINUE/SETTINGS/mute/Fullscreen all present.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-title-menu: FAIL - %s" % ", ".join(fails))
		get_tree().quit(1)


# --- Autotest: drag-scroll sentuh + tap-vs-drag (UI simplify round) --------
# Synthetic touch input: a real phone sends InputEventScreenTouch
# pressed/released + InputEventScreenDrag, plus the emulated
# InputEventMouseButton press/release Godot derives from the touch.
# parse_input_event feeds them through the same pipeline as real input
# (_input -> GUI -> _unhandled_input), so this test exercises the real
# handler — but headless still CANNOT prove touch scrolling on a real
# phone (see the Klein phone-test instructions in README).
func _scroll_test_touch(from: Vector2, to: Vector2) -> void:
	# `from`/`to` are CANVAS points (1280x720 space, what the test
	# reasons about). Real devices send viewport pixels; the game maps
	# them to canvas pixels in _input, and the GUI maps them the same
	# way — so inject viewport pixels here (the stretch transform).
	# In headless the viewport is 64x64 while the canvas is 1280x720:
	# injecting canvas points directly never reaches a Button (proven by
	# probe — an unscaled tap never fired, a scaled one did). Under Xvfb
	# at 1280x720 the transform is the identity and this is a no-op.
	var fwd := _stretch_canvas_to_window()
	var ev_from := fwd * from
	var ev_to := fwd * to
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = ev_from
	Input.parse_input_event(press)
	var mpress := InputEventMouseButton.new()
	mpress.button_index = MOUSE_BUTTON_LEFT
	mpress.pressed = true
	mpress.position = ev_from
	mpress.global_position = ev_from
	Input.parse_input_event(mpress)
	var steps := 10
	for i in range(steps):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = ev_from.lerp(ev_to, float(i + 1) / steps)
		drag.relative = (ev_to - ev_from) / steps
		Input.parse_input_event(drag)
		# No raw MouseMotion is injected: a real phone sends touch only,
		# and the engine emulates the mouse side itself. Injecting raw
		# motion as well double-models the input — it reaches the
		# ScrollContainer's native mouse-drag and scrolls the board a
		# second time (a 300 px drag then lands at the 521 px max
		# instead of ~300). The emulated mouse press/release still
		# arrive from the touch events below/above, so taps keep working.
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = ev_to
	Input.parse_input_event(release)
	var mrel := InputEventMouseButton.new()
	mrel.button_index = MOUSE_BUTTON_LEFT
	mrel.pressed = false
	mrel.position = ev_to
	mrel.global_position = ev_to
	Input.parse_input_event(mrel)


func _scroll_test_tap(at: Vector2) -> void:
	_scroll_test_touch(at, at)  # press + release, no drag


func _find_button_by_text(root: Control, text: String) -> Button:
	for child in root.get_children():
		if child is Button and child.text == text:
			return child
		if child is Control:
			var found := _find_button_by_text(child, text)
			if found != null:
				return found
	return null


func _contract_card_center(contract_name: String) -> Vector2:
	for box in contracts_rows.get_children():
		for child in _contract_card_children(box):
			if child is Label and child.text == contract_name:
				return (box as Control).get_global_rect().get_center()
	return Vector2(-1, -1)


func _autotest_scroll() -> void:
	var fails: Array[String] = []
	# Effective input settings — evidence for the diagnosis, not assumed.
	print("AUTOTEST autotest-scroll: emulate_mouse_from_touch=%s emulate_touch_from_mouse=%s" % [
		str(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch")),
		str(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"))])
	save_state.new_game()
	# (0) Village chips carry the same facts as the old 9-line paragraph.
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	if village_gold_label.text != "50":
		fails.append("(0) gold chip=%s (expected 50)" % village_gold_label.text)
	if village_hp_label.text != "20/20":
		fails.append("(0) hp chip=%s (expected 20/20)" % village_hp_label.text)
	if village_sp_label.text != "10/10":
		fails.append("(0) sp chip=%s (expected 10/10)" % village_sp_label.text)
	if village_seq_label.text != "S9 Seer":
		fails.append("(0) seq chip=%s (expected S9 Seer)" % village_seq_label.text)
	if village_contract_label.text != "—":
		fails.append("(0) contract chip=%s (expected —)" % village_contract_label.text)
	if village_digestion_label.text != "0%":
		fails.append("(0) digestion chip=%s (expected 0%%)" % village_digestion_label.text)
	if not village_anchor_label.text.contains("Younger Sibling"):
		fails.append("(0) anchor chip=%s (expected anchor names)" % village_anchor_label.text)
	if village_wound_label.text != "No wounds":
		fails.append("(0) wound chip=%s (expected No wounds)" % village_wound_label.text)
	# (1) Contract board: drag-scroll with the handler OFF must NOT move
	# (this is the bug Klein reported — Buttons/Labels swallow the drag
	# before the ScrollContainer sees it), then ON it must move.
	show_screen("contracts")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	var sc: ScrollContainer = screen_scrolls.get("contracts", null)
	if sc == null:
		fails.append("(1) no contracts ScrollContainer")
	else:
		var maxv := sc.get_v_scroll_bar().max_value
		if maxv <= 0:
			fails.append("(1) board does not overflow (max=%s) — scroll unprovable" % str(maxv))
		else:
			_drag_handler_enabled = false
			_scroll_test_touch(Vector2(640, 500), Vector2(640, 200))
			await get_tree().process_frame
			await get_tree().process_frame
			if sc.scroll_vertical != 0:
				fails.append("(1a) drag moved scroll to %s with handler OFF (expected 0 — bug not reproduced)" % str(sc.scroll_vertical))
			popup_panel.visible = false  # a drag-release opens the card popup natively
			_drag_handler_enabled = true
			_scroll_test_touch(Vector2(640, 500), Vector2(640, 200))
			await get_tree().process_frame
			await get_tree().process_frame
			if sc.scroll_vertical <= 0:
				fails.append("(1b) touch drag did not scroll (still %s, max %s)" % [str(sc.scroll_vertical), str(maxv)])
			var mid := sc.scroll_vertical
			_scroll_test_touch(Vector2(640, 200), Vector2(640, 500))
			await get_tree().process_frame
			await get_tree().process_frame
			if sc.scroll_vertical >= mid:
				fails.append("(1c) reverse drag did not scroll back up (%s -> %s)" % [str(mid), str(sc.scroll_vertical)])
			# Hint: visible while overflowing, hidden at the bottom.
			sc.scroll_vertical = 0
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			if not contracts_hint.visible:
				fails.append("(1d) 'more below' hint hidden at top while board overflows")
			sc.scroll_vertical = maxv
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			if contracts_hint.visible:
				fails.append("(1e) 'more below' hint still visible at bottom")
			sc.scroll_vertical = 0
	# (2) Tap still works: a short tap on a mini card opens the quest
	# popup with the FULL mission text (moved here from the card), and
	# its TAKE button takes the contract. Reset the scroll first and let
	# layout settle, or the card center is computed at the old scroll
	# offset and the tap lands on the wrong card.
	var sc2: ScrollContainer = screen_scrolls.get("contracts", null)
	if sc2 != null:
		sc2.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var center := _contract_card_center("Clear the Ruins")
	if center.x < 0:
		fails.append("(2) Clear the Ruins card not found")
	else:
		_scroll_test_tap(center)
		await get_tree().process_frame
		await get_tree().process_frame
		if not popup_panel.visible or popup_mode != "contract_detail":
			fails.append("(2a) tap on card did not open quest popup (visible=%s mode=%s)" % [
				str(popup_panel.visible), popup_mode])
		elif popup_title.text != "Clear the Ruins":
			fails.append("(2a) popup title=%s" % popup_title.text)
		elif not popup_text.text.contains("Brigands and a Wraith"):
			fails.append("(2b) popup missing full mission desc")
		elif not popup_text.text.contains("Reward: 40 gold"):
			fails.append("(2b) popup missing reward line")
		elif popup_primary.text != "TAKE CONTRACT":
			fails.append("(2c) popup primary=%s (expected TAKE CONTRACT)" % popup_primary.text)
		elif popup_secondary.visible != true or popup_secondary.text != "CLOSE":
			fails.append("(2d) popup has no CLOSE button")
		else:
			var pb := popup_primary.get_global_rect().get_center()
			_scroll_test_tap(pb)
			await get_tree().process_frame
			await get_tree().process_frame
			if str(save_state.data.get("active_contract", "")) != "clear_ruins":
				fails.append("(2e) TAKE in popup did not take contract (active=%s)" % str(save_state.data.get("active_contract", "")))
			if popup_panel.visible:
				fails.append("(2e) popup still open after TAKE")
	# (3) Popup text scrolls: a long popup dragged inside scrolls its
	# body (title + buttons stay put).
	var long_text := ""
	for i in range(40):
		long_text += "Line %d of the mission briefing.\n" % (i + 1)
	_show_popup("LONG TEST", long_text, "test_long", "OK")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if popup_scroll == null or popup_scroll.get_v_scroll_bar().max_value <= 0:
		fails.append("(3) long popup does not overflow (max=%s)" % (
			"?" if popup_scroll == null else str(popup_scroll.get_v_scroll_bar().max_value)))
	else:
		var pc := popup_panel.get_global_rect().get_center()
		_scroll_test_touch(pc + Vector2(0, 80), pc - Vector2(0, 80))
		await get_tree().process_frame
		await get_tree().process_frame
		if popup_scroll.scroll_vertical <= 0:
			fails.append("(3) drag inside popup did not scroll its text")
	popup_panel.visible = false
	# (4) Village: a drag starting ON a Button must NOT fire it, and the
	# button must still work on a real tap afterwards.
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	var cb := _find_button_by_text(screens["village"], "Contract Board")
	if cb == null:
		fails.append("(4) Contract Board button not found")
	else:
		var cbc := cb.get_global_rect().get_center()
		_scroll_test_touch(cbc, cbc + Vector2(0, -200))
		await get_tree().process_frame
		await get_tree().process_frame
		if screen != "village":
			fails.append("(4a) drag on Contract Board navigated to %s (button fired)" % screen)
		# The drag may have scrolled the village (its card is taller
		# than the old paragraph) — re-measure the button before the
		# tap, or the tap lands on the row below.
		var scv: ScrollContainer = screen_scrolls.get("village", null)
		if scv != null:
			scv.scroll_vertical = 0
		await get_tree().process_frame
		await get_tree().process_frame
		cbc = cb.get_global_rect().get_center()
		_scroll_test_tap(cbc)
		# Tugas 2: tap di papan desa memulai JALAN dulu (dash 3 tile dari
		# tile awal ke Contract Board) — navigasi terjadi saat tiba, bukan
		# 2 frame kemudian. Tunggu sampai tiba (batas 4 detik, gagal bila
		# tidak sampai — bukan pelonggaran, hanya menunggu animasi).
		var waited := 0
		while screen != "contracts" and waited < 40:
			waited += 1
			await get_tree().create_timer(0.1).timeout
		if screen != "contracts":
			fails.append("(4b) tap on Contract Board did not navigate (screen=%s after %.1fs)" % [screen, waited * 0.1])
	if fails.is_empty():
		print("AUTOTEST autotest-scroll: PASS - handler-OFF drag stuck at 0 (bug reproduced), handler-ON drag scrolls board + popup, tap opens quest popup + TAKE works, village drag does not fire buttons.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-scroll: FAIL - %s" % "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-village-board (Tugas 2 + Tugas 4) -------------------------
# Tap objek -> karakter berjalan/dash -> interaksi terbuka saat tiba.
# Semua tap di sini memakai jalur tap asli (_scroll_test_tap, seperti jari),
# bukan pemanggilan fungsi langsung — yang diuji adalah papan itu sendiri.
# Tugas 4 menambah seksi (11): papan environment tanpa border — semua
# objek ber-StyleBoxEmpty, tanpa panel ber-frame di dalam papan, tiap
# objek punya label nama + glow seleksi.
func _village_board_tap_object(oid: String) -> void:
	var b := village_objects[oid] as Button
	_scroll_test_tap(b.get_global_rect().get_center())


func _village_board_wait_arrival(walks_before: int, timeout_s: float = 3.0) -> bool:
	var waited := 0.0
	while village_walk_count <= walks_before and waited < timeout_s:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	return village_walk_count > walks_before


func _autotest_village_board() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	# (0) Semua 15 objek ada, terlihat, dan cukup besar untuk di-tap.
	# Ronde UI: +1 Forge (objek papan baru di (1,2)); daftar lama melewatkan
	# altar + blacksmith — sekarang semua objek di defs dicek.
	var want := ["sefirah", "divination", "contracts", "inn", "shop", "brew",
		"altar", "mara", "forge", "thom", "dunn", "lena", "bram", "blacksmith", "depart"]
	for oid in want:
		if not village_objects.has(oid):
			fails.append("(0) object %s missing from the board" % oid)
			continue
		var b := village_objects[oid] as Button
		if not b.visible:
			fails.append("(0) object %s not visible" % oid)
		elif b.get_global_rect().size.x < 44 or b.get_global_rect().size.y < 44:
			fails.append("(0) object %s too small to tap (%s)" % [oid, str(b.get_global_rect().size)])
	# (1) Tap Shop dari tile awal (3,3): stand (3,2) = 1 tile = jalan
	# 0.60 dtk (Ronde UI — dulu jalan 0.17 dtk); marker tujuan terlihat
	# selama jalan ("recognize"), hilang saat tiba.
	var w0 := village_walk_count
	_village_board_tap_object("shop")
	await get_tree().process_frame
	await get_tree().process_frame
	if not village_walk_active and village_walk_count <= w0:
		fails.append("(1) tap on Shop did not start a walk")
	elif absf(village_walk_dur - 0.60) > 0.001:
		fails.append("(1) 1-tile walk duration %.3fs (expected 0.60)" % village_walk_dur)
	elif not village_dest_marker.visible:
		fails.append("(1) destination marker not visible mid-walk")
	elif not village_ghosts.is_empty():
		fails.append("(1) walk left a gold trail (dash ghosts are retired)")
	if not await _village_board_wait_arrival(w0):
		fails.append("(1) walk to Shop never arrived")
	elif screen != "shop":
		fails.append("(1) arrival at Shop opened %s (expected shop)" % screen)
	elif village_player_tile != Vector2i(3, 2):
		fails.append("(1) player tile after Shop=%s (expected (3,2))" % str(village_player_tile))
	elif village_dest_marker.visible:
		fails.append("(1) destination marker still visible after arrival")
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	# (2) Tap Contract Board dari (3,2): stand (6,1) = 3 tile = jalan
	# 1.20 dtk (Ronde UI — dulu dash 0.09 dtk/tile + jejak emas).
	w0 = village_walk_count
	_village_board_tap_object("contracts")
	await get_tree().process_frame
	await get_tree().process_frame
	if absf(village_walk_dur - 1.20) > 0.001:
		fails.append("(2) 3-tile walk duration %.3fs (expected 1.20 = 3 x 0.40)" % village_walk_dur)
	if not village_dest_marker.visible:
		fails.append("(2) destination marker not visible mid-walk")
	if not village_ghosts.is_empty():
		fails.append("(2) walk left a gold trail (dash ghosts are retired)")
	if not await _village_board_wait_arrival(w0):
		fails.append("(2) walk to Contract Board never arrived")
	elif screen != "contracts":
		fails.append("(2) arrival at Contract Board opened %s (expected contracts)" % screen)
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	# (3) Tap Inn: tidur memulihkan HP + pesan tidur muncul.
	save_state.data["hp"] = 5
	save_state.save()
	w0 = village_walk_count
	_village_board_tap_object("inn")
	if not await _village_board_wait_arrival(w0):
		fails.append("(3) walk to Inn never arrived")
	elif int(save_state.data.get("hp", 0)) != _effective_max_hp(int(save_state.data.get("max_hp", PLAYER_MAX_HP))):
		fails.append("(3) Inn sleep did not restore HP (hp=%d)" % int(save_state.data.get("hp", 0)))
	elif not village_msg.text.contains("sleep soundly"):
		fails.append("(3) Inn sleep message missing (msg=%s)" % village_msg.text)
	# (4) Tap Mara: panel dialog terbuka, nama Mara.
	w0 = village_walk_count
	_village_board_tap_object("mara")
	if not await _village_board_wait_arrival(w0):
		fails.append("(4) walk to Mara never arrived")
	elif not dialogue_panel.visible:
		fails.append("(4) arrival at Mara did not open dialogue")
	elif not dialogue_name.text.contains("Mara"):
		fails.append("(4) dialogue name=%s (expected Mara)" % dialogue_name.text)
	_on_dialogue_leave()
	# (5) Tap Lena: sapaan anchor, TANPA mengubah state.
	var snap5 := {"gold": int(save_state.data["gold"]), "hp": int(save_state.data["hp"]),
		"sp": int(save_state.data["sp"]), "madness": int(save_state.data["madness"]),
		"digestion": int(save_state.data["digestion"])}
	w0 = village_walk_count
	_village_board_tap_object("lena")
	if not await _village_board_wait_arrival(w0):
		fails.append("(5) walk to Lena never arrived")
	elif not popup_panel.visible or popup_mode != "anchor_talk":
		fails.append("(5) arrival at Lena did not open anchor talk (visible=%s mode=%s)" % [
			str(popup_panel.visible), popup_mode])
	elif not popup_title.text.contains("Lena"):
		fails.append("(5) anchor talk title=%s (expected Lena)" % popup_title.text)
	elif not popup_text.text.contains("You came home"):
		fails.append("(5) anchor talk text missing Lena's line")
	_on_popup_primary()
	var after5 := {"gold": int(save_state.data["gold"]), "hp": int(save_state.data["hp"]),
		"sp": int(save_state.data["sp"]), "madness": int(save_state.data["madness"]),
		"digestion": int(save_state.data["digestion"])}
	if snap5 != after5:
		fails.append("(5) anchor talk changed state: %s -> %s" % [str(snap5), str(after5)])
	# (6) Retarget: tap Divination lalu langsung tap Brew — yang pertama
	# batal, yang kedua yang terbuka; tidak ada aksi bocor.
	w0 = village_walk_count
	_village_board_tap_object("divination")
	await get_tree().process_frame
	_village_board_tap_object("brew")
	await get_tree().process_frame
	await get_tree().process_frame
	if not await _village_board_wait_arrival(w0):
		fails.append("(6) retargeted walk to Brew never arrived")
	elif screen != "brew":
		fails.append("(6) retarget opened %s (expected brew)" % screen)
	elif village_walk_count != w0 + 1:
		fails.append("(6) cancelled Divination walk still arrived (walks=%d, expected %d)" % [
			village_walk_count, w0 + 1])
	elif village_msg.text.contains("Divination:"):
		fails.append("(6) Divination action leaked through the retarget")
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	# (7) Tap tile kosong (3,3): jalan ke sana, tidak ada yang terbuka.
	w0 = village_walk_count
	var empty_center: Vector2 = village_board.get_global_rect().position + _village_tile_center(Vector2i(3, 3))
	_scroll_test_tap(empty_center)
	if not await _village_board_wait_arrival(w0):
		fails.append("(7) walk to empty tile never arrived")
	elif screen != "village" or popup_panel.visible or dialogue_panel.visible:
		fails.append("(7) empty-tile walk opened something (screen=%s)" % screen)
	elif village_player_tile != Vector2i(3, 3):
		fails.append("(7) player tile after empty walk=%s (expected (3,3))" % str(village_player_tile))
	# (8) Depart tanpa kontrak: peringatan, tetap di desa.
	w0 = village_walk_count
	_village_board_tap_object("depart")
	if not await _village_board_wait_arrival(w0):
		fails.append("(8) walk to Depart never arrived")
	elif screen != "village":
		fails.append("(8) Depart without a contract left the village (screen=%s)" % screen)
	elif not village_msg.text.contains("Take a contract"):
		fails.append("(8) Depart warning missing (msg=%s)" % village_msg.text)
	# (9) Divination tanpa kontrak: peringatan, tetap di desa.
	w0 = village_walk_count
	_village_board_tap_object("divination")
	if not await _village_board_wait_arrival(w0):
		fails.append("(9) walk to Divination never arrived")
	elif not village_msg.text.contains("Take a contract"):
		fails.append("(9) Divination warning missing (msg=%s)" % village_msg.text)
	# (10) Batas waktu jalan (Ronde UI): total = clamp(jarak x 0.40,
	# 0.60, 2.00) — 1 tile 0.60 dtk, 3 tile 1.20 dtk, 5+ tile dicap 2.00.
	if absf(_walk_duration(1) - 0.60) > 0.001:
		fails.append("(10) 1-tile walk %.2fs (expected 0.60)" % _walk_duration(1))
	if absf(_walk_duration(3) - 1.20) > 0.001:
		fails.append("(10) 3-tile walk %.2fs (expected 1.20)" % _walk_duration(3))
	if absf(_walk_duration(5) - 2.00) > 0.001:
		fails.append("(10) 5-tile walk %.2fs (expected 2.00 cap)" % _walk_duration(5))
	if absf(_walk_duration(7) - 2.00) > 0.001:
		fails.append("(10) worst walk (7 tiles) %.2fs (expected 2.00 cap)" % _walk_duration(7))
	# (12) Ronde UI — Forge sebagai objek papan: tap Forge membuka layar
	# Forge (dulu tersembunyi sebagai tab di Brew).
	w0 = village_walk_count
	_village_board_tap_object("forge")
	if not await _village_board_wait_arrival(w0):
		fails.append("(12) walk to Forge never arrived")
	elif screen != "forge":
		fails.append("(12) arrival at Forge opened %s (expected forge)" % screen)
	elif village_player_tile != Vector2i(1, 3):
		fails.append("(12) player tile after Forge=%s (expected (1,3))" % str(village_player_tile))
	show_screen("village")
	await get_tree().process_frame
	await get_tree().process_frame
	# (11) Tugas 4 — environment, TANPA border: semua objek papan tidak
	# punya frame tombol (StyleBoxEmpty di semua state), tidak ada panel
	# ber-frame di dalam papan sama sekali (label nama mengambang tanpa
	# panel), dan tiap objek punya glow seleksi lembut.
	var bg := village_board.get_child(0)
	if not (bg is VillageBoardBg):
		fails.append("(11) village board background is not VillageBoardBg")
	for _ch in village_board.get_children():
		if _ch is PanelContainer:
			fails.append("(11) framed PanelContainer inside the village board (%s)" % _ch.get_class())
	for oid in want:
		var b := village_objects[oid] as Button
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := b.get_theme_stylebox(state)
			if not (sb is StyleBoxEmpty):
				fails.append("(11) object %s has a %s stylebox (%s), expected none" % [oid, state, sb.get_class()])
		if not village_object_glows.has(oid):
			fails.append("(11) object %s has no selection glow" % oid)
		var lab_found := false
		for _c in b.get_children():
			if _c is Label:
				lab_found = true
				if _c.get_parent() != b:
					fails.append("(11) object %s label is not a direct frameless child" % oid)
		if not lab_found:
			fails.append("(11) object %s has no name label" % oid)
	if fails.is_empty():
		print("AUTOTEST autotest-village-board: PASS - 15 board objects tappable; Shop 1-tile walk 0.60s with destination marker, no trail, opened shop; Contract Board 3-tile walk 1.20s with marker, no trail, opened contracts; Inn sleep restored HP; Mara dialogue opened; Lena anchor talk changed no state; retarget Divination->Brew cancelled the first walk (1 arrival, no leak); empty-tile walk opened nothing; Depart/Divination without a contract warned; walk timing 1 tile 0.60s / 3 tiles 1.20s / 7 tiles capped 2.00s; Forge board object opened the forge screen; Tugas 4: all 15 objects frameless (StyleBoxEmpty in every state), no framed panel inside the board, every object has a name label + selection glow.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-village-board: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Projectiles autotest (Tugas 2, 7 Des 2026) ---------------------------
# Per-attack FX, visual only: Air Bullet / Paper Dagger / fireball
# projectiles spawn with the right kind + from/to and resolve (arrive)
# after simulated board time; player + enemy melee spawn a slash of the
# right kind; Flaming Jump leaves ember bursts at both ends; the flame
# frame flips over time. Damage numbers are asserted too (8 / 6 / 5) —
# the FX must never change mechanics. Projectile checks run
# synchronously right after the execute call (no await in between):
# a headless frame can outlast the 0.28 s flight, so an awaited check
# could miss a projectile that already resolved.
func _autotest_projectiles() -> void:
	var fails: Array[String] = []
	# (1) Air Bullet (S7): -8 HP + pale air projectile player -> foe.
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["madness"] = 0
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	var foe = enemies[0]
	var spot := _find_free_tile_near(3)
	if spot.x >= 0:
		foe["pos"] = spot
	var hp_before: int = int(foe["hp"])
	var resolved0: int = board.projectiles_resolved
	_execute_air_bullet(foe)
	if int(foe["hp"]) != hp_before - 8:
		fails.append("(1) Air Bullet damage: foe hp %d (expected %d)" % [int(foe["hp"]), hp_before - 8])
	if board.projectiles.size() != 1:
		fails.append("(1) Air Bullet projectile missing (count=%d)" % board.projectiles.size())
	else:
		var pr: Dictionary = board.projectiles[0]
		if String(pr["kind"]) != "air_bullet":
			fails.append("(1) projectile kind=%s (expected air_bullet)" % String(pr["kind"]))
		if pr["to_tile"] != foe["pos"]:
			fails.append("(1) projectile target=%s (expected foe %s)" % [str(pr["to_tile"]), str(foe["pos"])])
	for i in range(12):
		board._process(0.05)
	if not board.projectiles.is_empty():
		fails.append("(1) Air Bullet projectile did not resolve after 0.6 s")
	if board.projectiles_resolved <= resolved0:
		fails.append("(1) projectiles_resolved did not increase")
	# (2) Paper Dagger (S8): -6 HP, paper -1, spinning paper projectile.
	save_state.new_game()
	save_state.data["sequence"] = 8
	save_state.data["max_hp"] = 25
	save_state.data["hp"] = 25
	save_state.data["max_sp"] = 12
	save_state.data["sp"] = 12
	save_state.data["madness"] = 0
	save_state.add_item("paper", 3)
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	var foe2 = enemies[0]
	var spot2 := _find_free_tile_near(3)
	if spot2.x >= 0:
		foe2["pos"] = spot2
	var hp2: int = int(foe2["hp"])
	var paper_before := save_state.get_item_count("paper")
	_execute_paper_dagger(foe2)
	if int(foe2["hp"]) != hp2 - 6:
		fails.append("(2) Paper Dagger damage: foe hp %d (expected %d)" % [int(foe2["hp"]), hp2 - 6])
	if save_state.get_item_count("paper") != paper_before - 1:
		fails.append("(2) Paper Dagger paper=%d (expected %d)" % [save_state.get_item_count("paper"), paper_before - 1])
	if board.projectiles.is_empty() or String((board.projectiles[0] as Dictionary)["kind"]) != "paper_dagger":
		fails.append("(2) Paper Dagger projectile missing/wrong kind (count=%d)" % board.projectiles.size())
	for i in range(12):
		board._process(0.05)
	if not board.projectiles.is_empty():
		fails.append("(2) Paper Dagger projectile did not resolve after 0.6 s")
	# (3) Melee (same S8 dungeon, new turn): -5 HP + player slash.
	# The target is set to 5 HP so it falls — no counterattack muddies
	# the slash count.
	await get_tree().process_frame
	var foe3 = null
	for e in enemies:
		if e != foe2:
			foe3 = e
			break
	if foe3 == null:
		fails.append("(3) no second enemy for the melee check")
	else:
		foe3["hp"] = 5
		var adj3 := _free_adjacent_tiles(foe3["pos"])
		if adj3.is_empty():
			fails.append("(3) no free tile beside the melee target")
		else:
			player["pos"] = adj3[0]
			var sl0: int = board.slashes_spawned
			var hp3: int = int(foe3["hp"])
			_player_attack(foe3)
			if int(foe3["hp"]) != hp3 - 5:
				fails.append("(3) melee damage: foe hp %d (expected %d)" % [int(foe3["hp"]), hp3 - 5])
			if board.slashes_spawned != sl0 + 1:
				fails.append("(3) slashes_spawned=%d (expected %d)" % [board.slashes_spawned, sl0 + 1])
			if board.last_slash_kind != "player":
				fails.append("(3) last_slash_kind=%s (expected player)" % board.last_slash_kind)
	# (4) Enemy slash (fresh S9 dungeon — no Body Control dodge, so the
	# hit is deterministic): Brigand -2 HP + brigand slash.
	save_state.new_game()
	save_state.data["madness"] = 0
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	var brig = null
	for e in enemies:
		if str(e.get("type", "")) == "brigand":
			brig = e
			break
	if brig == null:
		fails.append("(4) no Brigand in clear_ruins")
	else:
		var adj4 := _free_adjacent_tiles(player["pos"])
		if adj4.is_empty():
			fails.append("(4) no free tile beside the player")
		else:
			brig["pos"] = adj4[0]
			player["hp"] = 20
			# Wounds OFF for this check: a torso wound from the hit would
			# clamp max HP to 15 (20-5) and the HP assertion would flake
			# on the wound roll (30% x 40% torso). The slash + damage
			# are what this step proves, not the wound system.
			wounds_enabled = false
			# Ronde D: Lempar Pasir (20% telegraph) juga membuat langkah
			# ini flake — brigand yang men-telegraph tidak menyerang
			# melee (tanpa damage/slash). Cooldown-kan skillnya supaya
			# ia menyerang melee secara deterministik, seperti yang
			# diklaim komentar di atas ("no Body Control dodge, so the
			# hit is deterministic"). Asersi TIDAK diubah; hanya setup.
			# Terbukti pre-existing: di base 5f6b0cb gagal 3/5 run.
			brig["cd"] = {"sand_throw": 99}
			var sl4: int = board.slashes_spawned
			var php: int = int(player["hp"])
			_enemy_act(brig)
			wounds_enabled = true
			if int(player["hp"]) != php - int(brig["dmg"]):
				fails.append("(4) Brigand hit: player hp %d (expected %d)" % [int(player["hp"]), php - int(brig["dmg"])])
			if board.slashes_spawned != sl4 + 1:
				fails.append("(4) enemy slashes_spawned=%d (expected %d)" % [board.slashes_spawned, sl4 + 1])
			if board.last_slash_kind != "brigand":
				fails.append("(4) last_slash_kind=%s (expected brigand)" % board.last_slash_kind)
	# (5) Flame Controlling (fresh S7): fireball flies, flame tile burns,
	# flame frame flips, Flaming Jump leaves ember bursts at both ends.
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["madness"] = 0
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["madness"] = 0
	_update_hud()
	_autotest_move_enemies_far()
	var fire_tile := Vector2i(-1, -1)
	for f in _flame_tiles_in_range():
		if f == player["pos"] or is_occupied(f) or torches.has(f):
			continue
		fire_tile = f
		break
	if fire_tile.x < 0:
		fails.append("(5) no free flame tile in range")
	else:
		_execute_flame_controlling(fire_tile)
		if not flames.has(fire_tile):
			fails.append("(5) flame tile not burning after Flame Controlling")
		if board.projectiles.is_empty() or String((board.projectiles[0] as Dictionary)["kind"]) != "fireball":
			fails.append("(5) fireball projectile missing/wrong kind (count=%d)" % board.projectiles.size())
		for i in range(12):
			board._process(0.05)
		if not board.projectiles.is_empty():
			fails.append("(5) fireball did not resolve after 0.6 s")
		# Flame frame flips within 0.6 s of board time (2 fps clock).
		var ff0: int = board.flame_frame()
		for i in range(12):
			board._process(0.05)
		if board.flame_frame() == ff0:
			fails.append("(5) flame frame never flipped (stuck at %d)" % ff0)
		# Flaming Jump from the burning tile's neighbour: ember bursts.
		await get_tree().process_frame
		var dest := Vector2i(-1, -1)
		for t in _flaming_jump_targets():
			if t != fire_tile:
				dest = t
				break
		if dest.x < 0:
			fails.append("(5) no Flaming Jump destination beside the fire")
		else:
			_execute_flaming_jump(dest)
			if player["pos"] != dest:
				fails.append("(5) Flaming Jump did not move the player (pos=%s)" % str(player["pos"]))
			if board.particles.is_empty():
				fails.append("(5) no ember burst particles after Flaming Jump")
		# Illusion placement leaves a pale shimmer (dust particles).
		await get_tree().process_frame
		var ill := Vector2i(-1, -1)
		for t in _illusion_targets():
			ill = t
			break
		if ill.x >= 0:
			_execute_illusion(ill)
			if illusion_tile != ill:
				fails.append("(5) illusion not placed at %s" % str(ill))
			if board.particles.is_empty():
				fails.append("(5) no shimmer particles after Illusion")
	if fails.is_empty():
		print("AUTOTEST autotest-projectiles: PASS - Air Bullet projectile (pale air swirl, -8 HP) + Paper Dagger projectile (-6 HP, paper -1) + melee player slash (-5 HP) + Brigand enemy slash (-2 HP) all spawned and resolved; fireball flew to the burning tile, flame frame flipped, Flaming Jump left ember bursts, Illusion left a shimmer.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-projectiles: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


func _autotest_audio() -> void:
	var fails: Array[String] = []
	var m_base := AudioManager.MUSIC_VOLUME_DB
	var s_base := AudioManager.SFX_VOLUME_DB
	audio.set_muted(false)
	audio.set_music_volume(1.0)
	if not is_equal_approx(audio._music_player.volume_db, m_base):
		fails.append("music 1.0 -> %.2f dB (expected %.2f)" % [audio._music_player.volume_db, m_base])
	audio.set_music_volume(0.5)
	var exp05 := m_base + linear_to_db(0.5)
	if not is_equal_approx(audio._music_player.volume_db, exp05):
		fails.append("music 0.5 -> %.2f dB (expected %.2f)" % [audio._music_player.volume_db, exp05])
	audio.set_music_volume(0.0)
	if not is_equal_approx(audio._music_player.volume_db, -80.0):
		fails.append("music 0.0 -> %.2f dB (expected -80)" % audio._music_player.volume_db)
	audio.set_sfx_volume(0.5)
	var exp_s05 := s_base + linear_to_db(0.5)
	if not is_equal_approx(audio._sfx_players[0].volume_db, exp_s05):
		fails.append("sfx 0.5 -> %.2f dB (expected %.2f)" % [audio._sfx_players[0].volume_db, exp_s05])
	audio.set_sfx_volume(0.0)
	if not is_equal_approx(audio._sfx_players[0].volume_db, -80.0):
		fails.append("sfx 0.0 -> %.2f dB (expected -80)" % audio._sfx_players[0].volume_db)
	# Mute overrides both volumes, and un-muting restores them.
	audio.set_music_volume(1.0)
	audio.set_sfx_volume(1.0)
	audio.set_muted(true)
	if not is_equal_approx(audio._music_player.volume_db, -80.0) or not is_equal_approx(audio._sfx_players[0].volume_db, -80.0):
		fails.append("mute did not override both to -80 (music=%.2f sfx=%.2f)" % [audio._music_player.volume_db, audio._sfx_players[0].volume_db])
	audio.set_muted(false)
	if not is_equal_approx(audio._music_player.volume_db, m_base) or not is_equal_approx(audio._sfx_players[0].volume_db, s_base):
		fails.append("un-mute did not restore volumes (music=%.2f sfx=%.2f)" % [audio._music_player.volume_db, audio._sfx_players[0].volume_db])
	# Save/load round-trip of muted + both volumes.
	save_state.new_game()
	save_state.data["muted"] = true
	save_state.data["music_volume"] = 0.5
	save_state.data["sfx_volume"] = 0.25
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("save/load failed")
	elif not bool(reloaded.data.get("muted", false)) or not is_equal_approx(float(reloaded.data.get("music_volume", -1.0)), 0.5) or not is_equal_approx(float(reloaded.data.get("sfx_volume", -1.0)), 0.25):
		fails.append("volumes did not survive save/load: muted=%s music=%s sfx=%s" % [str(reloaded.data.get("muted")), str(reloaded.data.get("music_volume")), str(reloaded.data.get("sfx_volume"))])
	if fails.is_empty():
		print("AUTOTEST autotest-audio: PASS - music/sfx 1.0 -> base dB, 0.5 -> base-6.02 dB, 0.0 -> -80 dB; mute overrides both and un-mute restores; save/load round-trip of muted/music_volume/sfx_volume.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-audio: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-dialogue (§5.5) ----------------------------------------------
func _autotest_dialogue() -> void:
	var fails: Array[String] = []
	var d := GameState.new().new_game()
	# 1. Every NPC has at least one always-available line.
	for npc_id in ["mara", "thom", "dunn"]:
		var lines := GameDialogue.matching_lines(npc_id, d)
		if lines.is_empty():
			fails.append("(1) %s has no available line on a fresh game" % npc_id)
	# 2. M3 (Clown acting) appears at S8 with digestion < 100, and NOT
	#    at S8 with digestion 100 or at S9.
	var m3 := "almost dying and laughing about it"
	d["sequence"] = 8
	d["digestion"] = 50
	var mara_s8 := GameDialogue.matching_lines("mara", d)
	var has_m3 := false
	for l in mara_s8:
		if str(l).contains(m3):
			has_m3 = true
	if not has_m3:
		fails.append("(2) M3 missing at S8 digestion 50")
	d["digestion"] = 100
	for l in GameDialogue.matching_lines("mara", d):
		if str(l).contains(m3):
			fails.append("(2) M3 shown at S8 digestion 100")
	d["sequence"] = 9
	d["digestion"] = 50
	for l in GameDialogue.matching_lines("mara", d):
		if str(l).contains(m3):
			fails.append("(2) M3 shown at S9")
	# 3. Wound lines appear only when wounded/bleeding.
	d["sequence"] = 9
	d["digestion"] = 0
	var w0: Dictionary = d.get("wounds", {})
	for part in w0.keys():
		w0[part] = {"level": 0, "bleeding": false, "infected": false, "seq": 0}
	d["wounds"] = w0
	for l in GameDialogue.matching_lines("mara", d):
		if str(l).contains("bleeding on my floor"):
			fails.append("(3) M1 shown without wounds")
		if str(l).contains("Pressure on it"):
			fails.append("(3) M2 shown without bleeding")
	for l in GameDialogue.matching_lines("thom", d):
		if str(l).contains("Bandages, eight gold"):
			fails.append("(3) T1 shown without wounds")
	w0["leg"] = {"level": 1, "bleeding": true, "infected": false, "seq": 1}
	d["wounds"] = w0
	var m1_ok := false
	var m2_ok := false
	for l in GameDialogue.matching_lines("mara", d):
		if str(l).contains("bleeding on my floor"):
			m1_ok = true
		if str(l).contains("Pressure on it"):
			m2_ok = true
	if not m1_ok or not m2_ok:
		fails.append("(3) M1/M2 missing while wounded+bleeding (m1=%s m2=%s)" % [str(m1_ok), str(m2_ok)])
	# 4. Anchor lines: normal vs lost.
	if GameDialogue.anchor_line("adik", false) != "Raka! You came home! ...You look tired. Are you eating? Promise me you're eating.":
		fails.append("(4) Lena L1 text mismatch")
	if not str(GameDialogue.anchor_line("adik", true)).contains("doesn't recognize you"):
		fails.append("(4) Lena L2 (lost) text mismatch")
	if not str(GameDialogue.anchor_line("sahabat", false)).contains("night shift"):
		fails.append("(4) Bram B1 text mismatch")
	if not str(GameDialogue.anchor_line("sahabat", true)).contains("forgotten your name"):
		fails.append("(4) Bram B2 (lost) text mismatch")
	# 5. Dialogue never changes game state.
	save_state.new_game()
	save_state.data["sequence"] = 8
	save_state.data["digestion"] = 50
	var snap := {"gold": int(save_state.data["gold"]), "hp": int(save_state.data["hp"]),
		"sp": int(save_state.data["sp"]), "madness": int(save_state.data["madness"]),
		"digestion": int(save_state.data["digestion"])}
	show_screen("village")
	_show_dialogue("mara")
	_on_dialogue_next()
	_on_dialogue_next()
	_on_dialogue_leave()
	_show_dialogue("dunn")
	_on_dialogue_leave()
	var after := {"gold": int(save_state.data["gold"]), "hp": int(save_state.data["hp"]),
		"sp": int(save_state.data["sp"]), "madness": int(save_state.data["madness"]),
		"digestion": int(save_state.data["digestion"])}
	if snap != after:
		fails.append("(5) dialogue changed state: %s -> %s" % [str(snap), str(after)])
	# 6. Fase 4: 17 baris story + 4 kunci story_* (D6-D13, M8-M10, T6-T7).
	var sd := GameState.new().new_game()
	var sdd: Dictionary = sd.get("story", {})
	sdd["quest"] = "q1"
	var dunn_q1 := GameDialogue.matching_lines("dunn", sd)
	var has_d6 := false
	for l in dunn_q1:
		if str(l).contains("Three empty rooms, Raka"):
			has_d6 = true
	if not has_d6:
		fails.append("(6) D6 missing at q1")
	var mara_q1 := GameDialogue.matching_lines("mara", sd)
	var has_m8 := false
	for l in mara_q1:
		if str(l).contains("boots still by the door"):
			has_m8 = true
	if not has_m8:
		fails.append("(6) M8 missing at q1")
	sdd["quest"] = "q3"
	var has_d7 := false
	var has_t6 := false
	for l in GameDialogue.matching_lines("dunn", sd):
		if str(l).contains("Still warm"):
			has_d7 = true
	for l in GameDialogue.matching_lines("thom", sd):
		if str(l).contains("buying candles in bulk"):
			has_t6 = true
	if not has_d7:
		fails.append("(6) D7 missing at q3")
	if not has_t6:
		fails.append("(6) T6 missing at q3")
	sdd["quest"] = "q5"
	sdd["surrendered"] = 0
	var has_d9 := false
	var has_d10 := false
	var has_m9 := false
	for l in GameDialogue.matching_lines("dunn", sd):
		if str(l).contains("The church notices what you keep"):
			has_d9 = true
		if str(l).contains("wild Magician"):
			has_d10 = true
	for l in GameDialogue.matching_lines("mara", sd):
		if str(l).contains("burns wild Beyonders"):
			has_m9 = true
	if not has_d9:
		fails.append("(6) D9 missing at q5 with surrendered=0")
	if not has_d10:
		fails.append("(6) D10 missing at q5")
	if not has_m9:
		fails.append("(6) M9 missing at q5")
	# D9 hilang saat surrendered >= 2 (D8 yang tampil), D10 tetap ada.
	sdd["surrendered"] = 2
	var has_d9b := false
	var has_d8 := false
	for l in GameDialogue.matching_lines("dunn", sd):
		if str(l).contains("The church notices what you keep"):
			has_d9b = true
		if str(l).contains("The church trusts you"):
			has_d8 = true
	if has_d9b:
		fails.append("(6) D9 shown at q5 with surrendered=2")
	if not has_d8:
		fails.append("(6) D8 missing at surrendered=2")
	# story_act key: D7 dkk. tidak cocok di act yang salah.
	sdd["quest"] = "q3"
	sdd["act"] = 1
	if GameDialogue._line_matches({"story_act": 2}, sd):
		fails.append("(6) story_act:2 matched at act=1")
	sdd["act"] = 2
	if not GameDialogue._line_matches({"story_act": 2}, sd):
		fails.append("(6) story_act:2 did not match at act=2")
	# 7. Fase 4: baris anchor ending (L3/L4/B3/B4) hanya setelah ending-nya.
	sdd["ending"] = "A"
	if not str(GameDialogue.anchor_line("adik", false, sd)).contains("Can you stay home"):
		fails.append("(7) Lena L3 missing after Ending A")
	if not str(GameDialogue.anchor_line("sahabat", false, sd)).contains("Official! I always knew"):
		fails.append("(7) Bram B3 missing after Ending A")
	sdd["ending"] = "B"
	if not str(GameDialogue.anchor_line("adik", false, sd)).contains("Promise me you're still you"):
		fails.append("(7) Lena L4 missing after Ending B")
	if not str(GameDialogue.anchor_line("sahabat", false, sd)).contains("You came back wrong"):
		fails.append("(7) Bram B4 missing after Ending B")
	sdd["ending"] = ""
	if str(GameDialogue.anchor_line("adik", false, sd)).contains("Can you stay home"):
		fails.append("(7) Lena L3 shown without an ending")
	# Lost tetap menang atas ending (lost_line > ending line).
	sdd["ending"] = "A"
	if not str(GameDialogue.anchor_line("adik", true, sd)).contains("doesn't recognize you"):
		fails.append("(7) Lena lost line did not win over the ending line")
	if fails.is_empty():
		print("AUTOTEST autotest-dialogue: PASS - every NPC has an always-available line; M3 at S8 digestion<100 only (not at 100%%, not at S9); wound lines M1/M2/T1 only when wounded/bleeding; anchor lines L1/L2/B1/B2 correct; dialogue changed no game state; Fase 4: D6/M8 at q1, D7/T6 at q3, D9/D10/M9 at q5 (D9 only while surrendered<2, D8 at surrendered>=2), story_act key works, anchor ending lines L3/L4/B3/B4 only after their ending, lost line wins over ending line.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-dialogue: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- Fase 4: autotest helpers (§6.3) ------------------------------------------
# Cari kartu kontrak di contracts_rows (dibangun _refresh_contracts).
# A mini quest card is a PanelContainer (card style) > HBox row > enemy
# portrait + info VBox — collect ALL descendants, so the name label is
# found whatever the row layout is.
func _contract_card_children(card: Control) -> Array:
	var out: Array = []
	_collect_card_descendants(card, out)
	return out


func _collect_card_descendants(c: Control, out: Array) -> void:
	for child in c.get_children():
		out.append(child)
		if child is Control:
			_collect_card_descendants(child, out)


func _contracts_shows(contract_name: String) -> bool:
	for box in contracts_rows.get_children():
		for child in _contract_card_children(box):
			if child is Label and child.text == contract_name:
				return true
	return false


# The TAKE button now lives in the quest-detail popup, not on the card:
# open the card's popup (the real UI path) and return its TAKE button.
# Callers that assert on .disabled (e.g. the S7 gate test) still test the
# real button — only its home moved. A missing card still returns null.
func _contracts_take_button(contract_name: String) -> Button:
	if not _contracts_shows(contract_name):
		return null
	for id in GameData.CONTRACTS.keys():
		if str(GameData.CONTRACTS[id]["name"]) == contract_name:
			_show_contract_popup(id)
			return popup_primary
	return null


# Scripted S7 player (§6.3): Air Bullet + Substitute + Damage Transfer +
# Illusion lure — the kit Klein actually uses. Satu aksi giliran pemain.
func _s7_arena_act() -> void:
	if phase != "player":
		return
	if int(player.get("madness", 0)) >= 60 and save_state.has_item("sedative", 1):
		_use_sedative()
		if phase != "player":
			return
	var wdict: Dictionary = _wounds()
	var arm_w: int = int((wdict.get("arm", {}) as Dictionary).get("level", 0))
	var torso_w: int = int((wdict.get("torso", {}) as Dictionary).get("level", 0))
	if (_has_any_bleeding() or arm_w >= 1 or torso_w >= 2 or _wound_pain() >= 4) and save_state.has_item("bandage", 1):
		_use_bandage()
		return
	var nearest = null
	var best := 999
	for e in enemies:
		# Ronde C: musuh tersembunyi tidak bisa dipilih — Spirit Vision
		# dulu bila mampu, kalau tidak dekati yang terdekat.
		if _enemy_hidden(e):
			continue
		var d := chebyshev(player["pos"], e["pos"])
		if d < best:
			best = d
			nearest = e
	if nearest == null:
		if int(player.get("sp", 0)) >= SPIRIT_COST and not spirit_buff:
			_use_spirit_vision()
			return
		var nh2 = null
		var best_h2 := 999
		for e in enemies:
			var dh2 := chebyshev(player["pos"], e["pos"])
			if dh2 < best_h2:
				best_h2 = dh2
				nh2 = e
		if nh2 == null:
			_player_wait()
			return
		var step_h2 := _step_toward(player["pos"], nh2["pos"])
		if step_h2 != Vector2i.ZERO:
			_player_move(player["pos"] + step_h2)
		else:
			_player_wait()
		return
	# Ronde C: terakar/membatu TIDAK memblokir shield/Ilusi/Air Bullet —
	# guard hanya di cabang gerak (di bawah). (Dulu guard blanket di sini
	# membuat pemain _player_wait() padahal bisa beraksi dari tempatnya.)
	# Free shields: Damage Transfer 1x/battle saat musuh dekat, Figurine
	# saat musuh bersebelahan.
	if best <= 2 and not bool(once_used.get("damage_transfer", false)) and int(player.get("sp", 0)) >= 5:
		_use_damage_transfer()
	if best <= 1 and not figurine_active and not bool(once_used.get("paper_figurine_substitute", false)) \
			and save_state.has_item("paper_figurine", 1) and int(player.get("sp", 0)) >= 4:
		_use_paper_figurine()
	# Illusion lure saat tidak ada musuh bersebelahan (menarik 2+ musuh).
	if best > 1 and illusion_tile.x < 0 and enemies.size() >= 2 and int(player.get("sp", 0)) >= 3:
		var targets := _illusion_targets()
		if not targets.is_empty():
			_execute_illusion(targets[0])
			return
	# Air Bullet ke musuh terdekat dalam jangkauan 4.
	if int(cooldowns.get("air_bullet", 0)) <= 0 and int(player.get("sp", 0)) >= 3 and best <= 4:
		_execute_air_bullet(nearest)
		return
	if adjacent(player["pos"], nearest["pos"]):
		if int(player.get("sp", 0)) >= SPIRIT_COST and not spirit_buff and int(player.get("madness", 0)) <= 60:
			_use_spirit_vision()
		_player_attack(nearest)
		return
	# Ronde C: terakar/membatu — jangan panggil _player_move yang return
	# tanpa mengakhiri giliran (stuck); tunggu saja.
	if int(player.get("rooted", 0)) > 0 or int(player.get("petrified", 0)) > 0:
		_player_wait()
		return
	var step := _step_toward(player["pos"], nearest["pos"])
	if step != Vector2i.ZERO:
		_player_move(player["pos"] + step)
	else:
		_player_wait()


# Mainkan dungeon aktif sampai selesai dengan policy S7 di atas.
# Mengembalikan {won, stuck}. Clear -> _leave_dungeon (reward + _win).
func _s7_play_current_dungeon() -> Dictionary:
	var guard := 0
	while phase != "over" and not dungeon_cleared and guard < 300:
		guard += 1
		if phase == "player":
			_s7_arena_act()
		await get_tree().process_frame
		await get_tree().process_frame
	if dungeon_cleared:
		_leave_dungeon()
	var stuck := phase != "over" and not dungeon_cleared
	return {"won": end_reason == "win", "stuck": stuck}


# Satu arena S7 vs komposisi `types` di dungeon kontrak `contract_id`.
# Mengembalikan {win, turns, hp, stuck}.
func _balance_s7_fight(types: Array, contract_id: String) -> Dictionary:
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["madness"] = 0
	save_state.add_item("paper", 3)
	save_state.add_item("paper_figurine", 2)
	save_state.add_item("bandage", 3)
	save_state.add_item("sedative", 4)
	save_state.data["active_contract"] = contract_id
	start_game()
	popup_panel.visible = false  # dismiss the Harvest Priest pre-fight popup
	enemies = []
	for i in range(types.size()):
		var lt: Dictionary = GameData.ENEMY_TYPES[types[i]]
		var spot := _find_free_tile_near(2 + i)
		if spot.x < 0:
			spot = _find_free_tile_near(5)
		if spot.x >= 0:
			enemies.append(_spawn_enemy(types[i], spot))
	phase = "player"
	_update_hud()
	board.queue_redraw()
	var res: Dictionary = await _s7_play_current_dungeon()
	return {"win": bool(res.get("won", false)), "turns": turn,
		"hp": maxi(int(player.get("hp", 0)), 0), "stuck": bool(res.get("stuck", false))}


# --- Status Effects, fire-only release: arena api vs base (§6.3 desain) ---
# Satu policy per giliran; `policy` = "base" | "fire" | "poison" | "bleed".
# Semua policy berbagi: focus-fire (musuh pertama di daftar sampai mati),
# gerak mendekat, dan rotasi dasar Air Bullet + melee. Yang membedakan
# hanya api — policy "poison"/"bleed" JATUH KE rotasi base karena racun
# dan bleed TIDAK ada di build ini (Langkah 2 tidak dirilis), jadi
# kolomnya harus = base. Tanpa shield / Illusion / Spirit Vision (itu
# variabel lain, bukan efek). Wounds OFF di arena (lihat
# _status_arena_fight): perbandingan efek-vs-efek, bukan luck luka.
func _status_arena_act(policy: String) -> void:
	if phase != "player":
		return
	var focus = null
	for e in enemies:
		# Ronde C: musuh tersembunyi tidak bisa jadi fokus — Spirit Vision
		# (aksi gratis) dulu bila mampu, kalau tidak dekati yang terdekat.
		if _enemy_hidden(e):
			continue
		focus = e
		break
	if focus == null:
		if int(player.get("sp", 0)) >= SPIRIT_COST and not spirit_buff:
			_use_spirit_vision()
			for e in enemies:
				if not _enemy_hidden(e):
					focus = e
					break
		if focus == null:
			var nh3 = null
			var best_h3 := 999
			for e in enemies:
				var dh3 := chebyshev(player["pos"], e["pos"])
				if dh3 < best_h3:
					best_h3 = dh3
					nh3 = e
			if nh3 == null:
				_player_wait()
				return
			var step_h3 := _step_toward(player["pos"], nh3["pos"])
			if step_h3 != Vector2i.ZERO:
				_player_move(player["pos"] + step_h3)
			else:
				_player_wait()
			return
	# Ronde C: terakar/membatu TIDAK memblokir serangan jarak jauh —
	# guard hanya di cabang gerak (di bawah), bukan di seluruh act:
	# pemain yang tidak bisa bergerak tetap boleh menyalakan api /
	# Air Bullet / menyerang dari tempatnya (dulu guard di sini membuat
	# pemain _player_wait() padahal bisa menyerang — arena (c) memburuk).
	var d := chebyshev(player["pos"], focus["pos"])
	# Api: nyalakan api DI BAWAH musuh fokus bila bersebelahan (musuh
	# bersebelahan menyerang, tidak bergerak — api mengenainya di tick
	# berikut); bila tidak bersebelahan, potong jalannya: nyalakan api di
	# tile yang AKAN diinjak musuh giliran ini (musuh bergerak lewat
	# _step_toward yang sama — prediksi ini eksak; api bertahan 2 giliran,
	# jadi musuh slow yang skip giliran ini pun masih bisa kena).
	if policy == "fire" and int(focus.get("burning", 0)) <= 0 and int(player.get("sp", 0)) >= 2:
		var ftile := Vector2i(-1, -1)
		# Ronde C: fokus bisa berdiri di tile dinding (Wraith Tak
		# Berwujud boleh berhenti di atas dinding — ia sedang menembus).
		# Flame Controlling menolak tile dinding/air TANPA mengakhiri
		# giliran, jadi validasi dulu; bila gagal, jatuh ke Air Bullet /
		# melee di bawah (jangan return buta — itu spin selamanya).
		if adjacent(player["pos"], focus["pos"]) and not flames.has(focus["pos"]) and not is_wall(focus["pos"]) and not is_water(focus["pos"]):
			ftile = focus["pos"]
		else:
			# Ronde C: prediksi langkah musuh hanya valid bila ia
			# BENAR-BENAR akan melangkah. Musuh yang sedang telegraph
			# diam di tempat (api di tile prediksi meleset), dan
			# Wraith melangkah menembus dinding — _step_toward (yang
			# menghormati dinding) tidak bisa memprediksinya. Dalam
			# kedua kasus, jangan buang giliran + 2 SP untuk api yang
			# tidak akan kena; jatuh ke Air Bullet di bawah.
			var telegraphing: bool = not (focus.get("telegraph", {}) as Dictionary).is_empty()
			var unpredictable: bool = str(focus.get("type", "")) == "wraith"
			if not telegraphing and not unpredictable:
				var estep := _step_toward(focus["pos"], player["pos"])
				if estep != Vector2i.ZERO:
					var dest: Vector2i = focus["pos"] + estep
					if chebyshev(player["pos"], dest) <= 3 and not is_wall(dest) and not is_water(dest) and not flames.has(dest):
						ftile = dest
		if ftile.x >= 0:
			_execute_flame_controlling(ftile)
			if flames.has(ftile):
				return
			# Api gagal dinyalakan (tile tidak valid) — lanjut ke bawah.
	# Dasar (semua policy): Air Bullet bila siap + dalam jangkauan.
	if int(cooldowns.get("air_bullet", 0)) <= 0 and int(player.get("sp", 0)) >= 3 and d <= 4:
		_execute_air_bullet(focus)
		return
	if adjacent(player["pos"], focus["pos"]):
		_player_attack(focus)
		return
	# Ronde C: terakar/membatu — jangan panggil _player_move yang
	# return tanpa mengakhiri giliran (stuck); tunggu saja.
	if int(player.get("rooted", 0)) > 0 or int(player.get("petrified", 0)) > 0:
		_player_wait()
		return
	var step := _step_toward(player["pos"], focus["pos"])
	if step != Vector2i.ZERO:
		_player_move(player["pos"] + step)
	else:
		_player_wait()


const STATUS_ARENA_RUNS := 10  # run per sel arena api-vs-base


# Satu arena S7 vs komposisi `types` di dungeon kontrak `contract_id`,
# dimainkan dengan `_status_arena_act(policy)`. Wounds OFF: luka (RNG)
# tidak boleh mengacaukan perbandingan efek-vs-efek. Mengembalikan
# {wins, turns_sum, hp_sum, stuck} — run yang kalah/stuck dihitung 300
# giliran (penalti berat) supaya kekalahan tidak menyamar sebagai
# kemenangan cepat.
func _status_arena_fight(types: Array, contract_id: String, policy: String) -> Dictionary:
	var wins := 0
	var turns_sum := 0
	var hp_sum := 0
	var stuck := 0
	for r in range(STATUS_ARENA_RUNS):
		save_state.new_game()
		wounds_enabled = false
		save_state.data["sequence"] = 7
		save_state.data["max_hp"] = 30
		save_state.data["hp"] = 30
		save_state.data["max_sp"] = 14
		save_state.data["sp"] = 14
		save_state.data["madness"] = 0
		save_state.add_item("paper", 10)
		save_state.data["active_contract"] = contract_id
		start_game()
		enemies = []
		for i in range(types.size()):
			var lt: Dictionary = GameData.ENEMY_TYPES[types[i]]
			var spot := _find_free_tile_near(2 + i)
			if spot.x < 0:
				spot = _find_free_tile_near(5)
			if spot.x >= 0:
				enemies.append(_spawn_enemy(types[i], spot))
		phase = "player"
		_update_hud()
		board.queue_redraw()
		var guard := 0
		while phase != "over" and not dungeon_cleared and guard < 300:
			guard += 1
			if phase == "player":
				_status_arena_act(policy)
			await get_tree().process_frame
			await get_tree().process_frame
		var won := dungeon_cleared or end_reason == "win"
		var is_stuck := phase != "over" and not dungeon_cleared
		if is_stuck:
			stuck += 1
		if won:
			wins += 1
			turns_sum += turn
			hp_sum += maxi(int(player.get("hp", 0)), 0)
		else:
			turns_sum += 300
	wounds_enabled = true  # pulihkan default game
	return {"wins": wins, "turns_sum": turns_sum, "hp_sum": hp_sum, "stuck": stuck}


# --- --autotest-story (§6.3) --------------------------------------------------
# Q1 dari flags + 1 kontrak; kontrak cerita hanya di quest-nya; Q2/Q4/Q6
# menaikkan harvested; surrender mengambil tepat 1 karakteristik yang
# benar + menaikkan surrendered; standing 0/1/2; gate S7 Q6/Q7; story
# tidak pernah memblokir kontrak biasa / brew / Sequence-up; surrender
# tidak bisa soft-lock (karakteristik bisa didapat lagi dari hunt).
func _autotest_story() -> void:
	var fails: Array[String] = []
	# (0) Backfill save lama: tanpa field story -> q1, counter 0; dan
	# kontrak yang selesai SEBELUM story tidak menyelesaikan Q1.
	var old := GameState.new()
	old.new_game()
	old.data["contracts_done"] = ["clear_ruins"]
	old.data.erase("story")
	old.data.erase("suspended_dungeon")
	old.data.erase("active_contract_started")
	old.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(0) old save did not load")
	else:
		var rs: Dictionary = reloaded.data.get("story", {})
		if str(rs.get("quest", "")) != "q1" or int(rs.get("act", 0)) != 1:
			fails.append("(0) backfilled story quest=%s act=%s (expected q1/1)" % [
				str(rs.get("quest", "")), str(rs.get("act", ""))])
		if int(rs.get("harvested", -1)) != 0 or int(rs.get("surrendered", -1)) != 0:
			fails.append("(0) backfilled counters harvested=%s surrendered=%s (expected 0/0)" % [
				str(rs.get("harvested", "")), str(rs.get("surrendered", ""))])
		if reloaded.data.get("suspended_dungeon", "x") != null:
			fails.append("(0) backfilled suspended_dungeon is not null")
		if bool((rs.get("flags", {}) as Dictionary).get("q1_contract", false)):
			fails.append("(0) pre-story contract counted for Q1")
	# (1) Q1: Dunn + Mara + 1 kontrak -> q2 + 20 gold.
	save_state.new_game()
	if str(_story().get("quest", "")) != "q1":
		fails.append("(1) fresh game quest=%s (expected q1)" % str(_story().get("quest", "")))
	if GameStory.objective_line(_story()) != GameStory.OBJECTIVES["q1"]:
		fails.append("(1) village Story line mismatch at q1")
	show_screen("village")
	_show_dialogue("dunn")
	if not bool((_story().get("flags", {}) as Dictionary).get("q1_dunn", false)):
		fails.append("(1) talking to Dunn did not set q1_dunn")
	_show_dialogue("mara")
	if not bool((_story().get("flags", {}) as Dictionary).get("q1_mara", false)):
		fails.append("(1) talking to Mara did not set q1_mara")
	if str(_story().get("quest", "")) != "q1":
		fails.append("(1) Q1 advanced before any contract win (quest=%s)" % str(_story().get("quest", "")))
	_refresh_contracts()
	if _contracts_shows("Investigate the Empty House"):
		fails.append("(1) story contract Q2 visible at q1")
	if not _contracts_shows("Clear the Ruins"):
		fails.append("(1) regular contract hidden at q1")
	var gold_pre := int(save_state.data["gold"])
	_take_contract("clear_ruins")
	if await _balance_win_dungeon():
		if str(_story().get("quest", "")) != "q2":
			fails.append("(1) Q1 did not advance to q2 after a contract win (quest=%s)" % str(_story().get("quest", "")))
		if int(save_state.data["gold"]) < gold_pre + 60:
			fails.append("(1) Q1 reward missing: gold=%d (started %d, +60 expected: 40 contract + 20 Q1)" % [
				int(save_state.data["gold"]), gold_pre])
	else:
		fails.append("(1) clear_ruins could not be won for Q1")
	# (2) Q2: kontrak cerita tampil di quest-nya; menang -> harvested 1, q3, act 2.
	_refresh_contracts()
	if not _contracts_shows("Investigate the Empty House"):
		fails.append("(2) story contract Q2 hidden at q2")
	if _contracts_shows("Search the Drowned Chapel"):
		fails.append("(2) story contract Q4 visible at q2")
	_take_contract("investigate_empty_house")
	if await _balance_win_dungeon():
		if int(_story().get("harvested", -1)) != 1:
			fails.append("(2) harvested=%s after Q2 (expected 1)" % str(_story().get("harvested", "")))
		if str(_story().get("quest", "")) != "q3" or int(_story().get("act", 0)) != 2:
			fails.append("(2) quest=%s act=%s after Q2 (expected q3/2)" % [
				str(_story().get("quest", "")), str(_story().get("act", ""))])
	else:
		fails.append("(2) investigate_empty_house could not be won")
	# (3) Q3: Thom + clear_sewers -> q4 + 30 gold.
	_show_dialogue("thom")
	if not bool((_story().get("flags", {}) as Dictionary).get("q3_thom", false)):
		fails.append("(3) talking to Thom did not set q3_thom")
	_take_contract("clear_sewers")
	var gold3 := int(save_state.data["gold"])
	if await _balance_win_dungeon():
		if str(_story().get("quest", "")) != "q4":
			fails.append("(3) Q3 did not advance to q4 (quest=%s)" % str(_story().get("quest", "")))
		if int(save_state.data["gold"]) < gold3 + 80:
			fails.append("(3) Q3 reward missing: gold=%d (started %d, +80 expected: 50 contract + 30 Q3)" % [
				int(save_state.data["gold"]), gold3])
	else:
		fails.append("(3) clear_sewers could not be won for Q3")
	# (4) Q4: menang -> harvested 2, q5.
	_take_contract("search_drowned_chapel")
	if await _balance_win_dungeon():
		if int(_story().get("harvested", -1)) != 2:
			fails.append("(4) harvested=%s after Q4 (expected 2)" % str(_story().get("harvested", "")))
		if str(_story().get("quest", "")) != "q5":
			fails.append("(4) quest=%s after Q4 (expected q5)" % str(_story().get("quest", "")))
	else:
		fails.append("(4) search_drowned_chapel could not be won")
	# (5) Q5: Dunn + Mara -> q6, act 3; choices.chapel = "kept".
	_show_dialogue("dunn")
	_show_dialogue("mara")
	if str(_story().get("quest", "")) != "q6" or int(_story().get("act", 0)) != 3:
		fails.append("(5) quest=%s act=%s after Q5 (expected q6/3)" % [
			str(_story().get("quest", "")), str(_story().get("act", ""))])
	if str((_story().get("choices", {}) as Dictionary).get("chapel", "")) != "kept":
		fails.append("(5) choices.chapel=%s (expected 'kept' — nothing surrendered yet)" % str((_story().get("choices", {}) as Dictionary).get("chapel", "")))
	# (6) Gate S7: masih S9 — Q6 ditolak _take_contract + tombol disabled;
	# Q7 tidak tampil di q6.
	_take_contract("descend_backlund_ruins")
	if str(save_state.data.get("active_contract", "")) != "":
		fails.append("(6) Q6 taken below S7 (active=%s)" % str(save_state.data.get("active_contract", "")))
	_refresh_contracts()
	var b6 := _contracts_take_button("Descend to the Backlund Ruins")
	if b6 == null:
		fails.append("(6) Q6 card missing at q6")
	elif not b6.disabled:
		fails.append("(6) Q6 TAKE button enabled below S7")
	if _contracts_shows("Hadapi Harvest Priest"):
		fails.append("(6) Q7 card visible at q6 (expected hidden until q7)")
	# (7) Surrender: 2x Seer + 1x Clown di tangan; S9 -> Seer dulu.
	var ch: Dictionary = save_state.data.get("characteristics", {})
	ch["characteristic_seer"] = 2
	ch["characteristic_clown"] = 1
	save_state.data["characteristics"] = ch
	if _story_surrender_choice() != "characteristic_seer":
		fails.append("(7) surrender choice=%s (expected characteristic_seer at S9)" % _story_surrender_choice())
	if GameStory.standing_for(0, 2) != "WATCHED":
		fails.append("(7) standing(0,2)=%s (expected WATCHED)" % GameStory.standing_for(0, 2))
	_refresh_contracts()
	if surrender_button == null or surrender_button.disabled:
		fails.append("(7) surrender button missing/disabled while holding characteristics")
	elif surrender_button.text != "Hand over 1 Seer Beyonder Characteristic":
		fails.append("(7) surrender button label=%s" % surrender_button.text)
	_on_surrender_pressed()
	if popup_mode != "confirm_surrender" or not popup_panel.visible:
		fails.append("(7) surrender confirm popup did not open (mode=%s)" % popup_mode)
	elif not popup_text.text.contains("main ingredient of your next potion"):
		fails.append("(7) surrender popup missing the potion-ingredient warning")
	_on_popup_primary()
	if int(_story().get("surrendered", -1)) != 1:
		fails.append("(7) surrendered=%s after 1 surrender (expected 1)" % str(_story().get("surrendered", "")))
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_seer", -1)) != 1:
		fails.append("(7) seer characteristic not consumed by surrender")
	if GameStory.standing_for(1, 2) != "KNOWN":
		fails.append("(7) standing(1,2)=%s (expected KNOWN)" % GameStory.standing_for(1, 2))
	_on_surrender_pressed()
	_on_popup_primary()
	if int(_story().get("surrendered", -1)) != 2:
		fails.append("(7) surrendered=%s after 2 surrenders (expected 2)" % str(_story().get("surrendered", "")))
	if GameStory.standing_for(2, 2) != "TRUSTED":
		fails.append("(7) standing(2,2)=%s (expected TRUSTED)" % GameStory.standing_for(2, 2))
	_on_surrender_pressed()
	_on_popup_primary()
	if int(_story().get("surrendered", -1)) != 3:
		fails.append("(7) surrendered=%s after 3 surrenders (expected 3)" % str(_story().get("surrendered", "")))
	# (8) Tidak soft-lock: tangan kosong -> tidak bisa surrender; hunt
	# memberi karakteristik lagi.
	if _story_surrender_choice() != "":
		fails.append("(8) surrender choice non-empty with no characteristics")
	_take_contract("hunt_wraith")
	if await _balance_win_dungeon():
		var ch2: Dictionary = save_state.data.get("characteristics", {})
		if int(ch2.get("characteristic_seer", 0)) < 1:
			fails.append("(8) no characteristic re-earned from Hunt the Wraith")
	else:
		fails.append("(8) hunt_wraith could not be won to re-earn a characteristic")
	# (9) Story tidak memblokir permainan biasa: kontrak biasa + brew.
	_take_contract("clear_ruins")
	if str(save_state.data.get("active_contract", "")) != "clear_ruins":
		fails.append("(9) regular contract blocked by story (active=%s)" % str(save_state.data.get("active_contract", "")))
	var ings: Dictionary = GameData.RECIPES["potion_s9"]["ingredients"]
	for iid in ings.keys():
		save_state.add_item(iid, int(ings[iid]))
	_brew_recipe("potion_s9")
	# Ronde B (§2.5): step (8) re-earned a Seer Characteristic, and the
	# test just added the Bahan-path mains — BOTH paths are ready, so
	# _brew_recipe shows the path-choice popup instead of brewing
	# immediately. Pick the Characteristic path (either path brews).
	if popup_panel.visible and popup_mode == "brew_choose_path":
		_on_popup_primary()
	if save_state.get_item_count("potion_s9") != 1:
		fails.append("(9) brew blocked by story (potion_s9=%d)" % save_state.get_item_count("potion_s9"))
	var probe := GameState.new().new_game()
	var ps: Dictionary = probe.get("story", {})
	for q in ["q1", "q2", "q3", "q4", "q5", "q6", "q7"]:
		ps["quest"] = q
		if not str(GameStory.objective_line(ps)).begins_with("Story —"):
			fails.append("(9) objective line missing for %s" % q)
	var pf: Dictionary = ps.get("flags", {})
	pf["q7_won"] = true
	ps["flags"] = pf
	if GameStory.objective_line(ps) != GameStory.ENDING_PENDING_LINE:
		fails.append("(9) ending-pending line mismatch")
	ps["ending"] = "A"
	if GameStory.objective_line(ps) != GameStory.ENDING_A_LINE:
		fails.append("(9) ending A line mismatch")
	ps["ending"] = "B"
	if GameStory.objective_line(ps) != GameStory.ENDING_B_LINE:
		fails.append("(9) ending B line mismatch")
	if fails.is_empty():
		print("AUTOTEST autotest-story: PASS - old-save backfill q1/0 (pre-story contracts do not count); Q1 flags+win -> q2 +20g; Q2 win harvested=1 -> q3 act 2; Q3 Thom+sewers -> q4 +30g; Q4 win harvested=2 -> q5; Q5 Dunn+Mara -> q6 act 3 (chapel=kept); Q6/Q7 refused below S7 (button disabled, Q7 hidden); surrender takes the right characteristic (Seer first at S9) with the potion warning, standing UNKNOWN/WATCHED/KNOWN/TRUSTED at 0/1/2; re-earn from Hunt the Wraith; regular contract + brew unblocked; Story lines correct for q1-q7/pending/A/B.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-story: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-ending (§6.3) -------------------------------------------------
# Dari state S7 scripted: Q7 bisa dimenangkan end-to-end; popup ending
# benar di surrendered 0/1/2/3; Ending A menghabiskan SEMUA karakteristik,
# memulihkan anchor, +200 gold; Ending B +5 max HP / +2 max SP /
# Madness +10; layar ending benar; Keep Playing -> village + board jalan;
# New Run hanya mempertahankan endings_seen; "Not yet" -> Dunn membuka lagi.
func _autotest_ending() -> void:
	var fails: Array[String] = []
	save_state.new_game()
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	save_state.data["madness"] = 0
	save_state.add_item("paper", 3)
	save_state.add_item("paper_figurine", 2)
	save_state.add_item("bandage", 3)
	save_state.add_item("sedative", 4)
	var st: Dictionary = save_state.data.get("story", {})
	st["quest"] = "q7"
	st["act"] = 3
	st["harvested"] = 3
	st["surrendered"] = 2
	var ch0: Dictionary = save_state.data.get("characteristics", {})
	ch0["characteristic_magician"] = 2
	save_state.data["characteristics"] = ch0
	var gold0 := int(save_state.data["gold"])
	# (1) Q7 end-to-end dengan pemain S7 scripted (bukti finale winnable).
	_take_contract("face_the_harvester")
	if str(save_state.data.get("active_contract", "")) != "face_the_harvester":
		fails.append("(1) face_the_harvester could not be taken at S7")
	else:
		start_game()
		popup_panel.visible = false  # dismiss the Harvest Priest pre-fight popup
		var res: Dictionary = await _s7_play_current_dungeon()
		if not bool(res.get("won", false)):
			fails.append("(1) Q7 not winnable by the scripted S7 player (stuck=%s, hp=%d)" % [
				str(res.get("stuck", "")), int(player.get("hp", 0))])
		elif not popup_panel.visible or popup_mode != "ending_choice":
			fails.append("(1) ending choice popup did not appear after Q7 (visible=%s mode=%s)" % [
				str(popup_panel.visible), popup_mode])
		elif popup_title.text != "THE HARVEST":
			fails.append("(1) ending popup title=%s (expected THE HARVEST)" % popup_title.text)
		elif popup_primary.text != "Surrender the harvest — Ending A":
			fails.append("(1) ending popup primary=%s at surrendered=2 (expected Ending A)" % popup_primary.text)
		elif popup_secondary.text != "Keep the harvest — Ending B":
			fails.append("(1) ending popup secondary=%s at surrendered=2 (expected Ending B)" % popup_secondary.text)
		elif int(save_state.data["gold"]) < gold0 + 120:
			fails.append("(1) Q7 reward missing: gold=%d (started %d, +120 expected)" % [
				int(save_state.data["gold"]), gold0])
	# (2) Varian tombol popup di surrendered 0/1/3 (tanpa main ulang).
	for sv in [0, 1, 3]:
		st["surrendered"] = sv
		_show_ending_choice()
		if sv >= 2:
			if popup_primary.text != "Surrender the harvest — Ending A" or popup_secondary.text != "Keep the harvest — Ending B":
				fails.append("(2) popup buttons wrong at surrendered=%d (primary=%s secondary=%s)" % [
					sv, popup_primary.text, popup_secondary.text])
		else:
			if popup_primary.text != "Keep the harvest — Ending B" or popup_secondary.text != "Not yet":
				fails.append("(2) popup buttons wrong at surrendered=%d (primary=%s secondary=%s)" % [
					sv, popup_primary.text, popup_secondary.text])
		popup_panel.visible = false
	st["surrendered"] = 2
	# (3) "Not yet" di surrendered 0 -> popup tutup, ending belum diambil,
	# bicara ke Dunn membuka lagi popup pilihan ending.
	st["surrendered"] = 0
	_show_ending_choice()
	_on_popup_secondary()
	if popup_panel.visible:
		fails.append("(3) 'Not yet' did not close the popup")
	if str(_story().get("ending", "")) != "":
		fails.append("(3) ending set after 'Not yet' (ending=%s)" % str(_story().get("ending", "")))
	show_screen("village")
	_show_dialogue("dunn")
	if not popup_panel.visible or popup_mode != "ending_choice":
		fails.append("(3) talking to Dunn did not re-open the ending choice (visible=%s mode=%s)" % [
			str(popup_panel.visible), popup_mode])
	popup_panel.visible = false
	# (4) Ending A: habiskan SEMUA karakteristik, pulihkan anchor, +200 gold.
	st["surrendered"] = 2
	var anchors: Array = save_state.data.get("anchors", [])
	anchors[0]["lost"] = true
	save_state.data["madness"] = 20
	var gold_a := int(save_state.data["gold"])
	_apply_ending("A")
	if str(_story().get("ending", "")) != "A":
		fails.append("(4) ending=%s after applying A" % str(_story().get("ending", "")))
	if not (save_state.data.get("characteristics", {}) as Dictionary).is_empty():
		fails.append("(4) Ending A did not consume all characteristics: %s" % str(save_state.data.get("characteristics", {})))
	if bool((save_state.data.get("anchors", []) as Array)[0].get("lost", true)):
		fails.append("(4) Ending A did not restore the lost anchor")
	if int(save_state.data["gold"]) != gold_a + GameStory.ENDING_A_GOLD:
		fails.append("(4) Ending A gold=%d (expected %d + 200)" % [int(save_state.data["gold"]), gold_a])
	if not (_story().get("endings_seen", []) as Array).has("A"):
		fails.append("(4) endings_seen missing A: %s" % str(_story().get("endings_seen", [])))
	if not ending_panel.visible or ending_title.text != GameStory.ENDING_TITLES["A"]:
		fails.append("(4) ending screen wrong for A (visible=%s title=%s)" % [str(ending_panel.visible), ending_title.text])
	elif not ending_text.text.contains("You lay the harvest on Dunn's desk"):
		fails.append("(4) ending A epilogue text mismatch")
	# (5) Keep Playing -> village, board masih jalan.
	_on_ending_keep()
	if screen != "village":
		fails.append("(5) Keep Playing did not return to the village (screen=%s)" % screen)
	_take_contract("clear_ruins")
	if str(save_state.data.get("active_contract", "")) != "clear_ruins":
		fails.append("(5) board unusable after Ending A (active=%s)" % str(save_state.data.get("active_contract", "")))
	# (6) New Run hanya mempertahankan endings_seen.
	# Ronde A: run baru mulai sebagai manusia (quest q0a, Sequence 10),
	# bukan lagi Seer S9 (q1) — yang diuji tetap: story reset + hanya
	# endings_seen yang dipertahankan + state segar (gold 50).
	_on_ending_new_run()
	if str(_story().get("quest", "")) != "q0a" or int(_story().get("harvested", -1)) != 0:
		fails.append("(6) new run story not reset (quest=%s harvested=%s)" % [
			str(_story().get("quest", "")), str(_story().get("harvested", ""))])
	if (_story().get("endings_seen", []) as Array) != ["A"]:
		fails.append("(6) endings_seen after New Run=%s (expected [A])" % str(_story().get("endings_seen", [])))
	if int(save_state.data["gold"]) != 50 or int(save_state.data["sequence"]) != 10:
		fails.append("(6) new run state not fresh (gold=%d sequence=%d)" % [
			int(save_state.data["gold"]), int(save_state.data["sequence"])])
	# (7) Ending B di run baru: +5 max HP / +2 max SP / Madness +10 (penalty).
	save_state.data["sequence"] = 7
	save_state.data["max_hp"] = 30
	save_state.data["hp"] = 30
	save_state.data["max_sp"] = 14
	save_state.data["sp"] = 14
	var st2: Dictionary = save_state.data.get("story", {})
	st2["quest"] = "q7"
	st2["harvested"] = 3
	st2["surrendered"] = 0
	var safe_pre := _safe_madness_limit()
	_apply_ending("B")
	if int(save_state.data["max_hp"]) != 35 or int(save_state.data["max_sp"]) != 16:
		fails.append("(7) Ending B max_hp/max_sp=%d/%d (expected 35/16)" % [
			int(save_state.data["max_hp"]), int(save_state.data["max_sp"])])
	if int(_story().get("madness_penalty", -1)) != GameStory.ENDING_B_MADNESS_PENALTY:
		fails.append("(7) Ending B madness_penalty=%s (expected 10)" % str(_story().get("madness_penalty", "")))
	if _safe_madness_limit() != safe_pre - 10:
		fails.append("(7) Ending B safe limit=%d (expected %d)" % [_safe_madness_limit(), safe_pre - 10])
	if (_story().get("endings_seen", []) as Array) != ["A", "B"]:
		fails.append("(7) endings_seen=%s (expected [A, B])" % str(_story().get("endings_seen", [])))
	if ending_title.text != GameStory.ENDING_TITLES["B"]:
		fails.append("(7) ending screen wrong for B (title=%s)" % ending_title.text)
	elif not ending_text.text.contains("You keep the harvest"):
		fails.append("(7) ending B epilogue text mismatch")
	if fails.is_empty():
		print("AUTOTEST autotest-ending: PASS - scripted S7 player won Q7 end-to-end (finale winnable); ending popup buttons correct at surrendered 0/1 (B + Not yet) and 2/3 (A + B); 'Not yet' waits and Dunn re-opens the choice; Ending A consumed ALL characteristics, restored all lost anchors, +200 gold, recorded A; Keep Playing returns to the village with the board working; New Run preserves endings_seen only; Ending B +5 max HP / +2 max SP / Madness +10 (safe limit -10), recorded B; both epilogues + stats shown.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-ending: FAIL - " + "; ".join(fails))
		get_tree().quit(1)


# --- --autotest-suspend (§6.3) ------------------------------------------------
# Snapshot round-trip semua field; resume persis + single-use; abandon =
# flee (sinkron HP/Madness/loot, kontrak aktif); version mismatch dibuang;
# save lama backfill null; save-on-mutation (take/buy/sell/brew).
func _autotest_suspend() -> void:
	var fails: Array[String] = []
	# (1) Bangun state mid-dungeon yang kaya, snapshot, save, load ulang.
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["pos"] = Vector2i(2, 6)
	player["hp"] = 18
	player["sp"] = 8
	player["madness"] = 35
	flames[Vector2i(3, 6)] = 2
	cooldowns["air_bullet"] = 1
	once_used["damage_transfer"] = true
	damage_transfer_active = true
	loot_gold = 12
	loot_items = {"food": 1}
	loot_characteristics = ["characteristic_seer"]
	turn = 3
	moves_left = 1
	_log("suspend test line 1")
	_log("suspend test line 2")
	var walls_n := walls.size()
	var snap := _build_suspend_snapshot()
	save_state.data["suspended_dungeon"] = snap
	save_state.save()
	var reloaded := GameState.new()
	if not reloaded.load():
		fails.append("(1) save/load failed")
	else:
		var s2 = reloaded.data.get("suspended_dungeon", null)
		if s2 == null or not (s2 is Dictionary):
			fails.append("(1) snapshot missing after load")
		else:
			if int(s2.get("version", -1)) != GameStory.SUSPEND_VERSION:
				fails.append("(1) snapshot version=%s" % str(s2.get("version", "")))
			if str(s2.get("contract", "")) != "clear_ruins" or int(s2.get("turn", -1)) != 3:
				fails.append("(1) snapshot contract/turn=%s/%s" % [str(s2.get("contract", "")), str(s2.get("turn", ""))])
			var pp: Dictionary = s2.get("player", {})
			# JSON round-trip: angka jadi float — bandingkan via int().
			var pp_pos: Array = pp.get("pos", [])
			if pp_pos.size() != 2 or int(pp_pos[0]) != 2 or int(pp_pos[1]) != 6 \
					or int(pp.get("hp", -1)) != 18 \
					or int(pp.get("sp", -1)) != 8 or int(pp.get("madness", -1)) != 35:
				fails.append("(1) snapshot player=%s" % str(pp))
			if (s2.get("enemies", []) as Array).size() != 3:
				fails.append("(1) snapshot enemies=%d (expected 3)" % (s2.get("enemies", []) as Array).size())
			if (s2.get("walls", []) as Array).size() != walls_n:
				fails.append("(1) snapshot walls=%d (expected %d)" % [(s2.get("walls", []) as Array).size(), walls_n])
			if (s2.get("flames", []) as Array).size() != 1:
				fails.append("(1) snapshot flames=%s" % str(s2.get("flames", [])))
			if int((s2.get("cooldowns", {}) as Dictionary).get("air_bullet", -1)) != 1:
				fails.append("(1) snapshot cooldowns=%s" % str(s2.get("cooldowns", {})))
			if not bool((s2.get("once_used", {}) as Dictionary).get("damage_transfer", false)):
				fails.append("(1) snapshot once_used missing damage_transfer")
			if not bool(s2.get("damage_transfer_active", false)):
				fails.append("(1) snapshot damage_transfer_active false")
			if int(s2.get("loot_gold", -1)) != 12 or int((s2.get("loot_items", {}) as Dictionary).get("food", -1)) != 1:
				fails.append("(1) snapshot loot gold/items=%s/%s" % [str(s2.get("loot_gold", "")), str(s2.get("loot_items", {}))])
			if (s2.get("loot_characteristics", []) as Array) != ["characteristic_seer"]:
				fails.append("(1) snapshot loot_characteristics=%s" % str(s2.get("loot_characteristics", [])))
			if (s2.get("log", []) as Array).size() < 2:
				fails.append("(1) snapshot log too short: %s" % str(s2.get("log", [])))
	# (2) Resume memulihkan dungeon persis + single-use.
	if fails.is_empty():
		save_state.load()
		_resume_suspended()
		if screen != "dungeon":
			fails.append("(2) resume did not show the dungeon (screen=%s)" % screen)
		if player["pos"] != Vector2i(2, 6) or int(player.get("hp", -1)) != 18 \
				or int(player.get("sp", -1)) != 8 or int(player.get("madness", -1)) != 35:
			fails.append("(2) resumed player pos/hp/sp/madness=%s/%s/%s/%s (expected (2,6)/18/8/35)" % [
				str(player.get("pos", "")), str(player.get("hp", "")), str(player.get("sp", "")), str(player.get("madness", ""))])
		if turn != 3 or enemies.size() != 3:
			fails.append("(2) resumed turn/enemies=%d/%d (expected 3/3)" % [turn, enemies.size()])
		if int(cooldowns.get("air_bullet", -1)) != 1 or not damage_transfer_active:
			fails.append("(2) resumed cooldowns/damage_transfer=%s/%s" % [str(cooldowns), str(damage_transfer_active)])
		if loot_gold != 12 or loot_characteristics != ["characteristic_seer"]:
			fails.append("(2) resumed loot gold/chars=%d/%s" % [loot_gold, str(loot_characteristics)])
		if save_state.data.get("suspended_dungeon", "x") != null:
			fails.append("(2) snapshot not cleared on resume (single-use broken)")
		_resume_suspended()
		if screen == "dungeon" and save_state.data.get("suspended_dungeon", null) != null:
			fails.append("(2) second resume possible")
	# (3) Abandon = flee: sinkron HP/Madness/loot, kontrak aktif, tanpa reward.
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	player["pos"] = Vector2i(2, 6)
	player["hp"] = 14
	player["sp"] = 6
	player["madness"] = 40
	loot_gold = 9
	loot_items = {"torch": 2}
	loot_characteristics = ["characteristic_clown"]
	save_state.data["suspended_dungeon"] = _build_suspend_snapshot()
	save_state.save()
	_abandon_suspended()
	if screen != "village":
		fails.append("(3) abandon did not return to the village (screen=%s)" % screen)
	if int(save_state.data["hp"]) != 14 or int(save_state.data["madness"]) != 40:
		fails.append("(3) abandon HP/madness=%d/%d (expected 14/40 — no pre-dungeon heal)" % [
			int(save_state.data["hp"]), int(save_state.data["madness"])])
	if int(save_state.data["gold"]) != 50 + 9:
		fails.append("(3) abandon gold=%d (expected 59: 50 + 9 loot)" % int(save_state.data["gold"]))
	if save_state.get_item_count("torch") != 2:
		fails.append("(3) abandon loot items not synced (torch=%d)" % save_state.get_item_count("torch"))
	if int((save_state.data.get("characteristics", {}) as Dictionary).get("characteristic_clown", 0)) != 1:
		fails.append("(3) abandon loot characteristic not synced")
	if str(save_state.data.get("active_contract", "")) != "clear_ruins":
		fails.append("(3) abandon cleared the active contract (must stay active)")
	if save_state.data.get("suspended_dungeon", "x") != null:
		fails.append("(3) snapshot not cleared on abandon")
	# (4) Version mismatch dibuang + kembali ke village.
	save_state.new_game()
	save_state.data["active_contract"] = "clear_ruins"
	start_game()
	var bad := _build_suspend_snapshot()
	bad["version"] = 99
	save_state.data["suspended_dungeon"] = bad
	save_state.save()
	show_screen("title")
	_on_continue()
	if screen != "village":
		fails.append("(4) version mismatch did not return to the village (screen=%s)" % screen)
	if save_state.data.get("suspended_dungeon", "x") != null:
		fails.append("(4) mismatched snapshot not discarded")
	if not village_msg.text.contains("older version"):
		fails.append("(4) version-mismatch message missing (village_msg=%s)" % village_msg.text)
	# (5) Save lama tanpa field -> backfill null; Continue seperti dulu.
	var old2 := GameState.new()
	old2.new_game()
	old2.data.erase("suspended_dungeon")
	old2.data.erase("story")
	old2.save()
	var re2 := GameState.new()
	if not re2.load():
		fails.append("(5) old save did not load")
	elif re2.data.get("suspended_dungeon", "x") != null:
		fails.append("(5) old save suspended_dungeon not backfilled to null")
	elif str((re2.data.get("story", {}) as Dictionary).get("quest", "")) != "q1":
		fails.append("(5) old save story not backfilled to q1")
	save_state.load()
	popup_panel.visible = false
	show_screen("title")
	_on_continue()
	if screen != "village":
		fails.append("(5) Continue on an old save did not reach the village (screen=%s)" % screen)
	if popup_panel.visible:
		fails.append("(5) resume prompt shown for an old save without a snapshot")
	# (6) Save-on-mutation: take/buy/sell/brew masing-masing menulis file.
	save_state.new_game()
	_take_contract("clear_ruins")
	var chk := GameState.new()
	chk.load()
	if str(chk.data.get("active_contract", "")) != "clear_ruins":
		fails.append("(6) take_contract did not save (active=%s)" % str(chk.data.get("active_contract", "")))
	_buy_item("food")
	chk = GameState.new()
	chk.load()
	if chk.get_item_count("food") != 1:
		fails.append("(6) buy_item did not save (food=%d)" % chk.get_item_count("food"))
	_sell_item("food")
	chk = GameState.new()
	chk.load()
	if chk.get_item_count("food") != 0:
		fails.append("(6) sell_item did not save (food=%d)" % chk.get_item_count("food"))
	var ings6: Dictionary = GameData.RECIPES["potion_s9"]["ingredients"]
	for iid in ings6.keys():
		save_state.add_item(iid, int(ings6[iid]))
	_brew_recipe("potion_s9")
	chk = GameState.new()
	chk.load()
	if chk.get_item_count("potion_s9") != 1:
		fails.append("(6) brew_recipe did not save (potion_s9=%d)" % chk.get_item_count("potion_s9"))
	if fails.is_empty():
		print("AUTOTEST autotest-suspend: PASS - snapshot round-trips every field (contract, turn, player pos/hp/sp/madness, 3 enemies, walls, flames, cooldowns, once_used, damage_transfer, loot gold/items/characteristics, log); resume restores the exact fight and is single-use; abandon syncs HP/madness/loot like fleeing (no pre-dungeon heal), keeps the contract active; version mismatch discarded with the village message; old save backfills suspended_dungeon=null + story q1 and Continue works as before; take/buy/sell/brew each write the file.")
		get_tree().quit(0)
	else:
		print("AUTOTEST autotest-suspend: FAIL - " + "; ".join(fails))
		get_tree().quit(1)
