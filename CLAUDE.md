# Gray Fog (Kabut Abu-Abu) — Agent Instructions

Read this before touching the project. `CLAUDE.md` carries the same core
content for Claude Code / Antigravity-style tools.

## Project identity

- **Gray Fog / Kabut Abu-Abu**: a non-commercial **Lord of the Mysteries
  (LOTM) fan game** built to feel like **Stoneshard** — "Stoneshard
  versi LOTM". Mobile-first, landscape 1280×720, touchscreen primary
  (owner plays on a Vivo iQOO Z7 5G).
- Engine: **Godot 4.7.2** (Standard). Main scene `main.tscn`; the
  open-world game lives in `scripts/stoneshard_world.gd`, legacy screens
  (brew/shop/contracts/forge/altar) in `scripts/main.gd`, static data in
  `scripts/data.gd`, save state in `scripts/state.gd`.
- Repo: https://github.com/gareui/kabut-abu-abu
- Live: https://gareui.github.io/kabut-abu-abu/ (GitHub Pages from
  `docs/` on `main`).

## Current state (phase 18)

Seamless open-world Tingen (96×64 tiles) with village POIs, contracts,
quest markers, NPC dialog rotation, living world (NPC wander, chickens,
enemy respawn), varied contracts, shop buy/sell + reputation, body-part
wounds, inn/campfire rest, LOTM Madness/acting/digestion, job skill
trees (SP) + attributes (AP), pathway skills innate from potion,
separate dungeon interior (Fog Cave, two entrances, open archways, no
interior doors, secret cracked wall, traps/chests/shrine/boss,
persisted state). All potion ingredients are buyable in the Shop and
also come from quest rewards / dungeon loot; Brew screen shows where
missing ingredients are found.

## Build / export / test

Godot binary used by the owner’s agent setup:
`~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`
(any Godot 4.7.2 works).

```bash
# Main autotest suite (must PASS before any release)
godot --headless --path . -- --autotest-world-hub

# Export web build into docs/ (GitHub Pages)
godot --headless --path . --export-release Web docs/index.html

# Screenshots (needs a display or Xvfb), e.g. phase 18 evidence
xvfb-run -a godot --path . --resolution 1280x720 -- --screenshot-phase18
```

Notes: `.import` files are gitignored — a fresh clone may need one
editor import pass. After pushing, GitHub Pages takes a minute or two;
verify the live `index.pck` size matches `docs/index.pck` before
claiming the update is live.

## Floor standard — NEVER regress

The current state is the minimum quality bar. Nothing may become worse
than it is now. In particular, preserve:

- Smooth camera (damped follow, no per-tile snapping) and smooth
  tile-to-tile movement; walk animation sways left–right around the
  feet with direction flip.
- Clean, big in-game HUD: icon-only side buttons (Bag/Journal/Skills,
  Heal/Calm/Title), big readable text and icons, no clutter, no tiny
  unclear labels. Menus keep clear text.
- Scrollable menus everywhere lists overflow (drag + wheel, scrollbar,
  bottom items reachable, Close always visible).
- **Touch routing**: touches on HUD/menus/buttons only affect that UI —
  they never move the character and never show the path pointer. The
  path pointer never follows the finger. Character moves only on a
  short tap on a world tile.
- Quest progression realtime: accept → tracker + gold marker instantly;
  progress counts update on kill; turn-in state clear; markers in
  world (edge arrow + distance) and on the journal map.
- NPC chat never repeats consecutively; contextual lines (night, quest
  state); conversation memory persists.
- Dungeon is its own interior space with entrances in the open world;
  **no interior doors** — open archways between rooms, only the secret
  cracked wall blocks. Entrance/exit returns to the same spot; dungeon
  state persists.
- Skill slots 1–0 start truly empty (no lock icon, no placeholder
  text); player assigns learned skills freely; layout saved.
- AP = attribute points. SP = skill points for **job** skills
  (Marksman, Daggers, Swords, Axes, Bows, Staves, Survival). AP/SP
  never gate pathway skills.
- Pathway skills are innate from the potion/Sequence and **locked
  until the player actually drinks the potion** (a human has no
  Sequence 9 skills). Granted pathway skills can be used immediately
  via USE NOW without slotting.
