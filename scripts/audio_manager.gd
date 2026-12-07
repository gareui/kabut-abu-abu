# Gray Fog (ex Kabut Abu-Abu) — Fase 2: AudioManager
# Semua aset audio disintesis sendiri (lihat
# ~/workspace/game-dev/kabut-abu-abu-tools/gen_audio.py).
# Musik: res://audio/music_loop.ogg (OGG Vorbis, loop 48 dtk).
# SFX: res://audio/sfx_*.wav (16-bit mono 22050 Hz).
#
# Dipakai dari main.gd, contoh:
#   audio_manager.play_sfx("hit")
#   audio_manager.set_muted(true)
# Nama SFX yang tidak dikenal diabaikan diam-diam (tanpa crash).
# Aman di lingkungan headless tanpa audio device.
class_name AudioManager
extends Node

const MUSIC_VOLUME_DB := -18.0
const SFX_VOLUME_DB := -12.0
const MUTED_VOLUME_DB := -80.0
const SFX_POOL_SIZE := 4

const MUSIC_STREAM: AudioStream = preload("res://audio/music_loop.ogg")

const SFX_STREAMS := {
	"hit": preload("res://audio/sfx_hit.wav"),
	"miss": preload("res://audio/sfx_miss.wav"),
	"step": preload("res://audio/sfx_step.wav"),
	"brew": preload("res://audio/sfx_brew.wav"),
	"drink": preload("res://audio/sfx_drink.wav"),
	"ritual": preload("res://audio/sfx_ritual.wav"),
	"sequence_up": preload("res://audio/sfx_sequence_up.wav"),
	"click": preload("res://audio/sfx_click.wav"),
	"death": preload("res://audio/sfx_death.wav"),
	"game_over": preload("res://audio/sfx_game_over.wav"),
}

var _muted := false
var _music_volume := 1.0  # Fase 3: 0.0-1.0, default 1.0 = loudness lama persis
var _sfx_volume := 1.0
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _music_player: AudioStreamPlayer


func _ready() -> void:
	# Pool SFX: round-robin supaya SFX yang bertabrakan tidak saling
	# memotong (mis. beberapa hit berurutan).
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_VOLUME_DB
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = MUSIC_STREAM
	_music_player.volume_db = MUSIC_VOLUME_DB
	_music_player.bus = "Master"
	var music_stream: AudioStream = MUSIC_STREAM
	if music_stream is AudioStreamOggVorbis:
		(music_stream as AudioStreamOggVorbis).loop = true
	elif music_stream is AudioStreamWAV:
		var wav := music_stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.get_length()
	add_child(_music_player)

	_apply_mute()
	_apply_volumes()
	_start_music()


func play_sfx(sfx_name: String) -> void:
	if not SFX_STREAMS.has(sfx_name):
		return
	if _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = SFX_STREAMS[sfx_name]
	player.play()


func set_muted(m: bool) -> void:
	_muted = m
	_apply_mute()


func is_muted() -> bool:
	return _muted


# --- Fase 3: volume sliders (§4 desain) -----------------------------------
# effective_dB = BASE + linear_to_db(v); v = 0 -> -80 dB (silent).
# Default v = 1.0 -> BASE persis (loudness lama tidak berubah).
func set_music_volume(v: float) -> void:
	_music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()


func set_sfx_volume(v: float) -> void:
	_sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()


func get_music_volume() -> float:
	return _music_volume


func get_sfx_volume() -> float:
	return _sfx_volume


func _volume_db(base_db: float, v: float) -> float:
	if v <= 0.0:
		return MUTED_VOLUME_DB
	return base_db + linear_to_db(v)


func _apply_volumes() -> void:
	if _muted:
		return  # mute override: _apply_mute sudah menaruh -80 dB
	for p in _sfx_players:
		p.volume_db = _volume_db(SFX_VOLUME_DB, _sfx_volume)
	if _music_player != null:
		_music_player.volume_db = _volume_db(MUSIC_VOLUME_DB, _music_volume)


func _apply_mute() -> void:
	var sfx_vol := MUTED_VOLUME_DB if _muted else _volume_db(SFX_VOLUME_DB, _sfx_volume)
	var music_vol := MUTED_VOLUME_DB if _muted else _volume_db(MUSIC_VOLUME_DB, _music_volume)
	for p in _sfx_players:
		p.volume_db = sfx_vol
	if _music_player != null:
		_music_player.volume_db = music_vol


func _start_music() -> void:
	# Headless tanpa output audio: AudioServer tetap ada tapi tidak ada
	# device; play() di kondisi itu aman (tidak bersuara), tapi tetap
	# dijaga supaya tidak pernah crash di _ready.
	if _music_player == null or _music_player.stream == null:
		return
	if AudioServer.get_bus_count() == 0:
		return
	_music_player.play()
