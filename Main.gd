extends Node

var board: Board3D
var rules: GameRules

# Lobby selections
var selected_map_id: String = "atlantic_city"
var selected_token_idx: int = 0
var selected_dice_idx: int = 1 # Kintsugi Gold default
var selected_mode: String = "solo" # solo, pass_play, online_room
var player_count: int = 4
var ai_difficulty: String = "balanced"
var room_code: String = ""
var lobby_rules: Dictionary = {
	"quick_mode": false,
	"speed_die": false,
	"starting_cash": 1500,
	"double_go_landing": false,
	"free_parking_jackpot": false,
	"no_auctions": false,
	"no_rent_in_jail": false,
	"build_anywhere": false,
}

# UI layers
var ui_layer: CanvasLayer
var lobby_root: Control
var hud_root: Control
var modal_layer: Control

# Dynamic HUD widgets
var player_cards_box: VBoxContainer
var top_status_lbl: Label
var bank_lbl: Label
var action_prompt_lbl: Label
var end_turn_btn: Button
var jail_bar: HBoxContainer
var map_desc_lbl: Label
var token_lbl: Label
var dice_lbl: Label
var room_lbl: Label

var busy_animating: bool = false

func _ready() -> void:
	selected_map_id = String(ProfileStore.data.get("favorite_map", "atlantic_city"))
	rules = GameRules.new()
	board = Board3D.new()
	add_child(board)
	board.tile_clicked.connect(_on_tile_clicked)
	board.dice_tray_swiped.connect(_on_dice_tray_swiped)

	# Load initial 3D world preview behind lobby
	board.load_world_map(selected_map_id, WorldMaps.build_spaces(selected_map_id))

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_build_lobby_ui()
	_build_hud_ui()
	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(modal_layer)

	hud_root.visible = false
	lobby_root.visible = true

