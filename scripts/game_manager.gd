extends Node
class_name GameManager

@export var win_threshold := 0.6
@export var settle_time_to_lose := 0.75
@export var max_last_shot_wait := 5.0

enum State { INTRO, PLAYING, WON, LOST }

var state: State = State.INTRO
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
@onready var crosshair: Label = %Crosshair
@onready var save_name: LineEdit = %SaveName
@onready var save_score_button: Button = %SaveScoreButton
@onready var save_status: Label = %SaveStatus

var final_completion_time := 0.0
var final_projectiles_used := 0
var final_stars := 0

func _ready() -> void:
	AudioManager.start_music()
	state = State.INTRO
	out_of_ammo = false
	out_of_ammo_elapsed = 0.0
	settled_elapsed = 0.0
	score_label.text = "Score: 0"
	block.text = "Remaining Block: 0"
	timer_label.text = "Time: 00.00"
	victory.text = ""
	star_assessment.text = ""
	final_completion_time = 0.0
	final_projectiles_used = 0
	final_stars = 0
	end_game_container.hide()
	timer.stop()
	timer.wait_time = GameData.get_time_limit()
	restart_button.pressed.connect(_on_restart_button_pressed)
	save_score_button.pressed.connect(_on_save_score_button_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_button_pressed)
	
func is_playing() -> bool:
	return state == State.PLAYING

func start_gameplay() -> void:
	state = State.PLAYING
	timer.start()

func begin_out_of_ammo_wait() -> void:
	if is_playing():
		out_of_ammo = true

func finish_game(won: bool) -> void:
	if not is_playing():
		return

	state = State.WON if won else State.LOST
	victory.text = "VICTORY" if won else "YOU LOSE"
	save_name.text = ""
	save_name.visible = won
	save_status.text = "" if won else "Scores can only be saved after a win."
	save_status.visible = true
	save_score_button.visible = won
	save_score_button.disabled = false
	end_game_container.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crosshair.hide()
	print(victory.text)

func _on_restart_button_pressed() -> void:
	get_tree().reload_current_scene()

func _on_save_score_button_pressed() -> void:
	if save_name.text.strip_edges().is_empty():
		save_status.text = "Enter a name to save your score."
		save_name.grab_focus()
		return

	var error := GameData.save_score(
		save_name.text,
		final_completion_time,
		final_projectiles_used,
		final_stars,
		state == State.WON
	)
	if error != OK:
		save_status.text = "Could not save score: " + error_string(error)
		push_error("Could not save score: " + error_string(error))
		return

	save_status.text = "Score saved!"
	save_score_button.disabled = true

func _on_main_menu_button_pressed() -> void:
	AudioManager.stop_music()
	var error := get_tree().change_scene_to_file("res://scenes/menu.tscn")
	if error != OK:
		push_error("Could not return to the main menu: " + error_string(error))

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
		final_completion_time = maxf(0.0, GameData.get_time_limit() - timer.time_left)
		final_projectiles_used = GameData.get_projectile_count() - camera_3d.current_projectile
		if timer.time_left >= 0.75 * timer.wait_time and camera_3d.current_projectile >= 0.7 * camera_3d.max_projectile:
			star_assessment.text = "* * *"
			final_stars = 3
		elif timer.time_left >= 0.5 * timer.wait_time and camera_3d.current_projectile >= 0.4 * camera_3d.max_projectile:
			star_assessment.text = "* *"
			final_stars = 2
		else: 
			star_assessment.text = "*"
			final_stars = 1
		finish_game(true)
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
