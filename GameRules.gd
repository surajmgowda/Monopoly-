class_name GameRules
extends RefCounted

# Core state
var map_id: String = "atlantic_city"
var currency: String = "$"
var spaces: Array[Dictionary] = []
var players: Array[Dictionary] = []
var ownership: Dictionary = {}      # space_idx -> player_idx
var houses: Dictionary = {}         # space_idx -> int (0..4 houses, 5 = hotel)
var mortgaged: Dictionary = {}      # space_idx -> bool

var bank_houses: int = 32
var bank_hotels: int = 12
var free_parking_pot: int = 0

var chance_deck: Array[Dictionary] = []
var chest_deck: Array[Dictionary] = []

var current_player: int = 0
var turn_phase: String = "PRE_ROLL" # PRE_ROLL, MOVING, LANDED, AUCTION, DEBT, END_TURN, GAME_OVER
var last_dice: Array[int] = [1, 1]
var last_speed_die: String = ""     # "", "1", "2", "3", "MR_MONOPOLY", "BUS"
var doubles_streak: int = 0
var extra_roll_earned: bool = false
var pending_debt_amount: int = 0
var pending_debt_creditor: int = -1 # -1 = Bank
var winner_idx: int = -1

# Active auction state
var auction: Dictionary = {}

# 12 Toggleable House Rules + Quick Mode + Speed Die
var rules: Dictionary = {
	"quick_mode": false,
	"speed_die": false,
	"starting_cash": 1500,
	"go_salary": 200,
	"double_go_landing": false,
	"free_parking_jackpot": false,
	"no_auctions": false,
	"no_rent_in_jail": false,
	"build_anywhere": false,
	"collect_rent_when_in_jail": true,
	"jail_fine": 50,
	"even_build_strict": true,
}

var event_log: Array[String] = []
var rng := RandomNumberGenerator.new()

func setup_match(p_map_id: String, player_configs: Array[Dictionary], custom_rules: Dictionary = {}) -> void:
	rng.randomize()
	map_id = p_map_id
	var m := WorldMaps.get_map(map_id)
	currency = m["currency"]
	spaces = WorldMaps.build_spaces(map_id)
	for k in custom_rules.keys():
		rules[k] = custom_rules[k]

	ownership.clear()
	houses.clear()
	mortgaged.clear()
	bank_houses = 32
	bank_hotels = 12
	free_parking_pot = 0
	current_player = 0
	turn_phase = "PRE_ROLL"
	doubles_streak = 0
	extra_roll_earned = false
	pending_debt_amount = 0
	pending_debt_creditor = -1
	winner_idx = -1
	auction.clear()
	event_log.clear()

	chance_deck = WorldMaps.build_chance_deck(map_id)
	chest_deck = WorldMaps.build_chest_deck(map_id)
	chance_deck.shuffle()
	chest_deck.shuffle()

	players.clear()
	var colors := [
		Color("#EF4444"), Color("#3B82F6"), Color("#10B981"),
		Color("#F59E0B"), Color("#A855F7"), Color("#EC4899")
	]
	for i in range(player_configs.size()):
		var cfg := player_configs[i]
		players.append({
			"id": i,
			"name": cfg.get("name", "Player %d" % (i + 1)),
			"is_ai": bool(cfg.get("is_ai", false)),
			"ai_level": cfg.get("ai_level", "balanced"),
			"token": cfg.get("token", WorldMaps.TOKENS[i % WorldMaps.TOKENS.size()]["id"]),
			"dice_skin": cfg.get("dice_skin", WorldMaps.DICE_SKINS[i % WorldMaps.DICE_SKINS.size()]["id"]),
			"color": colors[i % colors.size()],
			"cash": int(rules["starting_cash"]),
			"pos": 0,
			"in_jail": false,
			"jail_turns": 0,
			"jail_cards": 0,
			"bankrupt": false,
		})

	# Quick Mode: deal 3 random unowned properties to each player at start
	if bool(rules["quick_mode"]):
		var pool: Array[int] = []
		for sp in spaces:
			if sp["type"] in ["property", "railroad", "utility"]:
				pool.append(sp["index"])
		pool.shuffle()
		for p in players:
			for _k in range(3):
				if pool.is_empty():
					break
				var idx: int = pool.pop_back()
				ownership[idx] = p["id"]
				houses[idx] = 0
				mortgaged[idx] = false
		_log("Quick Mode: dealt 3 starter properties to each player.")
	_log("Match started on %s (%s)." % [m["name"], currency])