# ---------------------------------------------------------------------------
# Strictly Landscape Studio Lobby UI
# ---------------------------------------------------------------------------
func _build_lobby_ui() -> void:
	lobby_root = Control.new()
	lobby_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(lobby_root)

	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.08, 0.06, 0.72), Color(0, 0, 0, 0), 0))
	lobby_root.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	lobby_root.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	# Header bar
	var hdr := HBoxContainer.new()
	root_vbox.add_child(hdr)
	var title := Label.new()
	title.text = "MONOPOLY  WORLD EDITION"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#F8FAFC"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var profile_btn := _btn("Profile & Stats", Color("#1E293B"), func(): _show_profile_modal())
	hdr.add_child(profile_btn)
	var rules_btn := _btn("House Rules", Color("#1E293B"), func(): _show_house_rules_modal())
	hdr.add_child(rules_btn)

	# Main landscape 2-column split: Left = 12 Worldwide Maps, Right = Match & Cosmetics Setup
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	root_vbox.add_child(split)

	# Left Column: 12 Worldwide Maps
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.45
	left_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.11, 0.09, 0.90), Color("#3BD68F"), 12))
	split.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left_panel.add_child(lv)

	var m_hdr := Label.new()
	m_hdr.text = "SELECT WORLDWIDE BOARD (12 LIVING 3D MAPS)"
	m_hdr.add_theme_font_size_override("font_size", 15)
	m_hdr.add_theme_color_override("font_color", Color("#6EE7B0"))
	lv.add_child(m_hdr)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	lv.add_child(grid)

	for m in WorldMaps.maps:
		var mid: String = m["id"]
		var mb := _btn("%s\n(%s)" % [m["name"], m["currency"].strip_edges()], Color("#142820"), func():
			AudioSFX.play("ui_click", 10)
			selected_map_id = mid
			ProfileStore.data["favorite_map"] = mid
			ProfileStore.save_profile()
			board.load_world_map(mid, WorldMaps.build_spaces(mid))
			map_desc_lbl.text = "%s — %s" % [m["name"], m["subtitle"]]
		)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(mb)

	map_desc_lbl = Label.new()
	var cur_m := WorldMaps.get_map(selected_map_id)
	map_desc_lbl.text = "%s — %s" % [cur_m["name"], cur_m["subtitle"]]
	map_desc_lbl.add_theme_font_size_override("font_size", 14)
	map_desc_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	lv.add_child(map_desc_lbl)

	# Right Column: Match Config, 15 Tokens, 15 Dice Skins, Start Button
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.11, 0.09, 0.92), Color("#F0B429"), 12))
	split.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right_panel.add_child(rv)

	var s_hdr := Label.new()
	s_hdr.text = "MATCH & COSMETICS SETUP"
	s_hdr.add_theme_font_size_override("font_size", 15)
	s_hdr.add_theme_color_override("font_color", Color("#F7CA59"))
	rv.add_child(s_hdr)

	# Mode selector
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	rv.add_child(mode_row)
	room_lbl = Label.new()
	room_lbl.text = "Mode: Solo vs Smart AI (4 Players)"
	room_lbl.add_theme_font_size_override("font_size", 14)
	rv.add_child(room_lbl)

	mode_row.add_child(_btn("Solo vs AI", Color("#0F5132"), func():
		selected_mode = "solo"
		room_lbl.text = "Mode: Solo vs Smart AI (%d Players)" % player_count
	))
	mode_row.add_child(_btn("Pass & Play", Color("#1E3A5F"), func():
		selected_mode = "pass_play"
		room_lbl.text = "Mode: Local Pass & Play (%d Humans)" % player_count
	))
	mode_row.add_child(_btn("5-Digit Room", Color("#7C2D12"), func():
		selected_mode = "online_room"
		room_code = str(randi_range(10000, 99999))
		room_lbl.text = "Online Room Code: #%s (Invite Friends)" % room_code
	))

	# Player count row
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	rv.add_child(p_row)
	var p_lbl := Label.new()
	p_lbl.text = "Players: 4"
	p_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_child(p_lbl)
	p_row.add_child(_btn("-", Color("#334155"), func():
		player_count = maxi(2, player_count - 1)
		p_lbl.text = "Players: %d" % player_count
	))
	p_row.add_child(_btn("+", Color("#334155"), func():
		player_count = mini(6, player_count + 1)
		p_lbl.text = "Players: %d" % player_count
	))

	# Token selector (15 sculpted tokens)
	var tok_row := HBoxContainer.new()
	tok_row.add_theme_constant_override("separation", 8)
	rv.add_child(tok_row)
	token_lbl = Label.new()
	token_lbl.text = "Token: %s (1/15)" % WorldMaps.TOKENS[selected_token_idx]["name"]
	token_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tok_row.add_child(token_lbl)
	tok_row.add_child(_btn("Next Token", Color("#1E293B"), func():
		selected_token_idx = (selected_token_idx + 1) % WorldMaps.TOKENS.size()
		token_lbl.text = "Token: %s (%d/15)" % [WorldMaps.TOKENS[selected_token_idx]["name"], selected_token_idx + 1]
		AudioSFX.play("ui_click", 8)
	))

	# Dice skin selector (15 PBR dice skins)
	var dice_row := HBoxContainer.new()
	dice_row.add_theme_constant_override("separation", 8)
	rv.add_child(dice_row)
	dice_lbl = Label.new()
	dice_lbl.text = "Dice: %s (2/15)" % WorldMaps.DICE_SKINS[selected_dice_idx]["name"]
	dice_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_row.add_child(dice_lbl)
	dice_row.add_child(_btn("Next Dice", Color("#1E293B"), func():
		selected_dice_idx = (selected_dice_idx + 1) % WorldMaps.DICE_SKINS.size()
		var sk := WorldMaps.DICE_SKINS[selected_dice_idx]
		dice_lbl.text = "Dice: %s (%d/15)" % [sk["name"], selected_dice_idx + 1]
		board.set_dice_skin(sk["id"])
		AudioSFX.play("ui_click", 8)
	))

	# Quick Mode & Speed Die checkboxes
	var q_cb := CheckButton.new()
	q_cb.text = "Quick Mode (3 Starter Properties)"
	q_cb.toggled.connect(func(v: bool): lobby_rules["quick_mode"] = v)
	rv.add_child(q_cb)

	var sd_cb := CheckButton.new()
	sd_cb.text = "Enable Official Speed Die"
	sd_cb.toggled.connect(func(v: bool): lobby_rules["speed_die"] = v)
	rv.add_child(sd_cb)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)

	var start_btn := _btn("PLAY MONOPOLY WORLD EDITION", Color("#16A34A"), func(): _start_match())
	start_btn.custom_minimum_size = Vector2(0, 54)
	start_btn.add_theme_font_size_override("font_size", 18)
	rv.add_child(start_btn)

