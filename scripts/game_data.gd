extends Node

const SAVE_DIR := "user://users"
const SCORES_PATH := SAVE_DIR + "/high_scores.json"

const DIFFICULTIES := ["Hard", "Normal", "Easy"]
const DIFFICULTY_MULTIPLIERS: Array[float] = [1.0, 1.5, 2.0]
const HARD_TIME_LIMIT_SECONDS := 60.0
const HARD_PROJECTILE_COUNT := 10

var difficulty_index := 0

func _ready() -> void:
	check_save_dir()
	print(ProjectSettings.globalize_path(SCORES_PATH))

func check_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	return
	
func set_difficulty(index: int) -> void:
	difficulty_index = clampi(index, 0, DIFFICULTIES.size() - 1)

func get_difficulty_name() -> String:
	return DIFFICULTIES[difficulty_index]

func get_time_limit() -> float:
	return HARD_TIME_LIMIT_SECONDS * DIFFICULTY_MULTIPLIERS[difficulty_index]

func get_projectile_count() -> int:
	return roundi(HARD_PROJECTILE_COUNT * DIFFICULTY_MULTIPLIERS[difficulty_index])

func get_high_scores(difficulty_filter: String = "") -> Dictionary:
	if not difficulty_filter.is_empty() and not DIFFICULTIES.has(difficulty_filter):
		return {"error": ERR_INVALID_PARAMETER, "scores": []}

	if not FileAccess.file_exists(SCORES_PATH):
		return {"error": OK, "scores": []}

	var file := FileAccess.open(SCORES_PATH, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error(), "scores": []}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		return {"error": ERR_PARSE_ERROR, "scores": []}

	var scores: Array[Dictionary] = []
	for entry in parsed:
		if not entry is Dictionary:
			return {"error": ERR_PARSE_ERROR, "scores": []}
		if not entry.has("difficulty"):
			entry["difficulty"] = "Unknown"

		if (
			not entry.get("name") is String
			or not _is_number(entry.get("completion_time_seconds"))
			or not _is_integer_number(entry.get("projectiles_used"))
			or not _is_integer_number(entry.get("stars"))
			or not entry.get("difficulty") is String
			or (
				entry.get("difficulty") != "Unknown"
				and not DIFFICULTIES.has(entry.get("difficulty"))
			)
			or entry.get("name").strip_edges().is_empty()
			or float(entry.get("completion_time_seconds")) < 0.0
			or entry.get("projectiles_used") < 0
			or entry.get("stars") < 1
			or entry.get("stars") > 3
		):
			return {"error": ERR_PARSE_ERROR, "scores": []}
		entry["completion_time_seconds"] = float(entry["completion_time_seconds"])
		entry["projectiles_used"] = int(entry["projectiles_used"])
		entry["stars"] = int(entry["stars"])
		scores.append(entry)

	_sort_scores(scores)
	var filtered_scores: Array[Dictionary] = []
	for entry in scores:
		if difficulty_filter.is_empty() or entry["difficulty"] == difficulty_filter:
			filtered_scores.append(entry)
	return {"error": OK, "scores": filtered_scores}

func save_score(
	player_name: String,
	completion_time_seconds: float,
	projectiles_used: int,
	stars: int,
	won: bool
) -> Error:
	var clean_name := player_name.strip_edges()
	if (
		not won
		or clean_name.is_empty()
		or completion_time_seconds < 0.0
		or projectiles_used < 0
		or stars < 1
		or stars > 3
	):
		return ERR_INVALID_PARAMETER

	var result := get_high_scores()
	if result["error"] != OK:
		return result["error"]

	var scores: Array = result["scores"]
	scores.append({
		"name": clean_name,
		"completion_time_seconds": completion_time_seconds,
		"projectiles_used": projectiles_used,
		"stars": stars,
		"difficulty": get_difficulty_name()
	})
	_sort_scores(scores)
	scores = _limit_scores_per_difficulty(scores)

	var file := FileAccess.open(SCORES_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(scores, "\t"))
	file.flush()
	return file.get_error()

func _sort_scores(scores: Array) -> void:
	scores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["stars"]) != int(b["stars"]):
			return int(a["stars"]) > int(b["stars"])
		if float(a["completion_time_seconds"]) != float(b["completion_time_seconds"]):
			return float(a["completion_time_seconds"]) < float(b["completion_time_seconds"])
		return int(a["projectiles_used"]) < int(b["projectiles_used"])
	)

func _limit_scores_per_difficulty(scores: Array) -> Array:
	var limited_scores: Array = []
	var counts := {}
	for entry in scores:
		var difficulty: String = entry["difficulty"]
		if difficulty == "Unknown":
			limited_scores.append(entry)
			continue
		var count: int = counts.get(difficulty, 0)
		if count >= 10:
			continue
		limited_scores.append(entry)
		counts[difficulty] = count + 1
	return limited_scores

func _is_number(value: Variant) -> bool:
	return value is int or value is float

func _is_integer_number(value: Variant) -> bool:
	return _is_number(value) and float(value) == float(roundi(value))
