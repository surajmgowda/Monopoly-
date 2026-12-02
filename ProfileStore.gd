extends Node

const SAVE_PATH := "user://monopoly_world_profile.json"

var data: Dictionary = {
	"player_name": "Tycoon",
	"games_played": 0,
	"games_won": 0,
	"bankruptcies_caused": 0,
	"total_rent_collected": 0,
	"favorite_map": "atlantic_city",
	"favorite_token": "top_hat",
	"favorite_dice": "kintsugi_gold",
	"sfx_enabled": true,
	"haptics_enabled": true,
}

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]
	AudioSFX.sfx_enabled = bool(data.get("sfx_enabled", true))
	AudioSFX.haptics_enabled = bool(data.get("haptics_enabled", true))

func save_profile() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))

func record_rent(amount: int) -> void:
	data["total_rent_collected"] = int(data["total_rent_collected"]) + amount
	save_profile()

func record_bankruptcy() -> void:
	data["bankruptcies_caused"] = int(data["bankruptcies_caused"]) + 1
	save_profile()

func record_match_end(won: bool) -> void:
	data["games_played"] = int(data["games_played"]) + 1
	if won:
		data["games_won"] = int(data["games_won"]) + 1
	save_profile()