# ---------------------------------------------------------------------------
# Strictly Landscape In-Game HUD (Slim Left & Right Rails + Top Ticker)
# ---------------------------------------------------------------------------
func _build_hud_ui() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	# Top-Center Status Pill
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 220
	top_bar.offset_right = -180
	top_bar.offset_top = 10
	top_bar.offset_bottom = 58
	top_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.09, 0.07, 0.86), Color("#3BD68F"), 10))
	hud_root.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 16)
	top_bar.add_child(top_h)

	top_status_lbl = Label.new()
	top_status_lbl.text = "Your Turn — Tap or Swipe Center Board to Roll Dice"
	top_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_status_lbl.add_theme_font_size_override("font_size", 15)
	top_h.add_child(top_status_lbl)

	bank_lbl = Label.new()
	bank_lbl.text = "Bank: 32H · 12HT"
	bank_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	top_h.add_child(bank_lbl)

	# Slim Left Rail: Player Cards
	var left_rail := PanelContainer.new()
	left_rail.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_rail.offset_left = 10
	left_rail.offset_top = 10
	left_rail.offset_right = 205
	left_rail.offset_bottom = -10
	left_rail.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.09, 0.07, 0.84), Color(1, 1, 1, 0.14), 10))
	hud_root.add_child(left_rail)

	player_cards_box = VBoxContainer.new()
	player_cards_box.add_theme_constant_override("separation", 8)
	left_rail.add_child(player_cards_box)

	# Slim Right Rail: Actions, Camera, Emoji Reactions
	var right_rail := PanelContainer.new()
	right_rail.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right_rail.offset_left = -168
	right_rail.offset_top = 10
	right_rail.offset_right = -10
	right_rail.offset_bottom = -10
	right_rail.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.09, 0.07, 0.84), Color(1, 1, 1, 0.14), 10))
	hud_root.add_child(right_rail)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_rail.add_child(rv)

	rv.add_child(_btn("Properties / Build", Color("#0F5132"), func(): _show_property_manager()))
	rv.add_child(_btn("Trade Deal", Color("#1E3A5F"), func(): _show_trade_modal()))
	rv.add_child(_btn("Camera Angle", Color("#334155"), func():
		var nm := board.cycle_camera_preset()
		_toast("Camera: %s" % nm)
	))
	rv.add_child(_btn("SFX / Haptics", Color("#334155"), func():
		AudioSFX.sfx_enabled = not AudioSFX.sfx_enabled
		AudioSFX.haptics_enabled = AudioSFX.sfx_enabled
		_toast("Audio & Haptics: %s" % ("ON" if AudioSFX.sfx_enabled else "OFF"))
	))

	# Floating Emoji Reactions
	var em_row := HBoxContainer.new()
	em_row.add_theme_constant_override("separation", 4)
	rv.add_child(em_row)
	for em in ["★", "$", "!", "♥"]:
		var eb := _btn(em, Color("#1E293B"), func(): _toast("%s reacted: %s" % [rules.get_current_player()["name"], em]))
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		em_row.add_child(eb)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)

	end_turn_btn = _btn("END TURN", Color("#D97706"), func(): _on_end_turn_pressed())
	end_turn_btn.custom_minimum_size = Vector2(0, 48)
	end_turn_btn.visible = false
	rv.add_child(end_turn_btn)

	rv.add_child(_btn("Lobby", Color("#7F1D1D"), func(): _return_to_lobby()))

	# Bottom-Center Prompt / Jail Actions
	var bot := VBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 220
	bot.offset_right = -180
	bot.offset_top = -76
	bot.offset_bottom = -12
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bot)

	jail_bar = HBoxContainer.new()
	jail_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	jail_bar.add_theme_constant_override("separation", 10)
	jail_bar.visible = false
	bot.add_child(jail_bar)
	jail_bar.add_child(_btn("Pay Bail (50)", Color("#B45309"), func():
		if rules.pay_jail_fine(rules.current_player):
			AudioSFX.play("rent_pay", 15)
			_refresh_hud()
	))
	jail_bar.add_child(_btn("Use Jail Card", Color("#0F5132"), func():
		if rules.use_jail_card(rules.current_player):
			AudioSFX.play("buy_chime", 15)
			_refresh_hud()
	))

	action_prompt_lbl = Label.new()
	action_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_prompt_lbl.text = "Swipe or tap the center of the board to toss the 3D dice"
	action_prompt_lbl.add_theme_font_size_override("font_size", 14)
	action_prompt_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	bot.add_child(action_prompt_lbl)

