extends Node

const SAVE_PATH = "user://monopoly_world_profile.json"

var data: Dictionary = {
	"player_name": "FlushLion584",
	"games_played": 0,
	"games_won": 0,
	"most_money": 1500,
	"houses_built": 0,
	"hotels_built": 0,
	"most_used_token": "Kintsugi Snail",
	"most_used_dice": "Bat Marble",
	"most_collected_set": "Dark Blue",
	"most_profitable_set": "Dark Blue",
	"most_profitable_amount": 0,
	"token_counts": {},
	"dice_counts": {},
	"set_counts": {},
	"vibration": true,
	"music_vol": 0.65,
	"sfx_vol": 0.85,
	"relay_url": "wss://monopoly-world-relay.onrender.com"
}

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]

func save_profile() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func record_game_start(token_name: String, dice_name: String) -> void:
	data["games_played"] = int(data.get("games_played", 0)) + 1
	var tc: Dictionary = data.get("token_counts", {})
	tc[token_name] = int(tc.get(token_name, 0)) + 1
	data["token_counts"] = tc
	var best_t: String = token_name
	var best_tc: int = 0
	for k in tc.keys():
		if int(tc[k]) > best_tc:
			best_tc = int(tc[k])
			best_t = str(k)
	data["most_used_token"] = best_t

	var dc: Dictionary = data.get("dice_counts", {})
	dc[dice_name] = int(dc.get(dice_name, 0)) + 1
	data["dice_counts"] = dc
	var best_d: String = dice_name
	var best_dc: int = 0
	for k in dc.keys():
		if int(dc[k]) > best_dc:
			best_dc = int(dc[k])
			best_d = str(k)
	data["most_used_dice"] = best_d
	save_profile()

func record_win(cash: int) -> void:
	data["games_won"] = int(data.get("games_won", 0)) + 1
	if cash > int(data.get("most_money", 0)):
		data["most_money"] = cash
	save_profile()

func record_cash(cash: int) -> void:
	if cash > int(data.get("most_money", 0)):
		data["most_money"] = cash
		save_profile()

func record_house(is_hotel: bool) -> void:
	if is_hotel:
		data["hotels_built"] = int(data.get("hotels_built", 0)) + 1
	else:
		data["houses_built"] = int(data.get("houses_built", 0)) + 1
	save_profile()

func record_set_complete(group_name: String) -> void:
	var sc: Dictionary = data.get("set_counts", {})
	sc[group_name] = int(sc.get(group_name, 0)) + 1
	data["set_counts"] = sc
	var best_s: String = group_name
	var best_c: int = 0
	for k in sc.keys():
		if int(sc[k]) > best_c:
			best_c = int(sc[k])
			best_s = str(k)
	data["most_collected_set"] = best_s
	save_profile()
