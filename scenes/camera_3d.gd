extends Camera3D

var projectile = preload("res://scenes/projectile.tscn")
var current_projectile := 0
var max_projectile = GameData.get_projectile_count()
@onready var projectile_label: Label = %ProjectileLabel
@onready var game_manager: GameManager = get_node("../../GameManager")
@onready var force_label: Label = %ForceLevel
@onready var pause_container: VBoxContainer = %PauseContainer

var is_paused := false

@export var mouse_sensitivity: float = 0.002
var force_level: int = 100

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	current_projectile = max_projectile
	projectile_label.text = "Projectile: " + str(current_projectile)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pause_container.hide()
	%Restart.pressed.connect(_on_pause_restart_pressed)
	%MainMenu2.pressed.connect(_on_pause_main_menu_pressed)
	%Quit.pressed.connect(_on_pause_quit_pressed)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if not game_manager.is_playing():
		return

	if Input.is_action_just_pressed("fire"):
		print("fire")
		fire()

func fire():
	if not game_manager.is_playing() or current_projectile <= 0 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	var p := projectile.instantiate() as RigidBody3D
	if p == null:
		push_error("Projectile scene root must be a RigidBody3D.")
		return

	current_projectile -= 1
	projectile_label.text = "Projectile: " + str(current_projectile)
	
	#instantiate projectile
	p.add_to_group("ProjectileGroup")
	
	#add to current scene
	get_tree().current_scene.add_child(p)
	
	#spawn from "gun" position (cam)
	p.global_position = global_position + Vector3(0 ,0.75 ,0)
	AudioManager.play_sfx("shot", global_position)
	
	var center := get_viewport().get_visible_rect().size / 2.0
	var direction := project_ray_normal(center)
	
	p.apply_central_impulse(direction * force_level)
	
	if current_projectile == 0:
		game_manager.begin_out_of_ammo_wait()

@export var rotation_speed := 0.01
var pitch := 0.0
@export var min_pitch := -80.0
@export var max_pitch := 80.0
@export var zoom_speed := 1.0
@export var zoom_max := 80.0
@export var zoom_min := 5.0
@onready var timer: Timer = $"../../CanvasLayer/Timer/Timer"

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and game_manager.is_playing() and not is_paused:
		_pause_game()
		
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and is_paused:
			_resume_game()
		
		if event.pressed:
			if event.is_action_pressed("force_up"):
				force_level = clamp(force_level + 25, 50, 150)
				print("Force level: " + str(force_level))
					
			if event.is_action_pressed("force_down"):
				force_level = clamp(force_level - 25, 50, 150)
				print("Force level: " + str(force_level))
				
			force_label.text = "Force Level: " + str(force_level)
				
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			rotate_y(-event.relative.x * mouse_sensitivity)
			rotate_x(-event.relative.y * mouse_sensitivity)
				
			if Input.is_action_pressed("camera_rotate"):
				var camera_pivot = get_parent()
		
				#horizontal rotation
				var rotation_x = -event.relative.x * rotation_speed
				camera_pivot.rotate_y(rotation_x)
		
				#vertical rotation
				pitch -= event.relative.y * rotation_speed
				pitch = clamp(pitch,deg_to_rad(min_pitch), deg_to_rad(max_pitch))
				camera_pivot.rotation.x = pitch

		elif event.is_action_pressed("camera_zoom"): zoom(-zoom_speed)
		elif event.is_action_pressed("cam_zoom_out"): zoom(zoom_speed)

func _pause_game() -> void:
	is_paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	timer.paused = true
	pause_container.show()

func _resume_game() -> void:
	is_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	timer.paused = false
	pause_container.hide()

func _on_pause_restart_pressed() -> void:
	is_paused = false
	timer.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := get_tree().reload_current_scene()
	if error != OK:
		push_error("Could not restart the game: " + error_string(error))

func _on_pause_main_menu_pressed() -> void:
	is_paused = false
	timer.paused = false
	AudioManager.stop_music()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := get_tree().change_scene_to_file("res://scenes/menu.tscn")
	if error != OK:
		push_error("Could not return to the main menu: " + error_string(error))

func _on_pause_quit_pressed() -> void:
	get_tree().quit()
	
func zoom(amount:float):
	position.z = clamp(position.z + amount, zoom_min, zoom_max)
