# GRAY FOG — Phase 4 COMPLETE

A turn-based grid game in the style of Stoneshard, themed on **Lord of the Mysteries**.
**Mobile-first: landscape 1280×720, every action via buttons / taps.**
Base resolution is 1280×720 — best played in landscape; on a portrait
phone the game letterboxes (stretch aspect "keep"). On a phone, tap the
"⛶ Fullscreen" button (title screen, next to the mute toggle, and in the
top-right corner of the dungeon HUD) — the page blocks pinch-zoom, so
fullscreen is how the game fills the screen. Tap it again (or press ESC)
to leave fullscreen. Entering fullscreen also locks the screen to
landscape automatically (Chrome Android), so tilting the phone slightly
no longer flips it back to portrait; leaving fullscreen releases the
lock. (iOS Safari has no orientation-lock API, so there fullscreen
alone applies.)
Built from the prototype `~/workspace/game-dev/lotm-prototype/` (archive —
do not modify) into this new project.

> You start as an ordinary man in Tingen — not a Beyonder yet (Act 0):
> pick 1 of 3 permanent weapons, take human contracts, brew the Seer
> potion and drink it to become a Seer Sequence 9. Then: take a contract
> → buy supplies → enter the dungeon → return → brew a potion → digest
> it through acting → perform the ritual → drink the potion and advance
> Sequence (Clown S8, Magician S7). Madness gnaws at every step — and
> a lost anchor never comes back.
>
> Phase 4 adds the full story: someone is harvesting Beyonder
> characteristics in Tingen (7 quests, 3 acts). Hand the harvest to the
> church and become the Church's Hound — or keep it and pay with your
> sanity. Your expedition survives a closed tab: suspend-save resumes
> the exact fight.

![Title screen](screenshot-title.png)
![Village screenshot](screenshot-village.png)
![Dungeon screenshot](screenshot.png)
![Magician dungeon screenshot + Ability panel](screenshot-abilities.png)
![Brew screenshot — digestion 100%, ritual complete, ready to drink](screenshot-brew.png)

## How to play

### Web (easiest — open in a browser)
Play it live at **https://gareui.github.io/kabut-abu-abu/** (GitHub Pages;
the `docs/` folder is the web export). Or open the local file
`docs/index.html` in a browser (Chrome/Firefox). This web build is
**single-threaded** (no thread support), so it needs no special COOP/COEP
headers on the server — just serve the folder through any static HTTP
server, or open it directly. Click the canvas once to give it focus,
then play. On a phone: open the same link from the phone's browser.

### Linux
```bash
./kabut-abu-abu-linux/kabut-abu-abu.x86_64
```

### From the Godot editor
Open this project (`kabut-abu-abu/project.godot`) in **Godot 4.7.2**
(binary installed in `~/workspace/tools/godot/`), then press F5.

## Controls (all via buttons / taps; keyboard is a bonus only)

| Action | How |
|---|---|
| Move (1 tile, 8 directions) | Tap an empty tile next to the player — or tap your character to preview every reachable tile, then tap a highlighted tile |
| Movement preview (chess-like) | Tap your character: reachable tiles light up green with the step count (1, or up to 2 with Body Control at Clown S8+); tap a highlighted tile to move there (a 2-tile move spends both moves). Tap your character again — or any other tile — to close the preview. |
| Melee attack | Tap an adjacent enemy |
| Spirit Vision | "Spirit Vision" button (or V) |
| Ability (per Sequence) | Ability panel below the board — tap a button, then tap a target |
| Wait one turn | "Wait" button (or Space) |
| Flee the dungeon | "Flee" button (no reward, contract stays active; loot stays yours) |
| Leave the dungeon (after clearing it) | "Leave Dungeon" button — replaces "Flee" once all enemies have fallen. The dungeon does NOT end by itself, so you can keep moving around first (e.g. to check a "?" figure — at Madness 30–59 that "?" is a hallucination, not loot). Tapping it shows VICTORY and pays the contract reward + collected loot. Dying after clearing is still a DEFEAT. |
| Restart dungeon | "Restart" button (or R) |
| Divination (before departing) | "Divination" circle on the village board (1x per expedition) — also +20% Seer digestion |
| Walk the village board | Tap a building or a person — Raka walks there (1 tile = walk, >1 tile = dash with a gold trail); tap an empty tile to walk there; tap another object mid-walk to retarget (the first walk is cancelled, its action never fires) |
| Drink potion / advance Sequence | Brew Workshop → "DRINK POTION ..." button (requirements shown in the panel) |
| Mute / unmute sound | "♪ ON/OFF" toggle on the title screen and in the dungeon HUD |
| Fullscreen (phone) | "⛶ Fullscreen" button on the title screen (next to the mute toggle) and in the top-right corner of the dungeon HUD — tap again (or ESC) to leave |
| All village functions | Board objects on the Tingen board (min. 44 px tap targets); shop/brew/contracts screens keep large buttons |

## How to advance Sequence (Phase 1 progression flow)

1. **Brew the next Sequence's potion** in the Brew Workshop (S8: 1 Clown
   Beyonder Characteristic + supplements; S7: 1 Magician Beyonder
   Characteristic + supplements — the S8/S7 recipes are still
   PROVISIONAL, canon TBD; only the Seer S9 recipe is canon).
2. **Acting — digestion 0–100%** (your current Sequence's principle, shown
   in the village + on the brew screen):
   - **Seer:** Divination before an expedition +20% (max 5x) or complete
     a dungeon +10%.
   - **Clown:** end a turn with HP <25% without fleeing +34%/turn.
   - **Magician:** start a fight prepared (Flame Controlling /
     Illusion / Paper Figurine) before the first attack +34%/fight.
3. **Ritual** — kill 1 Wraith in a single dungeon (S9→S8) or 1 Rogue
   Clown in a single dungeon (S8→S7). Ritual status is shown on the brew screen.
4. **Drink the potion** in the Brew Workshop. Requirements: (a) you have
   the potion, (b) digestion 100%, (c) ritual complete. If (b)/(c) are
   not met, the button can still be pressed but a warning confirmation
   panel appears: digestion <100% = 50% chance of failure; ritual not
   done = automatic failure. Failure = potion lost, Madness +30.
   Success = Sequence up, max HP +5 & HP full, max SP +2 & SP full,
   Madness +20, digestion reset to 0, new ability unlocked. Madness 100
   while drinking = **LOSING CONTROL** — the run ends; in Phase 2 the
   next run starts with 1 inherited Beyonder characteristic (see
   "Phase 2 changes"). **Exception (Ronde A): the FIRST Seer S9 potion,
   drunk as a human, always succeeds** — humans have no acting, so 100%
   digestion is unreachable; the first drink sets HP/SP to exactly 20/10
   (not 16+5 / 0+2) and carries Fear over as Madness (same number).

## Ronde A — Human Start + Senjata (8 Dec 2026, tag `round-a`)

- **Character creation** — every new run starts at a creation screen:
  pick 1 of 3 permanent weapons. **Revolver** (6 dmg, range 4, mag 6,
  1 bullet/shot, 2 gold/bullet, reload = 1 turn, LOUD: a shot draws
  enemies within radius 3); **Hunting Knife** (4 dmg, range 1, silent,
  +1 move/turn); **Military Sword** (5 dmg, range 1, Parry 25% → −2
  damage from that melee hit). A weapon never breaks and never leaves
  you when you fall; swap it in the village, owned weapons are kept.
- **Human stats** — HP 16, SP 0, no abilities (move, attack, use item,
  reload). **Fear 0–100** is the same meter as Madness under another
  name (dark-blue bar, "FEAR" label); at 100 the human **panics** —
  forced flee from the dungeon (contract fails, back to the village,
  Fear reset to 50; NOT game over). Wounds apply to humans too.
- **Shop weapons** — Fine Revolver (7 dmg, 40 gold), Silver Knife
  (5 dmg, +2 vs Spirits — a GAME rule, not LOTM canon), Long Rifle
  (8 dmg, range 5, reload 2 turns, 120 gold), War Axe (6 dmg,
  −1 movement, 60 gold). Old weapons sell for half price. Bullets
  2 gold each.
- **Act 0** — story quest Q0a "Your First Weapon" (talk to the
  Blacksmith, +10 gold) and Q0b "Your First Potion" (brew + drink the
  Seer potion → Act 1). New contracts: **Clear the Rat Nest** (Rat ×2
  + Brigand, 20 gold + food — the human combat tutorial),
  **Hunt the Lavos Squid** (opens after 1 contract done, 25 gold +
  Lavos Squid Blood ×1), **Hunt the Wild Beyonder** (opens after 2
  contracts done, Rogue Seer + Rat, 50 gold + Seer Characteristic ×1).
  "Deliver Goods to the Next Village" stays doable by humans. Six old
  contracts are locked until S9 — "This contract needs Spirit Vision,
  only a Beyonder can see its enemy." (Hunt the Wraith, Hunt the Wounded
  Clown, Hunt the Dying Magician, Face the Harvest Priest, Clear the
  Ruins, Clear the Sewers.)
- **Brewing S9, two paths** — the old ingredients path stays (canon
  recipe); new characteristic path: 1 Seer Beyonder Characteristic +
  the same supplements (supplements are MANDATORY in both paths). A Seer
  Characteristic can also be bought in the shop for 150 gold
  (black market). S8/S7 recipes are UNCHANGED in this round.
- **Save v2 + migration** — old saves (v1, no `save_version`) migrate
  on load: `phase="beyonder"`, `human_done=true`, weapon **Old Dagger**
  (5 dmg, range 1, silent — exactly the old basic attack, so old-save
  combat numbers do not change), `fear` = Madness at the time;
  characteristics / inventory / gold / quests / endings / ritual /
  digestion are untouched.
- **Tester mode** — the Sequence switch gains "Human" (HP 16, SP 0,
  abilities locked); switching is still forbidden while a dungeon is
  suspended.
- **Verification:** check-only 0 error on all scripts; 36/36 autotest
  modes PASS (incl. new `--autotest-round-a` and
  `--autotest-save-migration`); screenshots Xvfb 1280×720 read directly
  (creation, human village, human dungeon: Fear bar, weapon slot,
  Reload button). The old `autotest-inheritance` / `autotest-ending`
  flows were updated for the human start (new runs begin at Sequence 10,
  quest q0a — the mechanics they prove are unchanged). Human-phase feel
  on a real phone is NOT verifiable headless — needs Klein's playtest.

## Ronde B — Brewing Rework + Sealed Artifact + Charms (8 Dec 2026, tag `round-b`)

- **Brewing, two paths (canon recipes)** — S8 and S7 now use the canon
  recipes from the design doc (§2.3), each with TWO main-ingredient
  paths (OR) + supplements MANDATORY in both paths: S8 = Hornacis Horn
  Crystal + Human-Faced Rose OR 1 Clown Characteristic; supplements
  Purified Water, Tornapple Juice, Black-Rimmed Sunflower Powder,
  Golden Cloak Grass Powder, Poison Hemlock. S7 = Mist Treant True Root
  + Dark Panther Bone Fluid OR 1 Magician Characteristic; supplements
  Purified Water, Mist Treant Juice, Droplet Gem Powder, Fantasy Grass
  Essential Oil. S9 is unchanged (Lavos Squid Blood + Star Crystal OR
  1 Seer Characteristic). Moon Powder / Silver Ink / Phoenix Ash are
  OUT of all recipes (the items still exist and can be sold; old saves
  holding them are unaffected). The brew card shows both paths side by
  side ("JALUR KARAKTERISTIK" / "JALUR BAHAN") with a tick per row and
  "SUPLEMEN — wajib di kedua jalur" below; one BREW POTION button, active
  when either path + supplements are ready; when BOTH paths are ready a
  small popup asks which path to brew; the missing-ingredient message
  names which path lacks what. Hunt the Wounded Clown now rewards
  Tornapple Juice + Black-Rimmed Sunflower Powder; Hunt the Dying
  Magician rewards Mist Treant Juice + Fantasy Grass Essential Oil.
  The 10 new ingredients are in the shop (Hornacis 45, Rose 40,
  Tornapple 10, Sunflower 12, Golden Cloak 12, Mist Treant Root 60,
  Panther Bone Fluid 60, Mist Treant Juice 15, Droplet Gem 14,
  Fantasy Grass 14 gold).
