extends RigidBody3D

@export var fail_height := -1.0
@export var score = 50
@export var counts_as_block := true

var original_pos: Vector3
var fallen_recorded := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	original_pos = global_position
	if counts_as_block:
		add_to_group("BlockGroup")
	
func has_fallen() -> bool:	
	if not fallen_recorded and (global_position.y - original_pos.y) < fail_height:
		fallen_recorded = true
	return fallen_recorded
