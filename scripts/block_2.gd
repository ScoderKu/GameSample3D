extends RigidBody3D

@export var fail_height := -1.0
@export var fail_slide := 1.5
@export var score = 30

var original_pos: Vector3
var original_up: Vector3

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	original_pos = global_position
	original_up = global_transform.basis.y
	add_to_group("BlockGroup")
	
func has_fallen() -> bool:	
	if (global_position.y - original_pos.y) < fail_height:
		return true
		
	var flat_current = Vector2(global_position.x, global_position.z)
	var flat_original = Vector2(original_pos.x, original_pos.z)
	if flat_current.distance_to(flat_original) > fail_slide:
		return true
				
	return false