# ---------------------------------------------------------------------------
# Match Flow & Turn Execution
# ---------------------------------------------------------------------------
func _start_match() -> void:
	AudioSFX.play("buy_chime", 20)
	var cfgs: Array[Dictionary] = []
	var my_name := String(ProfileStore.data.get("player_name", "You"))
	for i in range(player_count):
		var is_ai := (selected_mode == "solo" and i > 0)
		var tok_idx := (selected_token_idx + i) % WorldMaps.TOKENS.size()
		var d_idx := (selected_dice_idx + i) % WorldMaps.DICE_SKINS.size()
		cfgs.append({
			"name": my_name if i == 0 else ("AI Tycoon %d" % i if is_ai else "Player %d" % (i + 1)),
			"is_ai": is_ai,
			"ai_level": ai_difficulty,
			"token": WorldMaps.TOKENS[tok_idx]["id"],
			"dice_skin": WorldMaps.DICE_SKINS[d_idx]["id"],
		})
	rules.setup_match(selected_map_id, cfgs, lobby_rules)
	board.lobby_orbit = false
	board.load_world_map(selected_map_id, rules.spaces)
	board.spawn_tokens(rules.players)
	board.set_dice_skin(cfgs[0]["dice_skin"])
	board.sync_ownership_and_buildings(rules)

	lobby_root.visible = false
	hud_root.visible = true
	_clear_modals()
	_refresh_hud()
	_check_ai_turn()

func _return_to_lobby() -> void:
	_clear_modals()
	hud_root.visible = false
	lobby_root.visible = true
	board.lobby_orbit = true

func _refresh_hud() -> void:
	for c in player_cards_box.get_children():
		c.queue_free()
	for p in rules.players:
		var is_cur := (p["id"] == rules.current_player)
		var card := PanelContainer.new()
		var border := Color("#3BD68F") if is_cur else Color(1, 1, 1, 0.12)
		card.add_theme_stylebox_override("panel", _panel_style(Color(0.09, 0.15, 0.12, 0.92), border, 8))
		player_cards_box.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var name_l := Label.new()
		var tag := " [JAIL]" if p["in_jail"] else (" [OUT]" if p["bankrupt"] else "")
		name_l.text = "%s%s" % [p["name"], tag]
		name_l.add_theme_color_override("font_color", p["color"] if not p["bankrupt"] else Color("#64748B"))
		name_l.add_theme_font_size_override("font_size", 14)
		vb.add_child(name_l)
		var cash_l := Label.new()
		cash_l.text = "%s  (NW %s)" % [rules.fmt_money(p["cash"]), rules.fmt_money(rules.get_net_worth(p["id"]))]
		cash_l.add_theme_font_size_override("font_size", 13)
		vb.add_child(cash_l)

	var cp := rules.get_current_player()
	var m := WorldMaps.get_map(rules.map_id)
	top_status_lbl.text = "%s  |  %s's Turn" % [m["name"], cp["name"]]
	var fp := "  |  Pot %s" % rules.fmt_money(rules.free_parking_pot) if bool(rules.rules["free_parking_jackpot"]) else ""
	bank_lbl.text = "Bank: %dH · %dHT%s" % [rules.bank_houses, rules.bank_hotels, fp]

	var human_turn := not cp["is_ai"] and not busy_animating
	end_turn_btn.visible = (human_turn and rules.turn_phase == "END_TURN")
	jail_bar.visible = (human_turn and rules.turn_phase == "PRE_ROLL" and cp["in_jail"])
	if rules.turn_phase == "PRE_ROLL" and human_turn:
		action_prompt_lbl.text = "Tap or swipe the center of the board to roll 3D dice"
	elif rules.turn_phase == "END_TURN" and human_turn:
		action_prompt_lbl.text = "Manage properties, trade, or tap END TURN"
	else:
		action_prompt_lbl.text = rules.event_log[-1] if not rules.event_log.is_empty() else ""

	board.sync_ownership_and_buildings(rules)

func _on_dice_tray_swiped() -> void:
	if busy_animating or rules.turn_phase != "PRE_ROLL":
		return
	var cp := rules.get_current_player()
	if cp["is_ai"]:
		return
	_execute_roll()

func _execute_roll() -> void:
	busy_animating = true
	var cp := rules.get_current_player()
	board.set_dice_skin(cp["dice_skin"])
	var res := rules.roll_dice()
	board.roll_dice_visual(res["d1"], res["d2"], res["speed"], func():
		if res["sent_to_jail"]:
			AudioSFX.play("jail_slam", 40)
			board.place_token_instant(cp["id"], 10)
			busy_animating = false
			_refresh_hud()
			_check_ai_turn()
			return
		if res["stay_in_jail"]:
			busy_animating = false
			_refresh_hud()
			_check_ai_turn()
			return
		var mv := rules.advance_player(cp["id"], res["total"])
		board.animate_token_hops(cp["id"], mv["old_pos"], mv["new_pos"], func():
			var land := rules.resolve_landing(cp["id"])
			if land.get("moved", false):
				board.place_token_instant(cp["id"], int(land["new_pos"]))
			busy_animating = false
			_handle_landing_result(land)
		)
	)