- **Forge "Segel Artifak" (Brew Workshop tab)** — seal 1 Beyonder
  Characteristic + 25 gold → 1 artifact (fixed mapping, never random);
  purify 10 gold → the artifact breaks back into its characteristic.
  Max 1 artifact worn; the rest sit in the Castle (inactive, no
  negative effects); swap only in the village. Artifacts cannot be
  sold, give no acting, do not raise Sequence, and vanish on a new run
  like other items. Humans MAY wear Grade 3 (negatives doubled);
  Grade 2 is LOCKED for humans ("Kekuatan ini akan menghancurkan orang
  biasa."). Each artifact gets a random canon-format registration
  number at sealing — G3 `3-XXXX` (0001–1999), G2 `2-XXX` (001–999),
  known canon numbers excluded (G3: 0217, 0611, 0625, 0782, 1328; G2:
  037, 105, 111, 125, 166), never reused within a run (kept in the
  save). The number is identity only — it never changes power.
  The 5 artifacts: **Mata Kristal** (Seer, G3: Spirit Sight passive
  radius 4 + see HP; negative Spirit Lure — Wraiths target you first,
  +2 Madness/expedition, +4 Fear for humans; full Wraith invisibility
  interaction arrives in Ronde C); **Belati Kertas Abadi** (Clown, G3:
  Paper Dagger 6 dmg, range 3, 2 SP, needs no paper item + +1 move/turn;
  negative 10% random action at battle start, +2 Madness/expedition);
  **Topeng Pembohong** (Magician, G2: Flame Controlling + Danger
  Intuition; negative +5 Madness/battle, acting digestion −25% while
  worn); **Revolver Maut** (Magician, G2: first attack each battle +4
  dmg and pierces armor — replaces the normal revolver in the weapon
  slot, still needs bullets; negative Random Phobia — 25% after a
  battle it was used in: Fobia Api / Fobia Gelap / Fobia Darah for the
  next expedition); **Benih Panen** (Harvest Priest Characteristic, G2:
  Thorn Snare 1×/battle — 3 dmg + root 1 turn at range 3; negative
  Wild Growth — 15% no movement on the first turn). Sealing a Magician
  Characteristic asks Topeng vs Revolver in a popup (1 characteristic
  = 1 artifact). The Harvest Priest boss that drops its characteristic
  arrives in Ronde D — in this round the artifact + sealing path exist
  and are tested with a granted characteristic.
- **Charms (Altar, village board next to the Brew Workshop)** — 6
  charms v1, crafted from 1 ingredient + gold, a FREE action in the
  dungeon, single-use (burns after use), expires 3 expeditions after
  crafting (inventory shows "N ekspedisi tersisa"): **Slumber Charm**
  (Evernight, Night Vanilla + 10g: target within 4 sleeps 2 turns,
  wakes on damage; boss 1 turn); **Requiem Charm** (Evernight, Dragon
  Blood Grass + 12g: all Wraiths radius 3 passive 3 turns + player
  Madness −5; vs non-Spirits only the Madness −5 applies); **Flaring
  Sun Charm** (Sun, Star Crystal + 15g: 1 enemy within 4 takes 8 dmg +
  burning 2 turns); **Shriek Charm** (Chained, Tornapple Juice + 10g:
  all enemies radius 2 take 3 dmg, pierces Stone armor); **Language of
  Foulness** (Hanged Man, Poison Hemlock + 10g: target within 3 loses
  its next turn; boss only −1 dmg next turn); **Teleportation Charm**
  (Door, Droplet Gem Powder + 12g: move to any visible empty tile
  within 4, no opportunity attack). Charms are usable by humans, are
  not sold in the shop, cannot be resold, use no ARTIFAK slot, and
  give no acting. Each use logs its mantra (flavor §3.6.2). Wave 2
  (Dream, Language Comprehension, Aquatic Affinity) is NOT in v1.
- **HUD + save** — the dungeon HUD has an ARTIFAK slot under the
  weapon slot (icon + "◆ name — reg (Grade N)"); the village shows the
  worn artifact + active Phobias; the bottom bar keeps its 160 px
  height (margins 12 → 8 px, artifact icon 16 px) so it stays inside
  the 1280×720 viewport. New save fields (`artifacts`,
  `artifact_equipped`, `used_registrations`, `charms`, `expeditions`,
  `phobias`, `weapon_before_maut`) backfill automatically — old v1/v2
  saves still load unharmed. Fobia Gelap is −1 move/turn until Ronde C
  adds dark tiles; Revolver Maut's armor-pierce is vacuous until Ronde C
  adds enemy armor reduction.
- **Verification:** check-only 0 error on all scripts; 37/37 autotest
  modes PASS (incl. new `--autotest-round-b` and new screenshot modes
  `screenshot-forge`, `screenshot-altar`, `screenshot-artifact-hud`);
  screenshots Xvfb 1280×720 read directly (two-column brew card,
  Forge with registrations, artifact HUD slot, Altar + charm recipes).
  The sweep caught 2 real regressions from this round, both fixed:
  the brew-path popup left `autotest-story` step (9) unbrewed when
  both paths were ready (the test now picks a path through the popup),
  and the ARTIFAK row pushed the dungeon bottom bar 2 px past the
  viewport (margins/icon shrunk). `autotest-manual-leave` and
  `autotest-ending` failed once each in the sweep on an unlucky random
  seed and pass 3/3 on re-run — flaky scripted combat, not a
  regression (both pass on base `fa08d93` and on this round). Artifact
  / charm feel on a real phone is NOT verifiable headless — needs
  Klein's playtest.

## Ronde UI — Dungeon + Village UI gaya Stoneshard (8 Dec 2026, tag `round-ui`)
- **Dungeon HUD fullscreen (1280x720, tanpa potongan):** papan 12x8 tile 64 px
  di (16,44); kolom kanan x 800..1264 (info kontrak, FOES, PASSIVES 3 baris,
  CHARMS, artifact, wounds, items, hint); LOG overlay semi-transparan kiri
  bawah (16,493,400,63), 2 baris; bar bawah (16,560,1248,152) = portrait +
  bar HP/SP/Madness + tier + slot senjata (tombol) + baris ammo + hotbar
  ability adaptif + aksi. Tile gerak outline putih, tile serang merah
  (ref 01); light pool hangat di bawah obor + pemain.
- **Peluru = ikon:** pip peluru pixel 12x20 (terisi emas / kosong gelap) di
  dungeon dan desa, ganti teks "Ammo 0/6". Reload pindah ke baris ammo
  ("Loaded" / "No Bullets" / "Reload"). Magasin kosong: hint "Magazine
  empty — Reload (1 turn) or use an ability." (merah), tidak lagi menyuruh
  menembak. Tombol kecil baru `UITheme.apply_small_button` (margin 6/2 px):
  tombol normal (margin 20/8 px) mengukur ~48 px tinggi dan membuat bar
  bawah meluap ke 199 px — `custom_minimum_size` tidak bisa menurunkan
  minimum intrinsik Button (ditemukan lewat probe
  `get_combined_minimum_size()`).
- **Ganti senjata:** slot senjata di HUD dungeon = tombol → popup daftar
  senjata yang dimiliki (read-only) + penjelasan ganti HANYA di desa
  (DESIGN.md §1.2/§1.4 — senjata permanen, ganti kapan saja di desa).
  Di desa: tombol "GANTI SENJATA" di baris senjata → toko. Toko didesain
  ulang (ref 09 + 05): portrait Old Thom + grid slot IKON + harga + kartu
  detail (ikon besar, stat, banding vs EQUIPPED, Cost/Sell, BUY/SELL/EQUIP).
  Mekanik/harga TIDAK berubah.
- **Desa / Altar / Forge:** status desa jadi kartu chip berikon (bukan 7 baris
  teks); Forge jadi objek papan desa (tile 1,2, ikon baru
  `sprites/village/forge.png`, 48x48, palet Frenk) + tombol LIHAT FORGE +
  tombol SEGEL ARTIFAK di Brew (Back Forge kini "Back to Village"); Altar +
  Forge: inner ScrollContainer dihapus (nested scroll = akar susah scroll),
  satu scroll layar + petunjuk "▼ Scroll for more". Brew: Digestion jadi
  2 baris — tidak lagi terpotong di kanan.
- **Gerakan token pemain (Klein 01:51 WIB):** idle = 1 frame statis (dungeon
  dan desa; musuh TIDAK disentuh — tetap Ronde E). Dash 0,09 dtk/tile +
  freeze 180 ms + jejak emas DIGANTI jalan kaki:
  `_walk_duration(tiles) = clamp(tiles × 0,40 dtk, 0,60, 2,00)` — 1 tile
  0,60 dtk · 2 tile 0,80 · 3 tile 1,20 · 4 tile 1,60 · 5+ tile 2,00 (cap).
  Recognize tujuan: highlight path putih + tile tujuan outline emas
  (dungeon) / marker emas (desa) + token menghadap tujuan, lalu jalan
  smoothstep (step 0,11 dtk). Lama vs baru: jalan 1 tile 0,17 → 0,60 dtk;
  dash 2 tile 0,18 → 0,80 dtk; freeze 0,18 → 0.
- **Tidak berubah:** semua angka gameplay (combat/ekonomi/status effect
  api tick 2 + ignite 5), balance senjata, mekanik/biaya Forge/Altar.
  Ref 08 character-style adalah ronde TERPISAH (redraw karakter) — tidak
  dikerjakan di sini. Gap: `GameData.ITEMS` tanpa field ikon → slot item
  toko memakai monogram huruf, bukan gambar.
- **Verification:** check-only 0 error semua script; 37/37 autotest PASS
  (sweep penuh; `autotest-lore` sempat FAIL 1x lalu PASS 3/3 saat diulang —
  flake RNG yang sudah dikenal, kode combat tidak disentuh); screenshot
  Xvfb 1280×720 dibaca langsung (14 file, `../ui-polish/ui-round/after/`,
  termasuk mode baru `--screenshot-ui-dungeon`: S7 + revolver + magasin
  kosong + 0 peluru + 2 charm + Mata Kristal — keadaan playtest Klein).
  Sweep + screenshot menangkap 3 bug nyata ronde ini, ketiganya diperbaiki
  dan diverifikasi ulang: pips peluru = 1 child (HBox `make_bullet_pips`
  ditambah utuh), nama slot toko terpotong ("evolve" — VBox di dalam Button
  butuh `PRESET_FULL_RECT`), "x1 · 2 left" meluber dari panel CHARMS
  (slot dipadatkan ke ikon 32 px + margin panel 6 px). Rasa UI / jalan /
  keterbacaan pip di HP Klein TIDAK terverifikasi headless — playtest:
  jalan 1 tile dan 2 tile, tap slot senjata di dungeon, buka Forge dari
  desa, scroll Altar di HP.

## Ronde Characters — Redraw karakter gaya ref 08 (8 Dec 2026, tag `round-characters`)

- **Referensi:** `../ui-polish/stoneshard-refs/08-character-style.jpg` — 12 portrait
  wajah pixel-art detail + 12 sprite full-body kecil, outfit berbeda-beda.
  Prinsip: tiap karakter punya wajah/ciri khas yang mudah dibedakan, bukan
  wajah generik. Palet tetap Frenk gelap, pixel chunky, NEAREST.
- **Cara gambar:** `sprites/_staging/redraw_characters.py` — digambar LANGSUNG
  di kanvas spek 20x28 dengan PIL (bukan downscale gambar AI), supaya tiap
  piksel disengaja. Audit palet internal script PASS; `sprite_pipeline.py
  --report` untuk file karakter semua OK (audit repo keseluruhan masih FAIL
  63 file — SEMUA pre-existing di icons/tiles, tidak disentuh ronde ini;
  di base `28d63b8` gagal 67 file, jadi ronde ini justru memperbaiki 4).
- **Yang digambar ulang (25 file, semua art karakter yang ada):**
  - Pemain: Human/Raka (rambut hitam, syal biru-malam, revolver), Seer
    (tudung gray-purple, mata biru menyala, jubah), Clown (topi badut dua
    ujung merah-krem, wajah putih, hidung merah), Magician (topi tinggi +
    kumis tipis) — idle + walk_1.
  - NPC desa: Mara (sanggul abu-abu, mata terpejam, apron krem), Thom
    (botak + JENGGOT PUTIH sampai dada + ikat kepala merah), Dunn (HELM
    BAJA + kumis tebal), Lena (rambut coklat panjang + ikat kepala krem,
    gaun sage), Bram (topi datar + freckles), Blacksmith (BADAN LEBAR,
    jenggot hitam, lengan telanjang, palu).
  - Musuh: Brigand (bandana merah + belati), Wraith (hantu pucat, mata
    biru, ekor asap), Wounded Clown (perban abu-abu mata kiri + bercak
    darah), Dying Magician (jubah abu compang-camping + tongkat), Lavos
    Squid (teal, satu mata besar), Sewer Rat (coklat, mata merah, ekor),
    Stone Guardian (golem kotak, mata biru, retakan), Harvester (jubah
    ungu bertudung, mata merah, sabit).
  - Rogue Seer/Clown/Magician = palette swap dari sprite pemain BARU
    (regenerasi `sprite_pipeline.py --rogues`) — ungu / oranye / navy.
- **Tidak berubah:** tidak ada perubahan kode gameplay sama sekali (0 baris
  `.gd` disentuh); tidak ada angka/balance/status effect/mekanik/alur yang
  berubah. Sistem override `res://sprites/custom/` tetap jalan (diuji
  `--autotest-sprites`: custom valid menang, ukuran salah/rusak fallback).
  Walk_2 tidak ada filenya (tidak pernah dipakai — animasi jalan hanya
  idle↔walk_1) — tidak dibuat. Musuh baru tipe Ronde C BUKAN bagian ronde
  ini; gaya di sini menjadi patokan visual Ronde C.
- **Gap (bukan bagian ronde ini):** `GameData.ITEMS` tanpa field ikon → slot
  item toko masih monogram huruf (terlihat di screenshot toko).
- **Verification:** check-only 0 error semua script; 37/37 autotest PASS
  (sweep penuh, tanpa flake); screenshot Xvfb 1280×720 dibaca langsung
  (`../ui-polish/character-round/`: desa 6 NPC + token Seer, toko Thom,
  dialog Mara, dungeon S9, semua musuh, Harvester) — tiap wajah/sprite
  khas dan mudah dibedakan, tidak ada yang tertukar/terpotong. Rasa visual
  di HP Klein TIDAK terverifikasi headless — playtest: buka desa + dialog
  tiap NPC + dungeon, nilai apakah tiap karakter langsung dikenali.

## Ronde C — Tipe + Skill Musuh (8 Dec 2026, tag `round-c`)

Dokumen otoritas: `../redesign-manusia-biasa/DESIGN.md` §4–§5, §8.
Semua angka skill musuh DILEMAHKAN (peluang 15–30% non-Beyonder,
cooldown 2–4, SP untuk Beyonder liar) dan selalu ditelegraph 1 giliran
sebelumnya (musuh berkedip + "!" kuning + baris log + tile target
disorot merah). Boss (§6) dan hit-pause/gating (Ronde E) TIDAK disentuh.

- **Trait tipe (§4.2, angka + kondisi + counter, bukan label):**
  - Tikus: Kawanan (+1 dmg bila ada tikus lain bersebelahan); Gigitan
    Kotor (25%/gigitan → DoT mandiri `dirty_bite`: 1 dmg/giliran × 2 —
    BUKAN sistem Luka (terlalu berat untuk gigitan tikus) dan BUKAN
    sistem bleed yang belum dirilis; lihat keputusan di bawah).
  - Brigand: Manusia Biasa (Ilusi selalu menakutinya — lari 1 tile
    menjauh DARI ILUSI, 1×/pertarungan; tidak bisa melihat menembus
    Ilusi); Pemburu Lemah (+1 dmg bila HP pemain <25%).
  - Stone Guardian: Kulit Batu (−1 dmg semua serangan jarak jauh,
    kebal Racun & Bleed); Tidak Bisa Ditakuti (kebal Ilusi).
  - Wraith: Tak Berwujud (melewati dinding — BOLEH berhenti di atas
    tile dinding: dengan langkah 1 tile, itu satu-satunya cara menembus
    dinding 1 tile; komentar `_wraith_step` sudah menyatakan dinding
    bisa dilalui); Tak Terlihat (hanya "titik dingin" ❄ tanpa HP bar;
    terlihat penuh bila Spirit Vision aktif, Mata Kristal dipakai, atau
    1 giliran setelah ia menyerang); Serangan Jiwa (3 dmg + Madness +3,
    menembus Paper Figurine, TIDAK menembus Damage Transfer); Kutukan
    Bulan Purnama (ekspedisi acak 20%: Wraith +1 dmg tapi −1 HP/giliran
    bila belum melukai pemain).
  - Rogue Beyonder: SP (§5.3) + Akrobat Clown (25% dodge vs jarak
    jauh); Wounded Clown mulai 50% HP, −1 dmg, tidak bisa dodge;
    Dying Magician mulai 50% HP + Aura Kegilaan (+2 Madness/giliran
    bila pemain bersebelahan); Rogue Seer pasif Penglihatan Roh (kebal
    Ilusi + serangannya mengabaikan dodge pemain).
- **3 musuh baru:** Kambing Hornacis (HP 10/dmg 3, drop Kristal Tanduk
  50%/daging), Mist Treant (HP 14/dmg 2, lambat, Lemah Api +2 dmg, drop
  Akar Sejati 50%/Jus), Dark Patterned Black Panther (HP 12/dmg 4,
  cepat, Pemburu Senyap: tak terlihat di luar radius 3 sampai menyerang
  /didekati, drop Cairan Tulang 50%). Kontrak baru `hunt_mistwood`
  (Backlund Ruins, ketiganya, gate Sequence 8, reward 60 gold + Jus
  Mist Treant). Human-Faced Rose: 1 tile petik per dungeon reruntuhan.
- **Skill musuh (§5.2, 15 skill):** Brigand Lempar Pasir (Buta);
  Squid Semprotan Tinta (awan 3×3, 2 giliran) + Lilitan Tentakel
  (rooted 1 giliran + 2 dmg; putus bila squid kena 4+ dmg); Guardian
  Tatapan Membatu (butuh garis pandang) + Hantaman Trisula (+2 bila
  pemain Membatu); Wraith Rasuki (Spirit Vision mematahkan) + Jeritan
  Wraith (Madness +4, Panik bila Madness ≥60); Seer Ramalan Maut
  (serangan berikut pasti kena +2 dmg); Clown Belati Kertas (2 SP, 4
  dmg) + Tawa Gila (1×/pertarungan saat HP <50%: Madness +5); Magician
  Air Bullet (3 SP, 4 dmg) + Kendali Api (2 SP: api musuh 2 dmg/giliran
  ×2) + Ilusi (1×/pertarungan, 3 SP: Magician palsu HP 1, hilang tanpa
  loot saat dibunuh; Spirit Vision menandai yang asli); Wounded Clown
  Belati Kertas (3 dmg); Dying Magician Air Bullet (3 dmg) + Kendali
  Api (1 dmg/giliran ×2); Kambing Tandukan (charge 2 tile, 3 dmg +
  dorong 1 tile — bug awal: loop berhenti DI ATAS tile pemain sehingga
  selalu miss; diperbaiki); Treant Akar Melilit (rooted 2 giliran);
  Panther Terjangan Bayangan (lompat ≤3 tile, 4 dmg).
  Cooldown dihitung sejak telegraph; SP dipotong saat eksekusi (SP
  habis → skill gagal → serangan dasar). SP: Seer 6/+1, Clown 8/+1,
  Magician 10/+2, Wounded Clown 4/+1, Dying Magician 6/+1.
- **Aturan interaksi tipe (§4.3 — ATURAN GAME, bukan klaim kanon):**
  Api +1 dmg vs Roh, +2 vs Treant; peluru −1 dmg vs Batu (Kulit Batu;
  Revolver Maut bypass); Racun & Bleed tidak mempan vs Batu & Roh
  (helper `_apply_bleed_to_enemy` / `_apply_poison_to_enemy` +
  `_status_immune`; bleed yang lolos tick 1 dmg/giliran — sistem
  bleed/poison revisi status effect TIDAK diimpor dari branch
  `status-revision-unreleased`, jangan sentuh branch itu).
- **Visual baru:** cold spot Wraith (lingkaran biru pucat + kepingan
  salju) + shimmer; "!" telegraph kuning berdenyut + sorot tile merah;
  awan tinta; overlay Membatu (pemain keabu-abuan) + akar melilit;
  tile mawar (5 kelopak + wajah mungil); pip SP musuh + ikon tipe
  (`[Binatang]`, `[Tumbuhan]`, `[Roh]`, `[Beyonder]`, ...) di FOES.
  Sprite baru digambar LANGSUNG di kanvas 20×28 (`sprites/_staging/
  draw_round_c_enemies.py`, palet Frenk, audit PASS) + `.import`
  di-generate via editor headless (`.gitignore` TIDAK diubah).
- **Save kompatibel:** save/suspend lama tetap termuat; musuh yang
  sudah spawn TIDAK diubah tipenya di tengah jalan (backfill default
  untuk field baru); snapshot menyimpan SP/cd/telegraph/debuff baru.
- **Arena balance (S7, 3×10 run, diukur 3×):** (a) horde: api **4,3**
  vs base 6,6 (baseline lama api 5,0 — MEMBAIK: giliran telegraph
  memberi tick api gratis); (b) Dying Magician + Wraith: api **7,8**
  vs base 6,0 (lama 8,0 — kira-kira sama); (c) Guardian: api **7,0**
  vs base 6,0 (lama 6,0 — 1 giliran lebih lambat: Tatapan Membatu +
  Guardian lambat membuat api kadang meleset). Semua policy menang
  10/10. Tidak ada penurunan drastis → skill musuh TIDAK diturunkan
  lagi (prinsip dilemahkan sudah dipenuhi); skill pemain TIDAK
  pernah di-nerf. Toleransi arena ±0,5 (terukur: api (a) 4,3–4,4,
  (b) 7,6–7,9, (c) 7,0; selisih poison/bleed vs base sampai 0,3 —
  noise RNG ember per-frame + roll skill; regresi ≥1 giliran tetap
  menggagalkan tes).
- **Regresi yang ditemukan & diperbaiki ronde ini:**
  - Arena (b) api 0/10 STUCK: Wraith berdiri di tile dinding →
    Flame Controlling menolak tile itu TANPA mengakhiri giliran →
    arena act spin selamanya. Perbaikan di ACT ARENA (bukan game):
    validasi tile api sebelum menyalakan + fall-through ke Air
    Bullet bila gagal; policy api juga tidak lagi memprediksi
    langkah musuh yang sedang telegraph / Wraith (langkahnya tidak
    bisa diprediksi `_step_toward`) — (b) 10,6 → 7,8.
  - Arena (c) api 8,0: guard terakar/membatu blanket di arena act
    membuat pemain `_player_wait()` padahal bisa Air Bullet/flame
    dari tempatnya — guard dipindah ke cabang gerak saja (juga di
    `_s7_arena_act`) — (c) 8,0 → 7,0.
  - `autotest-illusion` (b)/(c): Ilusi kini membuat Brigand lari
    1 tile dulu (desain §4.2) sehingga timing lure bergeser — tes
    disesuaikan (dekati sampai bersebelahan dalam ≤4 act, lalu
    hancurkan, lalu buru pemain); flee tidak boleh berhenti di tile
    bersebelahan Ilusi.
  - `autotest-status-effects` (c2): `enemies[2]` di clear_ruins
    adalah WRAITH, bukan Brigand — api +1 vs Roh membuatnya mati
    di tick → chain spread. Tes diganti ke dict Brigand sungguhan
    (di base tidak masalah karena api seragam).
  - `autotest-round-a` (7) & `autotest-round-b` (10): Wraith
    tersembunyi kini memblokir serangan — setup tes di-reveal dulu
    via `revealed_until` (tanpa bonus damage Spirit Vision +3 yang
    akan mengubah angka yang diuji).
  - `autotest-scroll` "FAIL" di sweep pertama adalah artefak parsing
    script sweep (baris diagnostik print kecocok lebih dulu) — tesnya
    PASS di base maupun ronde ini; grep sweep diperbaiki.
  - Screenshot: pesan bulan purnama 3 baris terpotong panel log →
    dipendekkan ke 2 baris; "!" telegraph Magician tenggelam dalam
    api obor → setup screenshot memilih tile tanpa obor di atasnya.
- **Quirk pre-existing yang ditemukan:** regen SP di `_start_player_turn`
  di-cap `PLAYER_MAX_SP` = 10, bukan `max_sp` pemain (S7 = 14). Bukti:
  Air Bullet dari SP 14 → 14−3+2 di-cap 10 → SP akhir 10 (bukan 13).
  **DIPERBAIKI 8 Des 2026 (Klein 06:17 WIB, tag `fix-sp-regen`):**
  cap kini `max_sp` pemain; asersi autotest ronde-c diperbarui ke 13.
- **Verification:** check-only 0 error semua script (main/board/data/
  state/story/dialogue/ui_theme); 37/37 autotest PASS (sweep penuh,
  termasuk `--autotest-round-c` baru); screenshot Xvfb 1280×720
  dibaca langsung (`/tmp/lotm-shot-round-c.png`): cold spot Wraith,
  "!" + tile merah telegraph Air Bullet, kambing + treant (panther
  tersembunyi sesuai desain, tercantum "???" di FOES), tile mawar,
  FOES ikon tipe + pip SP, log bulan purnama 2 baris penuh — tanpa
  overlap/teks terpotong. Rasa visual di HP Klein TIDAK terverifikasi
  headless.

## Ronde D — Boss: Harvest Priest + Bos Guardian (8 Dec 2026, tag `round-d`)

Dokumen otoritas: `../redesign-manusia-biasa/DESIGN.md` §6, §8
(Keputusan 9 DIPUTUSKAN: Harvest Priest Mother S7).

- **Harvest Priest, Bos Beyonder Mother S7 (pengganti Harvester):**
  HP 26 / dmg dasar 5 (sabit) / SP 14 regen +2. Skill kanon Mother
  yang diterjemahkan + dilemahkan, SEMUA ditelegraph 1 giliran
  (pola Ronde C: "!" + sorot tile + log) dengan cooldown + biaya SP:
  Lilitan Duri (3 dmg + root 1 giliran, jarak 3, cd 3, 3 SP —
  hanya menjerat TILE yang disorot, pemain yang pindah lolos);
  Kawanan Serangga (2 dmg + pemain −1 dmg di giliran berikut, cd 2,
  2 SP — berlaku untuk serangan langsung: senjata, Paper Dagger,
  Air Bullet; hangus bila giliran berakhir tanpa menyerang);
  Hujan Penyembuh (hujan 2 giliran: boss heal + semua api tile
  padam, cd 4, 4 SP — counter langsung Flame Controlling);
  Penyembuhan (heal instan, cd 4, 3 SP — tidak ditelegraph bila HP
  sudah penuh); Jahitan Jiwa (3 dmg + Madness +4, menembus Paper
  Figurine tapi TIDAK menembus Damage Transfer, cd 4, 4 SP — aturan
  yang sama seperti Serangan Jiwa Wraith); Panen Strike (jurus khas:
  6 dmg + boss heal 4 + Madness +5, telegraph 1 giliran sebelumnya
  dengan teks "Harvest Priest mengangkat sabitnya — ia akan
  memanen!" + tile pemain disorot; counter: Paper Figurine menahan
  penuh / keluar dari jarak 2 / bunuh dulu). Fase: HP > 50% =
  Lilitan + Kawanan + Hujan (+ Penyembuhan); HP < 50% = tambah
  Jahitan Jiwa + Panen Strike lebih sering + Penyembuhan naik
  prioritas. Drop: Harvest Priest Characteristic ×1 + 80 gold.
  Characteristic itu bisa disegel jadi Benih Panen di Forge
  (mengaktifkan sumber yang menunggu sejak Ronde B) atau dijual
  150 gold. Magician Characteristic untuk potion S7 TETAP dari
  Rogue Magician / Dying Magician — boss TIDAK lagi sumbernya.
- **Kontrak:** tampil sebagai "Hadapi Harvest Priest"; ID internal
  kontrak `face_the_harvester` TIDAK BERUBAH (keamanan save).
  Teks cerita diperbarui (q7, baris Dunn, epilog A, baris pre-fight
  "THE HARVEST PRIEST") — ID internal musuh `"harvester"` juga
  tetap; hanya nama tampilannya yang pensiun.
- **Stone Guardian → Bos Monster (Six-Winged Gargoyle):** HP 30
  tetap, dmg 4, semua trait §4.2 (Kulit Batu, Tatapan Membatu,
  kebal Racun/Bleed, kebal Ilusi); tambahan "Patung Hidup": bila
  tidak ada pemain dalam radius 3 tile selama 2 giliran, regen
  2 HP. Kontrak elite baru "Bersihkan Penjaga Batu" (gate
  Sequence 8, reward 60 gold, dungeon reruntuhan); drop 1 pasang
  Mata Gargoyle (v1: jual 30 gold — bahan ritual untuk ekspansi
  nanti) + 60 gold. Guardian biasa tetap 15–20 gold, tanpa mata.
- **Boss HP bar + presentasi:** bar merah + label "★ BOSS · Nama ·
  HP/max" + tag "★ BOSS" di panel FOES. Penempatan bar: strip di
  atas papan, tepat di bawah divider header — BUKAN di baris header
  (judul + badge TESTER + Fullscreen + Turn sudah memenuhi header;
  percobaan pertama menimpa teks judul — tertangkap di screenshot
  dan dipindah). Strip hanya menutupi baris dinding atas papan
  (obor hanya di tile lantai, musuh/pemain tidak pernah spawn di
  sana). Label PARCHMENT terang — BLOOD_TEXT gelap tidak terbaca
  di atas bar merah + dinding gelap (juga tertangkap di screenshot).
- **Visual baru:** sprite Harvest Priest digambar LANGSUNG di kanvas
  20×28 (`sprites/_staging/draw_round_d_priest.py`, palet Frenk,
  audit PASS — menggantikan `sprites/enemy/harvester_idle.png` di
  tempat yang sama, `.import` lama tetap valid) + `.import`
  di-generate ulang via editor headless (`.gitignore` TIDAK diubah):
  pendeta berjubah hijau-emas + sabit panen hitam. Warna fallback
  huruf/slash Harvester di `board.gd` diubah ungu → hijau panen.
- **Save kompatibel:** save/suspend lama tetap termuat; Harvester
  lama di save berjalan menjadi Harvest Priest (nama baru dari
  `_spawn_enemy`; `_enemy_backfill` juga mengganti nama lama "The
  Harvester" bila ditemui); kontrak `face_the_harvester` yang sudah
  selesai/berjalan tidak rusak; field boss baru (`boss`,
  `rain_turns`, `harvest_timer`, `statue_turns`, `dmg_debuff`
  pemain) ikut snapshot suspend + backfill 0 untuk snapshot lama.
- **TUNING ARENA (menyimpang dari angka §6.1 — angka desain memang
  untuk di-tune lewat arena):** dengan angka §6.1 apa adanya
  (Panen tiap 4 giliran, Hujan +3/giliran, Penyembuhan 6), arena
  boss S7 hanya menang 4/10 di stream `autotest-balance`
  (8/10 di stream `autotest-round-d`) — sustain boss terlalu besar
  (total heal efektif melebihi HP boss sendiri). Diturunkan:
  Panen Strike fase 1 tiap 4 → **5 giliran** (fase 2 tetap 3),
  Hujan Penyembuh +3 → **+2 HP/giliran**, Penyembuhan 6 → **4 HP**.
  HP 26, dmg Panen 6, dan heal Panen 4 TIDAK diubah — jurus khas
  tetap menakutkan. Hasil setelah tuning: arena boss 10/10 di
  LIMA stream independen (4 seed `autotest-round-d` + mix Q7
  `autotest-balance`: rata-rata 16,2 giliran, sisa HP rata-rata
  9,3/30 — menang, tapi tidak gratis). Skill pemain TIDAK pernah
  di-nerf (prinsip lama). Rasa boss di HP Klein tetap belum
  terverifikasi headless — playtest-nya yang menentukan.
- **Quirk pre-existing yang TIDAK diperbaiki ronde ini (di luar
  cakupan, sama seperti Ronde C):** regen SP di `_start_player_turn`
  di-cap `PLAYER_MAX_SP` = 10, bukan `max_sp` pemain. **DIPERBAIKI
  8 Des 2026 (Klein 06:17 WIB, tag `fix-sp-regen`) — lihat seksi
  "Fix SP Regen + Bug Load Desa".**
- **Flake pre-existing yang ditemukan & diperbaiki ronde ini
  (setup tes SAJA — asersi TIDAK diubah, TIDAK dilonggarkan):**
  - `autotest-projectiles` (4): Lempar Pasir Brigand (20%
    telegraph) membuat brigand men-telegraph alih-alih menyerang
    melee — tesnya tidak memakai seed, jadi gagal ~20% run.
    Terbukti di base `5f6b0cb`: gagal 3/5 run. Perbaikan: skill
    brigand di-cooldown-kan di setup (pola yang sama dipakai
    `autotest-round-d` untuk siklus Panen) — kini PASS 6/6.
  - `autotest-round-a` (7): dua sumber — (a) bulan purnama
    (20%/ekspedisi) membuat Wraith kelaparan −1 HP setelah
    serangan (HP 10, bukan 11); (b) `log_lines` hanya menyimpan
    5 entri terakhir — baris "Silver" terdorong keluar oleh log
    fase musuh (termasuk 1 baris bila serangan balasan menggulung
    luka, 30%). Terbukti di base `5f6b0cb`: gagal 2/6 run.
    Perbaikan: `full_moon = false` + hanya Wraith di papan +
    `wounds_enabled = false` selama langkah itu (dikembalikan
    tepat sesudah serangan) — kini PASS 8/8.
- **Verification:** check-only 0 error semua script (main/board/data/
  state/story/dialogue/ui_theme); **39/39 autotest PASS** (sweep
  penuh, termasuk `--autotest-round-d` baru + kedua flake di atas);
  screenshot Xvfb 1280×720 dibaca langsung: `screenshot-round-d`
  (Harvest Priest telegraph Panen Strike: "!" + tile merah pemain +
  bar HP boss + ★ BOSS di FOES + cold spot Wraith), `screenshot-
  round-d-guardian` (Bos Guardian telegraph Tatapan Membatu + bar
  HP boss + ★ BOSS di FOES), `screenshot-round-d-forge` (Forge:
  baris segel "Harvest Priest Beyonder Characteristic x1 →
  Benih Panen (Grade 2)" + "Only from the Harvest Priest boss
  (Round D)" + 1 Benih Panen sudah tersegel "2-657 (Grade 2)") —
  tanpa overlap/teks terpotong. Rasa boss di HP Klein TIDAK
  terverifikasi headless.

## Ronde E — Hit-Pause + Gating Giliran (8 Dec 2026, tag `round-e`)

Dokumen otoritas: `../redesign-manusia-biasa/DESIGN.md` §5.4, §8
(Keputusan 15; ronde TERAKHIR paket A–E). Keluhan asal Klein:
"saat musuh terkena serangan kan otomatis giliran saya habis untuk
menyerang saya mau ada jeda dulu sampai musuh kena serang dan ada
animasi impact sesuai serangannya, baru lanjut giliran selanjutnya,
kan yang sekarang musuh kena serang tau tau langsung pindah tempat.
Saya kira pake skill figurine." — investigasi §5.4.1 membuktikan
BUKAN figurine: Paper Figurine tidak pernah memindahkan musuh, ia
memindahkan PEMAIN saat diserang. Penyebab sebenarnya: (1) serangan
pemain = damage instan + giliran berakhir sinkron, tebasan hanya
visual yang tidak di-await; (2) musuh pindah instan tanpa animasi
(hanya timer 0,3 dtk antar musuh di `_enemy_phase`).

- **Gating giliran + hit-pause 0,10 dtk:** executor serangan
  pemain/musuh menjadi async — damage diterapkan → proyektil/
  tebasan berjalan (durasi yang sudah ada: Air Bullet 0,28 dtk /
  Paper Dagger 0,32 dtk / Fireball 0,36 dtk / slash 0,30 dtk) →
  IMPACT (flash + squash + partikel + popup, `_fx_hit` yang sudah
  ada) → **hit-pause 0,10 dtk** (dunia membeku, HUD tetap responsif)
  → BARU `_end_player_turn()` / giliran berikut. Total jeda per
  jenis serangan ~0,38–0,46 dtk. Berlaku untuk SEMUA serangan
  pemain yang memberi damage: melee senjata, Paper Dagger, Air
  Bullet, Flame Controlling (bola api + hit-pause, tanpa damage
  langsung), Thorn Snare (Benih Panen: hit-pause saja, tanpa
  proyektil/tebasan). Serangan yang meleset / dodge / figurine =
  TANPA hit-pause, langsung lanjut. Durasi 0,10 dtk titik awal —
  hanya tuning playtest Klein yang boleh mengubahnya.
- **Input diblokir selama rangkaian:** `_combat_input_blocked()`
  = `_battle_walk_busy() or _combat_seq_busy` — 9 situs guard
  dungeon dialihkan ke sana (tap papan, gerak, reload, Spirit
  Vision, tombol ability/charm, wait, panel admin). Bandage/
  sedative hanya diblokir saat `_combat_seq_busy` (perilaku saat
  jalan kaki dipertahankan seperti sebelumnya).
- **Gerakan musuh dianimasikan:** langkah 1 tile memakai animasi
  jalan yang sama dengan pemain (0,17 dtk/tile, smoothstep, tanpa
  dash — musuh tidak berlari). Posisi logika tetap pindah seketika
  (aturan tidak berubah); yang dianimasikan hanya posisi render —
  pola yang sama persis dengan battle walk pemain. Serangan musuh
  juga memakai urutan yang sama (tebasan → impact → hit-pause
  0,10 dtk) sebelum giliran pemain dimulai. Flag
  `_enemy_hit_connected` hanya diset di jalur damage yang
  benar-benar mengenai (figurine / Damage Transfer / parry-ke-nol /
  debuff-ke-nol = tidak ada hit-pause).
- **Lompatan figurine dianimasikan:** saat figurine menyelamatkan
  pemain, perpindahan ke tile aman memakai **dash emas 0,09
  dtk/tile** (jejak emas, sama seperti dash pemain, 1 partikel emas
  per frame) + log yang sudah ada. Dash memakai mesin battle walk
  dengan mode silent (tanpa log, tanpa `battle_walk_count`, tanpa
  `_end_player_turn`). Tidak ada lagi token yang "menghilang lalu
  muncul".
- **Mode autotest (`fast`) melewati semua tunggu** (instan, seperti
  battle walk) — hit-pause adalah feel, bukan logika. `_enemy_act`
  tetap bisa dipanggil sinkron di fast mode (semua await baru di
  dalam guard `if not fast:`), jadi semua pemanggil langsung di
  autotest ronde C/D tidak berubah.
- **TIDAK DIUBAH (konsisten dengan Ronde UI):** jalan kaki pemain
  0,60–2,00 dtk dan idle statis. Tidak ada sprite baru — reuse
  slash/proyektil/flash/squash/partikel yang sudah ada.
- **Di luar cakupan, tetap instan (sengaja):** langkah
  `_gunshot_noise`, langkah kabur ilusi Brigand, goat charge
  (2 tile), shadow pounce — itu gerakan skill/reaksi, bukan langkah
  1 tile fase musuh yang dicakup desain. Revolver tidak punya
  proyektil di kode (hanya slash) — FX wait menutupi slash-nya,
  ~0,40 dtk total sesuai tabel desain; tidak ada proyektil baru.
- **Autotest baru `--autotest-hit-pause`** (8 seksi): (0) konstanta
  0,10 / 0,17 / 0,09; (1) melee S9 5 dmg + giliran berakhir tepat
  sekali, tanpa busy tersisa; (2) miss Buta ter-seed (seed 42,
  roll pertama 0,1147 < 0,50) tanpa damage tapi giliran tetap
  berakhir; (3) Air Bullet S7 8 dmg membunuh lewat UI asli; (4)
  Paper Dagger S8 6 dmg lewat UI asli; (5) Flame Controlling
  menyalakan tile; (6) jalan musuh force-animated — posisi logika
  pindah seketika, render di antara tile di tengah jalan, frame
  idle saat tiba; (7) dash emas figurine force-animated — pemain
  pindah 1 tile seketika, dur 0,09, gold + silent, render di antara
  tile di tengah dash, selesai tanpa giliran maju dan tanpa
  `battle_walk_count`; (8) flag hit musuh hanya diset oleh hit
  yang mengenai.
- **Tindak lanjut flaky `autotest-sewer` langkah (6) (dari Ronde
  D):** mekanisme paling mungkin: `_autotest_kill_target` memakai
  Spirit Vision sebelum SETIAP serangan (+10 Madness tiap kali:
  1 tikus + 2 squid + 3 wraith = +60 dari vision saja, ditambah
  serangan jiwa Wraith); di atas Madness 60 helper menolak Spirit
  Vision, Wraith tersembunyi di luar jendela reveal 1 gilirannya,
  loop bunuh berputar 40 iterasi tanpa damage. Pengerasan (setup
  tes SAJA — asersi TIDAK diubah): langkah (6) memberi 4 sedative
  di samping 3 bandage yang sudah ada (cabang sedative sudah ada
  di `_autotest_kill_target`; 4 sedative = −40 Madness, menjaga
  Madness di bawah 60 sepanjang clear). Kini PASS 15/15 (sebelumnya
  15/15 di base — flake-nya memang jarang).
- **Flake lain yang ditemukan & diperbaiki ronde ini (setup tes
  SAJA — asersi TIDAK diubah, TIDAK dilonggarkan):**
  `autotest-status-effects` (c2) gagal 1× di sweep ("no free tile
  adjacent to the burning enemy for the melee kill"): pencarian
  cluster tile hanya memeriksa 5 offset skenario, bukan 6 tetangga
  lain untuk pemain — d0 di sudut/saku tidak punya tempat berdiri
  untuk melee kill. Perbaikan: cluster juga harus punya 1 tile
  bebas di samping d0 untuk pemain. Kini PASS 10/10 (sebelum
  perbaikan: 5/5 di ronde-e, 6/6 di base `aa802ae` — flake
  intermiten, bukan regresi).
- **Perbaikan selama ronde ini (bukan desain, tapi perlu dicatat):**
  tiga parse error `var t := player["pos"] + ...` (type inference
  gagal karena Dictionary = Variant) membuat `main.gd` gagal
  dimuat — game duduk diam di title screen tanpa autotest jalan
  (tertangkap lewat kepala log, bukan ekornya). Diperbaiki dengan
  tipe eksplisit `Vector2i`. Lalu: screenshot (b)/(c) pertama
  menangkap frac 0,99/1,00 — 1 frame Xvfb yang lambat sudah
  menyelesaikan jalan 0,17 dtk / dash 0,09 dtk sebelum capture.
  Perbaikan: `_process` membekukan update real-time saat hook
  force-animated aktif di fast mode (animasi hanya maju lewat
  stepping manual) — frac kini 0,47 / 0,44.
- **Verification:** check-only 0 error semua script (main/board/
  data/state/story/dialogue/ui_theme); **40/40 autotest PASS**
  (sweep penuh, termasuk `--autotest-hit-pause` baru); screenshot
  Xvfb 1280×720 dibaca langsung: `screenshot-round-e` (a) frame
  impact — tebasan merah + popup "5" + Brigand HP 8→3; (b) tikus
  di tengah jalan (frac 0,47, token di antara tile); (c) dash emas
  figurine — pemain di antara tile + kotak emas + log "The paper
  figurine takes your place! … you slip away." + popup "MISS" —
  tanpa overlap/teks terpotong. Rasa hit-pause / gerak musuh di HP
  Klein TIDAK terverifikasi headless — durasi 0,10 dtk hanya bisa
  dinilai lewat playtest.

## Fix SP Regen + Bug Load Desa (8 Dec 2026, tag `fix-sp-regen`)

Dua perbaikan kecil atas keputusan Klein 8 Des 06:17 WIB (bukan ronde
baru). Rollback: tag `round-e` (`50941a5`).

- **Fix cap regen SP (Klein: "Perbaiki cap regen SP (jadi max SP)"):**
  regen SP di `_start_player_turn` di-cap `PLAYER_MAX_SP` = 10, bukan
  `max_sp` pemain — pemain S8 (max 12) / S7 (max 14) praktis hanya
  bisa regen sampai 10 (Air Bullet dari SP 14 → 14−3+2 di-cap 10,
  seharusnya 13). Perbaikan: cap kini
  `int(player.get("max_sp", PLAYER_MAX_SP))` (S9 10 / S8 12 / S7 14).
  Audit semua pemakaian `PLAYER_MAX_SP` lain: hanya baris regen itu
  yang salah — sisanya default S9 / sequence-up / tester / tampilan
  yang memang seharusnya 10. Asersi autotest ronde-c (h) diperbarui
  10 → 13 (bukan dilonggarkan). Bukti: `--screenshot-sp-regen`
  (S7 Air Bullet dari SP 14 → HUD menampilkan SP **13/14**).
- **Fix bug load desa (screenshot Klein 8 Des 06:16 WIB):** setelah
  load, UI desa bergeser ke kanan — judul TINGEN terpotong, sepertiga
  kiri layar kosong gelap, baris wounds + tombol TESTER terpotong di
  tepi kanan. Akar masalah (terbukti lewat rect dump
  `--screenshot-village-load`, FRESH == LOAD — load-nya sendiri
  bukan pemicu): label wounds + anchor `AUTOWRAP_OFF` satu baris
  ("Head Severe (bleeding) (infected), Torso Severe (bleeding)
  (infected), Leg Wounded (bleeding)", 651 px) memaksa lebar minimum
  kartu status > kolom 752 px → panel layar tumbuh 1280 → 1709 px →
  seluruh UI bergeser ke kanan. Perbaikan: kedua label membungkus
  (`AUTOWRAP_WORD_SMART` + `SIZE_EXPAND_FILL`, begitu juga baris
  chip-nya — label autowrap melaporkan lebar minimum ~0, jadi tanpa
  itu label terjepit 1 px dan tingginya meledak wrap per karakter).
  Sesudah perbaikan: panel 1280×720, judul di tengah kolom, wounds
  membungkus 3 baris utuh tanpa terpotong. Catatan: judul terpotong
  di ATAS pada screenshot Klein adalah scroll vertikal (konten 768 px
  > viewport 688 px; scroll kembali ke atas tiap ganti layar) —
  bukan bagian dari bug ini.

## Ronde Sprite Stack — Karakter 3D (8 Dec 2026, tag `round-spritestack`)

Keputusan Klein 8 Des 06:26 WIB: karakter NAMPAK 3D via SPRITE STACK
seperti reel loktar00 — BUKAN model Blender, BUKAN shading 2D. Desain
karakter TETAP 1:1 ref 08 (wajah + outfit sama persis); yang berubah
hanya cara render (flat -> stack). Dibangun NATIVE di Godot (GDScript)
— repo/tool JS loktar00 TIDAK di-clone/di-install. Rollback: tag
`fix-sp-regen` (`5bbaad2`).

- **Sprite stack (`scripts/sprite_stack.gd`, baru):** `SpriteStack.
  stack_texture(tex)` mengomposit 7 pita horizontal (pita j dari bawah,
  j=0 kaki) menjadi satu ImageTexture RGBA8, NEAREST, dengan cache per
  tekstur + `clear_cache()` yang dipanggil `BoardView.reload_sprites()`
  (override custom baru ikut ke-stack; cache basi = bug). Robust: tex
  null / `get_image()` gagal -> kembalikan tex asli (flat fallback,
  jangan crash).
- **Geometri + TUNING (bukti screenshot):** awal BAND_H=4 / STEP=4
  (total 52) membuat figur jadi "barcode" — wajah terpotong 7 strip
  dengan celah 12 px di layar, karakter TIDAK dikenali (gagal kriteria
  lulus ronde). STEP diturunkan 4 -> 2 (tuning yang diizinkan bila stack
  tak terbaca 3D): BAND_H=4, STEP=2, total 40 px (~1,43x lebih tinggi).
  Pita 12 px / celah 6 px di skala 3x papan: figur solid, wajah dikenali,
  lapisan terbaca sebagai 3D. Semua ukuran tampilan diturunkan dari
  `SpriteStack.STACKED_H` (satu tempat tuning).
- **Board (`board.gd` `_draw_character_sprite`):** semua token dungeon
  (pemain, musuh, ghost, ilusi) otomatis ke-stack lewat fungsi ini —
  rect kaki-anchor 60x120, kaki TETAP di tile yang sama, + bayangan
  elips halus di bawah kaki. `flip_x`, `modulate` (ilusi alpha),
  `bob_px`, `stretch` (squash hit / dash) tetap bekerja.
- **Idle statis untuk SEMUA unit:** idle musuh dulu pakai jam global
  (`walk_frame`) — token "kedip-kedip" padahal diam; kini frame 0 saat
  diam (pemain sudah statis sejak Ronde UI).
- **TextureRect karakter (`main.gd`):** portrait dialog = FIGUR STACK
  BESAR 80x160 (skala 4x; pengganti rencana portrait wajah flat; frame
  perunggu mengikuti aspek 20:40); portrait Thom di shop 80x160; portrait HUD
  pemain 26x52; token desa 40x80 (pivot kaki (20, 80), posisi
  `c - (20, 74)` supaya kaki tetap menapak); ikon NPC desa (Mara /
  Thom / Dunn / Lena / Bram / Blacksmith) = figur stack ~30x60,
  menjulur 22 px ke atas tombol (NPC berdiri di depan bangunan; tap
  area TIDAK berubah).
- **Shop disederhanakan (Klein: "bertele-tele", ref 09/05):** SATU LAYAR
  tanpa scroll mencari tombol — header Thom figur besar + gold; grid
  ikon 5 kolom di kiri (scroll sendiri bila perlu); kartu detail PINDAH
  ke kolom kanan (side panel, selalu terlihat, default = senjata
  equipped) — ketuk slot -> detail + Buy/Sell/Equip di tempat yang
  sama. Header seksi dipersingkat ("WEAPONS", "ITEMS"); info "ganti
  senjata di desa" pindah ke kartu detail senjata. Layar toko memakai
  kolom LEBAR (margin 16 px, bukan 264 px) karena grid 5 kolom +
  panel detail = 1124 px, tidak muat di kolom standar 752 px; layar
  lain TIDAK berubah. Harga/mekanik/callback tombol SAMA.
- **Jalan anti-selip (gait ikut JARAK, bukan waktu):** ketiga toggle
  0.11 dtk diganti aturan jarak — frame 1 bila fraksi jarak dalam
  segmen/setengah tile saat ini >= 0.5, else 0 (frac mentah, BUKAN
  eased). Pemain + musuh per segmen; desa per tile (`frac * jumlah
  tile`, fractional >= 0.5). Variabel `*_walk_anim_t` dihapus. Frame
  HARUS 0 saat tiba/dibatalkan (dipertahankan). Musuh tanpa `_walk_1`
  tetap dapat isyarat jarak lewat bob yang sudah ada.
- **TIDAK berubah:** balance gameplay (damage, HP, harga, biaya),
  format save, mekanik toko/forge/brew, durasi jalan (pemain
  0,60–2,00 dtk, musuh 0,17 dtk/tile), idle = 1 frame statis.
- **Verification:** check-only 0 error semua script (termasuk
  `sprite_stack.gd` baru; `--import` sekali supaya `.gd.uid`
  ter-generate); sweep penuh 40/40 PASS (39 + `--autotest-hit-pause` —
  hit-pause FAIL 1x di sweep dengan "(2) no blind-miss log", lalu PASS
  2x saat diulang; TERBUKTI flake RNG pre-existing: di base `5bbaad2`
  gagal 2/4 run dengan pesan yang sama persis); screenshot Xvfb
  1280x720 dibaca langsung (`screenshot-spritestack-*.png` di root
  repo): desa (5 NPC stack terbaca + token pemain menapak di jalan),
  village-walk (token tengah langkah, frame jalan, kolam cahaya di
  kaki), sprites (8 tipe musuh + pemain Magician S7 berlapis, wajah
  dikenali, HP bar terbaca), dialogue (figur Mara besar + teks utuh),
  shop (satu layar: Thom besar, grid 5 kolom, panel detail kanan
  lengkap + IN USE), dungeon-hud (portrait stack kecil + bar vital +
  ability, tanpa terpotong), round-e enemy-walk (tikus tengah jalan
  frac 0.47 + squid + slash). Layar desa terpotong di bawah (konten
  768 px) TERBUKTI identik di base — pre-existing, bukan regresi.
- **Perbaikan pasca-verifikasi (koordinator):** figur dialog 60x120
  dan Thom 50x100 dinilai terlalu kecil untuk syarat 'BESAR' (item 3)
  — diperbesar ke 80x160 (skala 4x, integer); tinggi grid toko 360 ->
  344 px (tombol Back tetap terlihat penuh + label harga baris item
  pertama utuh). Screenshot dialog + shop diambil ulang dan dibaca
  langsung (figur Mara/Thom besar dan dominan, teks utuh, Back
  penuh). Sweep penuh diulang: 40/40 PASS tanpa gagal. Tag
  `round-spritestack` tetap di `18b3585` (tanpa force-push);
  perbaikan ini commit di atasnya.

## Fix Potongan Bawah Desa (8 Dec 2026, tag `fix-village-bottom`)

Klein 8 Des 07:35 WIB menyetujui perbaikan: layar desa terpotong di
BAWAH — konten 768 px vs viewport scroll 688 px, tombol USE BANDAGE /
USE SEDATIVE / SETTINGS / TESTER jatuh di bawah fold. Pre-existing
(terverifikasi identik di base `5bbaad2`), bukan regresi Sprite Stack.
Rollback: tag `round-spritestack` (`18b3585`).

- **Diagnosis (rect dump `--screenshot-village-load`, FRESH = LOAD):**
  vbox 768 = judul 42 + subtitle 25 + divider 12 + kartu status 304 +
  papan 240 + hint 22 + baris utilitas 44 + pesan 23 + separasi 7x8.
  Penyebab utama kartu status 304 px: baris anchor+wounds 81 px
  (wounds 3 baris di font 16 pada lebar 325 px) + padding kartu 24 +
  separasi 6x6 + tombol kartu 34 px. Papan 240 px TIDAK disentuh —
  pusat visual desa; `village_board_bg.gd` punya konstanta tile
  sendiri, jadi mengecilkan tile akan mengacaukan latar.
- **Perbaikan (`scripts/main.gd` saja):** separasi vbox 8 -> 6; judul
  30 -> 26; divider 12 -> 6; padding kartu 12 -> 8 (override stylebox
  lokal, bukan `card_style` global); separasi kartu 6 -> 4; chip
  baris 1-2 font 16 -> 15; baris anchor+wounds font 16 -> 13, ikon
  24 -> 20, porsi lebar wounds:anchor 1,7:1,0 (wounds terburuk 4x
  Severe (bleeding) (infected) ~140 char + anchor 3x "✗ lost" ~77
  char kini muat 2 baris tiap sisi — baris 81 -> 45 px dalam SEMUA
  keadaan); principle 14 -> 13, story 15 -> 14 (objective terpanjang
  q0b ~101 char tetap 1 baris); tombol GANTI SENJATA / LIHAT FORGE
  34 -> 28 px (margin vertikal stylebox 8 -> 5 via
  `_slim_button_margins`, duplikat stylebox per tombol — tombol lain
  tidak berubah); hint 14 -> 13, pesan 15 -> 14. Baris utilitas
  tetap 44 px (touch target). `_make_stat_chip` kini terima
  `font_size` + `icon_size` (default 16/24, pemakaian lama tak berubah).
- **Hasil:** vbox 768 -> 670 px (margin 18 px di bawah viewport 688),
  kartu status 304 -> 234 px, scroll vertikal 0 di FRESH maupun LOAD
  — judul terpotong di ATAS (dulu: scroll konten > viewport) ikut
  selesai karena tidak ada lagi scroll sama sekali. Kasus terburuk
  sintetis (4 luka + 3 anchor hilang) diukur 670 px; q0b diukur tetap
  1 baris. TIDAK berubah: balance gameplay, format save, papan desa,
  branch `status-revision-unreleased`.
- **Verification:** check-only 0 error semua 11 script; sweep penuh
  40/40 PASS (39 + `--autotest-hit-pause`, termasuk
  `autotest-manual-leave` yang dulu flake); screenshot Xvfb 1280x720
  dibaca langsung (`/tmp/lotm-shot-village-load.png`, kondisi desa
  segar FRESH): judul TINGEN utuh, kartu status ringkas (wounds 2
  baris terbaca penuh), papan utuh, hint utuh, USE BANDAGE (0) /
  USE SEDATIVE (0) / SETTINGS / TESTER utuh — tanpa scrollbar.

## Fix Stack Padat + Charm (8 Dec 2026, tag `fix-stack-charm`)

Playtest Klein 8 Des 08:14 WIB (screenshot HP): dua bug dari Ronde
Sprite Stack. Rollback: tag `fix-village-bottom` (`43f9cff`).

- **Bug 1 — stack terpotong-potong:** di layar desa, NPC
  (Mara/Thom/Dunn/Lena/Bram/Blacksmith) + token pemain tampak seperti
  tumpukan irisan tipis dengan CELAH GELAP di antaranya — terbaca
  sebagai terpotong, bukan 3D. Penyebab: `STEP=2` meninggalkan celah
  transparan 2 px antar pita; latar gelap terlihat lewat celah itu.
- **Perbaikan (`scripts/sprite_stack.gd` saja, satu titik untuk SEMUA
  jalur render stack — papan desa, token, ikon NPC, portrait HUD,
  portrait dialog/toko):** teknik SLAB — tiap pita (kecuali yang
  paling bawah) diekstrusi ke bawah sejauh `STEP`, mengisi celah
  dengan warna tepi bawah pita itu sendiri, per kolom, hanya di mana
  piksel tepi tidak transparan (siluet tetap benar). Stack jadi PADAT
  tanpa celah gelap, tapi tetap berlapis dan menjulang: tiap pita
  bergeser naik 2 px terhadap pita di bawahnya sehingga garis luar
  bertangga (efek voxel). Geometri TIDAK berubah (`BAND_H=4`,
  `STEP=2`, `STACKED_H=40`) — semua rect/pivot pemakai tetap berlaku;
  desain karakter tetap 1:1 ref 08, tanpa kembali ke flat 2D.
- **Bug 2 — charm tidak bisa dipakai di dungeon:** charm sudah aktif,
  tapi diarahkan ke musuh tidak terjadi apa-apa; hanya cancel yang
  jalan. Akar masalah (dua lapis, keduanya di `scripts/main.gd`):
  (a) `_on_charm_button` menerima id PENUH (`"charm_slumber"`,
  kunci `GameData.CHARMS` + yang disimpan di save) lalu menambahkan
  prefix lagi — `targeting = "charm_charm_slumber"` — yang tidak
  cocok dengan satu pun cabang `match` di `_handle_targeting_click`,
  jadi ketukan ke musuh jatuh tanpa cabang; cancel jalan karena ia
  membandingkan key yang sama. (b) Tiga tempat memakai
  `targeting.trim_prefix("charm_")` sebagai kunci `CHARMS` —
  `"slumber"` bukan kunci (`CHARMS` memakai id penuh) — jadi kalaupun
  (a) diperbaiki, lookup mengembalikan null dan eksekusi gagal.
  Autotest lama tidak menangkap ini karena memanggil `_execute_charm`
  langsung, melewati jalur klik.
- **Perbaikan charm:** `targeting` kini id penuh di semua tempat —
  `_on_charm_button` (`key := charm_id`), `_handle_targeting_click`
  (`GameData.CHARMS[targeting]` + `_execute_charm(targeting, ce)`),
  `targeting_enemy_valid` (`CHARMS.get(targeting, {})`), dan status
  armed di `_update_charm_buttons` (`targeting == cid`). Bonus
  sejalur: `board.gd::_draw_targeting` kini menggambar cincin merah
  untuk charm bertarget musuh + tile biru untuk Teleport (sebelumnya
  charm tanpa highlight apa pun), lewat wrapper publik baru
  `teleport_targets()`. TIDAK berubah: balance gameplay (damage, HP,
  harga, biaya), format save, branch `status-revision-unreleased`.
- **Autotest (11) diperkuat:** seksi (11b) baru di
  `--autotest-round-b` menguji JALUR KLIK ASLI — tombol charm
  meng-arm targeting, `targeting_enemy_valid` benar saat armed,
  ketuk musuh memicu efek + charm hangus + targeting bersih + giliran
  tetap jalan (Slumber tidur 2, Flaring Sun 8 dmg + burning 2,
  Foulness skip_next 1, Teleport pindah), cancel mempertahankan
  charm, Requiem lewat tombol langsung terpakai (Madness −5). Tes ini
  memilih musuh yang tersisa dengan benar: kedua Brigand di dungeon
  uji sudah mati sebelum blok ini, jadi Wraith yang tersisa diungkap
  dulu (`revealed_until = turn + 99`, status uji saja).
- **Verification:** check-only 0 error semua 11 script; sweep penuh
  39/40 PASS di sekali jalan — `autotest-manual-leave` sempat FAIL
  1x (pemain mati HP setelah clear, RNG) lalu PASS saat sweep
  diulang; `autotest-hit-pause` FAIL 1x ("seed did not force the
  miss") lalu PASS 3/3 saat diulang — keduanya flake yang sudah
  dikenal (README ronde sebelumnya mencatat pola yang sama) dan di
  luar jalur yang disentuh ronde ini; `autotest-round-b` PASS
  termasuk seksi (11b) baru. Screenshot Xvfb 1280x720 dibaca
  langsung: desa — Mara/Thom/Dunn/Lena/Bram/Blacksmith + token pemain
  PADAT tanpa celah gelap, tetap dikenali 1:1 ref 08; dungeon —
  Brigand + pemain padat, Wraith tetap tersembunyi (cold spot);
  dialog — portrait Mara 80x160 padat, wajah + outfit utuh.

## Phase 4 changes

- **The full story (§1)** — 7 quests in 3 acts, shown as one "Story"
  line under the village stats (`scripts/story.gd`, data-only like
  `dialogue.gd`). Q1: talk to Sgt. Dunn + Mara, then complete any 1
  contract after the story starts (+20 gold). Q2: Investigate the
  Empty House — the ruins, Brigand + Wraith + Rogue (40 gold + a
  scaled characteristic, the first harvested). Q3: talk to Thom, then
  Clear the Sewers (+30 gold). Q4: Search the Drowned Chapel — the
  sewers, Rat + Lavos Squid + Wraith + Rogue, the only 4-enemy
  contract (60 gold + characteristic). Q5: talk to Dunn + Mara (Act
  3). Q6: Descend to the Backlund Ruins — Stone Guardian + Rogue
  Magician (100 gold + characteristic; Magician S7 required). Q7:
  Hadapi Harvest Priest — Harvest Priest + Wraith (120 gold, no items). Story
  contracts only appear on the board when their quest is active, and
  the S7 gate blocks Q6/Q7 below Magician. Ignoring the story changes
  nothing — the progression autotest still runs S9→S8→S7 with the
  story untouched.
- **Nighthawks Standing + surrender (§1.5)** — a Standing block at the
  top of the Contract Board: UNKNOWN / WATCHED / KNOWN / TRUSTED
  (from harvested + surrendered counts) and "Harvest recovered: N ·
  Handed to the church: N · Kept: N". The surrender button names the
  exact characteristic it takes ("Hand over 1 Clown Beyonder
  Characteristic"), prefers the player's current Sequence, otherwise
  the lowest Sequence held, and asks for confirmation — with a warning
  when it is the ingredient of the next potion. Surrender is always
  optional; characteristics can be re-earned from hunts, so it can
  never soft-lock progression. Ending A needs surrendered ≥ 2 of 3.
- **Two endings (§2)** — after winning Q7 the normal VICTORY panel is
  replaced by the finale choice "THE HARVEST" (text computed from the
  real counts). Ending A "The Church's Hound" (surrendered ≥ 2):
  surrender ALL held characteristics, all lost anchors restored
  (Madness already gained is NOT refunded), +200 gold, title
  "Nighthawk — Official". Ending B "The Wild One" (always available):
  +5 max HP / +2 max SP (exactly one Sequence-up gain) and a permanent
  Madness +10 (a `madness_penalty` feeding the safe Madness limit).
  The ending screen reuses the end-panel pattern: title, 3-paragraph
  epilogue, computed stats, [Keep Playing] / [New Run]. Keep Playing
  returns to the village with the board still working; New Run
  preserves only `endings_seen` (shown on the title screen as
  "Endings found: A · B"). No New Game+, no cutscenes.
- **Backlund Ruins + the Harvester (§2.4–2.5)** — new dungeon type
  `backlund_ruins` ("The Ruins Beneath Backlund", dark purple-gray
  floor tint, 2 dry torches, no water) with 2 wall templates: "The
  Dais" (central 2×2 block + 2 pillars, 6 walls) and "The Collapsed
  Hall" (broken diagonal, 7 walls). The Harvester is a new enemy
  (Rogue Magician stats copied: HP 24, dmg 6, drops 1 Magician
  characteristic) — dark purple, the only enemy in that color, sprite
  `sprites/enemy/harvester_idle.png`. A pre-fight popup (mode
  "story_beat", once when the Q7 dungeon starts) delivers the
  Harvester's line. Balance lever, from data: the first Q6 mix
  (Guardian + Wraith + Rogue Magician, 72 HP) went 0/10 in the S7
  arena, so the Wraith was dropped (54 HP) — no new stats, no player
  nerf. S7 arena after the lever: Q6 3/10 wins, Q7 6/10 (scripted
  player; a human plays better — Flame Controlling / Flaming Jump are
  not in the scripted kit).
- **Suspend-save (§4, 3 layers)** — (1) the game file is written on
  every mutation: take contract, buy, sell, brew; (2) a turn-boundary
  autosave snapshots the whole dungeon into
  `data["suspended_dungeon"]` (versioned, every field derived from
  `start_game()`'s reset block) — the snapshot is at most one turn
  stale; (3) tab-close / visibility-change via JavaScriptBridge
  (guarded, never crashes headless or non-web). Continue on the title
  screen offers "Resume Expedition" (single-use, exact state) or
  "Abandon" (= flee: HP/Madness/loot sync, no reward, contract stays
  active). Version mismatch discards the snapshot with a village
  message; old saves backfill to null. The snapshot clears on win /
  lose / flee / ending / new game. Bed-save (Inn) is kept alongside.
- **Dialogue (§3)** — 17 new lines with final text from the design:
  Dunn D6–D13, Mara M8–M10, Thom T6–T7, Lena L3–L4, Bram B3–B4, plus 4
  new condition keys (`story_quest`, `story_act`, `story_ending`,
  `story_surrendered_gte` — D9 uses `story_surrendered_lt: 2`). Anchor
  lookup is now lost line > ending line > normal line. No new NPCs.
- **Polish (§5)** — tap-to-confirm audit: surrender always confirms;
  the resume prompt IS the abandon confirm; taking a new contract
  confirms only when the active contract has progress (its dungeon was
  entered) — "Abandon <contract> and take <new>?", otherwise no
  confirm. Verified at 1280×720 by screenshot: Story line (one label),
  Standing block (top of the contracts scroll, first card visible),
  ending screen and resume prompt fit with no overflow; the dungeon
  HUD does NOT show the Story line (the contract name is the
  objective). Known pre-existing layout debt, NOT introduced by Phase
  4: the village screen already scrolled at the base commit (4e2837c)
  — the item row sits below the fold even without the Story line; the
  design's prescribed fix is to shorten the objective text, not to
  rebuild the village, so this was left as-is and is recorded here.
- **New autotests** — `--autotest-story` (full quest chain, gates,
  surrender + standing, re-earn, objective lines),
  `--autotest-ending` (finale winnable by the scripted S7 player,
  popup buttons at surrendered 0/1/2/3, "Not yet" re-opens via Dunn,
  both endings end-to-end, Keep Playing / New Run),
  `--autotest-suspend` (snapshot round-trip, single-use resume,
  abandon = flee, version mismatch, old-save backfill, save-on-
  mutation). `--autotest-balance` gains the S7 arena variant and a
  story-contract step in the economy trace; `--autotest-dialogue`
  covers the new lines + keys; `--autotest-progression` regresses
  story-ignored play. 26 autotest modes total (25 from Fase 4 + the
  Flaming Jump fix below).

## UI polish (7 Dec 2026)

- **Central theme (`scripts/ui_theme.gd`)** — one palette for the whole
  game (fog #14121A, panel #211D28, parchment #E8DCC0, bronze #8C6B4A,
  olive #4A5240, stone #5A5468, gold #C9A227 as the single accent for
  titles/borders, blood #A63A2E for HP/danger only); no hex literals
  scattered through `main.gd` anymore. Panels are sharp (0–2 px
  radius) with 2 px bronze borders; dividers are a 1 px bronze line
  with a gold diamond; grid 8 px, panel padding 16 px.
- **Fonts (`fonts/`, SIL OFL 1.1)** — Cinzel (titles + buttons, static
  wght 600/700 instances) + Spectral (body). No text below 14 px, no
  button below 44 px tall. The S7 passive list scrolls inside the
  ability strip instead of running past the viewport bottom.
- **Screens** — title (gold Cinzel + tagline + START primary), village
  (icon-chip stats card + visual board: 12 tappable objects, walk/dash,
  Depart gate primary), dungeon HUD (olive SP bar,
  muted-violet Madness bar, gold Wait primary, framed buttons),
  contracts/shop/brew as framed cards with dividers, dialogue +
  victory + ending letters on parchment, settings with iron sliders.
  Mechanics, balance, numbers, content text, viewport, Fullscreen
  button and save/load are unchanged.
- **Verification** — check-only 0 error, 24/24 autotests PASS,
  1280×720 Xvfb screenshots read directly for every screen
  (before/after in `game-dev/ui-polish/baseline/` + `after/`).

## UI simplify + scroll fix (7 Dec 2026, `3fd8a10`)

Klein (from his phone, Chrome landscape fullscreen): "gabisa scroll"
+ UI too much text / cramped. Both fixed in this round.

- **Scroll diagnosis (proven by code + `--autotest-scroll`)** — every
  screen is a `ScrollContainer` whose content is ~100% Buttons and
  Labels, both default `MOUSE_FILTER_STOP`: a drag starting on a
  Button/Label is consumed by that control and the ScrollContainer
  never sees it, and on a phone there is practically no empty area to
  start a scroll from. `project.godot` sets only
  `emulate_touch_from_mouse=true`; `emulate_mouse_from_touch` keeps
  its Godot 4 default (true). Fix: a screen-level drag handler in
  `_input` (runs before the GUI) that scrolls the `ScrollContainer`
  under the finger on `InputEventScreenTouch`/`InputEventScreenDrag`
  (mouse drags arrive via `emulate_touch_from_mouse`, same path).
  Tap-vs-drag threshold 24 px: short taps still click; a real drag
  scrolls and swallows the release (touch + the emulated mouse release
  — the flag is set when the drag first exceeds the threshold, not at
  release, because Godot dispatches the emulated mouse release before
  its touch release). Covers village, contract board, shop, brew,
  dialogue, settings, story, popup and ending text. Event positions
  arrive in `_input` already in canvas pixels — the engine maps
  viewport → canvas with the stretch transform before dispatch (a
  drag injected at viewport (32, 39) reaches `_input` as canvas
  (640, 500)), so the handler uses them as-is; the same mapping is
  why synthetic autotest input must be injected in viewport pixels
  (see `_stretch_canvas_to_window()`).
- **Village** — the 9-line stats paragraph is now compact icon chips
  (coin+gold, heart+HP, SP drop, eye+Madness+tier, Sequence sprite,
  active contract, digestion, anchors, wounds; acting principle kept
  as one small muted line). Talk row uses NPC portraits. Buttons
  shortened (`Brew`, `Inn — Sleep`, `Divination (1×)`).
- **Contract board → mini quest board** — one dense card per quest
  (enemy portrait + name + short reward line + status/gate line).
  Tap a card → popup with the full mission (description, enemies,
  reward, gate, `TAKE CONTRACT` / `CLOSE`); the popup text scrolls
  if long. A hint line (`Tap a contract for details · ▼ more below
  — scroll`) shows while the board overflows and is not at the
  bottom, so story quest Q2 is never hidden below the fold without
  a hint. Card children are `MOUSE_FILTER_IGNORE` so the tap reaches
  the card. Shop price lines shortened; brew drink requirements in
  4 short lines.
- **Icons** — new pixel icons in `sprites/icons/` (24×24, palette
  from `ui_theme.gd`): coin, heart, SP, Madness eye, contract
  scroll, potion, anchor, wound bandage. Quest cards, Sequence chip
  and Talk row reuse existing sprites (enemy idle, player idle, NPC
  portraits). No emoji, no modern/glossy icons.
- **Popup/ending text layout fix found by screenshot review** — a
  bare `Label` inside a `ScrollContainer` keeps its minimum width,
  which with autowrap on is ~0, so the text collapsed into a
  one-character column (the autotest only checks text content, so it
  passed while the render was unreadable). Fixed with
  `SIZE_EXPAND_FILL` on the scroll + label (same pattern the
  dialogue panel already had), in the popup and the ending panel.
- **Verification** — check-only 0 error all scripts; 25/25
  autotests PASS (24 old + new `--autotest-scroll`, which reproduces
  the bug with the handler off, then proves drag scrolls the board +
  popup, tap opens the quest popup + TAKE works, and a village drag
  does not fire buttons). Drag scrolls 1:1 — a 300 px drag moves the
  board 299 px (verifier probe; the test's raw `MouseMotion`
  injection was removed — it double-scrolled the board in the test
  only, a real phone sends touch and the engine emulates the mouse
  side itself). 1280×720 Xvfb screenshots read directly
  for every changed screen (before/after in
  `game-dev/ui-polish/simplify/before/` + `after/`). Village
  overflows by ~36 px after the chip card (accepted: a small scroll;
  at rest everything fits). Screens still text-dense by design:
  brew (recipe text is the content) and dialogue/ending letters.
- **Honesty: headless CANNOT prove touch scrolling on a real phone.**
  Proven: code review + synthetic autotest + screenshots (content
  visibly shifts after a drag). Phone test for Klein: open the game,
  on the Contract Board drag up/down over the cards — the list must
  follow the finger and a short tap must still open the quest popup;
  same drag test on the village screen. If a drag still does nothing
  on his phone, report exactly which screen and the phone/browser.

## Flaming Jump fix (7 Dec 2026)

Klein (Magician S7, after finishing the game): "flame controllingnya
gabisa berfungsi sebagai arah flaming jump" — fire lit by Flame
Controlling never counted as a Flaming Jump source, only the 2 dungeon
torches did. The design always meant fire to count: `data.gd` says
"Needs fire/a torch on the destination tile" and the design doc says
"Teleport lewat api ke sumber api lain … Butuh api/obor di tile tujuan".

- **Fix (`scripts/main.gd`, `_flaming_jump_targets()`)** — a tile
  adjacent to a burning tile (`flames` dict, turns left > 0) is now a
  valid destination, exactly like torch adjacency. Landing ON a burning
  tile stays forbidden (fire hurts whoever stands on it), same as the
  torch rule — the old code even let a burning tile next to a torch be
  a landing tile, which the fix closes. Hint texts updated ("next to
  a torch or fire"); no damage, cost, range or cooldown of any ability
  changed.
- **Second bug found while verifying (same call path)** — `board.gd`
  drew the targeting highlight by calling `game.flaming_jump_targets()`
  (also `flame_tiles_in_range()`, `illusion_targets()`), but `main.gd`
  only defined the underscore versions; GDScript does not resolve an
  underscore-prefixed method from another script, so arming Flaming
  Jump / Flame Controlling / Illusion spammed "Nonexistent function"
  every frame and drew NO highlight at all (invisible in headless
  runs, which never draw the board). Fixed with three thin public
  wrappers in `main.gd` (listed in the "Public interface for board.gd"
  header comment); the highlight now renders.
- **Verification** — check-only 0 error all scripts; new
  `--autotest-flaming-jump` (run FIRST on the unfixed code: FAIL —
  "tile (1, 4) next to the fire at (1, 3) is not a Flaming Jump
  target", which reproduces Klein's report; after the fix: PASS 3×)
  covers fire-adjacency via the real UI path, the burning tile itself
  excluded, the jump moving the player / −4 SP / cooldown 3, the
  neighbour invalid again once the fire burns out, and torch
  adjacency as a regression. Full suite 26/26 PASS (one
  `--autotest-manual-leave` FAIL in the first sweep, then 3/3 PASS on
  re-run — known combat-RNG flakiness in the scripted S9 clear, not
  caused by this change: the scripted player never uses Flaming Jump
  or Flame Controlling). New `--screenshot-flaming-jump` (2 frames,
  read directly at 1280×720): fire burning with orange highlight
  outlines on every neighbour tile (none on the fire tile itself),
  then the player standing beside the burnt-out fire, log "Flaming
  Jump! You leap through the flames.", SP 8/10, Flaming Jump (CD 2).
- **Honesty: headless CANNOT prove how the fire + jump combo feels on
  Klein's phone** (timing, readability of the highlight at phone
  size, whether the combo reads as a real tactic in a live fight).
  Phone test for Klein: as Magician, light a fire with Flame Control,
  tap Flaming Jump — the tiles beside the fire must light up orange
  and the jump must land there.

## Fullscreen auto-lock landscape (7 Dec 2026)

Klein: "saat fullscreen auto lock ke landskap biar hp ku ga ubah ubah
landskap ke portrait karena miring sedikit" — his phone flipped back to
portrait when tilted slightly while playing fullscreen.

- **Fix (`scripts/main.gd`, `_toggle_fullscreen()` + two helpers)** —
  entering fullscreen now chains `screen.orientation.lock('landscape')`
  onto the `requestFullscreen()` promise (Chrome Android only allows
  an orientation lock while fullscreen is active, so the lock runs
  after fullscreen engages; older browsers returning no promise fall
  back to a direct lock attempt). Leaving fullscreen calls
  `screen.orientation.unlock()`. Feature-detected (`screen.orientation`
  + `lock`/`unlock` checked first) — iOS Safari has no such API, so
  there fullscreen alone applies. A rejected lock is caught and logged
  in JS only, so a failed lock never breaks fullscreen. Chrome also
  releases the lock by itself when fullscreen exits (ESC included);
  the explicit unlock is belt-and-braces. Non-web builds are untouched
  (DisplayServer path, no-op). No other fullscreen behaviour changed.
- **Verification** — check-only 0 error all scripts; full suite 26/26
  autotests PASS; `--autotest-fullscreen` now also calls the lock and
  unlock helpers directly (headless: no JS bridge, no-op, must return
  without error).
- **Honesty: headless CANNOT prove the lock on a real phone.**
  Proven: code path + no errors + autotest. Phone test for Klein:
  tap Fullscreen, then tilt the phone slightly — the screen must stay
  landscape; tap Fullscreen again (or ESC) to leave, then tilt — the
  phone must rotate freely again. If it still flips to portrait while
  fullscreen, report the phone/browser.

## Village board + main menu (7 Dec 2026)

Klein (14:16 WIB): "buat main menu dan desa yang bagus seperti game game
profesional; mungkin kalau susah buat saja UI seperti papan catur, jadi
berinteraksi dengan objek langsung alih-alih dengan tombol atau tulisan."
14:19 WIB: semua interaksi harus berada LANGSUNG DI ATAS PAPAN (Shop,
Dunn, dan lain-lain — bukan panel samping), karakter BERJALAN ke objek
yang di-tap, dan gerak > 1 tile = DASH.

- **Village → visual board (`scripts/main.gd` + `scripts/village_board_bg.gd`)** —
  Tingen is now an 8×4 board (752×240, cobble path + dark grass + faint
  grid, code-drawn in the locked palette), not a button list. 12 objects
  sit directly on the board, each a tappable tile with a pixel sprite
  above its name: Sefirah Castle, Divination, Contract Board, Inn, Shop,
  Brew, Mara, Thom, Dunn, Lena, Bram, and the Depart gate (gold border,
  primary). The icon-chip stats card + Story line stay above the board;
  Use Bandage / Use Sedative / Settings moved to a slim utility row
  below it (inventory + settings, not village places, so they are not
  board objects). Every old function is still reachable — nothing was
  removed: tap Inn → sleep, tap the board → contracts, tap an NPC →
  dialogue, tap Depart → dungeon (warns without a contract).
- **Walk + dash** — tap an object and the player token (Seer/Clown/
  Magician sprite for the current Sequence) walks to the tile in front
  of it (2-frame idle ↔ walk_1 cycle; only idle + walk_1 exist per
  Sequence — no walk_2 was ever shipped, and the 2-frame cycle is
  enough, so no new frames were needed), and the interaction opens on
  arrival. 1 tile = walk (0.17 s/tile, eased); > 1 tile = dash
  (0.09 s/tile + gold afterimage ghosts + a 180 ms freeze on arrival —
  the Pixel FX timing pattern, re-implemented natively in GDScript;
  see below). Worst dash on the 8×4 board is 0.81 s < 1 s. Tap another
  object mid-walk to retarget — the first walk is cancelled and its
  action never fires. Tap an empty tile to walk there with no action.
- **Lena / Bram on the board** — the two anchors now stand in the
  village as NPCs (they were previously only reachable as Visit buttons
  inside Sefirah Castle). Tapping them opens an "anchor talk" popup
  with the same anchor line shown at the Castle (L1–L4 / B1–B4,
  including ending + lost variants) and changes NO game state —
  Madness −15 still only happens via Visit Anchor at the Castle.
  No mechanic, balance, number, content, viewport, font, palette,
  save/load, or Fullscreen/auto-lock behaviour changed.
- **Art (`sprites/village/`, 7 new, PIL, palette-locked)** — inn, shop,
  brew cauldron, contract board, castle tower, divination crystal ball,
  depart gate: 48×48 chunky pixels in the Frenk palette (dark gray /
  brown / olive / cream, gold accent only), drawn by hand in code like
  the Harvester sprite. NPCs reuse the existing portraits; the player
  token reuses the idle/walk_1 sprites.
- **Main menu** — gold Cinzel title + new tagline "A LORD OF THE
  MYSTERIES FAN GAME" over the living TitleArt (moon/stars/fog). Since
  7 Dec 2026 15:08 WIB (Klein: "gaperlu banyak tulisan"): Minecraft-style
  — logo besar (64 px) + satu kolom tombol sempit 360 px di tengah
  (START / CONTINUE / HOW TO PLAY / SETTINGS + baris kecil mute +
  Fullscreen), "Endings found" jadi footer kecil; intro cerita +
  how-to-play + catatan landscape PINDAH ke popup HOW TO PLAY (teks
  sama persis, bisa scroll, tombol CLOSE) — layar utama bersih, tanpa
  blok teks. Refs: `../ui-polish/main-menu-refs.md` (Minecraft / Slay
  the Spire / Hades / Stardew Valley). No mechanic, balance, number,
  content, viewport, font, palette, save/load, or Fullscreen/auto-lock
  behaviour changed.
- **Dressing referensi kedua Klein (Bullet Hell Zombies, @kclustudios) —
  dalam scope, tanpa ubah mekanik** — palet papan digeser hangat-gelap
  (interior kayu gelap), karpet merah redup di jalur bawah, meja + bangku
  kayu berlilin di tile kosong (7,1), kolam cahaya hangat redup dari
  Inn/Shop/Divination, dan kolam cahaya hangat yang mengikuti token —
  keterbacaan karakter TANPA outline putih terang (pelajaran negatif dari
  komentar reel itu: outline terang pada pemain dikritik). Bilah kompas
  dari reel yang sama dinilai TIDAK cocok (papan muat satu layar, kompas
  tanpa fungsi) dan tidak dipakai. Busur tebasan / damage melayang /
  telegraf serangan / pertanyaan Roguelike-vs-Soulslike tetap dicatat
  untuk ronde berikutnya, tidak dikerjakan, tanpa keputusan genre.
  Diverifikasi: check-only 0 error, `--autotest-village-board` +
  `--autotest-scroll` PASS, 3 screenshot papan dibaca ulang
  (idle / mid-walk / mid-dash).
- **Arah dikonfirmasi Klein 14:51 WIB: tetap 2D mirip Stoneshard** —
  reel Bullet Hell Zombies hanya referensi feel/visual untuk arah itu,
  bukan pivot ke bullet hell real-time atau perubahan genre; core
  turn-based grid tetap. Patokan ronde berikut (combat feel):
  tebasan snappy, angka damage melayang, serangan musuh ditelegrafkan
  di grid. Tidak ada perubahan scope ronde ini.
- **Pixel FX assessment (read-only, NOT installed)** — Klein's reel was
  the "Pixel FX" pack (patch-gg/pixelfx, MIT, 244 code-based effects).
  Read the repo: the `moves` category (incl. dash strike) and the acted
  timing data (wind-up → freeze ~0.14 s on contact → recover) fit this
  task, and Godot use would be sprite-sheet export
  (`node tools/render.mjs <id> --sheet`). No pixelfx code was cloned,
  copied, or installed — the dash only adapts the pattern (gold
  afterimage trail + 180 ms arrival freeze) written from scratch in
  GDScript, because the need was far smaller than a Node render
  pipeline. If real fire/explosion/chest/coin effects are ever wanted,
  that export path is documented in
  `game-dev/ui-polish/village-board-refs.md`.
- **Verification** — check-only 0 error all scripts; full suite 28/28
  autotests PASS (incl. new `--autotest-village-board`: all 12 objects
  exist + tappable via the real tap path; 1-tile Shop walk is not a
  dash; 3-tile Contract Board dash leaves a gold trail; Inn sleep
  restores HP; Mara dialogue opens; Lena anchor talk changes no state;
  retarget Divination→Brew cancels the first walk with no leaked
  action; empty-tile walk opens nothing; Depart/Divination without a
  contract warn; worst dash 0.81 s). `--autotest-scroll` (4b) now waits
  for the walk to finish before asserting navigation (bounded 4 s wait
  — the assertion is unchanged, only the wait). 1280×720 Xvfb
  screenshots read directly: title, village, mid-walk frame, mid-dash
  frame (gold ghosts visible), shop, brew, contracts, Mara dialogue,
  Sefirah Castle, village-after-Inn-sleep. The village screen now fits
  in 720 px without scrolling (the old ~36 px overflow is gone).
- **Honesty: headless CANNOT prove the feel of tap-to-walk + dash on
  Klein's phone.** Proven: synthetic tap path + walk/dash state +
  screenshots (token mid-walk, ghosts mid-dash). Phone test for Klein:
  tap the Shop (1 tile — short walk, no trail), then tap the Contract
  Board (far — dash: faster + gold trail + brief pause on arrival),
  then tap Brew while walking to something else (must retarget, the
  first action must not open). If the walk feels slow, the dash trail
  is invisible, or a tap opens the wrong thing, report exactly which
  object and what happened.

## Combat feel: per-attack projectiles + animated pixel fire (7 Dec 2026)

- **Combat feel — per-attack projectiles + animated pixel fire (Tugas 2)** — Klein (15:08 WIB): "tambahkan efek proyektil masing masing item dan animasi untuk api pixel ya semuanya sesuaikan gayanya aja." Air Bullet = pale air swirl, Paper Dagger = spinning white paper dagger, Flame Controlling = fireball; melee = steel arc + red trail, enemy slashes coloured per attacker type; Flaming Jump leaves ember bursts at both ends, Illusion a pale shimmer. Flame/torch sprites redrawn as two distinct pixel shapes (tall flame vs short+wide + detached ember) with staggered per-tile flicker + rising embers. Visual only — no damage, cost, range, cooldown, or mechanic changed; no enemy ranged attacks exist (all enemies are melee), and shields/info abilities (Spirit Vision, Divination, Damage Transfer, Paper Figurine) deliberately get no projectile. Verification: check-only 0 error, 30/30 autotests PASS (incl. new `--autotest-projectiles`), 1280×720 Xvfb screenshots read directly (air-bullet / paper-dagger / slash mid-flight, fireball + flame frames A/B). Headless CANNOT prove the feel on Klein's phone — playtest: fire Air Bullet and watch the swirl cross the board; light a fire and watch it flicker; check the slash reads on a small screen.
- **Dungeon HUD ala Stoneshard (Tugas 3)** — Klein (15:12 WIB): "menu dalam dungeonnya dibuat seperti ui ingame stoneshard biar clean dan ga dikiri doang, skillnya dibuat icon dan bar darah lain lain buat aja mirip ui stoneshard ingame." Riset dulu dari screenshot Stoneshard asli (bar vital + hotbar icon bernomor di bawah, log kiri bawah, quest kiri atas — lihat `../ui-polish/dungeon-hud-refs.md`): bar bawah (16,552, 1248×160) = portrait Seer/Clown/Magician + bar HP (merah darah) / SP (olive) / Madness (violet redup) dengan angka di kanan tiap bar + deret 8 icon ability pixel baru 44 px (`sprites/icons/ability_*.png`, palet Frenk: mata Spirit Vision, belati kertas, swirl udara, panah tukar, api+lompat, boneka kertas, api, ilusi ganda) + Wait (gold) / Flee–Leave / Restart / Mute; kolom kanan (752..1264) = panel Contract + FOES (daftar musuh + intent Danger Intuition+) + LOG + PASSIVES (scroll sendiri) + wounds/items + hint — tidak ada lagi dua blok info berbagi satu kolom sempit. Nama pendek + biaya SP/CD/ACTIVE di bawah tiap icon, tooltip = nama + efek + biaya, icon yang di-arm berbingkai emas, baris status di atas icon menampilkan hint targeting / Spirit Vision aktif. BONUS: overlap lama teks passive vs baris "Danger Intuition+" terperbaiki sebagai efek samping — intent pindah ke panel FOES, passive punya panel sendiri. Tidak ada mekanik, balance, angka, atau alur berubah; semua fungsi HUD lama tetap ada (Spirit Vision, Wait, Flee/Leave, Fullscreen, log, intent, wounds, passive). Verification: check-only 0 error, 31 mode autotest (incl. new `--autotest-dungeon-hud`: 8 slot icon + tooltip + nama + biaya, bar vital 30/30 14/14 5/100, panel FOES/LOG/PASSIVES tidak beririsan, klik icon asli arm/cancel/fire Spirit Vision + Wait majukan giliran), 1280×720 Xvfb screenshots read directly (S9 1 icon, S7 8 icon + Air Bullet armed, dungeon clear + Leave Dungeon). Headless CANNOT prove keterbacaan icon/bar di HP nyata — playtest: tap tiap icon, baca nama + biaya di layar kecil, cek bar vital sekilas saat bertarung.
- **Desa jadi environment + tanpa border (Tugas 4)** — Klein (16:04 WIB, + screenshot HP 16:02 WIB): "Masih ada border border pada POI di desa, dan tampilannya ini dibenerin biar jadi kayak desa beneran lagi lagi UInya tolong dibuat seperti game game diluar sana, dan implementasikan skill skill mu untuk game ini semaksimal mungkin." Latar papan ditulis ulang (`scripts/village_board_bg.gd`): bukan lagi grid/checker/bingkai bronze — tanah rumput organik + jalan tanah berliku (jalur utama bawah + gang vertikal, tepi organik dari lingkaran tumpang tindih) + karpet merah usang + 2 pohon + pagar pendek + meja/bangku/lilin/tong di tile kosong (7,1) + 2 obor berkedip di tepi jalan + kolam cahaya hangat di bawah tiap bangunan + bayangan tanah di bawah tiap objek + kabut tipis bergerak pelan + vignette — semua digambar dari kode, deterministik (hash, tanpa RNG), palet Frenk terkunci. Semua 12 tombol objek kini `StyleBoxEmpty` di semua state (normal/hover/pressed/disabled/focus): tidak ada frame/border gaya tombol di POI mana pun, termasuk Depart (dulu berbingkai emas — kini dibedakan lewat label emas). Sprite diperbesar (bangunan ~38 px dari 28 px, NPC ~27×38 px, NEAREST), label nama jadi nameplate mengambang (teks + bayangan gelap, tanpa panel), seleksi lewat glow kolam cahaya lembut (hover 0.5, objek dituju 0.85, bertahan sampai objek lain di-tap) — bukan frame. Grid 8×4, tile objek/stand, jalan/dash + jejak + freeze 180 ms, semua interaksi, chip statistik + Story line, dan baris utilitas TIDAK BERUBAH. Skill yang dipakai (baca saja, tanpa menjalankan/menginstal/mengubah `.claude/skills/`): game-ui-ux, game-feel, level-design, create-game-assets, godot-tilemap, godot-ui-control, godot-2d-movement, rpg, roguelike; godot-shaders dibaca lalu ditolak (kabut/cahaya cukup lewat alpha `_draw`, shader over-engineering untuk papan 752×240 + risiko export web). Detail + skill per skill: `../ui-polish/village-environment/VILLAGE-ENVIRONMENT.md`. Verification: check-only 0 error, 31 mode autotest PASS (incl. seksi (11) baru di `--autotest-village-board`: semua objek StyleBoxEmpty di semua state, tanpa PanelContainer ber-frame di dalam papan, tiap objek punya label + glow seleksi; `--autotest-balance` sempat FAIL 1× di suite lalu PASS 3/3 saat diulang — flake RNG economy trace, kode combat tidak disentuh ronde ini), screenshot Xvfb 1280×720 dibaca langsung (idle/walk/dash: desa terbaca sebagai adegan, semua label terbaca, glow target menyala di Shop/Contract Board, jejak dash utuh). Headless CANNOT prove keterbacaan label tanpa frame + rasa suasana di HP nyata — playtest: buka desa di HP, cek semua nama terbaca sekilas, tap tiap objek, nilai apakah desa terasa seperti desa beneran.

- **Status Effects, Langkah 1: api menyebar (7 Des 2026)** — Klein menyetujui desain 7 Des 2026 16:16 WIB (semua 10 keputusan §7 = rekomendasi desain; desain: `../status-effects-design/STATUS-EFFECTS-DESIGN.md`, skill CapyEmber). Status baru di musuh: `burning` (sisa giliran 0–2). Musuh yang kena damage api dari tick tile mendapat burning 2 giliran (refresh bila kena api lagi); tick burn di awal giliran pemain — SEBELUM tick api tile, jadi musuh yang baru kena api tidak langsung kena tick burn di giliran yang sama — 2 dmg (revisi fire-only, 7 Des 2026 23:43 WIB: 3 → 2), sisa giliran −1, di 0 status hilang (log "The fire on the Brigand dies out."). Musuh dengan burning yang mati (dari damage APA PUN) menyulut 3 musuh hidup terdekat dalam radius Chebyshev ≤ 3 — tiap yang tersulut langsung kena 5 damage (ignite, BARU di revisi fire-only) — (seri → HP terendah dulu, lalu urutan scan; log "The burning Brigand bursts into flame — the Wraith catches fire! (-5 HP)"), dan rantai berlanjut bila yang tersulut mati (termasuk oleh ignite). Obor TIDAK membakar; TIDAK ada status burn di pemain (pemain di tile api tetap 3 dmg tanpa status); Flaming Jump tidak menambah burn; sebar TIDAK PERNAH mengenai ilusi atau halusinasi; musuh burning tetap terpancing Illusion. UI (§4 desain): ikon baru `sprites/icons/status_burn.png` (api oranye redup 12×12, palet Frenk; fallback code-drawn bila hilang) + angka sisa giliran di atas HP bar musuh, berkedip pelan sebagai telegraph (JANGAN pakai outline — cincin merah sudah dipakai Danger Intuition); teks status di panel FOES ("Brigand HP 8/8 · Burning 2t"); log hanya untuk payoff (sebar, status hilang); tooltip Flame Controlling + "Light fire on 1 tile (3 damage/turn to anyone standing on it). Enemies that die while burning ignite the 3 closest enemies for 5 damage and set them burning (2 damage/turn, 2 turns)."; warna api di `ui_theme.gd` (`BURN`/`BURN_TEXT`). Status masuk snapshot `suspended_dungeon` (field `burning` per musuh; snapshot lama tanpa field backfill ke 0, TANPA bump versi) dan hilang saat dungeon selesai. TIDAK berubah: Air Bullet (8 dmg / 3 SP / range 4 / CD 2), Flame Controlling (2 SP), wounds/Madness/ending/cerita, damage/lama api tile (2 giliran, 3 dmg). OUT OF SCOPE langkah ini (Langkah 2): bleed, racun, Hemlock Oil, ability/musuh/kontrak baru, SFX baru. Verification: check-only 0 error semua script; 32/32 autotest PASS di sweep akhir (31 lama + baru `--autotest-status-effects`, yang membuktikan semua kasus §1.4 desain: tile api menyulut, tick 2 dmg × 2 lalu hilang, ignite 5 saat sebar, sebar ke 3 terdekat — bukan yang ke-4 / di luar radius — via kill langsung dan via melee, obor tidak membakar, pemain di api 3 dmg tanpa status, rantai sebar, suspend round-trip + backfill, ilusi tidak tersulut + tetap memancing, Flaming Jump tanpa burn, FOES/tooltip/ikon, Air Bullet tetap 8/3/4/2; di satu sweep `--autotest-manual-leave` dan `--autotest-lore` sempat FAIL 1× lalu PASS 5/5 dan 3/3 saat diulang, dan `--autotest-lore` FAIL dengan pesan sama 1× dari 3 run di base `c8c6464` via git stash — flake RNG combat yang sudah dikenal, bukan regresi); screenshot Xvfb 1280×720 dibaca langsung (`--screenshot-status-effects`, S7: pip api + angka "2" di atas 2 musuh, FOES "Burning 2t" ×2, log sebar terlihat, tanpa overlap/teks terpotong). Headless CANNOT prove rasa sebar di pertarungan gerombolan nyata di HP Klein — playtest: sebagai Magician, nyalakan api di tengah gerombolan Clear the Ruins, bunuh satu Brigand yang terbakar, dan nilai apakah api terasa seperti jawaban gerombolan (bukan sekadar DoT).
- **Status Effects revisi fire-only: api tick 2 + ignite 5 (7 Des 2026)** — Klein (23:43 WIB) memilih "Rilis api revisi saja" setelah arena revisi paket utama GAGAL (racun 7,0 = bleed 7,0 di (b); racun 5,0 = bleed 5,0 di (c)). HANYA angka api yang dirilis dari branch `status-revision-unreleased` (commit `4559178`): tick burn 3 → 2, BARU ignite +5 damage langsung saat musuh tersulut sebar (rantai bila ignite membunuh); tile api tetap 3 dmg; tooltip Flame Controlling diperbarui (§1.5 `../status-effects-design/STATUS-EFFECTS-REVISION.md`). Bleed dan racun TIDAK dirilis — tidak ada kode Langkah 2 di main (tidak ada Hemlock Oil, stack/burst bleed, pelemahan outgoing, atau pip racun/bleed). Tradeoff yang diketahui Klein: arena S7 (wounds off, 10 run/sel) — (a) gerombolan 5,0 (api lama 7,0), (b) Magician+Wraith 8,0 = base (api lama 6,0 — memburuk), (c) Guardian 6,0 = base; kolom racun/bleed = base di ketiga pertarungan (policy jatuh ke rotasi base). Verification: check-only 0 error semua script; 33/33 autotest PASS di sweep akhir (termasuk `--autotest-status-effects` fire-only + `--autotest-balance` dengan STATUS ARENA baru: api 5,0/8,0/6,0, racun/bleed = base); screenshot Xvfb 1280×720 dibaca langsung (`--screenshot-status-effects`, S7: FOES "Brigand HP 1/8 · Burning 2t · Wraith HP 1/8 · Burning 2t", log sebar "(-5 HP)", item row hanya Bandage/Sedative — tanpa tombol Hemlock Oil, tanpa overlap/teks terpotong). Headless CANNOT prove rasa api revisi di HP Klein — playtest: sebagai Magician, nyalakan api di tengah gerombolan Clear the Ruins, bunuh satu Brigand yang terbakar, dan nilai apakah kematian terbakar terasa lebih menyakitkan (dan apakah boss Magician terasa lebih alot).
- **Mode Admin/Tester + efek jalan/dash di battle dungeon (7 Des 2026)** — Klein (19:56 WIB): "coba buat mode admin untukku biar bisa switch sequence buat ngetestngetest, dan oiya karakter jga diberikan efek jalan dan dash saat battle mode di dungeon." (1) TESTER: tombol kecil "TESTER" di title screen (sebaris mute/fullscreen), di Settings, di baris utilitas desa, dan di HUD dungeon — membuka panel MODE TESTER — ADMIN. Switch S9 Seer / S8 Clown / S7 Magician. Yang DI-SET: Sequence, Max HP/SP (S9 20/10 · S8 25/12 · S7 30/14 — rumus Sequence-up sungguhan), HP/SP penuh, Digestion 0%, Divination count 0. Yang TIDAK berubah: Madness, gold, items, characteristics, ritual progress, wounds, story/quests. Di dungeon (giliran pemain saja) run berjalan ikut berubah: hotbar + portrait + moves_left (S9 = 1, S8/S7 = 2) dibangun ulang, targeting dibatalkan; musuh yang sudah spawn TIDAK di-rescale (ekspedisi baru scale ke Sequence baru). Switch DIBLOKIR selama ada suspended expedition (Resume/Abandon dulu — resume membaca Sequence dari save) dan selama giliran musuh/animasi jalan. Sequence semula dicatat sekali (`tester_original_sequence`); tombol "End tester mode" muncul bila sudah kembali ke Sequence semula. Badge "TESTER" terlihat: "· TESTER" di chip Sequence desa, "◆ TESTER — S7 Magician" emas di HUD dungeon, "TESTER ★" di tombol. (2) Jalan/dash battle: gerak pemain di dungeon kini beranimasi dengan timing dan pola yang SAMA dengan papan desa — 1 tile = jalan (0.17 dtk/tile, ease smoothstep, 2-frame idle↔walk_1 step 0.11 dtk), 2 tile via move preview = dash (0.09 dtk/tile, linear, jejak afterimage emas tiap 0.06 dtk alpha 0.55 life 0.3, freeze 180 ms saat tiba); wading di air selalu jalan (bukan dash). HANYA animasi: biaya move, ekonomi giliran, aturan tile, dan giliran musuh TIDAK BERUBAH — posisi logika pindah langsung, yang dianimasikan hanya posisi render + frame (sprite walk_1 yang sudah ada); input diblokir selama animasi; `_end_player_turn()` tepat sekali setelah animasi + freeze selesai, jadi giliran musuh tidak pernah jalan di tengah animasi. Flaming Jump tidak tersentuh (tetap teleport + ember burst). Verification: check-only 0 error semua script; 34/34 autotest PASS (32 lama + baru `--autotest-admin` dan `--autotest-battle-walk`); screenshot Xvfb 1280×720 dibaca langsung (`--screenshot-admin`: panel admin + HUD S7 8 icon + badge TESTER; `--screenshot-battle-dash`: token mid-dash + jejak emas — pada 1.0x, 1 dari 2 run Xvfb terlewat jendela dash 0.18 dtk, jadi mode screenshot memakai 0.7x yang stabil 3/3; di game nyata dash tetap 1.0x). Headless CANNOT prove rasa kecepatan jalan/dash + tap-target panel admin di HP Klein — playtest: sebagai S8, buka preview dan jalan 2 tile (dash + jejak + freeze harus TERASA, bukan sekadar terlihat); tap TESTER di title, switch ke S7, cek hotbar + badge; nilai apakah panel admin cukup besar di layar kecil.

- **Polish UI + visual (7 Des 2026)** — Klein (21:39 WIB): "Mantap gamenya, gameplay sudah bagus, tinggal rapihin ui dan visual aja." Audit 16 temuan dari screenshot Xvfb 1280x720 (before/after di `../ui-polish/polish-round/`). (1) Scrollbar bergaya akhirnya render — akar masalah: StyleBoxFlat tanpa margin membuat lebar bar 0 px; `style_scrollbar` kini pin min width 10 px, jadi grabber perunggu terlihat di HOW TO PLAY, PASSIVES, ending, popup, shop, brew, contracts. (2) Scrim hitam 0.55 di belakang semua modal (ending, popup, settings, admin, dialogue) — teks latar tidak lagi menumpuk di tepi. (3) Popup dapat petunjuk "▼ Scroll for more" (hanya bila isi meluber, hilang saat sampai bawah — dipoll di `_process` karena ScrollContainer tidak memancarkan `value_changed` untuk scroll wheel/programatik). (4) Shop 220->420 px (5 kartu penuh), brew 150->180 px + scrollbar bergaya, ending 200->400 px (3 paragraf + baris stats muat tanpa scroll), popup cap 340->380. (5) Desa: kartu stats tanpa bingkai (`frameless_style` lewat tema terpusat), token + cahayanya pindah di bawah tombol objek sehingga nameplate selalu terbaca, tanah/rumput sedikit lebih terang + kolam cahaya 0.16->0.22 + obor 0.14/0.10->0.18/0.13 (hue tetap, palet Frenk). (6) Jejak dash battle + desa: tint emas terang (1.0, 0.88, 0.45) + cakram cahaya emas di bawah tiap jejak + kolam cahaya pendamping di desa — tint emas gelap lama dikali sprite gelap jadi noda gelap; timing/life 0.3 TIDAK berubah. (7) Bottom bar dungeon: ikon + label status di tengah (S9 tidak lagi kosong di kiri); ikon Flaming Jump digambar ulang (panah krem ke atas di dalam api) agar beda dari Flame Control (salib krem). (8) Pip burn 12->16 px + cakram gelap + angka 13 px. (9) Label pesan kosong admin/sefirah disembunyikan (ruang mati ~70/60 px hilang). (10) Harness: screenshot-abilities/dungeon-hud kini set vital S7 benar (30/30, 14/14). Game feel (@game_feel_prompts, referensi baca-saja, ditulis ulang native — tanpa salin kode/download/beli): dash ease-out kuat (1-(1-q)^2.2, DURASI tetap 0.09 dtk/tile), ghost 0.06->0.025 dtk + fade 0.28 dtk, stretch/squash dash (lebar ~1.6x tengah -> 0.8 tiba, spring back selama freeze; pivot kaki), spark burst 6->12 + gravitasi, debu 4->5, shake decay kuadrat, kilat putih + squash 1.2/0.85 saat kena hit (melee, proyektil, serangan musuh — simetris), damage number pop ~150% (0.15 dtk). DITOLAK dengan alasan (detail di `../ui-polish/polish-round/AUDIT.md`): mint (palet), smear frame, flame trail, tilt/zoom/lead kamera + slow-mo (tidak ada sistem kamera; slow-mo ubah timing), catch-up ghosts, knockback, speed lines, skid lean 22° + spark (debu + freeze sudah menandai tiba), hit stop (resolusi serangan sinkron — await berisiko merusak giliran), damage number ttl 0.9 dtk dipertahankan (keterbacaan turn-based), teleport collapse, armored hit/BLOCK (tidak ada sistem armor), explosion/shockwave (tidak ada event ledakan), segmen pale heal HP bar (HP tidak pernah naik saat board dungeon terlihat — heal terjadi di desa), boss intro + finish line (fitur baru, bukan polish), sword swing (busur yang ada sudah disengaja). TIDAK berubah: semua angka/mekanik gameplay (biaya, damage, cooldown, range, ekonomi, spawn, giliran, angka status effect). TIDAK diperbaiki: ruang mati FOES/LOG saat isi pendek + kartu kontrak (geometri tetap/desain), label pesan kosong shop/brew/village/contracts/title (cadangan 1 baris supaya layout tidak melompat). Verification: check-only 0 error; 34/34 autotest PASS di sweep akhir (34 mode; `--autotest-balance`, `--autotest-manual-leave`, `--autotest-lore` sempat FAIL 1x lalu PASS 3/3 saat diulang — flake RNG yang sudah dikenal, balance terbukti gagal 1/3 juga di base `a3eeaf7` via git stash; satu bug nyata tertangkap suite: `get_child_index` tidak ada di Godot 4 — diganti `get_index()`); screenshot Xvfb 1280x720 dibaca langsung (29 layar before/after + slash/air-bullet baru: scrollbar perunggu terlihat, scrim meredupkan latar, shop 5 baris penuh, ending 3 paragraf + stats, jejak emas rapat + token melebar saat dash, kilat + squash + pop "-5" saat hit, pip burn lebih besar). Headless CANNOT prove keterbacaan di layar kecil HP, tap-target label desa, feel gelap/terang desa, dan rasa jalan/dash/hit di HP nyata — playtest: buka di HP Klein, cek HOW TO PLAY + PASSIVES bisa discroll, desa terasa cukup terang, dash 2 tile (jejak emas + melebar + freeze harus TERASA), dan pukulan (kilat + squash + angka pop).
## Phase 3 changes

- **Wound system (§1)** — enemy attacks that connect can wound (20% +
  5% per point of damage; dodged / Figurine / Damage-Transfer / fire
  hits never wound). 4 body parts (Head / Torso / Arm / Leg), levels
  0/1/2 + bleeding + infection, each with concrete effects: Leg L1
  move cap 1, L2 limp every other turn; Arm L1 −2 damage, L2 −4 +
  Paper Dagger disabled; Torso L1 max HP −5, L2 −10 + SP regen 1;
  Head L1 all Madness gains +2, L2 Disturbed effects below 60 Madness;
  Pain (sum of levels) 4–5 → −1 damage, 6+ → 20% pain shock losing
  the turn; bleeding −1 HP/part at turn start (can kill). Treatment:
  Bandage (8 gold — stops all bleeding + heals the worst part 1 level
  + cures its infection; ends the turn in a dungeon, free in the
  village), Sedative (Madness −10, free action), Inn/Sefirah rest heals
  1 level of every non-infected part + stops bleeding. Sequence up does
  NOT heal wounds. Leaving a dungeon with untreated wounds: 25%
  infection chance (rises 1 level, rest cannot heal it — needs a
  Bandage). Wounds are in the save (`data["wounds"]`, old saves backfilled).
  UI: WOUNDS block + Pain line in the dungeon side panel, ITEMS row
  (Use Bandage / Use Sedative), wound summary in the village, red
  WOUNDED popup + shake when a wound happens.
- **Flooded Sewers (§2)** — new dungeon type `"selokan"` (3 templates:
  Channel, Pools, Flooded Floor). Water is difficult terrain (stepping
  on it spends all remaining moves; Water Breath + Soft Bones at
  Magician S7 → water costs 1 normal move); fire cannot be lit on
  water; Flaming Jump cannot land on water; Illusion can be placed on
  water; enemies ignore the water cost; torches only on dry tiles;
  move preview is cost-aware (dry = 1, water = remaining moves, Water
  Breath = 1) with wading markers. New contract **Clear the Sewers**
  (Nighthawks, [rat, lavos_squid, wraith], 50 gold + 1 Star Crystal).
- **Pixel-art sprites (§3)** — the board now draws real sprites
  (Frenk style, locked 16-color palette, 20×28 characters / 20×20
  tiles, NEAREST filter, Y-sort, left-facing via scale.x = −1). 27
  static files (3a) + 3 walk frames (player Seer/Clown/Magician
  walk_1); all other walk/hover frames fall back to the 1 px code bob.
  HP bars, rings, flash and damage numbers stay code-drawn on top;
  Illusion = player sprite at 0.45 alpha; "?" hallucinations stay
  code-drawn. A missing sprite never crashes — the code-drawn
  placeholder is used instead. Sprite files:
  `sprites/player/` (seer/clown/magician idle + walk_1),
  `sprites/enemy/` (brigand, wraith, rogue_seer/clown/magician,
  wounded_clown, dying_magician, lavos_squid, sewer_rat,
  stone_guardian — all idle; rogues are palette swaps of the player
  sprites), `sprites/tiles/` (floor_a, floor_b, wall, torch_1/2,
  flame_1/2, water_1/2 — procedural, exact palette), `sprites/npc/`
  (mara, thom, dunn, lena, bram). The generation + palette-enforcement
  script is `sprites/_staging/sprite_pipeline.py` (downscale NEAREST,
  quantize to the 16-color palette, transparent background).
  **Godot import settings for sprites: Nearest filter, no mipmaps,
  Lossless compression** (set per texture in the import panel).
- **Your own sprites override the generated ones** — put a PNG in
  `sprites/custom/`, mirroring the generated structure
  (e.g. `sprites/custom/player/seer_idle.png` overrides
  `sprites/player/seer_idle.png`; same for `enemy/`, `tiles/`,
  `npc/`). Same rules as the design doc §3: characters/NPCs 20×28 px,
  tiles/props 20×20 px, transparent background, feet on the bottom
  row, only the 16 palette colors, no baked shadow. Load order per
  sprite: (a) custom file if it exists AND is valid → used; (b)
  otherwise the generated sprite; (c) otherwise the code-drawn
  placeholder — never a crash, never an empty tile. A custom file
  with the wrong canvas size (or an unreadable file) is rejected with
  a warning in the log and the generated sprite is used instead.
  Full instructions are in `sprites/custom/README.md`.
  **Important — web version:** the game on GitHub Pages is built from
  a `.pck` file made at export time, so a new file in `sprites/custom/`
  only appears in the live game AFTER the next export. Flow: put the
  file in the folder → commit + push (or send it to Arrodes) → Arrodes
  re-exports. To remove an override, just delete the file.
- **Volume sliders (§4)** — Settings panel (title screen + utility row
  under the village board): Music + SFX sliders 0–100 (default 100 = the old loudness
  exactly), mute override, [Test Sound], [Close]. Math:
  `effective_dB = BASE + linear_to_db(v)`, v = 0 → −80 dB. Volumes are
  in the save (`music_volume` / `sfx_volume`, old saves backfilled).
  The dungeon HUD keeps only the mute toggle.
- **NPC dialogue (§5)** — Talk to Mara (Innkeeper), Old Thom
  (Shopkeeper) and Sgt. Dunn (Nighthawks) in the village; anchor lines
  from Lena and Bram when visiting an anchor in Sefirah Castle. 25
  lines, with conditions (Sequence, digestion, wounded/bleeding,
  contract done, characteristic owned, Madness, anchor lost). Dialogue
  never changes game state. Portraits are the `sprites/npc/` sprites
  (letter fallback if missing).

**Phase 3 balance data (from `--autotest-balance`, wounds-on variant —
tuning data, no pass/fail):** average wounds per fight 0.92–1.02 overall
(target: a normal dungeon leaves 0–2 wounds). Economy trace unchanged
within loot variance: start 50 gold → Clear the Ruins 113–130 → after
S9 supplements (49 gold) 64–81 → Deliver Goods 106–129 → Rat
Infestation 171–199. **No game balance numbers were changed in Phase 3.**
Note the design doc's §3.4 headline says "44 files / 21 enemy files /
3b +17", but its own file list sums to 50 files (player 9 + enemy 27 +
tiles 9 + NPC 5); the list was implemented, not the headline numbers.
Walk frames: only the 3 player walk_1 frames were generated (the board
code only ever uses walk_1); the other 20 walk/hover files are the 1 px
code bob, as the doc allows for 3a.

## Phase 2 changes

- **Full English** — the game and the repository are now entirely in
  English (this README included). The repository name stays
  `kabut-abu-abu` (not renamed).
- **Sound** — synthesized sound effects + an ambient music loop, made
  in-engine with no external assets. Mute toggle (♪ ON/OFF) on the
  title screen and in the dungeon HUD.
- **Visual juice** — damage numbers, hit flash, screen shake, particles,
  and an improved title screen.
- **Run inheritance** — losing control (Madness 100) ends the run, and
  the next run starts with 1 inherited Beyonder characteristic, so a
  failed run still moves the next one forward.
- **2 new enemies** — Sewer Rat and Stone Guardian.
- **1 new contract** — Rat Infestation (6 contract types total).
- **Wraith sighting** now applies +5 Madness, as its description always
  said.

## Phase 2 balance changes

Balance is now data-driven. The `--autotest-balance` mode runs scripted
fights per enemy type, 20 runs each, logging win rate, average turns,
average HP remaining, and average Madness gained; economy logging is
also collected from the progression path.

Results (`--autotest-balance`, run 3×; combat numbers identical across
runs — the arena is deterministic; gold varies slightly by loot rolls).
The "before" column below is re-measured on this commit (the Phase 2
table's turn counts — 2/3/4 — no longer match current runs, which
measure 3/4/5; HP/Madness match).

| Enemy | Win rate before → after (20 runs) | Avg turns before → after | Avg HP left before → after | Avg Madness before → after |
|---|---|---|---|---|
| Brigand | 20/20 → 20/20 | 3.0 → 3.0 | 18.0 → 18.0 | +13.0 → +13.0 |
| Wraith | 20/20 → 20/20 | 4.0 → 5.0 | 14.0 → 11.0 | +26.0 → +39.0 |
| Rogue Seer | 20/20 → 20/20 | 4.0 → 4.0 | 14.0 → 14.0 | +26.0 → +26.0 |
| Rogue Clown | — → 20/20 | — → 4.0 | — → 12.0 | — → +26.0 |
| Wounded Clown Beyonder | 20/20 → 20/20 | 4.0 → 4.0 | 12.0 → 12.0 | +26.0 → +26.0 |
| Rogue Magician | — → 20/20 | — → 5.0 | — → 2.0 | — → +39.0 |
| Dying Magician Beyonder | 20/20 → 20/20 | 5.0 → 5.0 | 5.0 → **2.0** | +39.0 → +39.0 |
| Lavos Squid | 20/20 → 20/20 | 4.0 → 4.0 | 16.0 → 16.0 | +26.0 → +26.0 |
| Sewer Rat | 20/20 → 20/20 | 3.0 → 3.0 | 19.0 → 19.0 | +13.0 → +13.0 |
| Stone Guardian | 20/20 → 20/20 | 5.0 → 6.0 | 8.0 → **4.0** | +39.0 → +52.0 |

Rogue Clown / Rogue Magician rows were added in the lore-consistency
round (no "before" — new enemy types; their stats mirror Wounded Clown
Beyonder / Dying Magician Beyonder, so the arena numbers match theirs
exactly). The balance autotest now covers 10 enemy types.

Economy (real path, 3 runs): start 50 gold → after Clear the Ruins
117–122 → after buying S9 supplements (49 gold) 68–73 → after Deliver
Goods 112–121 → after Rat Infestation 172–180. (Before: 115–117 →
66–68 → 109–116 → 167–176 — practically unchanged; the buffs touch
no loot or prices.)

**No balance numbers were changed in Phase 2.** The arena is 1v1 with
adjacent spawn — deliberately favorable to the player — so a 100% win
rate there does not prove the real dungeons are too easy (3 enemies,
distant spawns, Madness accumulating across the run). Even in the
favorable arena the toughest foes are close fights: the Magician leaves
the player at 5 HP, the Stone Guardian at 8 HP. Human playtesting is
still needed before any tuning.

## Late-game enemy buffs (skill round: stronger late-game enemies)

Playtest feedback (Klein, reached Magician S7): Air Bullet felt
overpowered *because the enemies were weak* — so no skill was nerfed
(Air Bullet stays 8 damage, 3 SP, range 4, cooldown 2); the late-game
enemies were buffed instead. All changes are in `scripts/data.gd`
(`ENEMY_TYPES`) only; no mechanics changed.

| Enemy | Change | Reason (Air Bullet math: 8 dmg per shot, S7 player 30 HP) |
|---|---|---|
| Dying Magician Beyonder | HP 20 → 24, dmg 5 → 6 | Was killed by Air Bullet + Paper Dagger + Air Bullet on turn 3 while landing only ~2–3 × 5 dmg. Now the same rotation (8+6+8 = 22 < 24) needs a 4th-turn finisher, and 3 hits × 6 = 18 of the player's 30 HP. HP 24 (not 25) is deliberate: at 25 the S9 arena win rate would be 0/20 and the intended S8 matchup (Hunt the Dying Magician, the S8→S7 progression fight) would end at ~1 HP; at 24 the S9 arena still wins at 2 HP and the S8 fight at ~7 HP. |
| Stone Guardian | HP 24 → 30, dmg 4 (unchanged) | Was killed by exactly 3 Air Bullets (24). Now survives 3 Air Bullets (24 < 30); even Air Bullet + Paper Dagger + Air Bullet + Paper Dagger (28) falls short, so a 5th turn is needed. Damage was tried at 5 first: the S9 arena went 0/20 — the player needs 4 attacks (8×4 = 32) but takes 4 × 5 = 20 damage, exactly its full HP, and dies on turn 4. At dmg 4 the arena still wins, at 4 HP. |
| Wraith | HP 14 → 18, dmg 3 (unchanged) | The Magician's guard in Hunt the Dying Magician died to 2 Air Bullets (16). Now survives 2 and needs a 3rd shot or a melee finisher. Damage stays 3: at dmg 4 the S9 ritual fight in `autotest-progression` (melee only, 2 Brigands also hitting) could kill the player exactly on turn 3 (4×3 + 2×4 = 20); at dmg 3 the worst case leaves 3 HP. |

Unchanged on purpose: Wounded Clown Beyonder (HP 16, dmg 4) is the S8
progression target, not a late-game foe — buffing it would shift S8
progression for no late-game gain. Brigand, Rogue Seer, Lavos
Squid and Sewer Rat are early-game enemies and untouched.

Note: the balance autotest still prints "win rate very high — easy for
a tough foe" for the Magician and the Guardian, because that NOTE is
triggered by the 100% win rate alone. The HP-left column tells the
real story: both fights are now decided by 2–4 HP in the player's
favor, in an arena deliberately stacked for the player. The S7
Air Bullet numbers above are calculated from the data (8 damage per
shot), not simulated — the autotest arena uses a scripted S9 player
(melee + Spirit Vision), so the table measures the buffs' cost to a
lower-Sequence player, not the S7 experience itself. Human playtesting
at S7 is still needed to confirm the feel.

## Illusion as a lure (skill round: Illusion rework)

Playtest feedback (Klein, Magician S7): Illusion should be placeable
*around* an enemy so the enemy walks up to it — a lure, not just a
decoy that waits beside the player. Changes, all in
`scripts/data.gd` (`ABILITIES["illusion"]`) and `scripts/main.gd`:

- **Placement range 1 → 3.** Valid targets are the free, reachable
  floor tiles within 3 tiles of the player (BFS from the player, so a
  tile behind a wall with no path around it can never be chosen — the
  illusion cannot be placed through a wall). The targeting highlight
  in `board.gd` follows automatically (it already reads
  `_illusion_targets()`).
- **Lure behaviour.** Each enemy now hunts a target picked by
  `_enemy_target()`: the illusion, when it is closer to that enemy
  than the player is (Chebyshev distance); a tie goes to the illusion
  when the enemy is already standing beside it (the old "attack the
  illusion first" rule). A lured enemy steps toward the illusion with
  the same BFS pathfinding it uses for the player, and attacks it on
  arrival. When the player is closer, the enemy hunts the player
  exactly as before.
- **Unchanged:** 3 SP, lasts 2 turns, vanishes after 1 attack, only 1
  illusion at a time. Slow enemies still only move every other enemy
  turn — including toward a lure. Danger Intuition (red ring, "will
  attack" warning, Danger Intuition+ intent) now ignores lured
  enemies, since they hunt the illusion, not the player.
- **Verified by `--autotest-illusion`** (placement set exact, walls
  block placement, out-of-range tap rejected; lured Brigand walks to
  the illusion and shatters it in 1 hit without touching the player;
  no lure when the player is closer; 3 SP, one at a time, 2 turns).

## Lore consistency (rogue Beyonders scale with the player)

A low-Sequence Beyonder can never beat a higher one in a fair duel, so
the game now enforces it:

- **Rogue Beyonders are always the player's own Sequence.** The rogue
  in Hunt the Wraith is a Rogue Seer at S9, a Rogue Clown at S8, and a
  Rogue Magician at S7 (scaled at spawn in `start_game()`; the S8/S7
  rogues mirror the matching tier's stats exactly — HP 16/dmg 4 and
  HP 24/dmg 6). The ritual S8→S7 is killing 1 Rogue Clown, and the
  Hunt the Wraith reward is a Beyonder Characteristic of the player's
  own Sequence (shown scaled on the contract board, granted scaled on
  victory).
- **Higher-Sequence characteristics only ever come from wounded/dying
  Beyonders, never from a fair duel.** Hunt the Wounded Clown targets a
  Clown gravely wounded after a clash with the Nighthawks, half-mad — a
  shadow of a healthy Sequence 8, which is why a Seer can finish him.
  Hunt the Dying Magician targets a Magician on the edge of losing
  control — and it is gated: only Sequence 8 (Clown) or higher can take
  it (the TAKE button is disabled at S9 with a "Requires Sequence 8
  (Clown)" note, and `_take_contract` refuses it too).
- **Board letters/colors:** rogues are always "Y" — purple (Seer),
  bright orange (Clown), bright sky blue (Magician) — while the bosses
  are "C" dark burnt orange (Wounded Clown) and "M" dark navy (Dying
  Magician), so rogue and boss are easy to tell apart at a glance.
- **Verified by `--autotest-lore`** (rogue scaling at S9/S8/S7, ritual
  S8→S7 after the Rogue Clown falls, the Hunt the Dying Magician gate at
  S9/S8, the scaled Hunt the Wraith reward).

One pre-existing gap this round fixed on the way: the Hunt the Wraith
reward characteristic used to land in the inventory, where brew never
looks — it now goes into `data["characteristics"]` like dungeon loot,
so it can actually be brewed with.

## Systems in the game (Stage 1 + Stage 2 + Stage 3, plus Phase 2)

- **Village of Tingen (hub)** — Contract Board, Shop, Brew Workshop,
  Inn (Sleep = restore HP/SP + SAVE), Sefirah Castle, Divination
  (foretell an expedition 1x, before departing), Depart: Dungeon.
- **Contracts (7 types)** — Clear the Ruins (2 Brigand + 1 Wraith),
  Hunt the Wraith (1 Wraith + 1 rogue Beyonder of the player's own
  Sequence), Deliver Goods to the Neighbouring Village (2 Brigand +
  1 Lavos Squid), Hunt the Wounded Clown (1 Wounded Clown Beyonder +
  1 Wraith), Hunt the Dying Magician (1 Dying Magician Beyonder +
  1 Wraith), Rat Infestation, **Clear the Sewers (Phase 3: 1 Sewer Rat
  + 1 Lavos Squid + 1 Wraith, in the Flooded Sewers)**. One active contract at a time; gold +
  materials as reward on victory.
- **Shop** — buy/sell items from `GameData.ITEMS` (sell price ~½ buy
  price).
- **Brew Workshop** — 3 recipes (Seer S9 canon; Clown S8 & Magician S7
  PROVISIONAL — canon TBD, see `scripts/data.gd`).
- **Sefirah Castle** — Rest 1 night (Madness −30, HP/SP full,
  1×/visit), Save, Visit Anchor (Madness −15, 1 anchor/visit).
- **Dungeon (Stage 2)** — 12×8 portrait grid, generator: 1 "ruins" type
  (3 wall-layout templates, random per expedition) + 1 "village road"
  type (open) + **1 "sewers" type (Phase 3: 3 water templates — Channel,
  Pools, Flooded Floor; water is difficult terrain, torches only on dry
  tiles)**; enemies spawn randomly on reachable floor tiles
  (BFS — a path always exists); 2 torch tiles (Flaming Jump).
  Enemy/player movement pathfinding uses BFS, so nothing gets stuck
  behind a wall.
- **Abilities S9–S7 (Stage 2)** — every ability in `GameData.ABILITIES`
  as a button in the Ability panel (only those matching the player's
  Sequence): Seer — Spirit Vision, Divination, Danger Intuition
  (passive); Clown — Paper Dagger, Danger Intuition+ (passive), Body
  Control (passive); Magician — Air Bullet, Damage Transfer, Flaming
  Jump, Paper Figurine Substitute, Flame Controlling, Illusion, Water
  Breath + Soft Bones (passive, shown only), Paper as Weapons (passive).
  The basic dagger attack (5 damage) remains available at every
  Sequence.
- **New enemies (Stage 2)** — Rogue Seer ("Y", purple, HP 12,
  dmg 3, greedy like a Brigand) and Lavos Squid ("Q", blue-teal, HP 10,
  dmg 2, slow like a Wraith). At S8/S7 the rogue in Hunt the Wraith is a
  Rogue Clown ("Y", bright orange, HP 16, dmg 4) / Rogue Magician ("Y",
  bright sky blue, HP 24, dmg 6) instead — see "Lore consistency" above.
- **New enemies (Stage 3)** — Wounded Clown Beyonder ("C", dark burnt
  orange, HP 16, dmg 4) and Dying Magician Beyonder ("M", dark navy,
  HP 24, dmg 6); both drop the Clown/Magician Beyonder Characteristic
  (the main ingredient of the S8/S7 potions).
- **New enemies (Phase 2)** — Sewer Rat and Stone Guardian.
- **Madness tier effects (Stage 2, §6)** — Restless (30–59): 1 fake
  enemy (hallucination "?") appears, vanishing when attacked; Disturbed
  (60–89): Divination can be wrong (1 false piece of info) + 10% of
  move/attack actions replaced by a random action ("Whispers scramble
  your step..."); Threshold (90–99): thick grey-fog overlay on the board
  + all abilities +5 Madness; 100 = defeat (losing control). Tiers are
  shown in the Madness HUD.
- **Loot (Stage 2)** — Brigand: 5–10 gold; Wraith: 10–15 gold + 50%
  Star Crystal; Rogue Seer: 1 Seer Beyonder Characteristic; Lavos
  Squid: 1 Lavos Squid Blood. Loot is shown in the victory panel and
  goes into state (also on fleeing/losing — collected loot stays yours).
- **Save/Load** — JSON at `user://kabut-abu-abu-save.json` (CONTINUE
  button on the title screen when a save exists).
- **Acting + digestion 0–100% (Stage 3)** — per current Sequence, reset
  to 0 on each Sequence advance; tracked automatically from real actions
  (see "How to advance Sequence" above). Digestion % + principle shown
  in the village HUD and on the brew screen; each increase is logged.
- **Simple ritual (Stage 3)** — S9→S8: kill 1 Wraith; S8→S7: kill
  1 Rogue Clown (the rogue of the player's own Sequence); each within a
  single dungeon, once per advancement.
  Status shown on the brew screen.
- **Drink potion → advance Sequence (Stage 3)** — see "How to advance
  Sequence". A generic popup panel for the warning confirmation, the
  advance/failure result, and losing control (run ends → "Start New
  Run").
- **Losing an Anchor (Stage 3)** — each time you lose by HP 0 in a
  dungeon, there is a 25% chance that one random remaining anchor is
  lost: Madness +10 immediately, safe Madness limit −10/anchor (shown
  in the village HUD + Sefirah: "Safe limit: 90"). A lost anchor can no
  longer be visited in Sefirah. If all three anchors are lost, a special
  warning appears in the log. Losing still caps at Madness 100.
- **Sound & juice (Phase 2)** — synthesized SFX + ambient music loop,
  damage numbers, hit flash, screen shake, particles, improved title
  screen, mute toggle (♪ ON/OFF).
- **Wound system (Phase 3)** — see "Phase 3 changes" above (4 body
  parts, levels + bleeding + infection, Bandage/Sedative, rest healing).
- **NPC dialogue (Phase 3)** — Talk to Mara / Old Thom / Sgt. Dunn in
  the village; Lena / Bram anchor lines in Sefirah Castle. 25 lines,
  condition-based, never changes game state.
- **Volume settings (Phase 3)** — Music + SFX sliders + mute in the
  Settings panel (title screen + village).
- **Pixel-art sprites (Phase 3)** — board units, floor/walls/torches/
  flames/water and NPC portraits are drawn from `sprites/` (Frenk
  style, 16-color palette, NEAREST); custom sprites in
  `sprites/custom/` override the generated ones without code changes.

## File contents

```
kabut-abu-abu/
├── project.godot          # Landscape 1280x720, GL Compatibility
├── main.tscn              # Main scene (Main + Board)
├── export_presets.cfg     # Web (single-threaded) + Linux
├── docs/                  # Web export (served at https://gareui.github.io/kabut-abu-abu/)
├── sprites/               # Pixel-art sprites (Phase 3): player/, enemy/, tiles/, npc/
│   ├── custom/            # YOUR sprites override the generated ones (see sprites/custom/README.md)
│   └── _staging/          # sprite_pipeline.py (palette enforcement) — raw sources removed
├── screenshot-title.png   # Title screen screenshot (Phase 2)
├── screenshot.png         # Dungeon screenshot (Stage 2)
├── screenshot-village.png # Village of Tingen screenshot (Stage 3: digestion + safe limit + anchors)
├── screenshot-abilities.png # Magician S7 dungeon screenshot + Ability panel
├── screenshot-brew.png    # Brew screenshot (Stage 3: digestion 100%, ritual complete, DRINK button)
└── scripts/
    ├── data.gd            # GameData: static data (items, recipes, contracts,
    │                      #   abilities, anchors, Madness tiers, enemy types)
    ├── dialogue.gd        # GameDialogue (Phase 3): NPC dialogue lines + conditions
    ├── state.gd           # GameState: player state + JSON save/load
    ├── audio_manager.gd   # AudioManager: music/SFX, volume API (Phase 3)
    ├── main.gd            # Screen + dungeon combat engine
    └── board.gd           # Portrait board rendering (grid, units, fog, sprites)
```

## Interface for Stages 2 & 3 (read this first before continuing)

**`GameData` (class_name, consts only):**
- `ITEMS[id]` → `{name, desc, buy, sell}` — `buy = 0` = not sold in the shop.
- `RECIPES[id]` → `{name, sequence, result, ingredients, desc}`.
- `CONTRACTS[id]` → `{name, desc, reward_gold, reward_items, dungeon, enemies}`.
  `enemies` = list of types from `ENEMY_TYPES` (used by `start_game()`).
- `ABILITIES[id]` → `{name, sequence, cost_sp, range, cooldown, damage,
  effect, limit, passive}` — numbers from §4 of RENCANA-PROGRESI-LOTM.md.
- `ANCHORS` → 3 starting anchors. `MADNESS_TIERS` → 5 levels (§6).
- `ENEMY_TYPES[id]` → `{name, hp, dmg, slow, drops, desc}`.

**`GameState` (class_name, RefCounted, no nodes):**
- `st.new_game() -> Dictionary`, `st.save() -> bool`, `st.load() -> bool`,
  `GameState.save_exists() -> bool`.
- `st.add_gold(n) -> bool` (fails if gold would go negative),
  `st.add_item(id, n)`, `st.has_item(id, n) -> bool`,
  `st.take_item(id, n) -> bool`, `st.get_item_count(id) -> int`.
- Field `st.data`: `hp, max_hp, sp, max_sp, madness, gold, sequence,
  pathway, digestion, inventory, anchors, characteristics,
  active_contract, sefirah_rest_used, sefirah_anchors_used,
  contracts_done, ritual_done, divination_count`.

**`main.gd` (Main, Node2D):**
- Screen: `var screen` (`title|village|dungeon|shop|brew|contracts|sefirah`),
  `show_screen(name)` — one screen active; refresh per screen
  (`_refresh_village/_refresh_shop/_refresh_contracts/_refresh_brew/
  _refresh_sefirah`).
- Combat (board.gd interface): `TILE=56, GRID_W=12, GRID_H=8,
  BOARD_ORIGIN=(24,210)`; `walls/player/enemies/phase/hover_tile/
  spirit_buff`; `is_wall/enemy_at/adjacent/chebyshev`.
- `start_game()` — builds combat from `save_state.data` (active contract →
  enemy composition). `_sync_combat_to_state()` — writes hp/sp/madness
  back.
- Actions used in Stages 2/3: `_buy_item(id)`, `_sell_item(id)`,
  `_take_contract(id)`, `_brew_recipe(id)`, `_on_rest_sefirah()`,
  `_on_visit_anchor(id)`, `_use_spirit_vision()`.
- **Stage 3 progression:** `_add_digestion(amount, reason) -> int`,
  `_on_divination_used() -> int` (Seer), `_on_clown_turn_ended() -> int`
  (Clown, called from `_end_player_turn`), `_mark_first_attack()` /
  `_on_magician_first_attack()` (Magician, `prep_done` set by
  `_execute_flame_controlling` / `_execute_illusion` /
  `_use_paper_figurine`), `_ritual_target_for(seq)` /
  `_ritual_done_for(seq)` (ritual marked in `_kill_enemy`),
  `_drink_potion(force_result := "")` (`"success"`/`"fail"`/`""` —
  force only used by autotest), `_on_drink_button_pressed()`,
  `_show_popup(title, text, mode, primary, secondary := "")` +
  `_on_popup_primary()` / `_on_popup_secondary()` (mode:
  `confirm_drink|drink_success|drink_fail|lose_control`),
  `_lost_anchor_count()`, `_safe_madness_limit()`,
  `_anchor_status_text()`, `_acting_principle_text(seq)`.
  `player` carries `max_hp`/`max_sp` (rising each Sequence — used by
  `_update_hud` and `board.gd` for the HP bar).
- **How Stage 2 adds a new ability:** add an entry to
  `GameData.ABILITIES`, then add an action button in `_build_dungeon_hud()`
  + a `_use_<ability>()` function following the `_use_spirit_vision()`
  pattern (check `phase == "player"`, check SP, change state,
  `_update_hud()`, `board.queue_redraw()`, `_check_end()`). Targeted
  abilities (Paper Dagger, Air Bullet, Flaming Jump, Flame Controlling,
  Illusion) use `targeting` + `_handle_targeting_click()` + validators
  (`_enemies_in_range()`, `_flaming_jump_targets()`,
  `_flame_tiles_in_range()`, `_illusion_targets()`).
- **How Stage 2 adds a new enemy:** add an entry to
  `GameData.ENEMY_TYPES`, add the type to `CONTRACTS[].enemies`, add
  behaviour in `_enemy_act()` (the `wraith` pattern: `slow` + `skip`),
  add the drawing in `board.gd` `_draw_units()` (letter + colour pattern
  per type).
- **How Stage 2 links a contract to a dungeon:** `CONTRACTS[id].dungeon`
  (dungeon type) + `CONTRACTS[id].enemies` (composition) are read by
  `start_game()`; `_generate_dungeon(type)` picks 1 of 3 "ruins" templates
  (or the open "village road" template), spawns enemies via
  `_pick_spawn_tiles()` (reachable floor tiles only, BFS), 2 torches via
  `_pick_torch_tiles()`.

- **Stage 2 combat (state in `main.gd`):** `torches` (2 torch tiles),
  `targeting` (ability waiting for a tap), `cooldowns` / `once_used`
  (per fight), `damage_transfer_active` / `figurine_active`
  (shields), `flames` (tile -> remaining fire turns), `illusion_tile` /
  `illusion_turns`, `moves_left` (2 with Body Control),
  `hallucination` (fake enemy), `danger_tiles` (red ring),
  `loot_gold` / `loot_items` / `loot_characteristics` (+ `loot_applied`).
  `player["sequence"]` is read from the save when `start_game()` runs.
  `GameState.data` + `divination_used` (1x per expedition; reset when a
  new contract is taken / a contract is completed).

## Stage 2 simplifications vs RENCANA-PROGRESI-LOTM.md (§4/§6)

- **Divination costs no SP in the village** — SP only exists in combat;
  the reading is free, 1x per expedition. A reading contains: enemy
  composition + a picture of the rooms + 2 torches. If Madness ≥60,
  1 enemy name is swapped for another type.
- **Paper Dagger at Magician S7 consumes no paper** (Paper as Weapons);
  at Clown S8 it still needs 1 paper per throw. (The data
  `ABILITIES.paper_as_weapons.limit` still says "Needs paper (item)"
  — meaning: paper remains a relevant item at S8.)
- **Air Bullet: "blast pulls nearby enemies closer" not implemented
  specifically** — every enemy already moves toward the player each
  turn, so the effect is already covered by the base behaviour.
- **Flame Controlling: fire damage starts the next turn** — fire
  3 damage/turn × 2 turns is applied at the start of the player's turn
  (to whoever occupies a fire tile at that moment), not immediately
  when lit.
- **Damage Transfer / Paper Figurine only counter enemy attacks**
  (not fire damage) — per "attacks" in §4.
- **Water Breath + Soft Bones shown as locked passives** with no combat
  effect in Phase 1 (situational: water/narrow gaps don't exist in the
  dungeon yet).
- **Whispers (Disturbed tier) only replace basic move/attack actions**,
  not ability use.
- **Loot stays yours even if you flee/lose** — synced via
  `_sync_combat_to_state()`, called on every dungeon exit path.
- **BFS pathfinding** (`_step_toward`) replaces the Stage 1 greedy
  movement — needed because the new wall templates could trap greedy
  movement.

## Stage 3 simplifications vs RENCANA-PROGRESI-LOTM.md (§2/§5/§6)

- **Seer acting: dungeon completed +10%.** §4 of the document only says
  digestion rises "each time a divination is used for a correct
  decision" — the game adds +10% per dungeon completed as a Seer so
  progression doesn't stall once the player has used the 5 Divinations.
- **Clown acting: +34%/turn at HP <25%.** The document: "survive 3 turns
  below 25% HP without fleeing" — the game counts each turn that ends
  in that state (3 turns ≈ 100%).
- **Magician acting: +34%/fight.** "First attack" = the first melee /
  Paper Dagger / Air Bullet attack in that fight; preparation = Flame
  Controlling, Illusion, or Paper Figurine Substitute already used
  earlier in the same fight.
- **Ritual v1 is simple** (kill 1 elite enemy) — no witnesses/audience
  as in the §5 example ("in front of 5 spectators"); heavier rituals
  only at S5+.
- **Failed drinking: Madness +30, potion lost** (§5). "Drinking before
  digestion is 100% → 50% failure" is used as written; "failed ritual →
  Madness +30" is applied as automatic failure if the ritual is not
  complete. **Inherited characteristics** ("new run with 1 inherited
  characteristic", §5) were NOT implemented in Phase 1 — a new run
  started from zero. **Implemented in Phase 2** (see "Phase 2 changes"):
  losing control now grants 1 inherited Beyonder characteristic to the
  next run.
- **Losing an Anchor: only on losing by HP 0** (not on a Madness loss),
  25% chance, 1 random anchor. The safe Madness limit only appears as
  info + triggers Madness +10 when an anchor is lost — the Threshold
  tier effect is NOT brought forward (per the Stage 3 brief's
  simplification). A lost anchor can no longer be visited in Sefirah.
- **S8/S7 recipes still PROVISIONAL** (canon TBD, see
  `scripts/data.gd`) — Clown/Magician characteristics as the main
  ingredient.
- **Source of Clown/Magician Beyonder Characteristics (Stage 3).**
  Initially there was no real gameplay path to obtain them (not sold in
  the shop, not dropped by enemies) — S9→S8→S7 progression was
  impossible without test setup. Fixed in Stage 3: 2 new enemies
  **Wounded Clown Beyonder (HP 16, dmg 4)** and **Dying Magician
  Beyonder (HP 24, dmg 6)** that drop the Clown/Magician Beyonder
  Characteristic, plus 2 new contracts **Hunt the Wounded Clown**
  (reward 80 gold + S8 supplements) and **Hunt the Dying Magician**
  (reward 100 gold + S7 supplements). Both enemies behave like Rogue
  Seer (move every turn). Looted characteristics are stored in
  `data["characteristics"]` and **can be used directly as brew
  ingredients** (`_brew_recipe` / `_refresh_brew` read characteristics
  from there via `_ingredient_count()` — previously brew only read the
  inventory, so looted characteristics could never be used).

## What is still missing vs. Stoneshard

Stoneshard is a commercial game built by a team over years — hand-drawn
art, dozens of systems (wounds, hunger, camping, skill trees, factions,
a large world), full sound design, years of playtesting. Phase 2 closes
the biggest gaps (sound, juice, run inheritance, data-driven balance),
but Gray Fog remains a small-scope prototype: 1 pathway S9–S7, 3 dungeon
types, 10 enemy types, no world map, no factions. The wound system,
NPC dialogue and pixel-art sprites arrived in Phase 3 (see above);
walk-cycle frames beyond the 3 player walk_1 files are still the 1 px
code bob. Never claim full parity with Stoneshard.

Still missing beyond that: human playtesting of the balance (simulation
results are in — see "Phase 2 balance changes" and "Phase 3 changes" —
but simulation is not a substitute for a human player), further
world/factions (Phase 2), and so on — see §9/§10 of the design document.

## Verification

```bash
cd kabut-abu-abu
GODOT=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64
$GODOT --headless --check-only --path . --script scripts/main.gd
$GODOT --headless --check-only --path . --script scripts/board.gd
$GODOT --headless --check-only --path . --script scripts/data.gd
$GODOT --headless --check-only --path . --script scripts/state.gd
$GODOT --headless --check-only --path . --script scripts/story.gd
$GODOT --headless --check-only --path . --script scripts/dialogue.gd
$GODOT --headless --check-only --path . --script scripts/ui_theme.gd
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
$GODOT --headless --path . -- --autotest-inheritance
$GODOT --headless --path . -- --autotest-manual-leave
$GODOT --headless --path . -- --autotest-move-preview
$GODOT --headless --path . -- --autotest-illusion
$GODOT --headless --path . -- --autotest-flaming-jump
$GODOT --headless --path . -- --autotest-balance
$GODOT --headless --path . -- --autotest-lore
$GODOT --headless --path . -- --autotest-wounds
$GODOT --headless --path . -- --autotest-sewer
$GODOT --headless --path . -- --autotest-sprites
$GODOT --headless --path . -- --autotest-audio
$GODOT --headless --path . -- --autotest-dialogue
$GODOT --headless --path . -- --autotest-fullscreen
$GODOT --headless --path . -- --autotest-story
$GODOT --headless --path . -- --autotest-ending
$GODOT --headless --path . -- --autotest-suspend
$GODOT --headless --path . -- --autotest-scroll
$GODOT --headless --path . -- --autotest-village-board
$GODOT --headless --path . -- --autotest-projectiles
$GODOT --headless --path . -- --autotest-dungeon-hud
$GODOT --headless --path . -- --autotest-status-effects
$GODOT --headless --path . -- --autotest-title-menu
$GODOT --headless --path . -- --autotest-admin
$GODOT --headless --path . -- --autotest-battle-walk
$GODOT --headless --path . -- --autotest-round-a
$GODOT --headless --path . -- --autotest-round-b
$GODOT --headless --path . -- --autotest-round-c
$GODOT --headless --path . -- --autotest-round-d
$GODOT --headless --path . -- --autotest-save-migration
$GODOT --headless --path . -- --autotest-hit-pause
# Screenshot (needs a display): xvfb-run $GODOT --path . -- --screenshot
#                             xvfb-run $GODOT --path . -- --screenshot-village
#                             xvfb-run $GODOT --path . -- --screenshot-village-walk
#                             xvfb-run $GODOT --path . -- --screenshot-village-dash
#                             xvfb-run $GODOT --path . -- --screenshot-sefirah
#                             xvfb-run $GODOT --path . -- --screenshot-village-inn
#                             xvfb-run $GODOT --path . -- --screenshot-abilities
#                             xvfb-run $GODOT --path . -- --screenshot-dungeon-hud
#                             xvfb-run $GODOT --path . -- --screenshot-status-effects
#                             xvfb-run $GODOT --path . -- --screenshot-admin
#                             xvfb-run $GODOT --path . -- --screenshot-battle-dash
#                             xvfb-run $GODOT --path . -- --screenshot-brew
#                             xvfb-run $GODOT --path . -- --screenshot-shop
#                             xvfb-run $GODOT --path . -- --screenshot-title
#                             xvfb-run $GODOT --path . -- --screenshot-clear
#                             xvfb-run $GODOT --path . -- --screenshot-victory
#                             xvfb-run $GODOT --path . -- --screenshot-popup
#                             xvfb-run $GODOT --path . -- --screenshot-wounds
#                             xvfb-run $GODOT --path . -- --screenshot-sewer
#                             xvfb-run $GODOT --path . -- --screenshot-dialogue
#                             xvfb-run $GODOT --path . -- --screenshot-settings
#                             xvfb-run $GODOT --path . -- --screenshot-sprites
#                             xvfb-run $GODOT --path . -- --screenshot-story
#                             xvfb-run $GODOT --path . -- --screenshot-ending
#                             xvfb-run $GODOT --path . -- --screenshot-suspend
#                             xvfb-run $GODOT --path . -- --screenshot-harvester
#                             xvfb-run $GODOT --path . -- --screenshot-round-c
#                             xvfb-run $GODOT --path . -- --screenshot-round-d
#                             xvfb-run $GODOT --path . -- --screenshot-round-d-guardian
#                             xvfb-run $GODOT --path . -- --screenshot-round-d-forge
#                             xvfb-run $GODOT --path . -- --screenshot-flaming-jump
```

`ERROR: Condition "status < 0" ... ERR_CANT_OPEN` warnings when running
in Xvfb/headless are audio warnings (no audio device) and do not affect
gameplay. Sound in the web export cannot be verified as audible via
headless (the page loads, the AudioStreamPlayer is wired up, no errors
while running) — it needs a real browser with audio to confirm by ear.

Fresh clone: run `$GODOT --headless --import --path .` once before the
headless checks — the fonts in `fonts/` need one import pass (headless
never imports; a non-headless run or the web export imports by itself).
Without it, headless runs print "No loader found for resource:
res://fonts/..." and fall back to Godot's default font.

## Notes

- This project is purely an experiment/prototype. Lord of the Mysteries
  is a licensed IP — if it is ever commercialised, a licence is needed.
- Official specification: `~/workspace/game-dev/lotm-progression-plan/RENCANA-PROGRESI-LOTM.md`.
- Godot 4.7.2 is installed in `~/workspace/tools/godot/` together with
  export templates (`~/.local/share/godot/export_templates/4.7.2.stable/`).