func fmt_money(amt: int) -> String:
	return "%s%d" % [currency, amt]

func _log(msg: String) -> void:
	event_log.append(msg)
	if event_log.size() > 80:
		event_log.pop_front()

func get_current_player() -> Dictionary:
	return players[current_player]

func active_player_indices() -> Array[int]:
	var res: Array[int] = []
	for p in players:
		if not p["bankrupt"]:
			res.append(p["id"])
	return res

func get_net_worth(pid: int) -> int:
	var p := players[pid]
	if p["bankrupt"]:
		return 0
	var total: int = p["cash"]
	for idx in ownership.keys():
		if ownership[idx] == pid:
			var sp := spaces[idx]
			if mortgaged.get(idx, false):
				total += int(sp.get("mortgage", 0))
			else:
				total += int(sp.get("price", 0))
			var h: int = houses.get(idx, 0)
			if h > 0:
				total += h * int(sp.get("house_cost", 0))
	return total

func roll_dice() -> Dictionary:
	var d1 := rng.randi_range(1, 6)
	var d2 := rng.randi_range(1, 6)
	last_dice = [d1, d2]
	last_speed_die = ""
	var total := d1 + d2
	var is_doubles := (d1 == d2)

	if bool(rules["speed_die"]):
		var faces := ["1", "2", "3", "MR_MONOPOLY", "MR_MONOPOLY", "BUS"]
		last_speed_die = faces[rng.randi_range(0, faces.size() - 1)]
		if last_speed_die in ["1", "2", "3"]:
			total += int(last_speed_die)

	var p := players[current_player]

	if p["in_jail"]:
		if is_doubles:
			p["in_jail"] = false
			p["jail_turns"] = 0
			extra_roll_earned = false
			_log("%s rolled doubles (%d+%d) and escaped Jail!" % [p["name"], d1, d2])
			return {"d1": d1, "d2": d2, "speed": last_speed_die, "total": total, "escaped_jail": true, "sent_to_jail": false, "stay_in_jail": false}
		else:
			p["jail_turns"] += 1
			if p["jail_turns"] >= 3:
				p["in_jail"] = false
				p["jail_turns"] = 0
				var fine := int(rules["jail_fine"])
				_charge_player(current_player, fine, -1, "3rd Jail turn fine")
				_log("%s paid %s on 3rd turn and left Jail." % [p["name"], fmt_money(fine)])
				return {"d1": d1, "d2": d2, "speed": last_speed_die, "total": total, "escaped_jail": true, "sent_to_jail": false, "stay_in_jail": false}
			else:
				turn_phase = "END_TURN"
				_log("%s rolled %d+%d and stays in Jail (turn %d/3)." % [p["name"], d1, d2, p["jail_turns"]])
				return {"d1": d1, "d2": d2, "speed": last_speed_die, "total": total, "escaped_jail": false, "sent_to_jail": false, "stay_in_jail": true}

	if is_doubles:
		doubles_streak += 1
		if doubles_streak >= 3:
			send_to_jail(current_player)
			turn_phase = "END_TURN"
			_log("%s rolled 3 doubles in a row and goes to Jail!" % p["name"])
			return {"d1": d1, "d2": d2, "speed": last_speed_die, "total": 0, "escaped_jail": false, "sent_to_jail": true, "stay_in_jail": false}
		extra_roll_earned = true
	else:
		doubles_streak = 0
		extra_roll_earned = false

	return {"d1": d1, "d2": d2, "speed": last_speed_die, "total": total, "escaped_jail": false, "sent_to_jail": false, "stay_in_jail": false}

func pay_jail_fine(pid: int) -> bool:
	var p := players[pid]
	var fine := int(rules["jail_fine"])
	if not p["in_jail"] or p["cash"] < fine:
		return false
	p["cash"] -= fine
	if bool(rules["free_parking_jackpot"]):
		free_parking_pot += fine
	p["in_jail"] = false
	p["jail_turns"] = 0
	_log("%s paid %s to leave Jail." % [p["name"], fmt_money(fine)])
	return true

