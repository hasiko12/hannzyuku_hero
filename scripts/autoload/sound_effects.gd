extends Node

## Procedural sound effects generator and player.
## All sounds are generated as AudioStreamWAV at startup.

const SAMPLE_RATE := 22050
const POOL_SIZE := 4

var _players: Array[AudioStreamPlayer] = []
var _next_player := 0

var _sfx_collision: AudioStreamWAV
var _sfx_wall_slam: AudioStreamWAV
var _sfx_attack_normal: AudioStreamWAV
var _sfx_attack_heavy: AudioStreamWAV
var _sfx_monster_attack: AudioStreamWAV
var _sfx_castle_capture: AudioStreamWAV
var _sfx_summon: AudioStreamWAV
var _sfx_ui_open: AudioStreamWAV


func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_sfx_collision = _generate_collision()
	_sfx_wall_slam = _generate_wall_slam()
	_sfx_attack_normal = _generate_attack_normal()
	_sfx_attack_heavy = _generate_attack_heavy()
	_sfx_monster_attack = _generate_monster_attack()
	_sfx_castle_capture = _generate_castle_capture()
	_sfx_summon = _generate_summon()
	_sfx_ui_open = _generate_ui_open()


func _play(stream: AudioStreamWAV) -> void:
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = stream
	player.play()


func play_collision() -> void:
	_play(_sfx_collision)


func play_wall_slam() -> void:
	_play(_sfx_wall_slam)


func play_attack_normal() -> void:
	_play(_sfx_attack_normal)


func play_attack_heavy() -> void:
	_play(_sfx_attack_heavy)


func play_monster_attack() -> void:
	_play(_sfx_monster_attack)


func play_castle_capture() -> void:
	_play(_sfx_castle_capture)


func play_summon() -> void:
	_play(_sfx_summon)


func play_ui_open() -> void:
	_play(_sfx_ui_open)


# ============================================================
# Sound Generation Helpers
# ============================================================

func _make_stream(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream


func _generate_collision() -> AudioStreamWAV:
	# Metallic clash: noise burst + mid-high sine overtones
	var duration := 0.15
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var env := maxf(0.0, 1.0 - t / duration)
		env *= env  # quadratic decay
		var noise := randf_range(-1.0, 1.0) * 0.5
		var tone := sin(TAU * 800.0 * t) * 0.3 + sin(TAU * 1200.0 * t) * 0.2
		var val := (noise + tone) * env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_wall_slam() -> AudioStreamWAV:
	# Heavy impact: low-frequency boom + noise burst
	var duration := 0.3
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var env := maxf(0.0, 1.0 - t / duration)
		var boom := sin(TAU * 80.0 * t) * 0.6 * env * env
		var crack := randf_range(-1.0, 1.0) * 0.4 * maxf(0.0, 1.0 - t / 0.08)
		var val := boom + crack
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_attack_normal() -> AudioStreamWAV:
	# Quick sword slash: fast descending noise sweep
	var duration := 0.12
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var env := maxf(0.0, 1.0 - t / duration)
		var freq := lerpf(2000.0, 400.0, t / duration)
		var tone := sin(TAU * freq * t) * 0.4
		var noise := randf_range(-1.0, 1.0) * 0.3 * maxf(0.0, 1.0 - t / 0.05)
		var val := (tone + noise) * env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_attack_heavy() -> AudioStreamWAV:
	# Powerful strike: deep bass hit + mid crunch
	var duration := 0.25
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var env := maxf(0.0, 1.0 - t / duration)
		var bass := sin(TAU * 120.0 * t) * 0.5 * env * env
		var mid := sin(TAU * 600.0 * t) * 0.2 * maxf(0.0, 1.0 - t / 0.1)
		var noise := randf_range(-1.0, 1.0) * 0.3 * maxf(0.0, 1.0 - t / 0.06)
		var val := bass + mid + noise
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_monster_attack() -> AudioStreamWAV:
	# Monster growl/roar: modulated low sine with vibrato
	var duration := 0.35
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var env := minf(t / 0.05, 1.0) * maxf(0.0, 1.0 - t / duration)
		var vibrato := sin(TAU * 8.0 * t) * 30.0
		var growl := sin(TAU * (150.0 + vibrato) * t) * 0.5
		var rumble := sin(TAU * 60.0 * t) * 0.3
		var val := (growl + rumble) * env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_castle_capture() -> AudioStreamWAV:
	# Fanfare: ascending C5-E5-G5 chord
	var duration := 0.6
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes := [523.25, 659.25, 783.99]  # C5, E5, G5
	var note_dur := duration / notes.size()
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var note_index := mini(int(t / note_dur), notes.size() - 1)
		var note_t := t - note_index * note_dur
		var env := minf(note_t / 0.01, 1.0) * maxf(0.0, 1.0 - note_t / note_dur)
		var freq: float = notes[note_index]
		var tone := sin(TAU * freq * t) * 0.4 + sin(TAU * freq * 2.0 * t) * 0.15
		var val := tone * env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_summon() -> AudioStreamWAV:
	# Mystical ascending arpeggio (~3 seconds)
	var duration := 3.0
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	# C4, E4, G4, B4, C5, E5, G5, C6
	var arp_notes := [261.63, 329.63, 392.00, 493.88, 523.25, 659.25, 783.99, 1046.50]
	var arp_note_dur := duration / arp_notes.size()
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var note_index := mini(int(t / arp_note_dur), arp_notes.size() - 1)
		var note_t := t - note_index * arp_note_dur
		var env := minf(note_t / 0.02, 1.0) * maxf(0.0, 1.0 - note_t / (arp_note_dur * 0.9))
		var global_env := lerpf(0.3, 1.0, t / duration)
		var freq: float = arp_notes[note_index]
		var tone := sin(TAU * freq * t) * 0.3
		tone += sin(TAU * freq * 2.0 * t) * 0.1
		tone += sin(TAU * freq * 1.5 * t) * 0.05
		var vibrato := sin(TAU * 5.0 * t) * freq * 0.01
		tone += sin(TAU * (freq + vibrato) * t) * 0.1
		var val := tone * env * global_env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)


func _generate_ui_open() -> AudioStreamWAV:
	# Short pleasant chime: two quick notes
	var duration := 0.25
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes := [880.0, 1108.73]  # A5, C#6
	var note_dur := duration / notes.size()
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var note_index := mini(int(t / note_dur), notes.size() - 1)
		var note_t := t - note_index * note_dur
		var env := minf(note_t / 0.005, 1.0) * maxf(0.0, 1.0 - note_t / note_dur)
		var freq: float = notes[note_index]
		var tone := sin(TAU * freq * t) * 0.3 + sin(TAU * freq * 2.0 * t) * 0.1
		var val := tone * env
		data.encode_s16(i * 2, clampi(int(val * 32767.0), -32768, 32767))
	return _make_stream(data)
