# GameData — data STATIS Kabut Abu-Abu (Fase 1).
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
	"food": {"name": "Roti & Daging Kering", "desc": "Makanan untuk perjalanan. Bekal wajib sebelum dungeon.",
		"buy": 5, "sell": 2},
	"sedative": {"name": "Obat Penenang", "desc": "Menurunkan Madness 10 saat dipakai. (Pakai: Tahap 3)",
		"buy": 15, "sell": 7},
	"bandage": {"name": "Perban", "desc": "Membalut luka. (Sistem luka: Fase 3)",
		"buy": 8, "sell": 4},
	# --- Alat (toko) ---
	"paper": {"name": "Kertas", "desc": "Dibutuhkan Paper Dagger (Clown S8): 1 kertas per lemparan.",
		"buy": 3, "sell": 1},
	"paper_figurine": {"name": "Boneka Kertas", "desc": "Dibutuhkan Paper Figurine Substitute (Magician S7).",
		"buy": 12, "sell": 6},
	"torch": {"name": "Obor", "desc": "Sumber api — dibutuhkan Flaming Jump (Magician S7) di tile tujuan.",
		"buy": 6, "sell": 3},
	# --- Bahan potion Seer S9 (kanon, §2 dokumen) ---
	"lavos_blood": {"name": "Darah Lavos Squid", "desc": "Bahan utama potion Seer S9 (kanon: 10 ml).",
		"buy": 40, "sell": 20},
	"star_crystal": {"name": "Kristal Bintang", "desc": "Bahan utama potion Seer S9 (kanon: 50 g).",
		"buy": 35, "sell": 17},
	"purified_water": {"name": "Air Murni", "desc": "Suplemen potion (kanon Seer S9: 100 ml).",
		"buy": 4, "sell": 2},
	"night_vanilla": {"name": "Vanila Malam", "desc": "Suplemen potion Seer S9 (kanon: 13 tetes).",
		"buy": 10, "sell": 5},
	"gold_mint": {"name": "Daun Gold Mint", "desc": "Suplemen potion Seer S9 (kanon: 7 daun).",
		"buy": 8, "sell": 4},
	"poison_hemlock": {"name": "Hemlock Beracun", "desc": "Suplemen potion Seer S9 (kanon: 3 tetes).",
		"buy": 12, "sell": 6},
	"dragon_blood_grass": {"name": "Serbuk Dragon Blood Grass", "desc": "Suplemen potion (kanon Seer S9: 9 g).",
		"buy": 15, "sell": 7},
	# --- Bahan potion S8/S7 (TODO verifikasi kanon — lihat RECIPES) ---
	"moon_powder": {"name": "Serbuk Bulan", "desc": "Suplemen potion (resep S8 — TODO verifikasi kanon).",
		"buy": 14, "sell": 7},
	"silver_ink": {"name": "Tinta Perak", "desc": "Suplemen potion (resep S8 — TODO verifikasi kanon).",
		"buy": 10, "sell": 5},
	"phoenix_ash": {"name": "Abu Phoenix", "desc": "Suplemen potion (resep S7 — TODO verifikasi kanon).",
		"buy": 20, "sell": 10},
	# --- Karakteristik Beyonder (loot, §2 dokumen) ---
	# Satu karakteristik Sequence yang sama bisa menggantikan SEMUA bahan
	# utama potion — jalan pintas berburu Beyonder. (Pakai: Tahap 3.)
	"characteristic_seer": {"name": "Karakteristik Beyonder Seer", "desc": "Mengendap dari Beyonder Seer yang gugur. Pengganti bahan utama potion S9.",
		"buy": 0, "sell": 50},
	"characteristic_clown": {"name": "Karakteristik Beyonder Clown", "desc": "Mengendap dari Beyonder Clown yang gugur. Bahan utama potion S8.",
		"buy": 0, "sell": 80},
	"characteristic_magician": {"name": "Karakteristik Beyonder Magician", "desc": "Mengendap dari Beyonder Magician yang gugur. Bahan utama potion S7.",
		"buy": 0, "sell": 120},
	# --- Hasil brew (tidak dijual di toko) ---
	"potion_s9": {"name": "Potion Seer (S9)", "desc": "Potion Sequence 9 Jalur Seer. Minum untuk menjadi Seer.",
		"buy": 0, "sell": 0},
	"potion_s8": {"name": "Potion Clown (S8)", "desc": "Potion Sequence 8 Jalur Clown. Minum di Bengkel Brew untuk naik ke Clown (butuh pencernaan 100% + ritual selesai).",
		"buy": 0, "sell": 0},
	"potion_s7": {"name": "Potion Magician (S7)", "desc": "Potion Sequence 7 Jalur Magician. Minum di Bengkel Brew untuk naik ke Magician (butuh pencernaan 100% + ritual selesai).",
		"buy": 0, "sell": 0},
}