func _handle_landing_result(land: Dictionary) -> void:
	_refresh_hud()
	var cp := rules.get_current_player()
	var kind: String = land.get("kind", "")

	if kind == "go_to_jail":
		AudioSFX.play("jail_slam", 40)
		board.place_token_instant(cp["id"], 10)
	elif kind == "rent" or kind == "tax":
		AudioSFX.play("rent_pay", 20)
	elif kind == "jackpot":
		AudioSFX.play("buy_chime", 30)
	elif kind == "card":
		AudioSFX.play("card_flip", 12)
		if not cp["is_ai"]:
			_show_card_modal(land.get("deck", "Card"), land.get("card_text", ""))
			return

	if rules.turn_phase == "DEBT":
		if cp["is_ai"]:
			rules.ai_resolve_debt(cp["id"])
			_refresh_hud()
			_check_game_over_or_ai()
		else:
			_show_debt_modal()
		return

	if kind == "unowned":
		var sp: Dictionary = land["space"]
		if cp["is_ai"]:
			if rules.ai_wants_to_buy(cp["id"], sp["index"]):
				rules.buy_property(cp["id"], sp["index"])
				AudioSFX.play("buy_chime", 10)
				_refresh_hud()
				_check_ai_turn()
			else:
				rules.start_auction(sp["index"])
				_run_auction_step()
		else:
			_show_buy_modal(sp)
		return

	_check_game_over_or_ai()

func _on_end_turn_pressed() -> void:
	AudioSFX.play("ui_click", 10)
	rules.end_turn()
	_refresh_hud()
	_check_ai_turn()

func _check_game_over_or_ai() -> void:
	if rules.turn_phase == "GAME_OVER":
		AudioSFX.play("victory_fanfare", 60)
		_show_victory_modal()
		return
	_check_ai_turn()

func _check_ai_turn() -> void:
	if rules.turn_phase == "GAME_OVER" or busy_animating:
		return
	var cp := rules.get_current_player()
	if not cp["is_ai"]:
		return
	await get_tree().create_timer(0.65).timeout
	if not is_instance_valid(self) or lobby_root.visible:
		return
	if rules.turn_phase == "PRE_ROLL":
		if cp["in_jail"] and cp["jail_cards"] > 0:
			rules.use_jail_card(cp["id"])
		elif cp["in_jail"] and cp["cash"] > 400:
			rules.pay_jail_fine(cp["id"])
		_execute_roll()
	elif rules.turn_phase == "END_TURN":
		rules.ai_manage_properties(cp["id"])
		rules.end_turn()
		_refresh_hud()
		_check_ai_turn()

# ---------------------------------------------------------------------------
# Interactive Modals (Authentic Cream Hasbro Title Deed, Auction, Trade, Manage)
# ---------------------------------------------------------------------------
func _on_tile_clicked(space_idx: int) -> void:
	var sp := rules.spaces[space_idx]
	if sp["type"] in ["property", "railroad", "utility"]:
		AudioSFX.play("ui_click", 8)
		_show_title_deed_modal(sp)

func _show_title_deed_modal(sp: Dictionary) -> void:
	var card := _open_modal_card(Color("#FDF8EC"), Color("#111827"), Vector2(360, 420))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var hdr_col := sp.get("color", Color("#1E293B"))
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _panel_style(hdr_col, Color("#111827"), 6))
	vb.add_child(hdr)
	var hl := Label.new()
	hl.text = "TITLE DEED\n%s" % sp["name"].to_upper()
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.add_theme_font_size_override("font_size", 16)
	hl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr.add_child(hl)

	var info := Label.new()
	info.add_theme_color_override("font_color", Color("#111827"))
	info.add_theme_font_size_override("font_size", 14)
	var owner_str := "Unowned (Bank)"
	if rules.ownership.has(sp["index"]):
		owner_str = rules.players[rules.ownership[sp["index"]]]["name"]
	if sp["type"] == "property":
		var r: Array = sp["rents"]
		info.text = "Owner: %s\nPrice: %s   Mortgage: %s\nBase Rent: %s (2x Set: %s)\n1 House: %s   2 Houses: %s\n3 Houses: %s  4 Houses: %s\nHOTEL: %s\nHouse Cost: %s" % [
			owner_str, rules.fmt_money(sp["price"]), rules.fmt_money(sp["mortgage"]),
			rules.fmt_money(r[0]), rules.fmt_money(r[0] * 2),
			rules.fmt_money(r[1]), rules.fmt_money(r[2]), rules.fmt_money(r[3]), rules.fmt_money(r[4]),
			rules.fmt_money(r[5]), rules.fmt_money(sp["house_cost"])
		]
	else:
		info.text = "Owner: %s\nPrice: %s   Mortgage: %s\nOfficial Hasbro Rent Scaling" % [
			owner_str, rules.fmt_money(sp["price"]), rules.fmt_money(sp["mortgage"])
		]
	vb.add_child(info)

	vb.add_child(_btn("Close", Color("#0F5132"), func(): _clear_modals()))

