# Gray Fog — UI theme (UI polish round, 7 Des 2026).
# ---------------------------------------------------------------------------
# ONE central source for every UI colour, font and reusable style, per
# game-dev/ui-polish/UI-DESIGN.md. No screen builds its own hex literals:
# main.gd factories (_make_button / _make_label / _panel_style / ...) all
# delegate here, so the palette lives in exactly one place.
#
# Palette (UI-DESIGN.md §1): fog_bg / panel / parchment / bronze / olive /
# stone / gold (single accent: titles + borders only) / blood (HP + danger
# only). Two derived text-safe tones exist because the raw palette fails
# contrast for small text on its own background:
#   BLOOD_TEXT — lightened blood, readable warning text on dark panels.
#   GOLD_DEEP  — darkened gold, readable title text on parchment panels.
#   MADNESS    — desaturated violet-gray for the Madness bar (kept distinct
#                from HP/SP, muted so it never reads as neon).
#
# Fonts (both SIL OFL 1.1, see fonts/OFL-*.txt):
#   Cinzel (display: titles + buttons) — static wght 600 (SemiBold, for
#     buttons) and wght 700 (Bold, for titles), instantiated from the
#     variable font with fontTools varLib.instancer; Godot 4.7's
#     FontVariation has no settable variation_coordinates, so weights
#     ship as files. Spectral (body: dialogue, descriptions, numbers).
# If a TTF is missing (fresh clone before import, stripped export), every
# loader falls back to ThemeDB.fallback_font — the palette and layout
# still apply, the game never blocks on fonts.

class_name GrayFogTheme
extends RefCounted

# --- Palette ----------------------------------------------------------------
const FOG_BG := Color(0.078, 0.071, 0.102)        # #14121A — full-screen bg
const PANEL := Color(0.129, 0.114, 0.157)         # #211D28 — panel fill
const PANEL_LIGHT := Color(0.165, 0.145, 0.192)   # #2A2531 — button hover fill
const PANEL_DEEP := Color(0.090, 0.078, 0.114)    # #17141D — slots / bar track
const PARCHMENT := Color(0.910, 0.863, 0.753)     # #E8DCC0 — main text
const PARCHMENT_DARK := Color(0.847, 0.788, 0.639)  # #D8C9A3 — parchment fill
const INK := Color(0.180, 0.141, 0.098)           # #2E2419 — text on parchment
const TEXT_MUTED := Color(0.659, 0.624, 0.553)    # #A89F8D — secondary text
const BRONZE := Color(0.549, 0.420, 0.290)        # #8C6B4A — panel borders
const OLIVE := Color(0.290, 0.322, 0.251)         # #4A5240 — SP / energy
const STONE := Color(0.353, 0.329, 0.412)         # #5A5468 — neutral / disabled
const GOLD := Color(0.788, 0.635, 0.153)          # #C9A227 — accent (titles, borders)
const GOLD_DEEP := Color(0.541, 0.427, 0.106)     # #8A6D1B — gold text on parchment
const BLOOD := Color(0.651, 0.227, 0.180)         # #A63A2E — HP / danger
const BLOOD_TEXT := Color(0.851, 0.541, 0.478)    # #D98A7A — warning text on dark
const MADNESS := Color(0.431, 0.353, 0.494)       # #6E5A7E — Madness bar (muted)
const FEAR := Color(0.157, 0.235, 0.380)          # #283C61 — Fear bar (dark blue, Ronde A: same meter as Madness, different name while human)
const BURN := Color(0.788, 0.416, 0.118)          # #C96A1E — burning status (muted orange, Frenk palette; status-effects Langkah 1)
const BURN_TEXT := Color(0.949, 0.757, 0.306)     # #F2C14E — ember yellow, burn pip number / text on dark

# --- Layout grid (UI-DESIGN.md §5) -------------------------------------------
const GRID := 8            # base grid
const PANEL_PADDING := 16  # panel padding
const ELEM_GAP := 12       # gap between elements
const SCREEN_MARGIN := 16  # safe margin to the screen edge
const BUTTON_MIN_HEIGHT := 44  # minimum touch target (mobile)

# --- Fonts --------------------------------------------------------------------
static var _font_display: Font = null       # Cinzel wght 600 (buttons)
static var _font_display_bold: Font = null  # Cinzel wght 700 (titles)
static var _font_body: Font = null          # Spectral Regular
static var _font_body_bold: Font = null     # Spectral SemiBold


static func display_font() -> Font:
	if _font_display == null:
		_font_display = _load_display(600)
	return _font_display


static func display_font_bold() -> Font:
	if _font_display_bold == null:
		_font_display_bold = _load_display(700)
	return _font_display_bold