func use_jail_card(pid: int) -> bool:
	var p := players[pid]
	if not p["in_jail"] or p["jail_cards"] <= 0:
		return false
	p["jail_cards"] -= 1
	p["in_jail"] = false
	p["jail_turns"] = 0
	_log("%s used a Get Out of Jail Free card!" % p["name"])
	return true

func send_to_jail(pid: int) -> void:
	var p := players[pid]
	p["pos"] = 10
	p["in_jail"] = true
	p["jail_turns"] = 0
	doubles_streak = 0
	extra_roll_earned = false

func advance_player(pid: int, steps: int) -> Dictionary:
	var p := players[pid]
	var old_pos: int = p["pos"]
	var new_pos: int = (old_pos + steps) % 40
	if new_pos < 0:
		new_pos += 40
	var passed_go := (steps > 0 and (old_pos + steps) >= 40)
	p["pos"] = new_pos
	if passed_go:
		var salary := int(rules["go_salary"])
		if new_pos == 0 and bool(rules["double_go_landing"]):
			salary *= 2
		p["cash"] += salary
		_log("%s passed GO and collected %s." % [p["name"], fmt_money(salary)])
	return {"old_pos": old_pos, "new_pos": new_pos, "passed_go": passed_go}

func resolve_landing(pid: int, rent_multiplier: int = 1) -> Dictionary:
	var p := players[pid]
	var idx: int = p["pos"]
	var sp := spaces[idx]
	var sp_type: String = sp["type"]

	if sp_type == "go":
		turn_phase = "END_TURN"
		return {"kind": "go", "message": "Landed on GO!"}
	elif sp_type == "jail":
		turn_phase = "END_TURN"
		return {"kind": "just_visiting", "message": "Just Visiting Jail."}
	elif sp_type == "free_parking":
		if bool(rules["free_parking_jackpot"]) and free_parking_pot > 0:
			var pot := free_parking_pot
			p["cash"] += pot
			free_parking_pot = 0
			_log("%s collected Free Parking Jackpot of %s!" % [p["name"], fmt_money(pot)])
			turn_phase = "END_TURN"
			return {"kind": "jackpot", "amount": pot, "message": "Free Parking Jackpot! +%s" % fmt_money(pot)}
		turn_phase = "END_TURN"
		return {"kind": "free_parking", "message": "Resting on Free Parking."}
	elif sp_type == "go_to_jail":
		send_to_jail(pid)
		turn_phase = "END_TURN"
		_log("%s was sent directly to Jail!" % p["name"])
		return {"kind": "go_to_jail", "message": "Go directly to Jail!"}
	elif sp_type == "tax":
		var amt: int = sp["amount"]
		_charge_player(pid, amt, -1, sp["name"])
		return {"kind": "tax", "amount": amt, "message": "%s: Pay %s" % [sp["name"], fmt_money(amt)]}
	elif sp_type == "chance" or sp_type == "chest":
		var card := _draw_card(sp_type)
		var res := _apply_card(pid, card)
		res["deck"] = "Chance" if sp_type == "chance" else "Community Chest"
		res["card_text"] = card["text"]
		return res
	elif sp_type in ["property", "railroad", "utility"]:
		if not ownership.has(idx):
			turn_phase = "LANDED"
			return {"kind": "unowned", "space": sp, "message": "%s is unowned (%s)." % [sp["name"], fmt_money(sp["price"])]}
		var owner_id: int = ownership[idx]
		if owner_id == pid:
			turn_phase = "END_TURN"
			return {"kind": "own_property", "space": sp, "message": "You own %s." % sp["name"]}
		if mortgaged.get(idx, false):
			turn_phase = "END_TURN"
			return {"kind": "mortgaged", "space": sp, "message": "%s is mortgaged — no rent." % sp["name"]}
		if bool(rules["no_rent_in_jail"]) and players[owner_id]["in_jail"]:
			turn_phase = "END_TURN"
			return {"kind": "owner_in_jail", "space": sp, "message": "%s is in Jail — no rent." % players[owner_id]["name"]}
		var rent := calculate_rent(idx, last_dice[0] + last_dice[1]) * rent_multiplier
		_charge_player(pid, rent, owner_id, "Rent for %s" % sp["name"])
		if owner_id == 0:
			ProfileStore.record_rent(rent)
		return {"kind": "rent", "amount": rent, "owner": owner_id, "space": sp, "message": "Paid %s rent to %s for %s." % [fmt_money(rent), players[owner_id]["name"], sp["name"]]}
	turn_phase = "END_TURN"
	return {"kind": "none", "message": ""}

