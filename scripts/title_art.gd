# TitleArt — latar judul Gray Fog: bulan besar, bintang berkelip, kabut
# bergerak pelan. Control kustom, digambar dari kode (tanpa aset eksternal).
# Mengisi layar penuh 1280x720 di belakang panel title; animasi berbasis
# waktu lewat _process + queue_redraw.
class_name TitleArt
extends Control

var time := 0.0
var _stars: Array = []  # {pos: Vector2, size: float, phase: float, speed: float}
var _fog: Array = []    # {x: float, y: float, r: float, speed: float, phase: float}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206
	for i in range(90):
		_stars.append({
			"pos": Vector2(rng.randf_range(8.0, 1272.0), rng.randf_range(8.0, 712.0)),
			"size": rng.randf_range(1.0, 2.6),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.4, 1.4),
		})
	for i in range(5):
		_fog.append({
			"x": rng.randf_range(60.0, 1220.0),
			"y": rng.randf_range(300.0, 680.0),
			"r": rng.randf_range(110.0, 190.0),
			"speed": rng.randf_range(8.0, 18.0),
			"phase": rng.randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x if size.x > 0.0 else 1280.0
	var h := size.y if size.y > 0.0 else 720.0
	# Langit malam: gradasi vertikal lewat strip-strip.
	var top := Color(0.05, 0.06, 0.11)
	var bottom := Color(0.13, 0.13, 0.18)
	var strips := 16
	for i in range(strips):
		var frac := float(i) / float(strips)
		draw_rect(Rect2(0, frac * h, w, h / strips + 1.0), top.lerp(bottom, frac))
	# Bintang berkelip (posisi tetap dari seed, alpha berdenyut).
	for s in _stars:
		var tw := 0.55 + 0.45 * sin(time * float(s["speed"]) + float(s["phase"]))
		draw_circle(s["pos"], float(s["size"]), Color(0.9, 0.92, 1.0, 0.85 * tw))
	# Bulan besar di tengah atas + halo + kawah (skala 0.75 dari portrait
	# supaya proporsinya pas di layar 720 px).
	var moon := Vector2(w * 0.5, h * 0.24)
	draw_circle(moon, 112, Color(0.85, 0.88, 0.95, 0.08))
	draw_circle(moon, 96, Color(0.85, 0.88, 0.95, 0.10))
	draw_circle(moon, 81, Color(0.88, 0.90, 0.96))
	draw_circle(moon + Vector2(-26, -15), 12, Color(0.78, 0.81, 0.88))
	draw_circle(moon + Vector2(21, 20), 8, Color(0.78, 0.81, 0.88))
	draw_circle(moon + Vector2(30, -29), 6, Color(0.80, 0.83, 0.90))
	draw_circle(moon + Vector2(-6, 33), 5, Color(0.80, 0.83, 0.90))
	# Kabut bergerak pelan di bagian bawah layar.
	for f in _fog:
		var fx := float(f["x"]) + sin(time * 0.05 + float(f["phase"])) * float(f["speed"]) * 4.0
		var fy := float(f["y"]) + cos(time * 0.04 + float(f["phase"])) * 10.0
		draw_circle(Vector2(fx, fy), float(f["r"]), Color(0.62, 0.62, 0.68, 0.06))
		draw_circle(Vector2(fx + 40.0, fy + 18.0), float(f["r"]) * 0.7,
			Color(0.62, 0.62, 0.68, 0.05))