func _show_buy_modal(sp: Dictionary) -> void:
	var card := _open_modal_card(Color("#FDF8EC"), Color("#0F5132"), Vector2(390, 290))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var t := Label.new()
	t.text = "Purchase %s?" % sp["name"]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color("#0F5132"))
	vb.add_child(t)

	var d := Label.new()
	d.text = "Listed Bank Price: %s\nDeclining starts an official open auction." % rules.fmt_money(sp["price"])
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_color_override("font_color", Color("#1F2937"))
	vb.add_child(d)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var pid := rules.current_player
	var buy_b := _btn("BUY (%s)" % rules.fmt_money(sp["price"]), Color("#16A34A"), func():
		if rules.buy_property(pid, sp["index"]):
			AudioSFX.play("buy_chime", 20)
			_clear_modals()
			_refresh_hud()
	)
	buy_b.disabled = not rules.can_buy_property(pid, sp["index"])
	row.add_child(buy_b)

	row.add_child(_btn("AUCTION", Color("#B45309"), func():
		_clear_modals()
		rules.start_auction(sp["index"])
		_run_auction_step()
	))

func _run_auction_step() -> void:
	if rules.auction.is_empty():
		_refresh_hud()
		_check_ai_turn()
		return
	var bidders: Array = rules.auction["active_bidders"]
	var cur_bidder: int = bidders[int(rules.auction["turn_cursor"]) % bidders.size()]
	if rules.players[cur_bidder]["is_ai"]:
		var bid := rules.ai_auction_bid(cur_bidder)
		if bid > 0:
			rules.place_auction_bid(cur_bidder, bid)
		else:
			var res := rules.pass_auction(cur_bidder)
			if res.get("finished", false):
				AudioSFX.play("auction_gavel", 25)
				_clear_modals()
				_refresh_hud()
				_check_ai_turn()
				return
		_run_auction_step()
	else:
		_show_auction_modal(cur_bidder)

func _show_auction_modal(pid: int) -> void:
	var sp := rules.spaces[rules.auction["space_idx"]]
	var card := _open_modal_card(Color("#0E1714"), Color("#F59E0B"), Vector2(440, 260))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hl := Label.new()
	hl.text = "LIVE AUCTION — %s" % sp["name"]
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.add_theme_font_size_override("font_size", 18)
	hl.add_theme_color_override("font_color", Color("#FDE68A"))
	vb.add_child(hl)

	var lead := "None"
	if int(rules.auction["highest_bidder"]) >= 0:
		lead = rules.players[rules.auction["highest_bidder"]]["name"]
	var st := Label.new()
	st.text = "Highest Bid: %s (%s)\nBidder: %s (Cash: %s)" % [
		rules.fmt_money(rules.auction["highest_bid"]), lead,
		rules.players[pid]["name"], rules.fmt_money(rules.players[pid]["cash"])
	]
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	for inc in [10, 50, 100]:
		var target := int(rules.auction["highest_bid"]) + inc
		row.add_child(_btn("+%d" % inc, Color("#16A34A"), func():
			if rules.place_auction_bid(pid, target):
				AudioSFX.play("ui_click", 10)
				_clear_modals()
				_run_auction_step()
		))
	row.add_child(_btn("PASS", Color("#991B1B"), func():
		var res := rules.pass_auction(pid)
		_clear_modals()
		if res.get("finished", false):
			AudioSFX.play("auction_gavel", 25)
			_refresh_hud()
			_check_ai_turn()
		else:
			_run_auction_step()
	))