func calculate_rent(space_idx: int, dice_sum: int) -> int:
	if not ownership.has(space_idx) or mortgaged.get(space_idx, false):
		return 0
	var owner_id: int = ownership[space_idx]
	var sp := spaces[space_idx]
	if sp["type"] == "railroad":
		var count := 0
		for rr in [5, 15, 25, 35]:
			if ownership.get(rr, -1) == owner_id and not mortgaged.get(rr, false):
				count += 1
		return 25 * int(pow(2, maxf(count - 1, 0)))
	elif sp["type"] == "utility":
		var count := 0
		for u in [12, 28]:
			if ownership.get(u, -1) == owner_id and not mortgaged.get(u, false):
				count += 1
		return dice_sum * (10 if count >= 2 else 4)
	elif sp["type"] == "property":
		var h: int = houses.get(space_idx, 0)
		var rents: Array = sp["rents"]
		if h > 0:
			return int(rents[mini(h, 5)])
		var base_rent: int = int(rents[0])
		if owns_full_group(owner_id, sp["group"]) and not group_has_mortgage(sp["group"]):
			return base_rent * 2
		return base_rent
	return 0

func owns_full_group(pid: int, group_id: int) -> bool:
	for sp in spaces:
		if sp["type"] == "property" and sp["group"] == group_id:
			if ownership.get(sp["index"], -1) != pid:
				return false
	return true

func group_has_mortgage(group_id: int) -> bool:
	for sp in spaces:
		if sp["type"] == "property" and sp["group"] == group_id:
			if mortgaged.get(sp["index"], false):
				return true
	return false

func group_spaces(group_id: int) -> Array[int]:
	var res: Array[int] = []
	for sp in spaces:
		if sp["type"] == "property" and sp["group"] == group_id:
			res.append(sp["index"])
	return res

func can_buy_property(pid: int, space_idx: int) -> bool:
	if ownership.has(space_idx):
		return false
	var sp := spaces[space_idx]
	if sp["type"] not in ["property", "railroad", "utility"]:
		return false
	return players[pid]["cash"] >= int(sp["price"])

func buy_property(pid: int, space_idx: int) -> bool:
	if not can_buy_property(pid, space_idx):
		return false
	var sp := spaces[space_idx]
	players[pid]["cash"] -= int(sp["price"])
	ownership[space_idx] = pid
	houses[space_idx] = 0
	mortgaged[space_idx] = false
	turn_phase = "END_TURN"
	_log("%s bought %s for %s." % [players[pid]["name"], sp["name"], fmt_money(sp["price"])])
	return true

# ---- Authentic Hasbro Even-Build & Bank Scarcity (32 Houses / 12 Hotels) ----
func can_build_on(pid: int, space_idx: int) -> bool:
	if ownership.get(space_idx, -1) != pid:
		return false
	var sp := spaces[space_idx]
	if sp["type"] != "property" or mortgaged.get(space_idx, false):
		return false
	if not bool(rules["build_anywhere"]):
		if not owns_full_group(pid, sp["group"]) or group_has_mortgage(sp["group"]):
			return false
	var h: int = houses.get(space_idx, 0)
	if h >= 5:
		return false
	var cost: int = sp["house_cost"]
	if players[pid]["cash"] < cost:
		return false
	if h < 4 and bank_houses <= 0:
		return false
	if h == 4 and bank_hotels <= 0:
		return false
	if bool(rules["even_build_strict"]) and not bool(rules["build_anywhere"]):
		var min_h := 99
		for gi in group_spaces(sp["group"]):
			min_h = mini(min_h, houses.get(gi, 0))
		if h > min_h:
			return false
	return true