# --- Resep potion ----------------------------------------------------------
# ingredients: {item_id: jumlah}. 1 unit = 1 takaran resep di game
# (jumlah kanon sebenarnya ditulis di deskripsi tiap bahan / di bawah).
const RECIPES := {
	"potion_s9": {
		"name": "Potion Seer — Sequence 9",
		"sequence": 9,
		"result": "potion_s9",
		"desc": "Resep KANON (§2 dokumen): utama 10 ml darah Lavos Squid + 50 g Star Crystal; suplemen 100 ml Purified Water, 13 tetes Night Vanilla, 7 daun Gold Mint, 3 tetes Poison Hemlock, 9 g Dragon Blood Grass Powder.",
		"ingredients": {
			"lavos_blood": 1, "star_crystal": 1, "purified_water": 1,
			"night_vanilla": 1, "gold_mint": 1, "poison_hemlock": 1,
			"dragon_blood_grass": 1,
		},
	},
	"potion_s8": {
		"name": "Potion Clown — Sequence 8",
		"sequence": 8,
		"result": "potion_s8",
		# TODO verifikasi kanon: dokumen §2/§4 TIDAK memberi resep Clown S8.
		# Bahan di bawah ini masuk akal untuk game (karakteristik Clown sebagai
		# bahan utama + suplemen penstabil), tapi WAJIB dicek ke wiki LOTM
		# (Fool Pathway/Advancement) sebelum dipakai sebagai kanon.
		"desc": "Resep SEMENTARA — TODO verifikasi kanon (dokumen tidak memberi resep S8). Bahan utama: 1 Karakteristik Beyonder Clown; suplemen: Air Murni, Serbuk Bulan, Tinta Perak.",
		"ingredients": {
			"characteristic_clown": 1, "purified_water": 1,
			"moon_powder": 1, "silver_ink": 1,
		},
	},
	"potion_s7": {
		"name": "Potion Magician — Sequence 7",
		"sequence": 7,
		"result": "potion_s7",
		# TODO verifikasi kanon: dokumen §2/§4 TIDAK memberi resep Magician S7.
		# Bahan di bawah ini masuk akal untuk game (karakteristik Magician
		# sebagai bahan utama + suplemen penstabil), tapi WAJIB dicek ke wiki
		# LOTM (Fool Pathway/Advancement) sebelum dipakai sebagai kanon.
		"desc": "Resep SEMENTARA — TODO verifikasi kanon (dokumen tidak memberi resep S7). Bahan utama: 1 Karakteristik Beyonder Magician; suplemen: Air Murni, Serbuk Dragon Blood Grass, Abu Phoenix.",
		"ingredients": {
			"characteristic_magician": 1, "purified_water": 1,
			"dragon_blood_grass": 1, "phoenix_ash": 1,
		},
	},
}


