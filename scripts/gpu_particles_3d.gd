extends GPUParticles3D

func _ready() -> void:
	emitting = true
	# Đợi hiệu ứng chạy xong rồi tự xóa node khỏi game
	await finished
	queue_free()