func build_on(pid: int, space_idx: int) -> bool:
	if not can_build_on(pid, space_idx):
		return false
	var sp := spaces[space_idx]
	var h: int = houses.get(space_idx, 0)
	players[pid]["cash"] -= int(sp["house_cost"])
	if h == 4:
		houses[space_idx] = 5
		bank_hotels -= 1
		bank_houses += 4
		_log("%s built a HOTEL on %s!" % [players[pid]["name"], sp["name"]])
	else:
		houses[space_idx] = h + 1
		bank_houses -= 1
		_log("%s built House #%d on %s." % [players[pid]["name"], h + 1, sp["name"]])
	return true

func can_sell_building(pid: int, space_idx: int) -> bool:
	if ownership.get(space_idx, -1) != pid:
		return false
	var sp := spaces[space_idx]
	if sp["type"] != "property":
		return false
	var h: int = houses.get(space_idx, 0)
	if h <= 0:
		return false
	if h == 5 and bank_houses < 4:
		return false # Bank lacks houses to break down hotel
	if bool(rules["even_build_strict"]):
		var max_h := 0
		for gi in group_spaces(sp["group"]):
			max_h = maxi(max_h, houses.get(gi, 0))
		if h < max_h:
			return false
	return true

func sell_building(pid: int, space_idx: int) -> bool:
	if not can_sell_building(pid, space_idx):
		return false
	var sp := spaces[space_idx]
	var h: int = houses.get(space_idx, 0)
	var refund: int = int(sp["house_cost"]) / 2
	players[pid]["cash"] += refund
	if h == 5:
		houses[space_idx] = 4
		bank_hotels += 1
		bank_houses -= 4
	else:
		houses[space_idx] = h - 1
		bank_houses += 1
	_log("%s sold a building on %s for %s." % [players[pid]["name"], sp["name"], fmt_money(refund)])
	return true

func can_mortgage(pid: int, space_idx: int) -> bool:
	if ownership.get(space_idx, -1) != pid or mortgaged.get(space_idx, false):
		return false
	var sp := spaces[space_idx]
	if sp["type"] == "property":
		for gi in group_spaces(sp["group"]):
			if houses.get(gi, 0) > 0:
				return false
	return true

func mortgage_property(pid: int, space_idx: int) -> bool:
	if not can_mortgage(pid, space_idx):
		return false
	var sp := spaces[space_idx]
	mortgaged[space_idx] = true
	players[pid]["cash"] += int(sp["mortgage"])
	_log("%s mortgaged %s for %s." % [players[pid]["name"], sp["name"], fmt_money(sp["mortgage"])])
	return true

func unmortgage_cost(space_idx: int) -> int:
	var m_val: int = int(spaces[space_idx]["mortgage"])
	return int(ceil(float(m_val) * 1.10))

func unmortgage_property(pid: int, space_idx: int) -> bool:
	if ownership.get(space_idx, -1) != pid or not mortgaged.get(space_idx, false):
		return false
	var cost := unmortgage_cost(space_idx)
	if players[pid]["cash"] < cost:
		return false
	players[pid]["cash"] -= cost
	mortgaged[space_idx] = false
	_log("%s unmortgaged %s for %s." % [players[pid]["name"], spaces[space_idx]["name"], fmt_money(cost)])
	return true

# ---- Live Auction System ----
func start_auction(space_idx: int) -> Dictionary:
	if bool(rules["no_auctions"]):
		turn_phase = "END_TURN"
		return {}
	var bidders := active_player_indices()
	auction = {
		"space_idx": space_idx,
		"highest_bid": 0,
		"highest_bidder": -1,
		"active_bidders": bidders,
		"turn_cursor": 0,
	}
	turn_phase = "AUCTION"
	_log("Auction started for %s!" % spaces[space_idx]["name"])
	return auction

func place_auction_bid(pid: int, amount: int) -> bool:
	if auction.is_empty():
		return false
	if amount <= int(auction["highest_bid"]) or players[pid]["cash"] < amount:
		return false
	auction["highest_bid"] = amount
	auction["highest_bidder"] = pid
	_advance_auction_cursor()
	return true

