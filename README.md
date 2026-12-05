# KABUT ABU-ABU — Fase 1 SELESAI (Tahap 3: progresi + export)

Game turn-based di grid ala Stoneshard, tema **Lord of the Mysteries**.
**Mobile-first: portrait 720×1280, semua aksi lewat tombol / tap.**
Dibangun dari prototipe `~/workspace/game-dev/lotm-prototype/` (arsip —
jangan diubah) ke proyek baru ini.

> Seer Sequence 9 di desa Tingen: ambil kontrak → beli bekal → masuki
> dungeon → kembali → brew potion → cerna lewat acting → jalani ritual →
> minum potion dan naik Sequence (Clown S8, Magician S7). Madness
> menggerogoti setiap langkah — dan anchor yang hilang tak kembali.

![Tangkapan layar desa](screenshot-village.png)
![Tangkapan layar dungeon](screenshot.png)
![Tangkapan layar dungeon Magician + panel Ability](screenshot-abilities.png)
![Tangkapan layar brew — pencernaan 100%, ritual selesai, siap minum](screenshot-brew.png)

## Cara memainkan

### Web (paling mudah — buka di browser)
Buka file `../kabut-abu-abu-web/index.html` di browser (Chrome/Firefox).
Build web ini **single-threaded** (tanpa dukungan thread), jadi tidak butuh
header COOP/COEP khusus di server — cukup sajikan folder-nya lewat server
HTTP statis apa pun, atau buka langsung. Klik kanvas sekali untuk memberi
fokus, lalu main. Di HP: buka link yang sama dari browser HP.

### Linux
```bash
./kabut-abu-abu-linux/kabut-abu-abu.x86_64
```

### Dari editor Godot
Buka proyek ini (`kabut-abu-abu/project.godot`) di **Godot 4.7.2**
(binary terpasang di `~/workspace/tools/godot/`), lalu tekan F5.

## Kontrol (semua lewat tombol / tap; keyboard hanya bonus)

| Aksi | Cara |
|---|---|
| Bergerak (1 tile, 8 arah) | Tap tile kosong di sebelah pemain |
| Serang jarak dekat | Tap musuh yang bersebelahan |
| Spirit Vision | Tombol "Spirit Vision" (atau V) |
| Ability (sesuai Sequence) | Panel Ability di bawah papan — tap tombol, lalu tap target |
| Tunggu satu giliran | Tombol "Tunggu" (atau Spasi) |
| Kabur dari dungeon | Tombol "Kabur" (tanpa reward, kontrak tetap aktif; loot tetap milikmu) |
| Restart dungeon | Tombol "Restart" (atau R) |
| Divinasi (sebelum berangkat) | Tombol "Divinasi" di desa (1x per ekspedisi) — juga +20% pencernaan Seer |
| Minum potion / naik Sequence | Bengkel Brew → tombol "MINUM POTION ..." (syarat tampil di panel) |
| Semua menu desa | Tombol besar (min. tinggi 56 px) |

## Cara naik Sequence (alur progresi Fase 1)

1. **Brew potion Sequence berikutnya** di Bengkel Brew (S8: 1 Karakteristik
   Beyonder Clown + suplemen; S7: 1 Karakteristik Beyonder Magician +
   suplemen — resep S8/S7 masih sementara, TODO verifikasi kanon).
2. **Acting — pencernaan 0–100%** (prinsip Sequence-mu saat ini, tampil di
   desa + layar brew):
   - **Seer:** Divinasi sebelum ekspedisi +20% (maks 5x) atau selesaikan
     dungeon +10%.
   - **Clown:** akhiri giliran dengan HP <25% tanpa kabur +34%/giliran.
   - **Magician:** mulai pertarungan dengan persiapan (Flame Controlling /
     Ilusi / Paper Figurine) sebelum serangan pertama +34%/pertarungan.
3. **Ritual** — bunuh 1 Wraith dalam satu dungeon (S9→S8) atau 1 Beyonder
   Liar (S8→S7). Status ritual tampil di layar brew.