# --- Kontrak (5 tipe, §5 dokumen + 2 kontrak buru Tahap 3) ----------------
# dungeon: tipe dungeon yang dibuka kontrak ini (generator: Tahap 2).
# enemies: komposisi musuh dungeon (tipe dari ENEMY_TYPES; spawn: Tahap 2).
# Kontrak buru Tahap 3 (hunt_clown / hunt_magician) memberi hadiah suplemen
# resep S8/S7; bahan utamanya (karakteristik) didapat dari membunuh
# Beyonder liar itu sendiri — inilah jalur progresi S9->S8->S7.
const CONTRACTS := {
	"clear_ruins": {
		"name": "Bersihkan Reruntuhan",
		"desc": "Nighthawks: reruntuhan di bawah Backlund dipenuhi Brigand dan sesosok Wraith. Bersihkan semuanya.",
		"reward_gold": 40,
		"reward_items": {"lavos_blood": 1, "star_crystal": 1},
		"dungeon": "reruntuhan",
		"enemies": ["brigand", "brigand", "wraith"],
	},
	"hunt_wraith": {
		"name": "Buru Wraith",
		"desc": "Nighthawks: satu Wraith menghantui terowongan tua, dan seorang Beyonder liar S9 terlihat di sana. Segel Wraith itu — dan bawa pulang apa pun yang mengendap dari Beyonder liar itu.",
		"reward_gold": 60,
		"reward_items": {"characteristic_seer": 1},
		"dungeon": "reruntuhan",
		"enemies": ["wraith", "beyonder_liar"],
	},
	"deliver_goods": {
		"name": "Antar Barang ke Desa Sebelah",
		"desc": "Machinery Hivemind: antar paket peralatan ke desa sebelah. Jalanannya tidak aman — Brigand mengintai, dan seekor Lavos Squid menjaga jalur pulang.",
		"reward_gold": 30,
		"reward_items": {"paper": 2, "torch": 1},
		"dungeon": "jalan_desa",
		"enemies": ["brigand", "brigand", "lavos_squid"],
	},
	"hunt_clown": {
		"name": "Buru Beyonder Clown",
		"desc": "Nighthawks: seorang Beyonder liar Sequence 8 (Clown) bersembunyi di reruntuhan, dijaga sesosok Wraith. Buru dia — karakteristiknya bahan utama potion Clown S8.",
		"reward_gold": 80,
		"reward_items": {"moon_powder": 1, "silver_ink": 1},
		"dungeon": "reruntuhan",
		"enemies": ["beyonder_clown", "wraith"],
	},
	"hunt_magician": {
		"name": "Buru Beyonder Magician",
		"desc": "Nighthawks: seorang Beyonder liar Sequence 7 (Magician) menguasai reruntuhan bawah, dijaga sesosok Wraith. Buru dia — karakteristiknya bahan utama potion Magician S7. Hanya untuk yang sudah Clown.",
		"reward_gold": 100,
		"reward_items": {"dragon_blood_grass": 1, "phoenix_ash": 1},
		"dungeon": "reruntuhan",
		"enemies": ["beyonder_magician", "wraith"],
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
		"effect": "Tandai semua musuh + lihat HP mereka. Serangan berikutnya +3 damage.",
		"limit": "+10 Madness; aksi bebas (tidak menghabiskan giliran).",
	},
	"divination": {
		"name": "Divinasi", "sequence": 9, "cost_sp": 2, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Ramal sebelum ekspedisi: reveal isi 1 ruangan / hasil kontrak.",
		"limit": "1x per ekspedisi; di luar combat; bisa salah kalau Madness >= 60.",
	},
	"danger_intuition": {
		"name": "Intuisi Bahaya", "sequence": 9, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Musuh yang akan menyerang ditandai merah 1 giliran sebelumnya.",
		"limit": "Tidak bekerja pada musuh tersembunyi / anti-divinasi.",
	},
	# --- Sequence 8 — Clown ---
	"paper_dagger": {
		"name": "Paper Dagger", "sequence": 8, "cost_sp": 2, "range": 3,
		"cooldown": 0, "damage": 6, "passive": false,
		"effect": "Lempar belati kertas (kertas mengeras seperti baja).",
		"limit": "Butuh 1 kertas per lemparan (item).",
	},
	"danger_intuition_plus": {
		"name": "Intuisi Bahaya+", "sequence": 8, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Lihat 1 aksi musuh berikutnya.",
		"limit": "Hanya 1 musuh terdekat.",
	},
	"body_control": {
		"name": "Kontrol Tubuh", "sequence": 8, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "+1 tile gerakan/giliran, +25% hindaran.",
		"limit": "Tidak menambah HP/damage.",
	},
	# --- Sequence 7 — Magician (9 mantra kanon; 6 aktif, 2 pasif) ---
	"air_bullet": {
		"name": "Air Bullet", "sequence": 7, "cost_sp": 3, "range": 4,
		"cooldown": 2, "damage": 8, "passive": false,
		"effect": "Tembakan udara sekuat peluru revolver.",
		"limit": "Bunyi letusan menarik musuh dekat.",
	},
	"damage_transfer": {
		"name": "Damage Transfer", "sequence": 7, "cost_sp": 5, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Pindahkan luka fatal ke bagian tubuh lain — batalkan 1 serangan fatal (HP sisa 1).",
		"limit": "1x per pertarungan; aksi bebas.",
	},
	"flaming_jump": {
		"name": "Flaming Jump", "sequence": 7, "cost_sp": 4, "range": 5,
		"cooldown": 3, "damage": 0, "passive": false,
		"effect": "Teleport lewat api ke sumber api lain.",
		"limit": "Butuh api/obor di tile tujuan.",
	},
	"paper_figurine_substitute": {
		"name": "Paper Figurine Substitute", "sequence": 7, "cost_sp": 4, "range": 0,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Boneka kertas menggantikanmu saat diserang — boneka hancur setelah 1 serangan.",
		"limit": "1x per pertarungan; butuh 1 boneka kertas (item).",
	},
	"flame_controlling": {
		"name": "Flame Controlling", "sequence": 7, "cost_sp": 2, "range": 3,
		"cooldown": 0, "damage": 3, "passive": false,
		"effect": "Nyalakan/padamkan api di 1 tile. Api 3 damage/giliran x 2 giliran.",
		"limit": "Api kena musuh DAN kamu.",
	},
	"illusion": {
		"name": "Ilusi", "sequence": 7, "cost_sp": 3, "range": 1,
		"cooldown": 0, "damage": 0, "passive": false,
		"effect": "Buat ilusi dirimu di 1 tile. Musuh menyerang ilusi; hilang setelah 1 serangan.",
		"limit": "Durasi 2 giliran.",
	},
	"water_breath_soft_bones": {
		"name": "Napas Air + Tulang Lunak", "sequence": 7, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Bernapas di air; lewati celah sempit.",
		"limit": "Situasional.",
	},
	"paper_as_weapons": {
		"name": "Kertas Jadi Senjata", "sequence": 7, "cost_sp": 0, "range": 0,
		"cooldown": 0, "damage": 0, "passive": true,
		"effect": "Evolusi Paper Dagger — ubah kertas jadi berbagai senjata (tongkat, batu bata, dll.).",
		"limit": "Butuh kertas (item).",
	},
}