static func body_font() -> Font:
	if _font_body == null:
		_font_body = _load_body("res://fonts/Spectral-Regular.ttf")
	return _font_body


static func body_font_bold() -> Font:
	if _font_body_bold == null:
		_font_body_bold = _load_body("res://fonts/Spectral-SemiBold.ttf")
	return _font_body_bold


static func _load_display(wght: int) -> Font:
	# Static instances (see fonts/README.md) — Godot 4.7's FontVariation
	# has no settable variation_coordinates, so weights ship as files.
	var path := "res://fonts/Cinzel-SemiBold.ttf" if wght <= 600 else "res://fonts/Cinzel-Bold.ttf"
	return _load_body(path)


static func _load_body(path: String) -> Font:
	var f := load(path) as Font
	if f == null:
		return ThemeDB.fallback_font
	return f


# --- StyleBox factories ---------------------------------------------------------
# Full-screen panel (screen bg + centered content column; the 264 px side
# margins keep lines readable at 1280 px, as before the polish round).
static func screen_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = FOG_BG
	s.content_margin_left = 264
	s.content_margin_right = 264
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	return s


# Title screen panel: same column, semi-transparent so the TitleArt
# (moon / stars / fog) shows through.
static func title_panel_style() -> StyleBoxFlat:
	var s := screen_style()
	var bg := FOG_BG
	bg.a = 0.82
	s.bg_color = bg
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


# Standard dark panel (popups, settings, end/ending/dialogue shells when
# dark): panel fill, 2 px bronze border, sharp corners, 16 px padding.
static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = BRONZE
	s.set_border_width_all(2)
	s.set_corner_radius_all(2)
	s.content_margin_left = PANEL_PADDING
	s.content_margin_right = PANEL_PADDING
	s.content_margin_top = PANEL_PADDING
	s.content_margin_bottom = PANEL_PADDING
	return s


# Parchment panel (dialogue / story / ending / victory letters only):
# dark-cream fill, dark-brown 2 px border, dark-ink text (see INK).
static func parchment_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PARCHMENT_DARK
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(2)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	return s


