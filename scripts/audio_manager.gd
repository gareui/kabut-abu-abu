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


func _apply_mute() -> void:
	var sfx_vol := MUTED_VOLUME_DB if _muted else SFX_VOLUME_DB
	var music_vol := MUTED_VOLUME_DB if _muted else MUSIC_VOLUME_DB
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
