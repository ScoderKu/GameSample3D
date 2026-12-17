extends RigidBody3D

@export var fail_height := -1.0
@export var fail_slide := 1.5
@export var fail_tilt_deg := 45.0
@export var score := 10

@export var is_explosive := false             
@export var explosion_scene: PackedScene = preload("res://scenes/explosion_effect.tscn")
@export var explosion_radius := 10    
@export var explosion_force := 25   

var original_pos: Vector3
var original_up: Vector3
var has_exploded := false
var fallen_recorded := false

func _ready() -> void:
	original_pos = global_position
	original_up = global_transform.basis.y.normalized()
	add_to_group("BlockGroup")

func has_fallen() -> bool:
	if not fallen_recorded:
		fallen_recorded = (
			(global_position.y - original_pos.y) < fail_height
			or Vector2(global_position.x, global_position.z).distance_to(Vector2(original_pos.x, original_pos.z)) > fail_slide
			or rad_to_deg(original_up.angle_to(global_transform.basis.y.normalized())) > fail_tilt_deg
		)

	if fallen_recorded and is_explosive and not has_exploded:
		explode()
		
	return fallen_recorded

func explode() -> void:
	has_exploded = true
	AudioManager.play_sfx("explosion", global_position)
	# Camera shake + FOV kick, cường độ giảm theo khoảng cách tới camera
	var cam := get_tree().current_scene.get_node_or_null("CameraPivot/Camera3D")
	if cam and cam.has_method("shake_camera"):
		var dist := global_position.distance_to(cam.global_position)
		var strength := clampf(explosion_radius * 2.0 / maxf(dist, 1.0), 0.1, 1.0)
		cam.shake_camera(strength)
		cam.fov_kick_camera(strength)
	
	# explode effect
	if explosion_scene:
		var effect = explosion_scene.instantiate()
		get_tree().current_scene.add_child(effect)
		effect.global_position = global_position
	
	for body in get_tree().get_nodes_in_group("BlockGroup"):
		if body is RigidBody3D and body != self:
			var dir = body.global_position - global_position
			var dist = dir.length()
			if dist <= explosion_radius and dist > 0.01:
				var strength = (1.0 - (dist / explosion_radius)) * explosion_force
				body.apply_central_impulse(dir.normalized() * strength)
	
	visible = false
	collision_layer = 0
	collision_mask = 0
	freeze = true