func pass_auction(pid: int) -> Dictionary:
	if auction.is_empty():
		return {"finished": true}
	var bidders: Array = auction["active_bidders"]
	bidders.erase(pid)
	if bidders.is_empty() or (bidders.size() == 1 and int(auction["highest_bidder"]) == bidders[0]):
		return _finish_auction()
	auction["turn_cursor"] = int(auction["turn_cursor"]) % bidders.size()
	return {"finished": false}

func _advance_auction_cursor() -> void:
	var bidders: Array = auction["active_bidders"]
	if bidders.size() > 0:
		auction["turn_cursor"] = (int(auction["turn_cursor"]) + 1) % bidders.size()

func _finish_auction() -> Dictionary:
	var idx: int = auction["space_idx"]
	var winner: int = auction["highest_bidder"]
	var bid: int = auction["highest_bid"]
	auction.clear()
	turn_phase = "END_TURN"
	if winner >= 0 and bid > 0:
		players[winner]["cash"] -= bid
		ownership[idx] = winner
		houses[idx] = 0
		mortgaged[idx] = false
		_log("%s won %s at auction for %s!" % [players[winner]["name"], spaces[idx]["name"], fmt_money(bid)])
		return {"finished": true, "winner": winner, "bid": bid, "space_idx": idx}
	_log("No bids placed for %s." % spaces[idx]["name"])
	return {"finished": true, "winner": -1, "bid": 0, "space_idx": idx}

# ---- Multi-Asset Trading ----
func execute_trade(from_pid: int, to_pid: int, offer_cash: int, offer_props: Array, req_cash: int, req_props: Array) -> bool:
	if players[from_pid]["cash"] < offer_cash or players[to_pid]["cash"] < req_cash:
		return false
	for idx in offer_props:
		if ownership.get(idx, -1) != from_pid or houses.get(idx, 0) > 0:
			return false
	for idx in req_props:
		if ownership.get(idx, -1) != to_pid or houses.get(idx, 0) > 0:
			return false
	players[from_pid]["cash"] = players[from_pid]["cash"] - offer_cash + req_cash
	players[to_pid]["cash"] = players[to_pid]["cash"] - req_cash + offer_cash
	for idx in offer_props:
		ownership[idx] = to_pid
		if mortgaged.get(idx, false):
			var fee := int(ceil(float(spaces[idx]["mortgage"]) * 0.10))
			players[to_pid]["cash"] = maxi(0, players[to_pid]["cash"] - fee)
	for idx in req_props:
		ownership[idx] = from_pid
		if mortgaged.get(idx, false):
			var fee := int(ceil(float(spaces[idx]["mortgage"]) * 0.10))
			players[from_pid]["cash"] = maxi(0, players[from_pid]["cash"] - fee)
	_log("Trade completed between %s and %s!" % [players[from_pid]["name"], players[to_pid]["name"]])
	return true

func evaluate_ai_trade(ai_pid: int, offer_cash: int, offer_props: Array, req_cash: int, req_props: Array) -> bool:
	var gain_val := float(offer_cash)
	var loss_val := float(req_cash)
	for idx in offer_props:
		gain_val += float(spaces[idx]["price"]) * (0.5 if mortgaged.get(idx, false) else 1.1)
	for idx in req_props:
		loss_val += float(spaces[idx]["price"]) * (0.6 if mortgaged.get(idx, false) else 1.25)
	return gain_val >= loss_val * 1.05

# ---- Debt, Cards & Bankruptcy ----
func _charge_player(pid: int, amount: int, creditor: int, reason: String) -> void:
	var p := players[pid]
	if p["cash"] >= amount:
		p["cash"] -= amount
		if creditor >= 0:
			players[creditor]["cash"] += amount
		elif bool(rules["free_parking_jackpot"]):
			free_parking_pot += amount
		turn_phase = "END_TURN"
		_log("%s paid %s (%s)." % [p["name"], fmt_money(amount), reason])
	else:
		pending_debt_amount = amount
		pending_debt_creditor = creditor
		turn_phase = "DEBT"
		_log("%s owes %s (%s) and must raise funds!" % [p["name"], fmt_money(amount), reason])

