extends Camera3D

var projectile = preload("res://scenes/projectile.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("fire"):
		print("fire")
		fire()

func fire():
	#instantiate projectile
	var p = projectile.instantiate()
	
	#add to current scene
	get_tree().current_scene.add_child(p)
	
	#spawm from "gun" position (cam)
	p.global_position = global_position + Vector3(0 ,1 ,0)
	
	var mousepos = get_viewport().get_mouse_position()
	var direction = project_ray_normal(mousepos)
	
	#var direction = -global_transform.basis.z.normalized()
	const force = 50

	p.apply_central_impulse(direction * force)
