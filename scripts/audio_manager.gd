extends Node

const SAMPLE_RATE := 22050
const MUSIC_DURATION := 8.0
const SFX_PLAYER_COUNT := 12

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer3D] = []
var _sfx_streams: Dictionary = {}
var _next_player := 0
var _registered_bodies: Dictionary = {}
var _last_collision_time: Dictionary = {}

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "BackgroundMusic"
	_music_player.volume_db = -17.0
	add_child(_music_player)
	_music_player.stream = _make_music()

	for index in range(SFX_PLAYER_COUNT):
		var player := AudioStreamPlayer3D.new()
		player.name = "SfxPlayer%d" % index
		player.volume_db = -8.0
		player.max_distance = 55.0
		add_child(player)
		_sfx_players.append(player)

	_sfx_streams = {
		"shot": _make_sfx("shot", 0.24),
		"marble": _make_sfx("marble", 0.22),
		"hit": _make_sfx("hit", 0.32),
		"explosion": _make_sfx("explosion", 0.72),
	}

	get_tree().node_added.connect(_on_node_added)
	_register_existing_bodies(get_tree().current_scene)

func start_music() -> void:
	if not _music_player.playing:
		_music_player.play()

func stop_music() -> void:
	_music_player.stop()

func play_sfx(sound_name: String, world_position: Vector3) -> void:
	if not _sfx_streams.has(sound_name):
		push_error("Unknown sound effect: " + sound_name)
		return

	var player := _get_available_player()
	player.stream = _sfx_streams[sound_name]
	player.global_position = world_position
	player.play()

func _register_existing_bodies(node: Node) -> void:
	if node == null:
		return
	if node is RigidBody3D:
		_register_body.call_deferred(node)
	for child in node.get_children():
		_register_existing_bodies(child)

func _on_node_added(node: Node) -> void:
	if node is RigidBody3D:
		_register_body.call_deferred(node)

func _register_body(body: RigidBody3D) -> void:
	if not is_instance_valid(body) or body.is_queued_for_deletion():
		return
	if body.get_instance_id() in _registered_bodies:
		return

	body.contact_monitor = true
	body.max_contacts_reported = 4
	body.body_entered.connect(_on_body_entered.bind(body))
	_registered_bodies[body.get_instance_id()] = true

func _on_body_entered(other: Node, receiver: RigidBody3D) -> void:
	if not is_instance_valid(other) or not is_instance_valid(receiver):
		return
	if other is RigidBody3D and receiver.get_instance_id() > other.get_instance_id():
		return

	var sound_name := ""
	if receiver.is_in_group("ProjectileGroup") or other.is_in_group("ProjectileGroup"):
		if receiver.is_in_group("BlockGroup") or other.is_in_group("BlockGroup"):
			sound_name = "hit"
		elif receiver.is_in_group("ProjectileGroup") and other.is_in_group("ProjectileGroup"):
			sound_name = "marble"

	if sound_name.is_empty():
		return

	var now := Time.get_ticks_msec()
	if now - _last_collision_time.get(sound_name, 0) < 110:
		return
	_last_collision_time[sound_name] = now
	play_sfx(sound_name, receiver.global_position)

func _get_available_player() -> AudioStreamPlayer3D:
	for player in _sfx_players:
		if not player.playing:
			return player

	var player := _sfx_players[_next_player]
	_next_player = (_next_player + 1) % _sfx_players.size()
	return player

func _make_music() -> AudioStreamWAV:
	var frame_count := int(SAMPLE_RATE * MUSIC_DURATION)
	var chord_roots := [130.81, 174.61, 146.83, 196.00]
	var melody_notes: Array[float] = [523.25, 392.0, 440.0, 349.23]
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)

	for frame in range(frame_count):
		var time := float(frame) / SAMPLE_RATE
		var chord_index := int(time / 2.0) % chord_roots.size()
		var beat_time := fposmod(time, 2.0)
		var edge := minf(minf(beat_time / 0.08, (2.0 - beat_time) / 0.08), 1.0)
		var root: float = chord_roots[chord_index]
		var chord := (
			sin(TAU * root * time) * 0.55
			+ sin(TAU * root * 1.25 * time) * 0.3
			+ sin(TAU * root * 1.5 * time) * 0.22
		)
		var melody_note: float = melody_notes[int(time / 0.5) % melody_notes.size()]
		var melody_envelope := exp(-fposmod(time, 0.5) * 4.5)
		var sample := chord * edge * 0.27 + sin(TAU * melody_note * time) * melody_envelope * 0.035
		pcm.encode_s16(frame * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frame_count
	stream.data = pcm
	return stream

func _make_sfx(kind: String, duration: float) -> AudioStreamWAV:
	var frame_count := int(SAMPLE_RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)

	for frame in range(frame_count):
		var time := float(frame) / SAMPLE_RATE
		var progress := time / duration
		var noise := randf_range(-1.0, 1.0)
		var sample := 0.0

		match kind:
			"shot":
				sample = sin(TAU * (420.0 * time - 500.0 * time * time)) * exp(-15.0 * time) * 0.45
				sample += noise * exp(-32.0 * time) * 0.11
			"marble":
				sample = sin(TAU * (750.0 * time - 1250.0 * time * time)) * exp(-20.0 * time) * 0.28
				sample += noise * exp(-42.0 * time) * 0.05
			"hit":
				sample = sin(TAU * (145.0 - 65.0 * progress) * time) * exp(-13.0 * time) * 0.42
				sample += noise * exp(-20.0 * time) * 0.13
			"explosion":
				sample = sin(TAU * (105.0 - 68.0 * progress) * time) * exp(-5.5 * time) * 0.43
				sample += noise * exp(-5.0 * time) * 0.3

		var fade := minf(1.0, (duration - time) / 0.025)
		pcm.encode_s16(frame * 2, int(clampf(sample * fade, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = pcm
	return stream