4. **Minum potion** di Bengkel Brew. Syarat: (a) punya potion, (b)
   pencernaan 100%, (c) ritual selesai. Kalau (b)/(c) belum terpenuhi,
   tombol tetap bisa ditekan tapi muncul panel konfirmasi peringatan:
   pencernaan <100% = 50% gagal; ritual belum = otomatis gagal. Gagal =
   potion hangus, Madness +30. Berhasil = Sequence naik, max HP +5 & HP
   penuh, max SP +2 & SP penuh, Madness +20, pencernaan reset 0, ability
   baru terbuka. Madness 100 saat minum = **KEHILANGAN KENDALI** — run
   berakhir, satu-satunya jalan "Mulai Run Baru".

## Sistem yang ada (Tahap 1 + Tahap 2 + Tahap 3)

- **Desa Tingen (hub)** — Papan Kontrak, Toko, Bengkel Brew, Penginapan
  (Tidur = pulihkan HP/SP + SAVE), Sefirah Castle, Divinasi (ramal
  ekspedisi 1x, sebelum berangkat), Berangkat: Dungeon.
- **Kontrak (5 tipe)** — Bersihkan Reruntuhan (2 Brigand + 1 Wraith),
  Buru Wraith (1 Wraith + 1 Beyonder Liar S9), Antar Barang ke Desa
  Sebelah (2 Brigand + 1 Lavos Squid), Buru Beyonder Clown (1 Beyonder
  Liar S8 + 1 Wraith), Buru Beyonder Magician (1 Beyonder Liar S7 +
  1 Wraith). Satu kontrak aktif; hadiah emas + bahan saat menang.
- **Toko** — beli/jual item dari `GameData.ITEMS` (harga jual ~½ harga beli).
- **Bengkel Brew** — 3 resep (Seer S9 kanon; Clown S8 & Magician S7
  sementara — TODO verifikasi kanon, lihat `scripts/data.gd`).
- **Sefirah Castle** — Istirahat 1 malam (Madness −30, HP/SP penuh,
  1×/kunjungan), Simpan, Kunjungi Anchor (Madness −15, 1 anchor/kunjungan).
- **Dungeon (Tahap 2)** — grid 12×8 portrait, generator: 1 tipe
  "reruntuhan" (3 template layout dinding, acak per ekspedisi) + 1 tipe
  "jalan_desa" (terbuka); spawn musuh acak di tile lantai terjangkau
  (BFS — jalur selalu ada); 2 tile obor (Flaming Jump). Pathfinding
  gerak musuh/pemain memakai BFS, jadi tidak ada yang terjebak di balik
  dinding.
- **Ability S9–S7 (Tahap 2)** — semua ability `GameData.ABILITIES`
  sebagai tombol di panel Ability (hanya yang sesuai Sequence pemain):
  Seer — Spirit Vision, Divinasi, Intuisi Bahaya (pasif); Clown —
  Paper Dagger, Intuisi Bahaya+ (pasif), Kontrol Tubuh (pasif);
  Magician — Air Bullet, Damage Transfer, Flaming Jump, Paper Figurine
  Substitute, Flame Controlling, Ilusi, Napas Air + Tulang Lunak (pasif
  tampil saja), Kertas Jadi Senjata (pasif). Serangan dasar belati
  (5 damage) tetap ada untuk semua Sequence.
- **Musuh baru (Tahap 2)** — Beyonder Liar S9 ("Y", ungu, HP 12, dmg 3,
  serakah seperti Brigand) dan Lavos Squid ("Q", biru-teal, HP 10, dmg 2,
  lambat seperti Wraith).
- **Musuh baru (Tahap 3)** — Beyonder Liar S8 ("C", oranye, HP 16, dmg 4)
  dan Beyonder Liar S7 ("M", biru, HP 20, dmg 5); keduanya menjatuhkan
  Karakteristik Beyonder Clown/Magician (bahan utama potion S8/S7).
- **Efek tier Madness (Tahap 2, §6)** — Gelisah (30–59): 1 musuh palsu
  (halusinasi "?") muncul, hilang saat diserang; Gangguan (60–89):
  Divinasi bisa salah (1 info palsu) + 10% aksi gerak/serang diganti
  aksi acak ("Bisikan mengacaukan langkahmu..."); Ambang (90–99):
  overlay kabut abu-abu tebal di papan + semua ability +5 Madness;
  100 = kalah (kehilangan kendali). Tier tampil di HUD Madness.
