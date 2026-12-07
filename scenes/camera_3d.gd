extends Camera3D

var projectile = preload("res://scenes/projectile.tscn")
const max_projectile = 10
var current_projectile = max_projectile
@onready var projectile_label: Label = %ProjectileLabel
@onready var game_manager: GameManager = get_node("../../GameManager")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	projectile_label.text = "Projectile: " + str(max_projectile)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if not game_manager.is_playing():
		return

	if Input.is_action_just_pressed("fire"):
		print("fire")
		fire()

func fire():
	if not game_manager.is_playing() or current_projectile <= 0:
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
	p.global_position = global_position + Vector3(0 ,1 ,0)
	
	var mousepos = get_viewport().get_mouse_position()
	var direction = project_ray_normal(mousepos)
	const force = 100

	p.apply_central_impulse(direction * force)
	if current_projectile == 0:
		game_manager.begin_out_of_ammo_wait()

@export var rotation_speed := 0.01
var pitch := 0.0
@export var min_pitch := -80.0
@export var max_pitch := 80.0
@export var zoom_speed := 1.0
@export var zoom_max := 80.0
@export var zoom_min := 5.0

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_action_pressed("camera_rotate"):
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
	
func zoom(amount:float):
	position.z = clamp(position.z + amount, zoom_min, zoom_max)
