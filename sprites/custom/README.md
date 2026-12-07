# Custom sprites — YOUR drawings override the generated ones
# ============================================================
# Put your own pixel-art sprites in this folder and the game will use
# them INSTEAD of the generated sprites — no code changes needed.
#
# How it works (load order per sprite):
#   1. custom file here, if it exists AND is valid  -> used
#   2. otherwise the generated sprite in res://sprites/ -> used
#   3. otherwise a code-drawn placeholder (circle + letter) -> never a crash
#
# Rules (same as design doc §3 — the locked Frenk artstyle):
#   - Mirror the generated folder structure, same file name:
#       custom/player/seer_idle.png      (overrides sprites/player/seer_idle.png)
#       custom/enemy/brigand_idle.png    (overrides sprites/enemy/brigand_idle.png)
#       custom/tiles/floor_a.png         (overrides sprites/tiles/floor_a.png)
#       custom/npc/mara.png              (overrides sprites/npc/mara.png)
#   - Characters / NPC portraits: canvas 20 x 28 px.
#   - Tiles / props (floor, wall, torch, flame, water): canvas 20 x 20 px.
#   - PNG with a TRANSPARENT background. Feet on the bottom row.
#   - Use ONLY the 16 palette colors in §3.2 of the design doc
#     (gray, brown, dark olive, cream, gray-purple — no bright colors).
#   - No baked drop shadow, no outline thicker than 1 px.
#   - A file with the wrong canvas size is REJECTED (warning in the log)
#     and the generated sprite is used instead — the game never crashes.
#
# Full file list (44+ files): see the sprite table in README.md.
#
# IMPORTANT — web version: the game on GitHub Pages is built from a
# .pck file made at export time. A new file in this folder only appears
# in the live game AFTER the next export. Flow: put the file here ->
# commit + push (or send it to Arrodes) -> Arrodes re-exports.
# To remove an override, just delete the file from this folder.
