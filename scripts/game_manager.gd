extends Node
class_name GameManager

@export var win_threshold := 0.6
@export var settle_time_to_lose := 0.75
@export var max_last_shot_wait := 5.0

enum State { PLAYING, WON, LOST }

var state: State = State.PLAYING
var out_of_ammo := false
var out_of_ammo_elapsed := 0.0
var settled_elapsed := 0.0

@onready var score_label: Label = %ScoreLabel
@onready var victory: Label = %Victory
@onready var end_game_container: CenterContainer = %EndGameContainer
@onready var restart_button: Button = %RestartButton
@onready var block_fallen: Label = %BlockFallen
@onready var block: Label = %Block
@onready var timer_label: Label = %Timer
@onready var timer: Timer = $"../CanvasLayer/Timer/Timer"
@onready var star_assessment: Label = %StarAssessment
@onready var camera_3d: Camera3D = $"../CameraPivot/Camera3D"

func _ready() -> void:
	state = State.PLAYING
	out_of_ammo = false
	out_of_ammo_elapsed = 0.0
	settled_elapsed = 0.0
	score_label.text = "Score: 0"
	block.text = "Remaining Block: 0"
	timer_label.text = "Time: 00.00"
	victory.text = ""
	star_assessment.text = ""
	end_game_container.hide()
	restart_button.pressed.connect(_on_restart_button_pressed)

func is_playing() -> bool:
	return state == State.PLAYING

func begin_out_of_ammo_wait() -> void:
	if is_playing():
		out_of_ammo = true

func finish_game(won: bool) -> void:
	if not is_playing():
		return

	state = State.WON if won else State.LOST
	victory.text = "VICTORY" if won else "YOU LOSE"
	end_game_container.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print(victory.text)

func _on_restart_button_pressed() -> void:
	get_tree().reload_current_scene()

func _physics_process(delta: float) -> void:
	if not is_playing():
		return
	if timer.time_left >= 0:
		timer_label.text = "Time: " + str(int(ceil(timer.time_left)))
		
	var blocks = get_tree().get_nodes_in_group("BlockGroup")
	var num_blocks_fallen := 0
	var current_score := 0

	for cur_block in blocks:
		if cur_block.has_fallen():
			num_blocks_fallen += 1
			current_score += cur_block.score

	score_label.text = "Score: " + str(current_score)
	block_fallen.text = "Fallen Block: " + str(num_blocks_fallen)
	block.text = "Rem. Block: " + str(blocks.size() - num_blocks_fallen)

	if not blocks.is_empty() and float(num_blocks_fallen) / blocks.size() >= win_threshold:
		finish_game(true)
		if timer.time_left >= 45 and camera_3d.current_projectile >= 7:
			star_assessment.text = "* * *"
			return
		elif timer.time_left >= 30 and camera_3d.current_projectile >= 4:
			star_assessment.text = "* *"
			return
		else: 
			star_assessment.text = "*"
		return

	elif out_of_ammo:
		out_of_ammo_elapsed += delta
		if _all_physics_settled():
			settled_elapsed += delta
		else:
			settled_elapsed = 0.0

		if settled_elapsed >= settle_time_to_lose or out_of_ammo_elapsed >= max_last_shot_wait:
			finish_game(false)
	elif timer.time_left == 0:
			finish_game(false)

func _all_physics_settled() -> bool:
	for group_name in ["BlockGroup", "ProjectileGroup"]:
		for body in get_tree().get_nodes_in_group(group_name):
			if body is RigidBody3D and not body.sleeping:
				return false
	return true