func _show_property_manager() -> void:
	var pid := rules.current_player
	var card := _open_modal_card(Color("#0D1613"), Color("#3BD68F"), Vector2(680, 440))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var hl := Label.new()
	hl.text = "PROPERTY MANAGER — %s (%s)" % [rules.players[pid]["name"], rules.fmt_money(rules.players[pid]["cash"])]
	hl.add_theme_font_size_override("font_size", 17)
	hl.add_theme_color_override("font_color", Color("#6EE7B0"))
	vb.add_child(hl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var count := 0
	for idx in rules.ownership.keys():
		if rules.ownership[idx] != pid:
			continue
		count += 1
		var sp := rules.spaces[idx]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)

		var h: int = rules.houses.get(idx, 0)
		var m_tag := " [MORTGAGED]" if rules.mortgaged.get(idx, false) else ""
		var h_tag := " [HOTEL]" if h == 5 else (" [%dH]" % h if h > 0 else "")
		var lbl := Label.new()
		lbl.text = "%s%s%s" % [sp["name"], h_tag, m_tag]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		if rules.can_build_on(pid, idx):
			row.add_child(_btn("+Build", Color("#16A34A"), func():
				rules.build_on(pid, idx)
				AudioSFX.play("build_pop", 15)
				_refresh_hud()
				_show_property_manager()
			))
		if rules.can_sell_building(pid, idx):
			row.add_child(_btn("-Sell", Color("#B45309"), func():
				rules.sell_building(pid, idx)
				_refresh_hud()
				_show_property_manager()
			))
		if rules.mortgaged.get(idx, false):
			row.add_child(_btn("Unmortgage", Color("#0284C7"), func():
				rules.unmortgage_property(pid, idx)
				_refresh_hud()
				_show_property_manager()
			))
		elif rules.can_mortgage(pid, idx):
			row.add_child(_btn("Mortgage", Color("#64748B"), func():
				rules.mortgage_property(pid, idx)
				_refresh_hud()
				_show_property_manager()
			))

	if count == 0:
		var empty := Label.new()
		empty.text = "You do not own any properties yet."
		list.add_child(empty)

	vb.add_child(_btn("Close", Color("#1E293B"), func(): _clear_modals()))

func _show_trade_modal() -> void:
	var pid := rules.current_player
	var card := _open_modal_card(Color("#0D1613"), Color("#38BDF8"), Vector2(540, 320))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hl := Label.new()
	hl.text = "QUICK TRADE DEAL"
	hl.add_theme_font_size_override("font_size", 18)
	hl.add_theme_color_override("font_color", Color("#7DD3FC"))
	vb.add_child(hl)

	var info := Label.new()
	info.text = "Select an opponent property below to offer 1.2x list price in cash:"
	vb.add_child(info)

	var list := VBoxContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(list)

	var found := 0
	for idx in rules.ownership.keys():
		var owner_id: int = rules.ownership[idx]
		if owner_id == pid or rules.houses.get(idx, 0) > 0:
			continue
		found += 1
		if found > 5:
			break
		var sp := rules.spaces[idx]
		var offer := int(float(sp["price"]) * 1.2)
		list.add_child(_btn("Buy %s from %s for %s" % [sp["name"], rules.players[owner_id]["name"], rules.fmt_money(offer)], Color("#1E3A5F"), func():
			if rules.players[pid]["cash"] < offer:
				_toast("Not enough cash for this offer.")
				return
			var ok := true
			if rules.players[owner_id]["is_ai"]:
				ok = rules.evaluate_ai_trade(owner_id, offer, [], 0, [idx])
			if ok and rules.execute_trade(pid, owner_id, offer, [], 0, [idx]):
				AudioSFX.play("buy_chime", 20)
				_clear_modals()
				_refresh_hud()
			else:
				_toast("%s declined the trade." % rules.players[owner_id]["name"])
		))

	if found == 0:
		var none := Label.new()
		none.text = "No unimproved opponent properties available to trade yet."
		list.add_child(none)

	vb.add_child(_btn("Close", Color("#1E293B"), func(): _clear_modals()))

func _show_card_modal(deck_name: String, card_text: String) -> void:
	var card := _open_modal_card(Color("#FFF7ED"), Color("#EA580C"), Vector2(420, 230))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var h := Label.new()
	h.text = deck_name.to_upper()
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 19)
	h.add_theme_color_override("font_color", Color("#C2410C"))
	vb.add_child(h)
	var b := Label.new()
	b.text = card_text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_color_override("font_color", Color("#111827"))
	vb.add_child(b)
	vb.add_child(_btn("OK", Color("#0F5132"), func():
		_clear_modals()
		if rules.turn_phase == "DEBT":
			_show_debt_modal()
		else:
			_refresh_hud()
			_check_game_over_or_ai()
	))

