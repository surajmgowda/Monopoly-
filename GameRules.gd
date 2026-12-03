class_name GameRules
extends RefCounted

var spaces: Array = []
var players: Array = []
var current_player: int = 0
var houses_left: int = 32
var hotels_left: int = 12
var free_parking_pot: int = 0
var turn_count: int = 0
var doubles_streak: int = 0
var has_rolled: bool = false
var last_dice: Array = [1, 1]
var last_speed_die: String = ""
var game_over: bool = false
var winner_idx: int = -1

# All 12 Custom Mode House Rules matching Marmalade UI
var rules: Dictionary = {
	"free_parking_bonus": false,
	"skip_spaces": false,
	"go_bonus_400": false,
	"no_jail_rent": false,
	"no_auctions": false,
	"auction_only": false,
	"quick_end": false,
	"quick_hotels": false,
	"quick_jail": false,
	"starting_deeds": false,
	"start_2500": false,
	"speed_die": false,
}

func setup_game(location_name: String, player_configs: Array, rule_preset: String, custom_rules: Dictionary) -> void:
	spaces = WorldMaps.build_board_spaces(location_name)
	rules = {
		"free_parking_bonus": false,
		"skip_spaces": false,
		"go_bonus_400": false,
		"no_jail_rent": false,
		"no_auctions": false,
		"auction_only": false,
		"quick_end": false,
		"quick_hotels": false,
		"quick_jail": false,
		"starting_deeds": false,
		"start_2500": false,
		"speed_die": false,
	}
	if rule_preset == "quick":
		rules["skip_spaces"] = true
		rules["quick_hotels"] = true
		rules["quick_jail"] = true
		rules["quick_end"] = true
	elif rule_preset == "speed_die":
		rules["speed_die"] = true
		rules["start_2500"] = true
	elif rule_preset == "custom":
		for k in custom_rules.keys():
			rules[k] = bool(custom_rules[k])

	var start_cash: int = 2500 if bool(rules["start_2500"]) else 1500
	players.clear()
	for i in range(player_configs.size()):
		var cfg: Dictionary = player_configs[i]
		players.append({
			"idx": i,
			"name": str(cfg.get("name", "Player " + str(i + 1))),
			"is_ai": bool(cfg.get("is_ai", i > 0)),
			"ai_level": str(cfg.get("ai_level", "EASY")),
			"token_idx": int(cfg.get("token_idx", i % WorldMaps.TOKENS.size())),
			"dice_idx": int(cfg.get("dice_idx", i % WorldMaps.DICE_SKINS.size())),
			"color": WorldMaps.PLAYER_COLORS[i % WorldMaps.PLAYER_COLORS.size()],
			"cash": start_cash,
			"pos": 0,
			"in_jail": false,
			"jail_turns": 0,
			"jail_cards": 0,
			"bankrupt": false,
			"passed_go_once": false,
			"rent_received": 0,
			"rent_paid": 0,
		})
	houses_left = 32
	hotels_left = 12
	free_parking_pot = 0
	current_player = 0
	turn_count = 0
	doubles_streak = 0
	has_rolled = false
	game_over = false
	winner_idx = -1

func distribute_starting_deeds() -> Array:
	# Returns array of {player_idx, deed_indices: Array[int]} when starting_deeds is enabled
	var result: Array = []
	if not bool(rules["starting_deeds"]):
		return result
	var pool: Array[int] = []
	for s in spaces:
		var t: String = str(s["type"])
		if t == "street" or t == "station" or t == "utility":
			pool.append(int(s["idx"]))
	pool.shuffle()
	for p in players:
		var picked: Array[int] = []
		for _k in range(3):
			if pool.size() > 0:
				var idx: int = int(pool.pop_back())
				spaces[idx]["owner"] = int(p["idx"])
				picked.append(idx)
		result.append({"player_idx": int(p["idx"]), "deeds": picked})
	return result

func get_player(idx: int) -> Dictionary:
	return players[clampi(idx, 0, players.size() - 1)]

func get_houses_needed_for_hotel() -> int:
	return 3 if bool(rules["quick_hotels"]) else 4

func owns_full_group(player_idx: int, group: String) -> bool:
	if group == "" or group == "station" or group == "utility":
		return false
	var members: Array[int] = WorldMaps.get_group_members(spaces, group)
	if members.is_empty():
		return false
	for idx in members:
		if int(spaces[idx]["owner"]) != player_idx:
			return false
	return true

func group_has_mortgaged(group: String) -> bool:
	for idx in WorldMaps.get_group_members(spaces, group):
		if bool(spaces[idx]["mortgaged"]):
			return true
	return false

