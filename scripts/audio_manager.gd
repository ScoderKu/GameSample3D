extends Node

const SAMPLE_RATE := 22050
const SFX_PLAYER_COUNT := 12
const SFX_DEFAULT_VOLUME_DB := 0.0
const SFX_UNIT_SIZE := 25.0
const SFX_MAX_DISTANCE := 120.0
const SFX_VOLUME_DB := {
	"shot": -14.0,
	"explosion": 6.0,
}

var _sfx_players: Array[AudioStreamPlayer3D] = []
var _sfx_streams: Dictionary = {}
var _next_player := 0
var _registered_bodies: Dictionary = {}
var _last_collision_time: Dictionary = {}
@onready var music: AudioStreamPlayer = $Music

func _ready() -> void:
	music.play()
	
	for index in range(SFX_PLAYER_COUNT):
		var player := AudioStreamPlayer3D.new()
		player.name = "SfxPlayer%d" % index
		player.volume_db = SFX_DEFAULT_VOLUME_DB
		player.unit_size = SFX_UNIT_SIZE
		player.max_distance = SFX_MAX_DISTANCE
		player.max_db = 6.0
		add_child(player)
		_sfx_players.append(player)

	_sfx_streams = {
		"shot": _make_sfx("shot", 0.24),
		"explosion": _make_sfx("explosion", 0.72),
	}

	get_tree().node_added.connect(_on_node_added)
	_register_existing_bodies(get_tree().current_scene)

func start_music() -> void:
	if is_instance_valid(music) and not music.playing:
		music.play()

func stop_music() -> void:
	if is_instance_valid(music) and music.playing:
		music.stop()

func play_sfx(sound_name: String, world_position: Vector3) -> void:
	if not _sfx_streams.has(sound_name):
		return

	var player := _get_available_player()
	player.stream = _sfx_streams[sound_name]
	player.volume_db = SFX_VOLUME_DB.get(sound_name, SFX_DEFAULT_VOLUME_DB)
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