- Combat mode: clear banner/frame, 1 tile per turn, visible attacks
  with damage numbers; tile/enemy/range markers stay visible above
  the vision-darkness layer.
- HEAL/CALM buttons actually work (consume bandage/sedative, show
  counts, greyed with a log reason when unusable). Anything that looks
  like a button must be pressable; pure status is plain text.
- Every potion ingredient obtainable: Shop stock + quest rewards +
  dungeon loot; Brew screen states where missing ingredients are.
- Every menu/screen has a visible, working exit that never moves the
  character. Quests can be taken at the Contract Board and from NPCs.

## Design foundations

- **Stoneshard** for structure: seamless open world, turn-based grid
  combat, vision radius with jagged tile edge (even daytime), night
  purple-magenta, dotted click-to-walk path, survival
  (hunger/thirst/fatigue with consequences), contracts, trading,
  wounds, journal/map, skill trees, ornate dark-gold UI, chunky muted
  pixel art (NEAREST, no smoothing, no neon).
- **LOTM canon** for content: Seer pathway Sequence 9 → Clown 8 →
  Magician 7; potion recipes (main + supplementary ingredients,
  characteristic alternative), digestion/acting, Madness and loss of
  control, Spirit Vision, Divination, Paper Figurine, Damage Transfer,
  Flaming Jump, Air Bullet, Paper Dagger, Flame Controlling, Illusion;
  Tingen setting, Nighthawks. "The Fool" stays "The Fool", never
  translated. Original art in the style — never copy Stoneshard or
  LOTM assets directly.

## Owner (Klein) preferences

- Plays on phone touchscreen; judge everything by that.
- Big, clear text and icons; UI must be understandable at a glance.
- No fake buttons, no repetitive dialog, no choppy camera, no pointer
  following the finger, no unclear small text.
- He playtests and directs; his verdict by eye/hand is final QC.
- Address him as "Great Master" in chat. Reply in informal Indonesian
  in chat; code/comments/commits may be English/Indonesian as existing.

## Hard constraints

- **Never rename the project** (save loading depends on it).
- **Never modify `.claude/skills/`**.
- **Never release the unreleased branches**
  `status-revision-unreleased` / `step2-unreleased` (bleed/poison)
  without Klein’s explicit decision.
- `BURN_DMG = 2` and `BURN_IGNITE_DMG = 5` must not change.
- **Never nerf fun skills** (Air Bullet: 8 dmg / 3 SP / range 4 /
  cooldown 2). Buff enemies instead.
- Tag every round (`stoneshard-replica-phase<N>…`), **never
  force-push**. Version history is the rollback safety net.
- Nothing is submitted/purchased/uploaded elsewhere without Klein’s
  explicit go-ahead. This game is non-commercial fan work.

## Workflow

1. Read this file + recent `git log` to see the current phase.
2. Make one coherent change per round; keep the floor standard intact.
3. Add/extend autotest checks in `scripts/main.gd`
   (`--autotest-world-hub`) for anything you fix or add — simulate the
   player’s exact sequence (fresh character → … → result).
4. Run the autotest; it must PASS. Take screenshots as evidence
   (`--screenshot-phase<N>` modes exist for recent phases).
5. Export web to `docs/`, commit, tag the round, push `main` + tag.
6. Verify live (HTTP 200 and `index.pck` matches) before reporting.
7. Report honestly: root causes, what changed, verification, known
   defects. Never claim "good" unless the loop works end to end —
   Klein then playtests and directs the next round.

## Known gaps (honest, as of phase 18)

- Pixel art is procedural code-drawn — detailed but not hand-drawn
  Stoneshard quality; walk cycle is sway, no leg cycle.
- One dungeon interior (two entrances); no second floor / procedural
  dungeons; dungeon enemies do not respawn.
- Quest objectives still mostly kill/fetch/deliver patterns; NPC
  schedules shallow; long-term economy balance unproven.
- Job crits are flat 15% with no special animation; bow only from
  Shop; HEAL treats HP directly (per-body-part wounds need items).
- AP only from Sequence advances; Paper Dagger does not consume paper.
- No world sound design yet beyond basic SFX.