# --- Anchor (3 anchor awal, §6 dokumen) -------------------------------------
# Anchor = jangkar kemanusiaan, penurun Madness. Kalau satu anchor hilang,
# batas aman Madness turun permanen -10. (Kehilangan anchor: Tahap 3+.)
const ANCHORS := [
	{"id": "adik", "name": "Adik", "desc": "Adikmu di Tingen — alasan kau bertahan dan pulang."},
	{"id": "sahabat", "name": "Sahabat", "desc": "Sahabat masa kecil — satu-satunya yang tahu rahasiamu."},
	{"id": "rumah", "name": "Rumah Masa Kecil", "desc": "Rumah masa kecil di Tingen — tempat kau masih menjadi dirimu sendiri."},
]


# --- Tingkat Madness (5 tingkat, §6 dokumen) --------------------------------
# Efek di kolom "effect" adalah DESAIN — implementasi efeknya tugas Tahap 2.
const MADNESS_TIERS := [
	{"min": 0, "max": 29, "name": "Tenang", "effect": "Tanpa efek."},
	{"min": 30, "max": 59, "name": "Gelisah", "effect": "Halusinasi ringan: 1 musuh palsu muncul, hilang saat diserang."},
	{"min": 60, "max": 89, "name": "Gangguan", "effect": "Bisikan: Divinasi bisa salah, 10% aksi acak."},
	{"min": 90, "max": 99, "name": "Ambang", "effect": "Layar berkabut, semua ability +5 Madness."},
	{"min": 100, "max": 100, "name": "Kehilangan Kendali", "effect": "Kalah — karakter jadi monster, run berakhir."},
]