func _show_debt_modal() -> void:
	var pid := rules.current_player
	var card := _open_modal_card(Color("#2B0F12"), Color("#EF4444"), Vector2(440, 240))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var h := Label.new()
	h.text = "DEBT ALERT — OWE %s" % rules.fmt_money(rules.pending_debt_amount)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color("#FCA5A5"))
	vb.add_child(h)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	row.add_child(_btn("Manage / Mortgage", Color("#0F5132"), func(): _show_property_manager()))
	row.add_child(_btn("Pay Now", Color("#16A34A"), func():
		if rules.settle_pending_debt(pid):
			_clear_modals()
			_refresh_hud()
		else:
			_toast("Raise more cash first!")
	))
	row.add_child(_btn("Declare Bankruptcy", Color("#991B1B"), func():
		rules.declare_bankruptcy(pid)
		_clear_modals()
		_refresh_hud()
		_check_game_over_or_ai()
	))

func _show_victory_modal() -> void:
	var w := rules.players[rules.winner_idx]
	var card := _open_modal_card(Color("#0B2419"), Color("#F59E0B"), Vector2(440, 240))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	var h := Label.new()
	h.text = "WORLD MONOPOLY CHAMPION!\n%s Wins!" % w["name"]
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", Color("#FDE68A"))
	vb.add_child(h)
	vb.add_child(_btn("Return to World Lobby", Color("#16A34A"), func(): _return_to_lobby()))

func _show_house_rules_modal() -> void:
	var card := _open_modal_card(Color("#0D1613"), Color("#F0B429"), Vector2(460, 380))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	var h := Label.new()
	h.text = "OFFICIAL & HOUSE RULES"
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color("#F7CA59"))
	vb.add_child(h)
	var toggles := [
		["free_parking_jackpot", "Free Parking Jackpot (collects taxes & fines)"],
		["double_go_landing", "Double Salary on Exact GO Landing"],
		["no_auctions", "Skip Auctions on Declined Properties"],
		["no_rent_in_jail", "No Rent Collection While in Jail"],
		["build_anywhere", "Build Houses Without Full Color Set"],
	]
	for item in toggles:
		var cb := CheckButton.new()
		cb.text = item[1]
		cb.button_pressed = bool(lobby_rules[item[0]])
		cb.toggled.connect(func(v: bool): lobby_rules[item[0]] = v)
		vb.add_child(cb)
	vb.add_child(_btn("Save & Close", Color("#16A34A"), func(): _clear_modals()))

func _show_profile_modal() -> void:
	var card := _open_modal_card(Color("#0D1613"), Color("#3BD68F"), Vector2(420, 290))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	var h := Label.new()
	h.text = "PLAYER PROFILE & STATS"
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color("#6EE7B0"))
	vb.add_child(h)
	var d := ProfileStore.data
	var st := Label.new()
	st.text = "Name: %s\nGames Played: %d   Wins: %d\nBankruptcies Caused: %d\nLifetime Rent Collected: %d" % [
		d["player_name"], int(d["games_played"]), int(d["games_won"]),
		int(d["bankruptcies_caused"]), int(d["total_rent_collected"])
	]
	vb.add_child(st)
	vb.add_child(_btn("Close", Color("#1E293B"), func(): _clear_modals()))

# ---- UI Helper Builders ----
func _open_modal_card(bg_col: Color, border_col: Color, sz: Vector2) -> PanelContainer:
	_clear_modals()
	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0, 0, 0, 0.55)
	modal_layer.add_child(dimmer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = sz
	panel.add_theme_stylebox_override("panel", _panel_style(bg_col, border_col, 12))
	center.add_child(panel)
	return panel

func _clear_modals() -> void:
	for c in modal_layer.get_children():
		c.queue_free()

func _toast(msg: String) -> void:
	action_prompt_lbl.text = msg

func _btn(label: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.add_theme_stylebox_override("normal", _panel_style(col, col.lightened(0.25), 8))
	b.add_theme_stylebox_override("hover", _panel_style(col.lightened(0.12), Color("#FFFFFF"), 8))
	b.add_theme_stylebox_override("pressed", _panel_style(col.darkened(0.15), col.lightened(0.25), 8))
	b.pressed.connect(cb)
	return b

func _panel_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(12)
	return sb