func group_has_buildings(group: String) -> bool:
	for idx in WorldMaps.get_group_members(spaces, group):
		if int(spaces[idx]["houses"]) > 0:
			return true
	return false

func calculate_rent(tile_idx: int, dice_sum: int) -> int:
	var s: Dictionary = spaces[tile_idx]
	var owner: int = int(s["owner"])
	if owner < 0 or bool(s["mortgaged"]):
		return 0
	if bool(rules["no_jail_rent"]) and bool(players[owner]["in_jail"]):
		return 0
	var stype: String = str(s["type"])
	if stype == "street":
		var rents: Array = s["rent"]
		var h: int = int(s["houses"])
		var hotel_lvl: int = get_houses_needed_for_hotel() + 1
		if h >= hotel_lvl:
			return int(rents[5])
		elif h > 0:
			return int(rents[mini(h, 4)])
		else:
			var base_r: int = int(rents[0])
			if owns_full_group(owner, str(s["group"])):
				return base_r * 2
			return base_r
	elif stype == "station":
		var cnt: int = 0
		for idx in [5, 15, 25, 35]:
			if int(spaces[idx]["owner"]) == owner and not bool(spaces[idx]["mortgaged"]):
				cnt += 1
		var table: Array[int] = [0, 25, 50, 100, 200]
		return table[clampi(cnt, 0, 4)]
	elif stype == "utility":
		var cnt: int = 0
		for idx in [12, 28]:
			if int(spaces[idx]["owner"]) == owner and not bool(spaces[idx]["mortgaged"]):
				cnt += 1
		return dice_sum * (10 if cnt >= 2 else 4)
	return 0

func can_build_on(player_idx: int, tile_idx: int) -> bool:
	var s: Dictionary = spaces[tile_idx]
	if str(s["type"]) != "street" or int(s["owner"]) != player_idx:
		return false
	var grp: String = str(s["group"])
	if not owns_full_group(player_idx, grp) or group_has_mortgaged(grp):
		return false
	var h: int = int(s["houses"])
	var hotel_lvl: int = get_houses_needed_for_hotel() + 1
	if h >= hotel_lvl:
		return false
	var cost: int = int(s["house_cost"])
	if int(players[player_idx]["cash"]) < cost:
		return false
	# Even-build check
	var min_h: int = 99
	for m in WorldMaps.get_group_members(spaces, grp):
		min_h = mini(min_h, int(spaces[m]["houses"]))
	if h > min_h:
		return false
	if h == get_houses_needed_for_hotel():
		return hotels_left > 0
	return houses_left > 0

func build_house(player_idx: int, tile_idx: int) -> bool:
	if not can_build_on(player_idx, tile_idx):
		return false
	var s: Dictionary = spaces[tile_idx]
	var cost: int = int(s["house_cost"])
	var h: int = int(s["houses"])
	var need: int = get_houses_needed_for_hotel()
	players[player_idx]["cash"] = int(players[player_idx]["cash"]) - cost
	if h == need:
		s["houses"] = need + 1
		hotels_left -= 1
		houses_left = mini(32, houses_left + need)
		if not bool(players[player_idx]["is_ai"]):
			ProfileStore.record_house(true)
	else:
		s["houses"] = h + 1
		houses_left -= 1
		if not bool(players[player_idx]["is_ai"]):
			ProfileStore.record_house(false)
	return true

func can_sell_house_on(player_idx: int, tile_idx: int) -> bool:
	var s: Dictionary = spaces[tile_idx]
	if str(s["type"]) != "street" or int(s["owner"]) != player_idx:
		return false
	var h: int = int(s["houses"])
	if h <= 0:
		return false
	var max_h: int = 0
	for m in WorldMaps.get_group_members(spaces, str(s["group"])):
		max_h = maxi(max_h, int(spaces[m]["houses"]))
	return h >= max_h

func sell_house(player_idx: int, tile_idx: int) -> bool:
	if not can_sell_house_on(player_idx, tile_idx):
		return false
	var s: Dictionary = spaces[tile_idx]
	var refund: int = int(s["house_cost"]) / 2
	var h: int = int(s["houses"])
	var need: int = get_houses_needed_for_hotel()
	if h > need:
		s["houses"] = need
		hotels_left = mini(12, hotels_left + 1)
		houses_left = maxi(0, houses_left - need)
	else:
		s["houses"] = h - 1
		houses_left = mini(32, houses_left + 1)
	players[player_idx]["cash"] = int(players[player_idx]["cash"]) + refund
	return true

