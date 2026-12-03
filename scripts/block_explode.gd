extends RigidBody3D

@export var fail_height := -1.0
@export var fail_slide := 1.5
@export var fail_tilt_deg := 45.0 
@export var score := 10

# --- Cấu hình hiệu ứng nổ ---
@export var is_explosive := false             # Tích chọn ở Inspector nếu đây là block bom
@export var explosion_scene: PackedScene      # Kéo thả file ExplosionEffect.tscn vào đây
@export var explosion_radius := 5.0           # Bán kính vụ nổ (mét)
@export var explosion_force := 15.0           # Lực hất văng các block xung quanh

var original_pos: Vector3
var original_up: Vector3
var has_exploded := false

func _ready() -> void:
	original_pos = global_position
	original_up = global_transform.basis.y
	add_to_group("BlockGroup")

func has_fallen() -> bool:
	var fallen := false
	
	if (global_position.y - original_pos.y) < fail_height:
		fallen = true
	elif Vector2(global_position.x, global_position.z).distance_to(Vector2(original_pos.x, original_pos.z)) > fail_slide:
		fallen = true
	elif rad_to_deg(original_up.angle_to(global_transform.basis.y)) > fail_tilt_deg:
		fallen = true
		
	# Nếu là block nổ và vừa bị tác động đổ -> Kích hoạt nổ 1 lần
	if fallen and is_explosive and not has_exploded:
		explode()
		
	return fallen

func explode() -> void:
	has_exploded = true
	
	# 1. Tạo hiệu ứng hình ảnh vụ nổ tại vị trí của block
	if explosion_scene:
		var effect = explosion_scene.instantiate()
		get_tree().current_scene.add_child(effect)
		effect.global_position = global_position
	
	# 2. Hất văng các block khác trong bán kính nổ
	for body in get_tree().get_nodes_in_group("BlockGroup"):
		if body is RigidBody3D and body != self:
			var dir = body.global_position - global_position
			var dist = dir.length()
			if dist <= explosion_radius and dist > 0.01:
				# Càng gần tâm nổ lực đẩy càng mạnh
				var strength = (1.0 - (dist / explosion_radius)) * explosion_force
				body.apply_central_impulse(dir.normalized() * strength)
	
	# 3. Ẩn hình dạng và tắt va chạm của block nổ (giữ lại node để không làm sai tổng số block)
	visible = false
	collision_layer = 0
	collision_mask = 0
	freeze = true