func settle_pending_debt(pid: int) -> bool:
	if turn_phase != "DEBT" or players[pid]["cash"] < pending_debt_amount:
		return false
	players[pid]["cash"] -= pending_debt_amount
	if pending_debt_creditor >= 0:
		players[pending_debt_creditor]["cash"] += pending_debt_amount
	elif bool(rules["free_parking_jackpot"]):
		free_parking_pot += pending_debt_amount
	pending_debt_amount = 0
	pending_debt_creditor = -1
	turn_phase = "END_TURN"
	return true

func declare_bankruptcy(pid: int) -> void:
	var p := players[pid]
	var cred := pending_debt_creditor
	# Liquidate all buildings at 50%
	for idx in ownership.keys().duplicate():
		if ownership[idx] == pid:
			var h: int = houses.get(idx, 0)
			if h > 0:
				var sp := spaces[idx]
				p["cash"] += (h * int(sp["house_cost"])) / 2
				if h == 5:
					bank_hotels += 1
				else:
					bank_houses += h
				houses[idx] = 0
	if cred >= 0:
		players[cred]["cash"] += maxi(0, p["cash"])
		players[cred]["jail_cards"] += p["jail_cards"]
		for idx in ownership.keys().duplicate():
			if ownership[idx] == pid:
				ownership[idx] = cred
		if cred == 0:
			ProfileStore.record_bankruptcy()
	else:
		for idx in ownership.keys().duplicate():
			if ownership[idx] == pid:
				ownership.erase(idx)
				mortgaged[idx] = false
	p["cash"] = 0
	p["jail_cards"] = 0
	p["bankrupt"] = true
	pending_debt_amount = 0
	pending_debt_creditor = -1
	_log("%s went BANKRUPT!" % p["name"])

	var alive := active_player_indices()
	if alive.size() == 1:
		winner_idx = alive[0]
		turn_phase = "GAME_OVER"
		ProfileStore.record_match_end(winner_idx == 0)
		_log("%s WINS MONOPOLY WORLD EDITION!" % players[winner_idx]["name"])
	else:
		turn_phase = "END_TURN"

func _draw_card(deck_type: String) -> Dictionary:
	var deck := chance_deck if deck_type == "chance" else chest_deck
	var card: Dictionary = deck.pop_front()
	if card["action"] != "jail_card":
		deck.append(card)
	return card

func _apply_card(pid: int, card: Dictionary) -> Dictionary:
	var p := players[pid]
	var act: String = card["action"]
	if act == "gain":
		p["cash"] += int(card["amount"])
		turn_phase = "END_TURN"
		return {"kind": "card", "moved": false}
	elif act == "pay":
		_charge_player(pid, int(card["amount"]), -1, card["text"])
		return {"kind": "card", "moved": false}
	elif act == "jail_card":
		p["jail_cards"] += 1
		turn_phase = "END_TURN"
		return {"kind": "card", "moved": false}
	elif act == "go_jail":
		send_to_jail(pid)
		turn_phase = "END_TURN"
		return {"kind": "card", "moved": true, "new_pos": 10}
	elif act == "move_to":
		var target: int = card["target"]
		var steps := (target - int(p["pos"]) + 40) % 40
		if steps == 0:
			steps = 40
		advance_player(pid, steps)
		var sub := resolve_landing(pid)
		sub["moved"] = true
		sub["new_pos"] = target
		return sub
	elif act == "move_rel":
		advance_player(pid, int(card["delta"]))
		var sub := resolve_landing(pid)
		sub["moved"] = true
		sub["new_pos"] = p["pos"]
		return sub
	elif act == "nearest_railroad":
		var pos: int = p["pos"]
		var target := 5
		for rr in [5, 15, 25, 35]:
			if rr > pos:
				target = rr
				break
		var steps := (target - pos + 40) % 40
		advance_player(pid, steps)
		var sub := resolve_landing(pid, 2)
		sub["moved"] = true
		sub["new_pos"] = target
		return sub
	elif act == "nearest_utility":
		var pos: int = p["pos"]
		var target := 12 if (pos < 12 or pos >= 28) else 28
		var steps := (target - pos + 40) % 40
		advance_player(pid, steps)
		var sub := resolve_landing(pid)
		sub["moved"] = true
		sub["new_pos"] = target
		return sub
	elif act == "repairs":
		var total := 0
		for idx in ownership.keys():
			if ownership[idx] == pid:
				var h: int = houses.get(idx, 0)
				if h == 5:
					total += int(card["hotel"])
				elif h > 0:
					total += h * int(card["house"])
		if total > 0:
			_charge_player(pid, total, -1, "Property repairs")
		else:
			turn_phase = "END_TURN"
		return {"kind": "card", "moved": false}
	elif act == "pay_each":
		var amt: int = card["amount"]
		var alive := active_player_indices()
		var total := amt * (alive.size() - 1)
		for op in alive:
			if op != pid:
				players[op]["cash"] += amt
		_charge_player(pid, total, -1, "Chairman payout")
		return {"kind": "card", "moved": false}
	elif act == "collect_each":
		var amt: int = card["amount"]
		for op in active_player_indices():
			if op != pid:
				var take := mini(amt, int(players[op]["cash"]))
				players[op]["cash"] -= take
				p["cash"] += take
		turn_phase = "END_TURN"
		return {"kind": "card", "moved": false}
	turn_phase = "END_TURN"
	return {"kind": "card", "moved": false}