# --- Tipe musuh -------------------------------------------------------------
# brigand & wraith: sudah diimplementasi di prototipe (main.gd / board.gd).
# beyonder_liar & lavos_squid: diimplementasi Tahap 2 (main.gd / board.gd).
# beyonder_clown & beyonder_magician: diimplementasi Tahap 3 (sumber
# karakteristik potion S8/S7 — perilaku sama seperti beyonder_liar).
# drops: item yang dijatuhkan (lihat _grant_loot di main.gd — emas loot +
# peluang 50% Kristal Bintang Wraith ditangani di sana, bukan dari dict ini).
const ENEMY_TYPES := {
	"brigand": {
		"name": "Brigand", "hp": 8, "dmg": 2, "slow": false,
		"drops": {},
		"desc": "Manusia. Lemah, cepat — bergerak tiap giliran. Gugur -> emas 5-10.",
	},
	"wraith": {
		"name": "Wraith", "hp": 14, "dmg": 3, "slow": true,
		"drops": {"star_crystal": 1},
		"desc": "Roh. Kuat, lambat — bergerak tiap giliran musuh ke-2. Melihatnya +5 Madness. Gugur -> emas 10-15 + 50% Kristal Bintang.",
	},
	"beyonder_liar": {
		"name": "Beyonder Liar S9", "hp": 12, "dmg": 3, "slow": false,
		"drops": {"characteristic_seer": 1},
		"desc": "Beyonder liar Sequence 9. Serakah seperti Brigand — bergerak tiap giliran. Gugur -> jatuhkan 1 Karakteristik Beyonder Seer.",
	},
	# Tahap 3: Beyonder liar Sequence 8/7 — SUMBER Karakteristik Beyonder
	# Clown/Magician (bahan utama potion S8/S7). Tanpa mereka, potion S8/S7
	# tidak bisa di-brew di permainan nyata (bahan tidak dijual di toko).
	"beyonder_clown": {
		"name": "Beyonder Liar S8", "hp": 16, "dmg": 4, "slow": false,
		"drops": {"characteristic_clown": 1},
		"desc": "Beyonder liar Sequence 8 (Clown). Lebih kuat dari Beyonder S9 — bergerak tiap giliran. Gugur -> jatuhkan 1 Karakteristik Beyonder Clown.",
	},
	"beyonder_magician": {
		"name": "Beyonder Liar S7", "hp": 20, "dmg": 5, "slow": false,
		"drops": {"characteristic_magician": 1},
		"desc": "Beyonder liar Sequence 7 (Magician). Lawan terberat Fase 1 — bergerak tiap giliran. Gugur -> jatuhkan 1 Karakteristik Beyonder Magician.",
	},
	"lavos_squid": {
		"name": "Lavos Squid", "hp": 10, "dmg": 2, "slow": true,
		"drops": {"lavos_blood": 1},
		"desc": "Monster dungeon — sumber darah Lavos Squid (bahan utama potion Seer S9). Lambat seperti Wraith. Gugur -> 1 Darah Lavos Squid.",
	},
}
