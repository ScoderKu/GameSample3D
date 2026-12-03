extends Node

@export var win_treshold = 0.5

var victory_reached = false
@onready var score_label: Label = %ScoreLabel

func _ready() -> void:
	victory_reached = false
	score_label.text = "Score: 0"
	
func _physics_process(_delta: float) -> void:
	if victory_reached:
			return
			
	var blocks = get_tree().get_nodes_in_group("BlockGroup")
	var num_blocks_fallen: float = 0
	var total_block_amount: float = blocks.size()
	if total_block_amount == 0:
		return
	var current_score: int = -70
	
	for b in blocks:
		if b.has_fallen():
			num_blocks_fallen += 1
			current_score += b.score 
			
	score_label.text = "Score: " + str(current_score)
			
	if num_blocks_fallen / total_block_amount > win_treshold:
		victory_reached = true
		print("VICTORY")
		
func _process(_delta: float) -> void:
	pass
	#if Input
	