func end_turn() -> void:
	if turn_phase == "GAME_OVER":
		return
	if extra_roll_earned and not players[current_player]["in_jail"] and not players[current_player]["bankrupt"]:
		extra_roll_earned = false
		turn_phase = "PRE_ROLL"
		_log("%s gets an extra roll for doubles!" % players[current_player]["name"])
		return
	doubles_streak = 0
	var n := players.size()
	for _i in range(n):
		current_player = (current_player + 1) % n
		if not players[current_player]["bankrupt"]:
			break
	turn_phase = "PRE_ROLL"

# ---- AI Decision Helpers ----
func ai_wants_to_buy(pid: int, space_idx: int) -> bool:
	if not can_buy_property(pid, space_idx):
		return false
	var sp := spaces[space_idx]
	var reserve := 150 if players[pid]["ai_level"] == "hard" else 80
	return (int(players[pid]["cash"]) - int(sp["price"])) >= reserve

func ai_auction_bid(pid: int) -> int:
	if auction.is_empty():
		return -1
	var sp := spaces[auction["space_idx"]]
	var ceiling := int(float(sp["price"]) * (1.15 if players[pid]["ai_level"] == "hard" else 0.90))
	var next_bid := int(auction["highest_bid"]) + 10
	if next_bid <= ceiling and int(players[pid]["cash"]) >= next_bid + 60:
		return next_bid
	return -1

func ai_manage_properties(pid: int) -> void:
	# Unmortgage if rich
	for idx in ownership.keys():
		if ownership[idx] == pid and mortgaged.get(idx, false):
			if int(players[pid]["cash"]) > unmortgage_cost(idx) + 250:
				unmortgage_property(pid, idx)
	# Build evenly if holding full set
	var built := true
	var guard := 0
	while built and guard < 12:
		built = false
		guard += 1
		for idx in ownership.keys():
			if ownership[idx] == pid and can_build_on(pid, idx):
				if int(players[pid]["cash"]) - int(spaces[idx]["house_cost"]) >= 200:
					if build_on(pid, idx):
						built = true

func ai_resolve_debt(pid: int) -> void:
	# Try selling buildings then mortgaging until debt is covered
	var guard := 0
	while int(players[pid]["cash"]) < pending_debt_amount and guard < 40:
		guard += 1
		var raised := false
		for idx in ownership.keys():
			if ownership[idx] == pid and can_sell_building(pid, idx):
				sell_building(pid, idx)
				raised = true
				break
		if raised:
			continue
		for idx in ownership.keys():
			if ownership[idx] == pid and can_mortgage(pid, idx):
				mortgage_property(pid, idx)
				raised = true
				break
		if not raised:
			break
	if not settle_pending_debt(pid):
		declare_bankruptcy(pid)