# Small card (shop row / contract card / recipe card): deep fill, 1 px
# stone border, 12 px padding — lighter than a full panel, so a list of
# cards reads as a list, not a stack of windows.
static func card_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_DEEP
	s.border_color = STONE
	s.set_border_width_all(1)
	s.set_corner_radius_all(0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


# Frameless card (village stats): same 12 px padding as card_style, but
# fully transparent, no border — the village board is frameless (Tugas 4),
# so the stats card above it should not be the one framed box on the
# screen. The chips keep their grouping from the padding + spacing.
static func frameless_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.set_border_width_all(0)
	s.set_corner_radius_all(0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


# Thin bronze frame for a portrait / emblem (transparent fill, 1 px
# bronze border, 4 px padding).
static func frame_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = BRONZE
	s.set_border_width_all(1)
	s.set_corner_radius_all(0)
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func make_card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style())
	return p


# --- Buttons --------------------------------------------------------------------
# Normal: panel fill, 2 px bronze border, Cinzel parchment text.
# Hover: gold border + gold text. Pressed: darker fill, text drops 1 px.
# Disabled: deep fill, stone border, stone text at 50% opacity.
# Focus: gold ring OUTSIDE the border (expand margin 2) — visibly
# different from hover. NOTE: main.gd keeps buttons FOCUS_NONE (keyboard
# Space/V/R are bound to combat actions in _unhandled_input, and a focused
# button would swallow Space); the focus style exists so any future focus
# path renders correctly per UI-DESIGN.md §4.
static func _btn_style(bg: Color, border: Color, border_width: int, pressed: bool = false,
		margin_h: int = 20, margin_v: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(0)
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	if pressed:
		s.content_margin_top = margin_v + 1
		s.content_margin_bottom = margin_v - 1
	else:
		s.content_margin_top = margin_v
		s.content_margin_bottom = margin_v
	return s


static func _focus_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = GOLD
	s.set_border_width_all(2)
	s.set_corner_radius_all(0)
	s.set_expand_margin_all(2)
	return s


# Icon buttons (dungeon ability hotbar): same states as apply_button, but
# with 2 px content margins — the normal 20 px side margins are sized for
# text, and with expand_icon they shrink a 44 px icon to a ~4 px speck
# (seen in the first dungeon-hud screenshot). The icon is the button's
# content here, so it gets (almost) the whole button.
static func apply_icon_button(b: Button, primary: bool = false) -> void:
	var border: Color = GOLD if primary else BRONZE
	var font_col: Color = GOLD if primary else PARCHMENT
	b.add_theme_font_override("font", display_font())
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", PARCHMENT)
	var dis_col := STONE
	dis_col.a = 0.5
	b.add_theme_color_override("font_disabled_color", dis_col)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_stylebox_override("normal", _btn_style(PANEL, border, 2, false, 2, 2))
	b.add_theme_stylebox_override("hover", _btn_style(PANEL_LIGHT, GOLD, 2, false, 2, 2))
	b.add_theme_stylebox_override("pressed", _btn_style(PANEL_DEEP, border, 2, false, 2, 2))
	b.add_theme_stylebox_override("disabled", _btn_style(PANEL_DEEP, STONE, 1, false, 2, 2))
	b.add_theme_stylebox_override("focus", _focus_style())
	b.focus_mode = Control.FOCUS_NONE
# Compact text button (dungeon bottom bar / village status rows): same
# states as apply_button, but 6 px side / 2 px vertical content margins —
# the normal 20 px / 8 px margins make a 13 px label measure ~48 px tall
# and ~256 px wide (Ronde UI probe), which blows the 152 px bottom bar.
# With 6/2 margins a 13 px label measures ~21 px tall.
static func apply_small_button(b: Button, primary: bool = false) -> void:
	var border: Color = GOLD if primary else BRONZE
	var font_col: Color = GOLD if primary else PARCHMENT
	b.add_theme_font_override("font", display_font())
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", PARCHMENT)
	var dis_col := STONE
	dis_col.a = 0.5
	b.add_theme_color_override("font_disabled_color", dis_col)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_stylebox_override("normal", _btn_style(PANEL, border, 2, false, 6, 2))
	b.add_theme_stylebox_override("hover", _btn_style(PANEL_LIGHT, GOLD, 2, false, 6, 2))
	b.add_theme_stylebox_override("pressed", _btn_style(PANEL_DEEP, border, 2, false, 6, 2))
	b.add_theme_stylebox_override("disabled", _btn_style(PANEL_DEEP, STONE, 1, false, 6, 2))
	b.add_theme_stylebox_override("focus", _focus_style())
	b.focus_mode = Control.FOCUS_NONE


# primary = the ONE main action per screen (START / Depart / DRINK /
# TAKE / popup primary): gold border + gold text, same states otherwise.
static func apply_button(b: Button, primary: bool = false) -> void:
	var border: Color = GOLD if primary else BRONZE
	var font_col: Color = GOLD if primary else PARCHMENT
	b.add_theme_font_override("font", display_font())
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", PARCHMENT)
	var dis_col := STONE
	dis_col.a = 0.5
	b.add_theme_color_override("font_disabled_color", dis_col)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_stylebox_override("normal", _btn_style(PANEL, border, 2))
	b.add_theme_stylebox_override("hover", _btn_style(PANEL_LIGHT, GOLD, 2))
	b.add_theme_stylebox_override("pressed", _btn_style(PANEL_DEEP, border, 2, true))
	b.add_theme_stylebox_override("disabled", _btn_style(PANEL_DEEP, STONE, 1))
	b.add_theme_stylebox_override("focus", _focus_style())
	b.focus_mode = Control.FOCUS_NONE


# --- Bars -------------------------------------------------------------------------
# Track: deep fill, 1 px stone border, sharp corners. Fill: flat functional
# colour (blood HP / olive SP / muted-violet Madness / gold XP).
static func bar_background() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_DEEP
	s.border_color = STONE
	s.set_border_width_all(1)
	s.set_corner_radius_all(0)
	return s


static func bar_fill(fill: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(0)
	return s


static func style_bar(b: ProgressBar, fill: Color) -> void:
	b.add_theme_stylebox_override("background", bar_background())
	b.add_theme_stylebox_override("fill", bar_fill(fill))


# --- Divider ------------------------------------------------------------------------
# 1 px bronze line with a small gold diamond in the middle
# (UI-DESIGN.md §3). Plain ColorRects, not HSeparator — the separator
# theme stylebox did not paint at 1 px in the first pass.
static func make_divider() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 12)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := ColorRect.new()
	left.color = BRONZE
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.custom_minimum_size = Vector2(0, 1)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	var diamond := ColorRect.new()
	diamond.color = GOLD
	diamond.custom_minimum_size = Vector2(8, 8)
	diamond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond.pivot_offset = Vector2(4, 4)
	diamond.rotation = PI / 4.0
	row.add_child(diamond)
	var right := ColorRect.new()
	right.color = BRONZE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.custom_minimum_size = Vector2(0, 1)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right)
	return row


# --- Scrollbars + sliders ---------------------------------------------------------------
# Slim bronze grabber on a deep track — replaces the default wide gray bar.
# Polish round: the StyleBoxFlat overrides alone give the bar a 0 px
# minimum width (no content margins, no borders), so a styled scrollbar
# collapsed to width 0 and never rendered (proven by probe: passive
# ScrollContainer label 122 px vs 50 px viewport, vbar size (0, 50)).
# Pin a 10 px minimum width so the bar actually paints.
static func style_scrollbar(bar: ScrollBar) -> void:
	bar.custom_minimum_size = Vector2(10, 0)
	var track := StyleBoxFlat.new()
	track.bg_color = PANEL_DEEP
	track.set_corner_radius_all(0)
	var grab := StyleBoxFlat.new()
	grab.bg_color = BRONZE
	grab.set_corner_radius_all(0)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = GOLD
	grab_hi.set_corner_radius_all(0)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hi)