func can_mortgage(player_idx: int, tile_idx: int) -> bool:
	var s: Dictionary = spaces[tile_idx]
	if int(s["owner"]) != player_idx or bool(s["mortgaged"]):
		return false
	if str(s["type"]) == "street" and group_has_buildings(str(s["group"])):
		return false
	return true

func mortgage_property(player_idx: int, tile_idx: int) -> int:
	if not can_mortgage(player_idx, tile_idx):
		return 0
	var val: int = int(spaces[tile_idx]["price"]) / 2
	spaces[tile_idx]["mortgaged"] = true
	players[player_idx]["cash"] = int(players[player_idx]["cash"]) + val
	return val

func unmortgage_cost(tile_idx: int) -> int:
	var mval: int = int(spaces[tile_idx]["price"]) / 2
	return int(ceil(float(mval) * 1.10))

func unmortgage_property(player_idx: int, tile_idx: int) -> int:
	var s: Dictionary = spaces[tile_idx]
	if int(s["owner"]) != player_idx or not bool(s["mortgaged"]):
		return 0
	var cost: int = unmortgage_cost(tile_idx)
	if int(players[player_idx]["cash"]) < cost:
		return 0
	s["mortgaged"] = false
	players[player_idx]["cash"] = int(players[player_idx]["cash"]) - cost
	return cost

func get_total_wealth(player_idx: int) -> int:
	var p: Dictionary = players[player_idx]
	if bool(p["bankrupt"]):
		return 0
	var total: int = int(p["cash"])
	for s in spaces:
		if int(s["owner"]) == player_idx:
			var pr: int = int(s.get("price", 0))
			total += (pr / 2) if bool(s["mortgaged"]) else pr
			total += int(s["houses"]) * int(s.get("house_cost", 0))
	return total

func has_greatest_wealth(player_idx: int) -> bool:
	var my_w: int = get_total_wealth(player_idx)
	var max_other: int = 0
	for p in players:
		if int(p["idx"]) != player_idx and not bool(p["bankrupt"]):
			max_other = maxi(max_other, get_total_wealth(int(p["idx"])))
	return my_w > max_other + 400 and turn_count >= 10

func declare_bankruptcy(player_idx: int, creditor_idx: int) -> void:
	players[player_idx]["bankrupt"] = true
	players[player_idx]["cash"] = 0
	for s in spaces:
		if int(s["owner"]) == player_idx:
			s["houses"] = 0
			if creditor_idx >= 0 and not bool(players[creditor_idx]["bankrupt"]):
				s["owner"] = creditor_idx
			else:
				s["owner"] = -1
				s["mortgaged"] = false
	var alive: Array[int] = []
	for p in players:
		if not bool(p["bankrupt"]):
			alive.append(int(p["idx"]))
	if bool(rules["quick_end"]) or alive.size() <= 1:
		game_over = true
		var best_idx: int = alive[0] if alive.size() > 0 else 0
		var best_w: int = -1
		for a in alive:
			var w: int = get_total_wealth(a)
			if w > best_w:
				best_w = w
				best_idx = a
		winner_idx = best_idx

func ai_should_buy(player_idx: int, tile_idx: int) -> bool:
	var p: Dictionary = players[player_idx]
	var price: int = int(spaces[tile_idx]["price"])
	var cash: int = int(p["cash"])
	if cash < price:
		return false
	var reserve: int = 120 if str(p["ai_level"]) == "HARD" else 80
	return (cash - price) >= reserve or cash >= price * 2

func ai_max_auction_bid(player_idx: int, tile_idx: int) -> int:
	var p: Dictionary = players[player_idx]
	var price: int = int(spaces[tile_idx]["price"])
	var cash: int = int(p["cash"])
	var mult: float = 1.15 if str(p["ai_level"]) == "HARD" else (0.95 if str(p["ai_level"]) == "MEDIUM" else 0.85)
	return mini(maxi(0, cash - 60), int(float(price) * mult))

func ai_evaluate_trade(ai_idx: int, offer_cash: int, offer_props: Array, req_cash: int, req_props: Array) -> bool:
	var ai_p: Dictionary = players[ai_idx]
	if int(ai_p["cash"]) < req_cash:
		return false
	var give_val: float = float(req_cash)
	for idx in req_props:
		give_val += float(int(spaces[int(idx)]["price"])) * 1.15
	var get_val: float = float(offer_cash)
	for idx in offer_props:
		get_val += float(int(spaces[int(idx)]["price"])) * 1.05
	return get_val >= give_val * 0.98

func next_active_player() -> int:
	for step in range(1, players.size() + 1):
		var nxt: int = (current_player + step) % players.size()
		if not bool(players[nxt]["bankrupt"]):
			current_player = nxt
			return nxt
	return current_player
