extends Control

@onready var menu_panel: VBoxContainer = %MenuPanel
@onready var scores_panel: VBoxContainer = %ScoresPanel
@onready var difficulty_option: OptionButton = %DifficultyOption
@onready var scores_difficulty_option: OptionButton = %ScoresDifficultyOption
@onready var scores_label: Label = %ScoresLabel

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for difficulty in GameData.DIFFICULTIES:
		difficulty_option.add_item(difficulty)
		scores_difficulty_option.add_item(difficulty)
	difficulty_option.select(GameData.difficulty_index)
	scores_difficulty_option.select(0)
	difficulty_option.item_selected.connect(_on_difficulty_selected)
	scores_difficulty_option.item_selected.connect(_on_scores_difficulty_selected)
	%NewGameButton.pressed.connect(_on_new_game_pressed)
	%HighScoresButton.pressed.connect(_show_high_scores)
	%QuitButton.pressed.connect(func() -> void: get_tree().quit())
	%BackButton.pressed.connect(_show_main_menu)

func _on_new_game_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/game.tscn")
	if error != OK:
		push_error("Could not start the game: " + error_string(error))

func _on_difficulty_selected(index: int) -> void:
	GameData.set_difficulty(index)

func _on_scores_difficulty_selected(_index: int) -> void:
	_refresh_scores()

func _show_high_scores() -> void:
	_refresh_scores()
	menu_panel.hide()
	scores_panel.show()

func _show_main_menu() -> void:
	scores_panel.hide()
	menu_panel.show()

func _refresh_scores() -> void:
	var selected_difficulty := scores_difficulty_option.get_item_text(
		scores_difficulty_option.selected
	)
	var result := GameData.get_high_scores(selected_difficulty)
	if result["error"] != OK:
		scores_label.text = "Could not load scores: " + error_string(result["error"])
		push_error("Could not load high scores: " + error_string(result["error"]))
		return

	var scores: Array = result["scores"]
	if scores.is_empty():
		scores_label.text = "No saved scores for " + selected_difficulty + "."
		return

	var lines := PackedStringArray()
	for index in range(scores.size()):
		var entry: Dictionary = scores[index]
		lines.append("%d. %s - %s | %.1f s | %d projectiles | %s" % [
			index + 1,
			entry["name"],
			entry["difficulty"],
			float(entry["completion_time_seconds"]),
			int(entry["projectiles_used"]),
			("* ").repeat(int(entry["stars"])).strip_edges()
		])
	scores_label.text = "\n".join(lines)