# Iron-style slider (settings): dark track + bronze fill + bronze grabber.
static func _grabber_texture() -> Texture2D:
	var img := Image.create(16, 28, false, Image.FORMAT_RGBA8)
	img.fill(BRONZE)
	var edge := Color(0.35, 0.27, 0.18)
	for x in range(16):
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, 27, edge)
	for y in range(28):
		img.set_pixel(0, y, edge)
		img.set_pixel(15, y, edge)
	return ImageTexture.create_from_image(img)


static func style_slider(s: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = PANEL_DEEP
	track.border_color = STONE
	track.set_border_width_all(1)
	track.set_corner_radius_all(0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = BRONZE
	fill.set_border_width_all(0)
	fill.set_corner_radius_all(0)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var tex := _grabber_texture()
	s.add_theme_icon_override("grabber", tex)
	s.add_theme_icon_override("grabber_highlight", tex)
	s.add_theme_icon_override("grabber_disabled", tex)


# --- Bullet pips (Ronde UI, 8 Des 2026) --------------------------------------
# Pixel bullet icon 12x20 drawn procedurally (same pattern as
# _grabber_texture): a brass cartridge with a pointed tip. Filled =
# brass/gold body + bright tip; empty = dark stone outline only, body
# transparent — readable at a glance without reading "Ammo 0/6".
# Used by the dungeon ammo row and the village weapon row.
static func bullet_pip_texture(filled: bool) -> Texture2D:
	var img := Image.create(12, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var brass := Color(0.79, 0.64, 0.15)
	var brass_dark := Color(0.55, 0.42, 0.29)
	var tip := Color(0.91, 0.86, 0.75)
	var edge := Color(0.35, 0.27, 0.18)
	if filled:
		# Tip (rows 0-5): pointed triangle, parchment-bright.
		for y in range(6):
			var half := y / 2 + 1
			for x in range(6 - half, 6 + half):
				img.set_pixel(x, y, tip)
		# Body (rows 6-19): brass with dark edges + bright core.
		for y in range(6, 20):
			for x in range(2, 10):
				var c := brass_dark if x <= 2 or x >= 9 else brass
				if x >= 4 and x <= 7:
					c = Color(0.86, 0.72, 0.30)
				img.set_pixel(x, y, c)
		# Rim line + base.
		for x in range(2, 10):
			img.set_pixel(x, 6, edge)
			img.set_pixel(x, 19, edge)
	else:
		# Outline only: tip triangle + body frame in dark stone.
		var stone := Color(0.36, 0.34, 0.32)
		for y in range(6):
			var half := y / 2 + 1
			img.set_pixel(6 - half, y, stone)
			img.set_pixel(6 + half - 1, y, stone)
		for y in range(6, 20):
			img.set_pixel(2, y, stone)
			img.set_pixel(9, y, stone)
		for x in range(2, 10):
			img.set_pixel(x, 6, stone)
			img.set_pixel(x, 19, stone)
	return ImageTexture.create_from_image(img)


# Build one bullet-pip row: `filled` filled pips + `empty` empty pips,
# 12x20 each, 2 px apart. Returns the HBoxContainer (mouse-ignore so it
# never blocks taps on the weapon slot it sits in).
static func make_bullet_pips(filled: int, empty: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(filled):
		var p := TextureRect.new()
		p.texture = bullet_pip_texture(true)
		p.custom_minimum_size = Vector2(12, 20)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(p)
	for i in range(empty):
		var p := TextureRect.new()
		p.texture = bullet_pip_texture(false)
		p.custom_minimum_size = Vector2(12, 20)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(p)
	return row


# Framed icon slot (ref 06 skill-tree style): 1 px bronze frame on a deep
# panel, used for shop-grid slots, charm/artifact rows and framed icons.
# `size` is the outer slot size; the caller adds the icon as a child.
static func make_icon_slot(size: Vector2) -> PanelContainer:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_DEEP
	sb.border_color = BRONZE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	slot.add_theme_stylebox_override("panel", sb)
	return slot