- **Loot (Tahap 2)** — Brigand: emas 5–10; Wraith: emas 10–15 + 50%
  Kristal Bintang; Beyonder Liar: 1 Karakteristik Beyonder Seer;
  Lavos Squid: 1 Darah Lavos Squid. Loot tampil di panel menang dan
  masuk ke state (juga saat kabur/kalah — loot yang terkumpul tetap
  milikmu).
- **Save/Load** — JSON di `user://kabut-abu-abu-save.json` (tombol LANJUTKAN
  di layar judul kalau ada save).
- **Acting + pencernaan 0–100% (Tahap 3)** — per Sequence saat ini, reset
  ke 0 tiap naik Sequence; lacak otomatis dari aksi nyata (lihat "Cara naik
  Sequence" di atas). Pencernaan % + prinsip tampil di HUD desa dan layar
  brew; tiap kenaikan tercatat di log.
- **Ritual sederhana (Tahap 3)** — S9→S8: bunuh 1 Wraith; S8→S7: bunuh
  1 Beyonder Liar; masing-masing dalam satu dungeon, sekali per kenaikan.
  Status tampil di layar brew.
- **Minum potion → naik Sequence (Tahap 3)** — lihat "Cara naik Sequence".
  Panel popup generik untuk konfirmasi peringatan, hasil naik/gagal, dan
  kehilangan kendali (run berakhir → "Mulai Run Baru").
- **Kehilangan Anchor (Tahap 3)** — tiap kalah karena HP 0 di dungeon, ada
  peluang 25% satu anchor acak yang tersisa hilang: Madness +10 langsung,
  batas aman Madness −10/anchor (tampil di HUD desa + Sefirah: "Batas aman:
  90"). Anchor yang hilang tidak bisa dikunjungi lagi di Sefirah. Kalau
  ketiga anchor hilang, ada peringatan khusus di log. Kalah tetap di
  Madness 100.

## Isi file

```
kabut-abu-abu/
├── project.godot          # Portrait 720x1280, GL Compatibility
├── main.tscn              # Scene utama (Main + Board)
├── export_presets.cfg     # Web (single-threaded) + Linux
├── screenshot.png         # Tangkapan layar dungeon (Tahap 2)
├── screenshot-village.png # Tangkapan layar desa Tingen (Tahap 3: pencernaan + batas aman + anchor)
├── screenshot-abilities.png # Tangkapan layar dungeon Magician S7 + panel Ability
├── screenshot-brew.png    # Tangkapan layar brew (Tahap 3: pencernaan 100%, ritual selesai, tombol MINUM)
└── scripts/
    ├── data.gd            # GameData: data statis (item, resep, kontrak,
    │                      #   ability, anchor, tier Madness, tipe musuh)
    ├── state.gd           # GameState: state pemain + save/load JSON
    ├── main.gd            # Mesin screen + combat dungeon
    └── board.gd           # Rendering papan portrait (grid, unit, kabut)
```

## Interface untuk Tahap 2 & 3 (baca ini dulu sebelum lanjut)

**`GameData` (class_name, const saja):**
- `ITEMS[id]` → `{name, desc, buy, sell}` — `buy = 0` = tidak dijual di toko.
- `RECIPES[id]` → `{name, sequence, result, ingredients, desc}`.
- `CONTRACTS[id]` → `{name, desc, reward_gold, reward_items, dungeon, enemies}`.
  `enemies` = daftar tipe dari `ENEMY_TYPES` (dipakai `start_game()`).
- `ABILITIES[id]` → `{name, sequence, cost_sp, range, cooldown, damage,
  effect, limit, passive}` — angka dari §4 RENCANA-PROGRESI-LOTM.md.
- `ANCHORS` → 3 anchor awal. `MADNESS_TIERS` → 5 tingkat (§6).
- `ENEMY_TYPES[id]` → `{name, hp, dmg, slow, drops, desc}`.

**`GameState` (class_name, RefCounted, tanpa node):**
- `st.new_game() -> Dictionary`, `st.save() -> bool`, `st.load() -> bool`,
  `GameState.save_exists() -> bool`.
- `st.add_gold(n) -> bool` (gagal kalau emas jadi negatif),
  `st.add_item(id, n)`, `st.has_item(id, n) -> bool`,
  `st.take_item(id, n) -> bool`, `st.get_item_count(id) -> int`.
- Field `st.data`: `hp, max_hp, sp, max_sp, madness, gold, sequence,
  pathway, digestion, inventory, anchors, characteristics,
  active_contract, sefirah_rest_used, sefirah_anchors_used,
  contracts_done, ritual_done, divination_count`.

**`main.gd` (Main, Node2D):**
- Screen: `var screen` (`title|village|dungeon|shop|brew|contracts|sefirah`),
  `show_screen(name)` — satu screen aktif; refresh per screen
  (`_refresh_village/_refresh_shop/_refresh_contracts/_refresh_brew/
  _refresh_sefirah`).
- Combat (interface board.gd): `TILE=56, GRID_W=12, GRID_H=8,
  BOARD_ORIGIN=(24,210)`; `walls/player/enemies/phase/hover_tile/
  spirit_buff`; `is_wall/enemy_at/adjacent/chebyshev`.
- `start_game()` — bangun combat dari `save_state.data` (kontrak aktif →
  komposisi musuh). `_sync_combat_to_state()` — tulis balik hp/sp/madness.
- Aksi yang dipakai Tahap 2/3: `_buy_item(id)`, `_sell_item(id)`,
  `_take_contract(id)`, `_brew_recipe(id)`, `_on_rest_sefirah()`,
  `_on_visit_anchor(id)`, `_use_spirit_vision()`.
- **Progresi Tahap 3:** `_add_digestion(amount, reason) -> int`,
  `_on_divination_used() -> int` (Seer), `_on_clown_turn_ended() -> int`
  (Clown, dipanggil `_end_player_turn`), `_mark_first_attack()` /
  `_on_magician_first_attack()` (Magician, `prep_done` diset
  `_execute_flame_controlling` / `_execute_illusion` /
  `_use_paper_figurine`), `_ritual_target_for(seq)` /
  `_ritual_done_for(seq)` (ritual ditandai `_kill_enemy`),
  `_drink_potion(force_result := "")` (`"success"`/`"fail"`/`""` —
  force hanya dipakai autotest), `_on_drink_button_pressed()`,
  `_show_popup(title, text, mode, primary, secondary := "")` +
  `_on_popup_primary()` / `_on_popup_secondary()` (mode:
  `confirm_drink|drink_success|drink_fail|lose_control`),
  `_lost_anchor_count()`, `_safe_madness_limit()`,
  `_anchor_status_text()`, `_acting_principle_text(seq)`.
  `player` membawa `max_hp`/`max_sp` (naik tiap Sequence — dipakai
  `_update_hud` dan `board.gd` untuk bar HP).
- **Cara Tahap 2 menambah ability baru:** tambah entri ke
  `GameData.ABILITIES`, lalu tambah tombol aksi di `_build_dungeon_hud()`
  + fungsi `_use_<ability>()` mengikuti pola `_use_spirit_vision()`
  (cek `phase == "player"`, cek SP, ubah state, `_update_hud()`,
  `board.queue_redraw()`, `_check_end()`). Ability bertarget
  (Paper Dagger, Air Bullet, Flaming Jump, Flame Controlling, Ilusi)
  memakai `targeting` + `_handle_targeting_click()` + validator
  (`_enemies_in_range()`, `_flaming_jump_targets()`,
  `_flame_tiles_in_range()`, `_illusion_targets()`).
- **Cara Tahap 2 menambah musuh baru:** tambah entri ke
  `GameData.ENEMY_TYPES`, tambah tipe ke `CONTRACTS[].enemies`, tambah
  perilaku di `_enemy_act()` (pola `wraith`: `slow` + `skip`), tambah
  gambar di `board.gd` `_draw_units()` (pola huruf + warna per tipe).
- **Cara Tahap 2 menghubungkan kontrak ke dungeon:** `CONTRACTS[id].dungeon`
  (tipe dungeon) + `CONTRACTS[id].enemies` (komposisi) dibaca
  `start_game()`; `_generate_dungeon(tipe)` memilih 1 dari 3 template
  "reruntuhan" (atau template terbuka "jalan_desa"), spawn musuh lewat
  `_pick_spawn_tiles()` (hanya tile lantai terjangkau, BFS), 2 obor
  lewat `_pick_torch_tiles()`.

- **Combat Tahap 2 (state di `main.gd`):** `torches` (2 tile obor),
  `targeting` (ability menunggu tap), `cooldowns` / `once_used`
  (per pertarungan), `damage_transfer_active` / `figurine_active`
  (perisai), `flames` (tile -> sisa giliran api), `illusion_tile` /
  `illusion_turns`, `moves_left` (2 dengan Kontrol Tubuh),
  `hallucination` (musuh palsu), `danger_tiles` (cincin merah),
  `loot_gold` / `loot_items` / `loot_characteristics` (+ `loot_applied`).
  `player["sequence"]` dibaca dari save saat `start_game()`.
  `GameState.data` + `divination_used` (1x per ekspedisi; reset saat
  ambil kontrak baru / kontrak selesai).

## Penyederhanaan Tahap 2 vs RENCANA-PROGRESI-LOTM.md (§4/§6)

- **Divinasi tanpa biaya SP di desa** — SP hanya ada di combat; ramalan
  gratis, 1x per ekspedisi. Isi ramalan: komposisi musuh + gambaran
  ruangan + 2 obor. Kalau Madness ≥60, 1 nama musuh diganti tipe lain.
- **Paper Dagger di Magician S7 tidak mengonsumsi kertas** (Kertas Jadi
  Senjata); di Clown S8 tetap butuh 1 kertas per lemparan. (Data
  `ABILITIES.paper_as_weapons.limit` masih menulis "Butuh kertas (item)"
  — maksudnya: kertas tetap item yang relevan di S8.)
- **Air Bullet: "letusan menarik musuh dekat" tidak diimplementasikan
  khusus** — semua musuh memang sudah bergerak mendekati pemain tiap
  giliran, jadi efeknya sudah tercakup perilaku dasar.
- **Flame Controlling: damage api mulai giliran berikutnya** — api
  3 damage/giliran × 2 giliran diterapkan di awal giliran pemain
  (untuk penghuni tile api saat itu), bukan langsung saat dibakar.
- **Damage Transfer / Paper Figurine hanya melawan serangan musuh**
  (bukan damage api) — sesuai "serangan" di §4.
- **Napas Air + Tulang Lunak tampil sebagai pasif terkunci** tanpa efek
  combat di Fase 1 (situasional: air/celah sempit belum ada di dungeon).
- **Bisikan (tier Gangguan) hanya mengganti aksi gerak/serang dasar**,
  bukan pemakaian ability.
- **Loot tetap milikmu walau kabur/kalah** — disinkronkan lewat
  `_sync_combat_to_state()` yang dipanggil di semua jalan keluar dungeon.
- **Pathfinding BFS** (`_step_toward`) menggantikan greedy Tahap 1 —
  perlu karena template dinding baru bisa menjebak gerakan greedy.

## Penyederhanaan Tahap 3 vs RENCANA-PROGRESI-LOTM.md (§2/§5/§6)

- **Acting Seer: dungeon selesai +10%.** Dokumen §4 hanya menyebut
  pencernaan naik "tiap ramalan dipakai untuk keputusan yang benar" —
  game menambahkan +10% tiap dungeon selesai sebagai Seer supaya progresi
  tidak macet kalau pemain sudah memakai jatah 5 Divinasi.
- **Acting Clown: +34%/giliran HP <25%.** Dokumen: "bertahan 3 giliran di
  bawah 25% HP tanpa lari" — game menghitung tiap giliran yang berakhir
  dalam kondisi itu (3 giliran ≈ 100%).
- **Acting Magician: +34%/pertarungan.** "Serangan pertama" = serangan
  melee / Paper Dagger / Air Bullet pertama di pertarungan itu; persiapan
  = Flame Controlling, Ilusi, atau Paper Figurine Substitute yang sudah
  dipakai sebelumnya di pertarungan yang sama.
- **Ritual v1 sederhana** (bunuh 1 musuh elite) — tanpa saksi/penonton
  seperti contoh di §5 ("di depan 5 penonton"); ritual berat baru di S5+.
- **Minum gagal: Madness +30, potion hangus** (§5). "Minum sebelum
  pencernaan 100% → 50% gagal" dipakai apa adanya; "gagal ritual →
  Madness +30" diterapkan sebagai otomatis-gagal kalau ritual belum
  selesai. **Karakteristik warisan** ("run baru dengan 1 karakteristik
  warisan", §5) BELUM diimplementasikan — run baru mulai dari nol.
- **Kehilangan Anchor: hanya saat kalah HP 0** (bukan saat kalah Madness),
  peluang 25%, 1 anchor acak. Batas aman Madness hanya tampil sebagai
  info + pemicu Madness +10 saat anchor hilang — efek tier Ambang TIDAK
  dimajukan (sesuai penyederhanaan di brief Tahap 3). Anchor hilang tidak
  bisa dikunjungi lagi di Sefirah.
- **Resep S8/S7 masih sementara** (TODO verifikasi kanon, lihat
  `scripts/data.gd`) — karakteristik Clown/Magician sebagai bahan utama.
- **Sumber Karakteristik Beyonder Clown/Magician (Tahap 3).** Awalnya
  tidak ada jalur permainan nyata untuk mendapatkannya (tidak dijual di
  toko, tidak di-drop musuh) — progresi S9→S8→S7 mustahil tanpa setup
  tes. Diperbaiki di Tahap 3: 2 musuh baru **Beyonder Liar S8 (Clown,
  HP 16, dmg 4)** dan **Beyonder Liar S7 (Magician, HP 20, dmg 5)** yang
  menjatuhkan Karakteristik Beyonder Clown/Magician, plus 2 kontrak baru
  **Buru Beyonder Clown** (hadiah 80 emas + suplemen S8) dan **Buru
  Beyonder Magician** (hadiah 100 emas + suplemen S7). Perilaku kedua
  musuh sama seperti Beyonder Liar S9 (bergerak tiap giliran).
  Karakteristik yang di-loot disimpan di `data["characteristics"]` dan
  **bisa dipakai langsung sebagai bahan brew** (`_brew_recipe` /
  `_refresh_brew` membaca karakteristik dari sana via
  `_ingredient_count()` — sebelumnya brew hanya membaca inventory,
  sehingga karakteristik loot tidak pernah bisa dipakai).

## Yang BELUM ada (di luar Fase 1)

- Suara/musik. Balance belum di-playtest manusia.
- Karakteristik warisan saat run baru setelah kehilangan kendali.
- Sistem luka (Fase 3), dunia/faksi lanjutan (Fase 2), dsb. — lihat §9/§10
  dokumen.

## Verifikasi

```bash
cd kabut-abu-abu
GODOT=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64
$GODOT --headless --check-only --path . --script scripts/main.gd
$GODOT --headless --check-only --path . --script scripts/board.gd
$GODOT --headless --check-only --path . --script scripts/data.gd
$GODOT --headless --check-only --path . --script scripts/state.gd
$GODOT --headless --path . -- --autotest
$GODOT --headless --path . -- --autotest-madness
$GODOT --headless --path . -- --autotest-lose
$GODOT --headless --path . -- --autotest-shop
$GODOT --headless --path . -- --autotest-brew
$GODOT --headless --path . -- --autotest-abilities
$GODOT --headless --path . -- --autotest-madness-tier
$GODOT --headless --path . -- --autotest-loot
$GODOT --headless --path . -- --autotest-progression
$GODOT --headless --path . -- --autotest-progression-fail
# Screenshot (butuh display): xvfb-run $GODOT --path . -- --screenshot
#                             xvfb-run $GODOT --path . -- --screenshot-village
#                             xvfb-run $GODOT --path . -- --screenshot-abilities
#                             xvfb-run $GODOT --path . -- --screenshot-brew
#                             xvfb-run $GODOT --path . -- --screenshot-shop
```

Peringatan `ERROR: Condition "status < 0" ... ERR_CANT_OPEN` saat jalan
di Xvfb/headless adalah peringatan audio (tidak ada perangkat audio)
dan tidak memengaruhi permainan.

## Catatan

- Proyek ini murni eksperimen/prototipe. Lord of the Mysteries adalah IP
  berlisensi — kalau suatu hari mau dikomersialkan, perlu lisensi.
- Spesifikasi resmi: `~/workspace/game-dev/lotm-progression-plan/RENCANA-PROGRESI-LOTM.md`.
- Godot 4.7.2 terpasang di `~/workspace/tools/godot/` beserta export
  templates (`~/.local/share/godot/export_templates/4.7.2.stable/`).
