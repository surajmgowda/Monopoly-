extends Node

var board3d: Board3D
var rules: GameRules
var ui_layer: CanvasLayer
var root_ui: Control

# Setup & Mode State
var game_mode: String = "single" # single, pass_play, online_friends, online_mp
var rule_preset: String = "classic" # classic, quick, speed_die, custom
var custom_rules: Dictionary = {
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
var selected_theme_idx: int = 0
var selected_location: String = "India"
var selected_dice_idx: int = 0
var selected_token_idx: int = 0
var lobby_players: Array = []

# Runtime UI Containers
var menu_container: Control
var hud_container: Control
var modal_layer: Control
var banner_layer: Control
var player_cards_box: VBoxContainer
var roll_btn: Button
var end_turn_btn: Button
var claim_win_btn: Button
var house_counter_box: HBoxContainer
var houses_lbl: Label
var hotels_lbl: Label
var chat_btn: Button

# Turn / Auction / Trade State
var in_game: bool = false
var awaiting_human_roll: bool = false
var awaiting_human_decision: bool = false
var is_animating: bool = false
var auction_active: bool = false
var auction_tile: int = -1
var auction_bid: int = 10
var auction_leader: int = -1
var auction_countdown: float = 0.0
var auction_timer_lbl: Label = null
var auction_ask_lbl: Label = null
var auction_bid_btn: Button = null
var auction_big_btn: Button = null
var auction_leader_lbl: Label = null
var chat_history: Array[String] = []
var preview_turntable: Node3D = null
var board_action_mode: String = ""
var board_badges_layer: Control = null
var board_badge_items: Array = []
var action_mode_pill: Panel = null
var drag_start_pos: Vector2 = Vector2.ZERO
var is_dragging_roll: bool = false

func _ready() -> void:
	board3d = Board3D.new()
	add_child(board3d)
	board3d.dice_finished.connect(_on_dice_finished)

	rules = GameRules.new()

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	root_ui = Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ui)

	menu_container = Control.new()
	menu_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(menu_container)

	hud_container = Control.new()
	hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_container.visible = false
	root_ui.add_child(hud_container)

	banner_layer = Control.new()
	banner_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(banner_layer)

	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(modal_layer)

	_init_default_lobby()
	_connect_net_signals()
	_show_home_screen()

func _init_default_lobby() -> void:
	var pname: String = str(ProfileStore.data.get("player_name", "FlushLion584"))
	lobby_players = [
		{"name": pname, "is_ai": false, "ai_level": "HUMAN", "token_idx": selected_token_idx, "dice_idx": selected_dice_idx},
		{"name": "Collector", "is_ai": true, "ai_level": "EASY", "token_idx": 1, "dice_idx": 1},
		{"name": "Golden Pagoda", "is_ai": true, "ai_level": "EASY", "token_idx": 2, "dice_idx": 2},
		{"name": "Prismatic Kong", "is_ai": true, "ai_level": "EASY", "token_idx": 3, "dice_idx": 3},
	]

func _connect_net_signals() -> void:
	NetMultiplayer.room_created.connect(func(_code: String):
		_show_online_lobby()
	)
	NetMultiplayer.room_joined.connect(func(_code: String, _pl: Array):
		_show_online_lobby()
	)
	NetMultiplayer.room_updated.connect(func(_pl: Array):
		if not in_game and game_mode == "online_friends":
			_show_online_lobby()
	)
	NetMultiplayer.game_started.connect(func(payload: Dictionary):
		selected_theme_idx = int(payload.get("theme", 0))
		selected_location = str(payload.get("location", "India"))
		rule_preset = str(payload.get("preset", "classic"))
		var pl_cfgs: Array = payload.get("players", lobby_players)
		_launch_match(pl_cfgs)
	)
	NetMultiplayer.action_received.connect(_on_net_action)
	NetMultiplayer.chat_received.connect(func(sender: String, text: String):
		chat_history.append(sender + ": " + text)
		_show_toast(sender + ": " + text, Color("222830"))
	)
	NetMultiplayer.relay_error.connect(func(msg: String):
		_show_toast(msg, Color("D61F26"))
	)

func _clear_ctrl(c: Control) -> void:
	for ch in c.get_children():
		ch.queue_free()

# ===================== STYLING HELPERS (MARMALADE LOOK) =====================

func _style_box(bg: Color, radius: int = 18, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0, shadow_sz: int = 6) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border_col
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.shadow_color = Color(0.08, 0.14, 0.22, 0.22)
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0.0, 3.0)
	return sb

func _make_pill_btn(label_txt: String, bg: Color, text_col: Color = Color.WHITE, w: float = 240.0, h: float = 64.0, fsize: int = 24) -> Button:
	var b = Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", text_col)
	b.add_theme_color_override("font_pressed_color", text_col)
	var rad: int = int(h * 0.5)
	b.add_theme_stylebox_override("normal", _style_box(bg, rad, Color(1, 1, 1, 0.35), 2, 8))
	b.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.08), rad, Color(1, 1, 1, 0.55), 2, 10))
	b.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.12), rad, Color(1, 1, 1, 0.35), 2, 3))
	b.pressed.connect(func(): AudioSFX.play_sfx("click", 10))
	return b

func _make_circle_icon_btn(icon_name: String, bg: Color, sz: float = 78.0) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(sz, sz)
	b.icon = ProceduralArt.get_hud_icon(icon_name)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	var rad: int = int(sz * 0.5)
	b.add_theme_stylebox_override("normal", _style_box(bg, rad, Color(0.85, 0.89, 0.94, 0.8), 2, 8))
	b.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.06), rad, Color.WHITE, 2, 10))
	b.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.10), rad, Color.WHITE, 2, 3))
	b.pressed.connect(func(): AudioSFX.play_sfx("click", 10))
	return b

func _add_frosted_backdrop(parent: Control) -> void:
	var bg = TextureRect.new()
	bg.texture = ProceduralArt.make_menu_backdrop()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)

func _add_top_bar(parent: Control, title_txt: String, step_idx: int, on_back: Callable) -> void:
	# Frosted steel-blue Marmalade top header bar with optional 5-step progress track
	var bar = Panel.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0.0, 96.0)
	bar.offset_bottom = 96.0
	bar.add_theme_stylebox_override("panel", _style_box(Color("7A95B0"), 0, Color("E8EEF5"), 2, 6))
	parent.add_child(bar)

	var back_btn: Button = _make_circle_icon_btn("back", Color("262B32"), 64.0)
	back_btn.position = Vector2(28.0, 16.0)
	back_btn.pressed.connect(on_back)
	bar.add_child(back_btn)

	if step_idx >= 0:
		var steps: Array[String] = ["RULE SET", "BOARD", "DICE", "TOKENS", "LOBBY"]
		var hb = HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_CENTER)
		hb.offset_left = -460.0
		hb.offset_right = 460.0
		hb.offset_top = -34.0
		hb.offset_bottom = 34.0
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 34)
		bar.add_child(hb)
		for i in range(steps.size()):
			var vb = VBoxContainer.new()
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			var lbl = Label.new()
			lbl.text = steps[i]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 18)
			lbl.add_theme_color_override("font_color", Color.WHITE if i <= step_idx else Color("DCE6F0"))
			vb.add_child(lbl)
			var dot = Panel.new()
			dot.custom_minimum_size = Vector2(18.0, 18.0)
			var dcol: Color = Color("1A1E24") if i == step_idx else (Color.WHITE if i < step_idx else Color("A4B6C8"))
			dot.add_theme_stylebox_override("panel", _style_box(dcol, 9, Color.WHITE, 2, 2))
			var wrap = CenterContainer.new()
			wrap.add_child(dot)
			vb.add_child(wrap)
			hb.add_child(vb)
	else:
		var lbl = Label.new()
		lbl.text = title_txt
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 32)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		bar.add_child(lbl)

# ===================== SCREEN 1: HOME SCREEN (3D GO PEDESTAL) =====================

func _show_home_screen() -> void:
	in_game = false
	hud_container.visible = false
	_clear_ctrl(modal_layer)
	_clear_ctrl(banner_layer)
	_clear_ctrl(menu_container)
	board3d.build_home_pedestal(selected_token_idx, selected_dice_idx)
	board3d.set_camera_mode("home")

	# Top center player name dark pill
	var name_pill = Panel.new()
	name_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	name_pill.offset_left = -160.0
	name_pill.offset_right = 160.0
	name_pill.offset_top = 28.0
	name_pill.offset_bottom = 80.0
	name_pill.add_theme_stylebox_override("panel", _style_box(Color("3E4A56"), 26, Color(1, 1, 1, 0.35), 2, 8))
	menu_container.add_child(name_pill)
	var nlbl = Label.new()
	nlbl.text = str(ProfileStore.data.get("player_name", "FlushLion584"))
	nlbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nlbl.add_theme_font_size_override("font_size", 24)
	nlbl.add_theme_color_override("font_color", Color.WHITE)
	name_pill.add_child(nlbl)

	# Top-right circular Settings gear
	var gear: Button = _make_circle_icon_btn("gear", Color("262B32"), 72.0)
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -104.0
	gear.offset_right = -32.0
	gear.offset_top = 24.0
	gear.offset_bottom = 96.0
	gear.pressed.connect(func(): _show_settings_modal(false))
	menu_container.add_child(gear)

	# Bottom-left green TYCOON STATS badge
	var stats_btn: Button = _make_pill_btn("TYCOON STATS", Color("1E8E46"), Color.WHITE, 250.0, 68.0, 22)
	stats_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stats_btn.offset_left = 44.0
	stats_btn.offset_right = 294.0
	stats_btn.offset_top = -112.0
	stats_btn.offset_bottom = -44.0
	stats_btn.pressed.connect(_show_tycoon_stats_modal)
	menu_container.add_child(stats_btn)

	# Bottom-center big glossy crimson PLAY button
	var play_btn: Button = _make_pill_btn("PLAY", Color("E51C24"), Color.WHITE, 310.0, 82.0, 34)
	play_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	play_btn.offset_left = -155.0
	play_btn.offset_right = 155.0
	play_btn.offset_top = -124.0
	play_btn.offset_bottom = -42.0
	play_btn.pressed.connect(_show_select_mode_screen)
	menu_container.add_child(play_btn)

# ===================== SCREEN 2: SELECT MODE =====================

func _show_select_mode_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "Select Mode", -1, _show_home_screen)

	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -640.0
	row.offset_right = 640.0
	row.offset_top = -230.0
	row.offset_bottom = 290.0
	row.add_theme_constant_override("separation", 26)
	menu_container.add_child(row)

	row.add_child(_make_mode_card("ONLINE MULTIPLAYER", "Play players around the world", Color("D7E8DF"), Color("2A7B5F"), Vector2(390.0, 500.0), func():
		game_mode = "online_mp"
		_show_online_friends_screen()
	))
	row.add_child(_make_mode_card("ONLINE WITH FRIENDS", "Play with friends via 5-digit room code", Color("8AD6E0"), Color("0E638B"), Vector2(390.0, 500.0), func():
		game_mode = "online_friends"
		_show_online_friends_screen()
	))

	var right_col = VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 24)
	right_col.add_child(_make_mode_card("SINGLE PLAYER", "Challenge our AI players", Color("C9DEF5"), Color("1E4278"), Vector2(410.0, 238.0), func():
		game_mode = "single"
		_init_default_lobby()
		_show_rule_set_screen()
	))
	right_col.add_child(_make_mode_card("PASS & PLAY", "Pass one device between players", Color("E8F3C8"), Color("4B8B28"), Vector2(410.0, 238.0), func():
		game_mode = "pass_play"
		_init_default_lobby()
		for i in range(lobby_players.size()):
			lobby_players[i]["is_ai"] = false
			lobby_players[i]["ai_level"] = "HUMAN"
			lobby_players[i]["name"] = "Player " + str(i + 1) if i > 0 else str(ProfileStore.data.get("player_name", "FlushLion584"))
		_show_rule_set_screen()
	))
	row.add_child(right_col)

func _make_mode_card(title: String, sub: String, art_bg: Color, accent: Color, sz: Vector2, on_click: Callable) -> Button:
	var card = Button.new()
	card.custom_minimum_size = sz
	card.add_theme_stylebox_override("normal", _style_box(Color.WHITE, 24, Color("C8D5E2"), 3, 12))
	card.add_theme_stylebox_override("hover", _style_box(Color("F7FBFF"), 24, Color("E51C24"), 4, 14))
	card.add_theme_stylebox_override("pressed", _style_box(Color("EEF4FA"), 24, Color("E51C24"), 4, 4))

	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 14.0
	vb.offset_right = -14.0
	vb.offset_top = 14.0
	vb.offset_bottom = -14.0
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var art = Panel.new()
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_theme_stylebox_override("panel", _style_box(art_bg, 16, accent, 2, 0))
	vb.add_child(art)

	var hero_kind: String = "dice" if (title.contains("Quick") or title.contains("Speed") or title.contains("Custom")) else "city"
	var hero_tex: Texture2D = ProceduralArt.get_hero_art(hero_kind)
	if hero_tex != null:
		var hbg = TextureRect.new()
		hbg.texture = hero_tex
		hbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hbg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hbg.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbg.modulate = Color(1.0, 1.0, 1.0, 0.34)
		hbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(hbg)

	var mascot = TextureRect.new()
	mascot.texture = ProceduralArt.get_hud_icon("mr_monopoly")
	mascot.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.set_anchors_preset(Control.PRESET_CENTER)
	mascot.offset_left = -82.0
	mascot.offset_right = 82.0
	mascot.offset_top = -82.0
	mascot.offset_bottom = 82.0
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(mascot)

	var t_lbl = Label.new()
	t_lbl.text = title
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 24)
	t_lbl.add_theme_color_override("font_color", Color("222830"))
	vb.add_child(t_lbl)

	var s_lbl = Label.new()
	s_lbl.text = sub
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.add_theme_font_size_override("font_size", 16)
	s_lbl.add_theme_color_override("font_color", Color("5A6674"))
	vb.add_child(s_lbl)

	card.pressed.connect(func():
		AudioSFX.play_sfx("click", 12)
		on_click.call()
	)
	return card

# ===================== ONLINE WITH FRIENDS (5-DIGIT ROOM) =====================

func _show_online_friends_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "Online With Friends", -1, _show_select_mode_screen)

	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -460.0
	row.offset_right = 460.0
	row.offset_top = -220.0
	row.offset_bottom = 260.0
	row.add_theme_constant_override("separation", 36)
	menu_container.add_child(row)

	# CREATE GAME card
	var create_card = _make_mode_card("CREATE GAME", "Invite friends with a 5-digit room code", Color("D8F0DF"), Color("1E8E46"), Vector2(430.0, 460.0), func():
		var pname: String = str(ProfileStore.data.get("player_name", "FlushLion584"))
		NetMultiplayer.connect_and_create(pname, selected_token_idx, selected_dice_idx)
		_show_toast("Connecting to room relay...", Color("1E88E5"))
	)
	row.add_child(create_card)

	# JOIN GAME card with 5-digit code input
	var join_panel = Panel.new()
	join_panel.custom_minimum_size = Vector2(430.0, 460.0)
	join_panel.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 24, Color("C8D5E2"), 3, 12))
	row.add_child(join_panel)

	var jvb = VBoxContainer.new()
	jvb.set_anchors_preset(Control.PRESET_FULL_RECT)
	jvb.offset_left = 26.0
	jvb.offset_right = -26.0
	jvb.offset_top = 28.0
	jvb.offset_bottom = -28.0
	jvb.add_theme_constant_override("separation", 20)
	join_panel.add_child(jvb)

	var teal = Panel.new()
	teal.custom_minimum_size = Vector2(0.0, 220.0)
	teal.add_theme_stylebox_override("panel", _style_box(Color("1E6B7B"), 18))
	jvb.add_child(teal)

	var tvb = VBoxContainer.new()
	tvb.set_anchors_preset(Control.PRESET_CENTER)
	tvb.offset_left = -160.0
	tvb.offset_right = 160.0
	tvb.offset_top = -65.0
	tvb.offset_bottom = 65.0
	tvb.add_theme_constant_override("separation", 14)
	teal.add_child(tvb)

	var clbl = Label.new()
	clbl.text = "Enter 5 digit code"
	clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clbl.add_theme_font_size_override("font_size", 22)
	clbl.add_theme_color_override("font_color", Color.WHITE)
	tvb.add_child(clbl)

	var code_in = LineEdit.new()
	code_in.placeholder_text = "12846"
	code_in.max_length = 5
	code_in.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_in.add_theme_font_size_override("font_size", 32)
	code_in.custom_minimum_size = Vector2(260.0, 62.0)
	tvb.add_child(code_in)

	var jbtn: Button = _make_pill_btn("JOIN GAME", Color("E51C24"), Color.WHITE, 260.0, 66.0, 24)
	jbtn.pressed.connect(func():
		var c: String = code_in.text.strip_edges()
		if c.length() != 5:
			_show_toast("Enter a 5-digit room code", Color("E51C24"))
			return
		var pname: String = str(ProfileStore.data.get("player_name", "FlushLion584"))
		NetMultiplayer.connect_and_join(c, pname, selected_token_idx, selected_dice_idx)
		_show_toast("Joining room " + c + "...", Color("1E88E5"))
	)
	var jc = CenterContainer.new()
	jc.add_child(jbtn)
	jvb.add_child(jc)

	var jsub = Label.new()
	jsub.text = "Enter your friend's 5-digit code"
	jsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jsub.add_theme_font_size_override("font_size", 16)
	jsub.add_theme_color_override("font_color", Color("5A6674"))
	jvb.add_child(jsub)

func _show_online_lobby() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "Online Lobby", 4, func():
		NetMultiplayer.close_room()
		_show_online_friends_screen()
	)
	# Top-right Room code pill (matching 47147.mp4 00:30)
	var rpill = Panel.new()
	rpill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rpill.offset_left = -280.0
	rpill.offset_right = -24.0
	rpill.offset_top = 12.0
	rpill.offset_bottom = 84.0
	rpill.add_theme_stylebox_override("panel", _style_box(Color("343E4A"), 16, Color.WHITE, 2, 4))
	menu_container.add_child(rpill)
	var rlbl = Label.new()
	rlbl.text = "Room code:\n" + (NetMultiplayer.room_code if NetMultiplayer.room_code != "" else "12846")
	rlbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rlbl.add_theme_font_size_override("font_size", 20)
	rlbl.add_theme_color_override("font_color", Color.WHITE)
	rpill.add_child(rlbl)

	_build_lobby_cards(true)

# ===================== STEP 1: RULE SET + CUSTOM RULES =====================

func _show_rule_set_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "", 0, _show_select_mode_screen)

	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -630.0
	row.offset_right = 630.0
	row.offset_top = -220.0
	row.offset_bottom = 290.0
	row.add_theme_constant_override("separation", 26)
	menu_container.add_child(row)

	row.add_child(_make_mode_card("SPEED DIE", "Zoom around the board with the Red Speed Die!", Color("F7C9C5"), Color("E51C24"), Vector2(390.0, 490.0), func():
		rule_preset = "speed_die"
		_show_board_select_screen()
	))
	row.add_child(_make_mode_card("CLASSIC", "The authentic rules of MONOPOLY", Color("D5EFE0"), Color("1EA44B"), Vector2(390.0, 490.0), func():
		rule_preset = "classic"
		_show_board_select_screen()
	))
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	col.add_child(_make_mode_card("QUICK", "A faster MONOPOLY experience", Color("CCEAD4"), Color("1EA44B"), Vector2(410.0, 233.0), func():
		rule_preset = "quick"
		_show_board_select_screen()
	))
	col.add_child(_make_mode_card("CUSTOM", "House rules of your choice", Color("F3D6E8"), Color("D82F8A"), Vector2(410.0, 233.0), func():
		rule_preset = "custom"
		_show_custom_rules_modal()
	))
	row.add_child(col)

func _show_custom_rules_modal() -> void:
	_clear_ctrl(modal_layer)
	var dim = ColorRect.new()
	dim.color = Color(0.08, 0.14, 0.22, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)

	var win = Panel.new()
	win.set_anchors_preset(Control.PRESET_CENTER)
	win.offset_left = -640.0
	win.offset_right = 640.0
	win.offset_top = -360.0
	win.offset_bottom = 360.0
	win.add_theme_stylebox_override("panel", _style_box(Color("F4F7FA"), 24, Color.WHITE, 3, 16))
	modal_layer.add_child(win)

	var title = Label.new()
	title.text = "Custom Mode Rules"
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 18.0
	title.offset_bottom = 64.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("1E242B"))
	win.add_child(title)

	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 28.0
	sc.offset_right = -28.0
	sc.offset_top = 74.0
	sc.offset_bottom = -96.0
	win.add_child(sc)

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)

	var defs: Array = [
		["free_parking_bonus", "Free Parking Bonus", "Penalty money goes on Free Parking. Land there to claim the pot."],
		["skip_spaces", "Skip Spaces", "Skip over all tax, Chance, and Community Chest spaces."],
		["go_bonus_400", "GO Bonus", "Land directly on GO to claim M400."],
		["no_jail_rent", "No Jail Rent", "Rent cannot be collected while in Jail."],
		["no_auctions", "No Auctions", "All properties must be purchased or left unsold."],
		["auction_only", "Auction Only", "All unowned properties go straight to auction."],
		["quick_end", "Quick End", "The game ends after the 1st bankruptcy."],
		["quick_hotels", "Quick Hotels", "Build hotels after 3 houses (instead of 4)."],
		["quick_jail", "Quick Jail", "Players must leave on their first turn in jail."],
		["starting_deeds", "Starting Title Deeds", "Each player starts with 3 random title deeds."],
		["start_2500", "Start with M2500", "Each player starts the game with M2500."],
		["speed_die", "Speed Die", "More movement choice, faster property collection!"],
	]
	for d in defs:
		var key: String = str(d[0])
		var cb = CheckButton.new()
		cb.button_pressed = bool(custom_rules.get(key, false))
		cb.text = str(d[1]) + "\n" + str(d[2])
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.custom_minimum_size = Vector2(380.0, 128.0)
		cb.add_theme_font_size_override("font_size", 17)
		cb.add_theme_color_override("font_color", Color("1E242B"))
		cb.add_theme_stylebox_override("normal", _style_box(Color.WHITE, 16, Color("CFD8E3"), 2, 4))
		cb.add_theme_stylebox_override("pressed", _style_box(Color("EEF8F0"), 16, Color("1EA44B"), 3, 4))
		cb.toggled.connect(func(v: bool):
			custom_rules[key] = v
			AudioSFX.play_sfx("click", 8)
		)
		grid.add_child(cb)

	var sel: Button = _make_pill_btn("SELECT", Color("222830"), Color.WHITE, 280.0, 64.0, 26)
	sel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sel.offset_left = -140.0
	sel.offset_right = 140.0
	sel.offset_top = -80.0
	sel.offset_bottom = -16.0
	sel.pressed.connect(func():
		_clear_ctrl(modal_layer)
		_show_board_select_screen()
	)
	win.add_child(sel)

# ===================== STEP 2: BOARD + LOCATION SELECTOR =====================

func _show_board_select_screen() -> void:
	_clear_ctrl(menu_container)
	board3d.build_world(selected_theme_idx, selected_location)
	board3d.set_camera_mode("preview")
	_add_top_bar(menu_container, "", 1, _show_rule_set_screen)

	# Bottom scrollable strip of all 12 World Maps
	var strip = ScrollContainer.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 32.0
	strip.offset_right = -32.0
	strip.offset_top = -220.0
	strip.offset_bottom = -20.0
	menu_container.add_child(strip)

	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	strip.add_child(hb)

	for i in range(WorldMaps.THEMES.size()):
		var th: Dictionary = WorldMaps.THEMES[i]
		var b = Button.new()
		b.custom_minimum_size = Vector2(210.0, 175.0)
		b.text = str(th["name"])
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", Color.WHITE)
		var border_c: Color = Color("E51C24") if i == selected_theme_idx else Color.WHITE
		b.add_theme_stylebox_override("normal", _style_box(th["accent"], 18, border_c, 4 if i == selected_theme_idx else 2, 8))
		b.pressed.connect(func():
			selected_theme_idx = i
			AudioSFX.play_sfx("click", 10)
			_show_board_select_screen()
		)
		hb.add_child(b)

	# Right translucent dark info card (matching 46898.mp4 00:07!)
	var info = Panel.new()
	info.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	info.offset_left = -540.0
	info.offset_right = -44.0
	info.offset_top = -260.0
	info.offset_bottom = 120.0
	info.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.16, 0.80), 24, Color(1, 1, 1, 0.25), 2, 12))
	menu_container.add_child(info)

	var ivb = VBoxContainer.new()
	ivb.set_anchors_preset(Control.PRESET_FULL_RECT)
	ivb.offset_left = 28.0
	ivb.offset_right = -28.0
	ivb.offset_top = 24.0
	ivb.offset_bottom = -24.0
	ivb.add_theme_constant_override("separation", 14)
	info.add_child(ivb)

	var cur_th: Dictionary = WorldMaps.THEMES[selected_theme_idx]
	var th_title = Label.new()
	th_title.text = str(cur_th["name"])
	th_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_title.add_theme_font_size_override("font_size", 32)
	th_title.add_theme_color_override("font_color", Color.WHITE)
	ivb.add_child(th_title)

	var th_desc = Label.new()
	th_desc.text = str(cur_th["desc"])
	th_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	th_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_desc.add_theme_font_size_override("font_size", 19)
	th_desc.add_theme_color_override("font_color", Color("DCE6F2"))
	ivb.add_child(th_desc)

	var loc_lbl = Label.new()
	loc_lbl.text = "Board Location"
	loc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loc_lbl.add_theme_font_size_override("font_size", 17)
	loc_lbl.add_theme_color_override("font_color", Color("B8CCE0"))
	ivb.add_child(loc_lbl)

	var loc_opt = OptionButton.new()
	loc_opt.custom_minimum_size = Vector2(280.0, 48.0)
	loc_opt.add_theme_font_size_override("font_size", 20)
	for li in range(WorldMaps.BOARD_LOCATIONS.size()):
		loc_opt.add_item(str(WorldMaps.BOARD_LOCATIONS[li]), li)
		if str(WorldMaps.BOARD_LOCATIONS[li]) == selected_location:
			loc_opt.select(li)
	loc_opt.item_selected.connect(func(idx: int):
		selected_location = str(WorldMaps.BOARD_LOCATIONS[idx])
		board3d.build_world(selected_theme_idx, selected_location)
	)
	var lc = CenterContainer.new()
	lc.add_child(loc_opt)
	ivb.add_child(lc)

	var sel_btn: Button = _make_pill_btn("SELECT", Color("E51C24"), Color.WHITE, 260.0, 64.0, 26)
	sel_btn.pressed.connect(_show_dice_select_screen)
	var sc = CenterContainer.new()
	sc.add_child(sel_btn)
	ivb.add_child(sc)

# ===================== STEP 3: DICE SELECTOR =====================

func _show_dice_select_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "", 2, _show_board_select_screen)

	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sc.offset_left = 44.0
	sc.offset_right = 1220.0
	sc.offset_top = 136.0
	sc.offset_bottom = -48.0
	menu_container.add_child(sc)

	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	sc.add_child(grid)

	for i in range(WorldMaps.DICE_SKINS.size()):
		var sk: Dictionary = WorldMaps.DICE_SKINS[i]
		var card = Button.new()
		card.custom_minimum_size = Vector2(265.0, 200.0)
		var is_sel: bool = (i == selected_dice_idx)
		card.add_theme_stylebox_override("normal", _style_box(Color("C8D5E2"), 20, Color("E51C24") if is_sel else Color.WHITE, 5 if is_sel else 3, 8))
		var vb = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 14.0
		vb.offset_right = -14.0
		vb.offset_top = 14.0
		vb.offset_bottom = -14.0
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var dtex = TextureRect.new()
		dtex.texture = ProceduralArt.make_dice_face_texture(5, sk)
		dtex.custom_minimum_size = Vector2(120.0, 120.0)
		dtex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		dtex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dtex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cc = CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(dtex)
		vb.add_child(cc)

		var dlbl = Label.new()
		dlbl.text = str(sk["name"])
		dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dlbl.add_theme_font_size_override("font_size", 20)
		dlbl.add_theme_color_override("font_color", Color("1E242B"))
		vb.add_child(dlbl)

		card.pressed.connect(func():
			selected_dice_idx = i
			lobby_players[0]["dice_idx"] = i
			AudioSFX.play_sfx("click", 10)
			_show_dice_select_screen()
		)
		grid.add_child(card)

	# Right preview panel
	var rbox = VBoxContainer.new()
	rbox.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	rbox.offset_left = -580.0
	rbox.offset_right = -80.0
	rbox.offset_top = -220.0
	rbox.offset_bottom = 260.0
	rbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rbox.add_theme_constant_override("separation", 28)
	menu_container.add_child(rbox)

	var cur_sk: Dictionary = WorldMaps.DICE_SKINS[selected_dice_idx]
	var vp_wrap = CenterContainer.new()
	vp_wrap.add_child(_make_3d_preview_viewport(Vector2(380.0, 260.0), false, selected_dice_idx))
	rbox.add_child(vp_wrap)

	var sname = Label.new()
	sname.text = str(cur_sk["name"])
	sname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sname.add_theme_font_size_override("font_size", 28)
	sname.add_theme_color_override("font_color", Color("1E242B"))
	rbox.add_child(sname)

	var sel: Button = _make_pill_btn("SELECT", Color("E51C24"), Color.WHITE, 280.0, 70.0, 28)
	sel.pressed.connect(_show_token_select_screen)
	var sc2 = CenterContainer.new()
	sc2.add_child(sel)
	rbox.add_child(sc2)

# ===================== STEP 4: TOKENS SELECTOR =====================

func _show_token_select_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "", 3, _show_dice_select_screen)

	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sc.offset_left = 44.0
	sc.offset_right = 1220.0
	sc.offset_top = 136.0
	sc.offset_bottom = -48.0
	menu_container.add_child(sc)

	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	sc.add_child(grid)

	for i in range(WorldMaps.TOKENS.size()):
		var tk: Dictionary = WorldMaps.TOKENS[i]
		var card = Button.new()
		card.custom_minimum_size = Vector2(265.0, 190.0)
		var is_sel: bool = (i == selected_token_idx)
		card.add_theme_stylebox_override("normal", _style_box(Color("C8D5E2"), 20, Color("E51C24") if is_sel else Color.WHITE, 5 if is_sel else 3, 8))
		var vb = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 14.0
		vb.offset_right = -14.0
		vb.offset_top = 16.0
		vb.offset_bottom = -14.0
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var swatch = Panel.new()
		swatch.custom_minimum_size = Vector2(104.0, 104.0)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_theme_stylebox_override("panel", _style_box(tk["primary"], 52, tk["accent"], 6, 6))
		var cc = CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(swatch)
		vb.add_child(cc)

		var tlbl = Label.new()
		tlbl.text = str(tk["name"])
		tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tlbl.add_theme_font_size_override("font_size", 20)
		tlbl.add_theme_color_override("font_color", Color("1E242B"))
		vb.add_child(tlbl)

		card.pressed.connect(func():
			selected_token_idx = i
			lobby_players[0]["token_idx"] = i
			AudioSFX.play_sfx("click", 10)
			_show_token_select_screen()
		)
		grid.add_child(card)

	var rbox = VBoxContainer.new()
	rbox.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	rbox.offset_left = -580.0
	rbox.offset_right = -80.0
	rbox.offset_top = -230.0
	rbox.offset_bottom = 260.0
	rbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rbox.add_theme_constant_override("separation", 24)
	menu_container.add_child(rbox)

	var plbl = Label.new()
	plbl.text = str(ProfileStore.data.get("player_name", "FlushLion584"))
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plbl.add_theme_font_size_override("font_size", 26)
	plbl.add_theme_color_override("font_color", Color("1E242B"))
	rbox.add_child(plbl)

	var cur_tk: Dictionary = WorldMaps.TOKENS[selected_token_idx]
	var bcc = CenterContainer.new()
	bcc.add_child(_make_3d_preview_viewport(Vector2(360.0, 280.0), true, selected_token_idx))
	rbox.add_child(bcc)

	var tn = Label.new()
	tn.text = str(cur_tk["name"])
	tn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tn.add_theme_font_size_override("font_size", 28)
	tn.add_theme_color_override("font_color", Color("1E242B"))
	rbox.add_child(tn)

	var sel: Button = _make_pill_btn("SELECT", Color("E51C24"), Color.WHITE, 280.0, 70.0, 28)
	sel.pressed.connect(_show_lobby_screen)
	var sc2 = CenterContainer.new()
	sc2.add_child(sel)
	rbox.add_child(sc2)

# ===================== STEP 5: LOBBY =====================

func _show_lobby_screen() -> void:
	_clear_ctrl(menu_container)
	_add_frosted_backdrop(menu_container)
	_add_top_bar(menu_container, "", 4, _show_token_select_screen)
	_build_lobby_cards(false)

func _build_lobby_cards(is_online: bool) -> void:
	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -640.0
	row.offset_right = 640.0
	row.offset_top = -220.0
	row.offset_bottom = 220.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	menu_container.add_child(row)

	for i in range(lobby_players.size()):
		var lp: Dictionary = lobby_players[i]
		var card = Panel.new()
		card.custom_minimum_size = Vector2(290.0, 410.0)
		card.add_theme_stylebox_override("panel", _style_box(Color("7A8694"), 22, Color.WHITE, 3, 12))
		row.add_child(card)

		var vb = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 14.0
		vb.offset_right = -14.0
		vb.offset_top = 14.0
		vb.offset_bottom = -16.0
		vb.add_theme_constant_override("separation", 14)
		card.add_child(vb)

		# Vibrant player color header pill
		var hdr = Panel.new()
		hdr.custom_minimum_size = Vector2(0.0, 52.0)
		hdr.add_theme_stylebox_override("panel", _style_box(WorldMaps.PLAYER_COLORS[i % 4], 14))
		vb.add_child(hdr)
		var hl = Label.new()
		hl.text = str(lp["name"])
		hl.set_anchors_preset(Control.PRESET_FULL_RECT)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.add_theme_font_size_override("font_size", 22)
		hl.add_theme_color_override("font_color", Color.WHITE)
		hdr.add_child(hl)

		# Token & Dice display card
		var box = Panel.new()
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", _style_box(Color("EDF2F7"), 16))
		vb.add_child(box)

		var tk: Dictionary = WorldMaps.TOKENS[int(lp["token_idx"]) % WorldMaps.TOKENS.size()]
		var bvb = VBoxContainer.new()
		bvb.set_anchors_preset(Control.PRESET_CENTER)
		bvb.offset_left = -110.0
		bvb.offset_right = 110.0
		bvb.offset_top = -90.0
		bvb.offset_bottom = 90.0
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		bvb.add_theme_constant_override("separation", 10)
		box.add_child(bvb)

		var sw = Panel.new()
		sw.custom_minimum_size = Vector2(104.0, 104.0)
		sw.add_theme_stylebox_override("panel", _style_box(tk["primary"], 52, tk["accent"], 6, 4))
		var swc = CenterContainer.new()
		swc.add_child(sw)
		bvb.add_child(swc)

		var tname = Label.new()
		tname.text = str(tk["name"])
		tname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tname.add_theme_font_size_override("font_size", 18)
		tname.add_theme_color_override("font_color", Color("222830"))
		bvb.add_child(tname)

		if bool(lp["is_ai"]):
			var ai_btn: Button = _make_pill_btn("<  " + str(lp["ai_level"]) + "  >", Color("3A434E"), Color.WHITE, 210.0, 46.0, 18)
			ai_btn.pressed.connect(func():
				var lvls: Array[String] = ["EASY", "MEDIUM", "HARD"]
				var nxt: int = (lvls.find(str(lp["ai_level"])) + 1) % 3
				lp["ai_level"] = lvls[nxt]
				_show_lobby_screen()
			)
			var ac = CenterContainer.new()
			ac.add_child(ai_btn)
			vb.add_child(ac)
		else:
			var hlbl = Label.new()
			hlbl.text = "HUMAN PLAYER"
			hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hlbl.add_theme_font_size_override("font_size", 18)
			hlbl.add_theme_color_override("font_color", Color.WHITE)
			vb.add_child(hlbl)

	var start_btn: Button = _make_pill_btn("START GAME", Color("E51C24"), Color.WHITE, 320.0, 76.0, 28)
	start_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	start_btn.offset_left = -380.0
	start_btn.offset_right = -60.0
	start_btn.offset_top = -114.0
	start_btn.offset_bottom = -38.0
	start_btn.pressed.connect(func():
		if is_online and NetMultiplayer.is_host:
			NetMultiplayer.send_start_game({
				"theme": selected_theme_idx,
				"location": selected_location,
				"preset": rule_preset,
				"players": lobby_players
			})
		_launch_match(lobby_players)
	)
	menu_container.add_child(start_btn)

# ===================== MATCH LAUNCH + LOADING SCREEN =====================

func _launch_match(player_cfgs: Array) -> void:
	_clear_ctrl(menu_container)
	_clear_ctrl(modal_layer)
	_clear_ctrl(banner_layer)

	# Iconic MONOPOLY Loading Screen (matching 47272.mp4 00:20!)
	_add_frosted_backdrop(menu_container)
	var logo_card = Panel.new()
	logo_card.set_anchors_preset(Control.PRESET_CENTER)
	logo_card.offset_left = -360.0
	logo_card.offset_right = 360.0
	logo_card.offset_top = -95.0
	logo_card.offset_bottom = 95.0
	logo_card.add_theme_stylebox_override("panel", _style_box(Color("E51C24"), 12, Color.WHITE, 10, 18))
	menu_container.add_child(logo_card)

	var mascot = TextureRect.new()
	mascot.texture = ProceduralArt.get_hud_icon("mr_monopoly")
	mascot.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mascot.offset_left = -64.0
	mascot.offset_right = 64.0
	mascot.offset_top = -112.0
	mascot.offset_bottom = 16.0
	logo_card.add_child(mascot)

	var mlbl = Label.new()
	mlbl.text = "MONOPOLY"
	mlbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	mlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mlbl.add_theme_font_size_override("font_size", 86)
	mlbl.add_theme_color_override("font_color", Color.WHITE)
	logo_card.add_child(mlbl)

	var load_lbl = Label.new()
	load_lbl.text = "Loading..."
	load_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	load_lbl.offset_left = -140.0
	load_lbl.offset_right = 140.0
	load_lbl.offset_top = -76.0
	load_lbl.offset_bottom = -28.0
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_lbl.add_theme_font_size_override("font_size", 24)
	load_lbl.add_theme_color_override("font_color", Color("2A3440"))
	menu_container.add_child(load_lbl)

	rules.setup_game(selected_location, player_cfgs, rule_preset, custom_rules)
	board3d.build_world(selected_theme_idx, selected_location)
	board3d.spawn_player_tokens(rules.players)
	ProfileStore.record_game_start(str(WorldMaps.TOKENS[selected_token_idx]["name"]), str(WorldMaps.DICE_SKINS[selected_dice_idx]["name"]))

	var t = get_tree().create_timer(0.75)
	t.timeout.connect(func():
		_clear_ctrl(menu_container)
		in_game = true
		_build_ingame_hud()
		board3d.set_camera_mode("intro")
		AudioSFX.play_sfx("fanfare", 20)
		var t2 = get_tree().create_timer(2.2)
		t2.timeout.connect(func():
			board3d.set_camera_mode("overview")
			var dealt: Array = rules.distribute_starting_deeds()
			if not dealt.is_empty():
				for entry in dealt:
					for idx in entry["deeds"]:
						board3d.set_tile_owner_flag(int(idx), int(entry["player_idx"]))
				_show_center_ribbon("Distributing starting title deeds!", Color("3A434E"), 1.6, _begin_turn)
			else:
				_begin_turn()
		)
	)

# ===================== IN-GAME HUD (EXACT MARMALADE LAYOUT) =====================

func _build_ingame_hud() -> void:
	_clear_ctrl(hud_container)
	hud_container.visible = true

	# Top-left remaining houses/hotels badge (shown neatly at top-left)
	house_counter_box = HBoxContainer.new()
	house_counter_box.position = Vector2(124.0, 22.0)
	house_counter_box.add_theme_constant_override("separation", 14)
	house_counter_box.visible = false
	hud_container.add_child(house_counter_box)

	var h_pill = Panel.new()
	h_pill.custom_minimum_size = Vector2(96.0, 44.0)
	h_pill.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.14, 0.18, 0.78), 16))
	house_counter_box.add_child(h_pill)
	houses_lbl = Label.new()
	houses_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	houses_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	houses_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	houses_lbl.add_theme_font_size_override("font_size", 20)
	houses_lbl.add_theme_color_override("font_color", Color("66E585"))
	h_pill.add_child(houses_lbl)

	var hot_pill = Panel.new()
	hot_pill.custom_minimum_size = Vector2(96.0, 44.0)
	hot_pill.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.14, 0.18, 0.78), 16))
	house_counter_box.add_child(hot_pill)
	hotels_lbl = Label.new()
	hotels_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hotels_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hotels_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hotels_lbl.add_theme_font_size_override("font_size", 20)
	hotels_lbl.add_theme_color_override("font_color", Color("FF6B6B"))
	hot_pill.add_child(hotels_lbl)

	# Left vertical circular action rail (Settings, Trade, Mortgage, +House, -House, Chat)
	var left_rail = VBoxContainer.new()
	left_rail.position = Vector2(24.0, 20.0)
	left_rail.add_theme_constant_override("separation", 16)
	hud_container.add_child(left_rail)

	var gear: Button = _make_circle_icon_btn("gear", Color("262B32"), 76.0)
	gear.pressed.connect(func(): _show_settings_modal(true))
	left_rail.add_child(gear)

	var tr_btn: Button = _make_circle_icon_btn("trade", Color.WHITE, 78.0)
	tr_btn.pressed.connect(_show_trade_modal)
	left_rail.add_child(tr_btn)

	board_badges_layer = Control.new()
	board_badges_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_badges_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_container.add_child(board_badges_layer)

	var mg_btn: Button = _make_circle_icon_btn("mortgage", Color.WHITE, 78.0)
	mg_btn.pressed.connect(func(): _toggle_board_action_mode("mortgage"))
	left_rail.add_child(mg_btn)

	var bh_btn: Button = _make_circle_icon_btn("buy_house", Color.WHITE, 78.0)
	bh_btn.pressed.connect(func(): _toggle_board_action_mode("build"))
	left_rail.add_child(bh_btn)

	var sh_btn: Button = _make_circle_icon_btn("sell_house", Color.WHITE, 78.0)
	sh_btn.pressed.connect(func(): _toggle_board_action_mode("sell"))
	left_rail.add_child(sh_btn)

	chat_btn = _make_circle_icon_btn("chat", Color.WHITE, 74.0)
	chat_btn.visible = (game_mode == "online_friends" or game_mode == "online_mp")
	chat_btn.pressed.connect(_show_chat_modal)
	left_rail.add_child(chat_btn)

	# Bottom-left action pills (END TURN + CLAIM VICTORY)
	var bl_row = HBoxContainer.new()
	bl_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_row.offset_left = 24.0
	bl_row.offset_right = 640.0
	bl_row.offset_top = -104.0
	bl_row.offset_bottom = -28.0
	bl_row.add_theme_constant_override("separation", 18)
	hud_container.add_child(bl_row)

	end_turn_btn = _make_pill_btn("END TURN", Color("E51C24"), Color.WHITE, 230.0, 68.0, 26)
	end_turn_btn.visible = false
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	bl_row.add_child(end_turn_btn)

	claim_win_btn = _make_pill_btn("CLAIM VICTORY", Color("F2B618"), Color("1E242B"), 270.0, 68.0, 24)
	claim_win_btn.visible = false
	claim_win_btn.pressed.connect(func():
		rules.game_over = true
		rules.winner_idx = rules.current_player
		_show_victory_sequence()
	)
	bl_row.add_child(claim_win_btn)

	# Bottom-center ROLL DICE button
	roll_btn = _make_pill_btn("", Color(0, 0, 0, 0), Color.WHITE, 1.0, 1.0, 12)
	roll_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	roll_btn.offset_left = -160.0
	roll_btn.offset_right = 160.0
	roll_btn.offset_top = -106.0
	roll_btn.offset_bottom = -32.0
	roll_btn.visible = false
	roll_btn.pressed.connect(_trigger_human_roll)
	hud_container.add_child(roll_btn)

	# Right edge 4 vibrant floating player ribbons (Purple, Lime, Coral, Cyan!)
	player_cards_box = VBoxContainer.new()
	player_cards_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	player_cards_box.offset_left = -280.0
	player_cards_box.offset_right = -18.0
	player_cards_box.offset_top = -340.0
	player_cards_box.offset_bottom = 340.0
	player_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	player_cards_box.add_theme_constant_override("separation", 22)
	hud_container.add_child(player_cards_box)

	_refresh_hud()

func _refresh_hud() -> void:
	if not in_game:
		return
	houses_lbl.text = "H: " + str(rules.houses_left)
	hotels_lbl.text = "HT: " + str(rules.hotels_left)
	_clear_ctrl(player_cards_box)
	for p in rules.players:
		var pidx: int = int(p["idx"])
		var is_cur: bool = (pidx == rules.current_player)
		var wrap = VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 4)

		var ribbon = Panel.new()
		ribbon.custom_minimum_size = Vector2(256.0, 62.0 if is_cur else 54.0)
		var rcol: Color = p["color"] if not bool(p["bankrupt"]) else Color("6C757D")
		ribbon.add_theme_stylebox_override("panel", _style_box(rcol, 16, Color.WHITE if is_cur else Color(1, 1, 1, 0.35), 4 if is_cur else 2, 10))
		wrap.add_child(ribbon)

		var rhb = HBoxContainer.new()
		rhb.set_anchors_preset(Control.PRESET_FULL_RECT)
		rhb.offset_left = 10.0
		rhb.offset_right = -10.0
		rhb.add_theme_constant_override("separation", 10)
		ribbon.add_child(rhb)

		var tk: Dictionary = WorldMaps.TOKENS[int(p["token_idx"]) % WorldMaps.TOKENS.size()]
		var av = Panel.new()
		av.custom_minimum_size = Vector2(40.0, 40.0)
		av.add_theme_stylebox_override("panel", _style_box(tk["primary"], 20, Color.WHITE, 2, 2))
		var avc = CenterContainer.new()
		avc.add_child(av)
		rhb.add_child(avc)

		var nl = Label.new()
		nl.text = str(p["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.add_theme_font_size_override("font_size", 20 if is_cur else 18)
		nl.add_theme_color_override("font_color", Color.WHITE)
		rhb.add_child(nl)

		var cash_pill = Panel.new()
		cash_pill.custom_minimum_size = Vector2(180.0, 34.0)
		cash_pill.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 12, Color("D0DAE5"), 2, 4))
		var cl = Label.new()
		cl.text = "BANKRUPT" if bool(p["bankrupt"]) else ("M" + str(int(p["cash"])))
		cl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 20)
		cl.add_theme_color_override("font_color", Color("E51C24") if bool(p["bankrupt"]) else Color("1E242B"))
		cash_pill.add_child(cl)
		var cc = CenterContainer.new()
		cc.add_child(cash_pill)
		wrap.add_child(cc)
		player_cards_box.add_child(wrap)

	var cur_p: Dictionary = rules.get_player(rules.current_player)
	claim_win_btn.visible = (not bool(cur_p["is_ai"]) and rules.has_greatest_wealth(rules.current_player) and rules.has_rolled and not is_animating)

func _show_center_ribbon(txt: String, col: Color, dur: float, on_done: Callable = Callable()) -> void:
	_clear_ctrl(banner_layer)
	var rib = Panel.new()
	rib.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	rib.anchor_top = 0.42
	rib.anchor_bottom = 0.56
	rib.add_theme_stylebox_override("panel", _style_box(Color(col.r, col.g, col.b, 0.90), 0, Color.WHITE, 2, 12))
	banner_layer.add_child(rib)

	var lbl = Label.new()
	lbl.text = txt
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 40)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	rib.add_child(lbl)

	var t = get_tree().create_timer(dur)
	t.timeout.connect(func():
		_clear_ctrl(banner_layer)
		if on_done.is_valid():
			on_done.call()
	)

func _show_toast(txt: String, col: Color) -> void:
	var p = Panel.new()
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.offset_left = -260.0
	p.offset_right = 260.0
	p.offset_top = 18.0
	p.offset_bottom = 72.0
	p.add_theme_stylebox_override("panel", _style_box(col, 24, Color.WHITE, 2, 8))
	banner_layer.add_child(p)
	var l = Label.new()
	l.text = txt
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color.WHITE)
	p.add_child(l)
	var t = get_tree().create_timer(1.8)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)

# ===================== TURN LOOP & INPUT =====================

func _input(event: InputEvent) -> void:
	if not in_game or modal_layer.get_child_count() > 0 or auction_active:
		return
	# Support both Mouse & Touch Tap / Swipe anywhere on the board to roll dice!
	if event is InputEventScreenTouch:
		var tp: Vector2 = event.position
		if tp.x > 130.0 and tp.x < 1610.0:
			if event.pressed:
				drag_start_pos = tp
				is_dragging_roll = true
			elif is_dragging_roll:
				is_dragging_roll = false
				var dist: float = tp.distance_to(drag_start_pos)
				if awaiting_human_roll and not is_animating:
					_trigger_human_roll()
					return
				elif dist < 32.0:
					var tidx: int = board3d.pick_tile_at_screen_pos(tp)
					if tidx >= 0:
						var st: String = str(rules.spaces[tidx]["type"])
						if st == "street" or st == "station" or st == "utility":
							_show_tile_inspect_modal(tidx)
	elif event is InputEventScreenDrag:
		if is_dragging_roll and awaiting_human_roll and not is_animating:
			if event.position.distance_to(drag_start_pos) >= 48.0:
				is_dragging_roll = false
				_trigger_human_roll()
				return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = event.position
		if mp.x > 130.0 and mp.x < 1610.0:
			if event.pressed:
				drag_start_pos = mp
				is_dragging_roll = true
			elif is_dragging_roll:
				is_dragging_roll = false
				if awaiting_human_roll and not is_animating:
					_trigger_human_roll()
					return
				if mp.distance_to(drag_start_pos) < 32.0:
					var tidx: int = board3d.pick_tile_at_screen_pos(mp)
					if tidx >= 0:
						var st: String = str(rules.spaces[tidx]["type"])
						if st == "street" or st == "station" or st == "utility":
							_show_tile_inspect_modal(tidx)
	elif event is InputEventMouseMotion:
		if is_dragging_roll and awaiting_human_roll and not is_animating:
			if event.position.distance_to(drag_start_pos) >= 48.0:
				is_dragging_roll = false
				_trigger_human_roll()
				return

func _begin_turn() -> void:
	if rules.game_over:
		_show_victory_sequence()
		return
	rules.has_rolled = false
	rules.doubles_streak = 0
	roll_btn.visible = false
	end_turn_btn.visible = false
	claim_win_btn.visible = false
	board3d.clear_dice()
	board3d.set_camera_mode("overview")
	_refresh_hud()

	var p: Dictionary = rules.get_player(rules.current_player)
	var label_txt: String = "Your turn!" if not bool(p["is_ai"]) else (str(p["name"]) + "'s turn")
	_show_center_ribbon(label_txt, p["color"], 1.05, func():
		if bool(p["in_jail"]):
			_handle_jail_turn()
		elif bool(p["is_ai"]):
			_execute_roll_for_current()
		else:
			awaiting_human_roll = true
			board3d.show_ready_dice(int(rules.get_player(rules.current_player)["dice_idx"]))
	)

func _handle_jail_turn() -> void:
	var p: Dictionary = rules.get_player(rules.current_player)
	if bool(rules.rules["quick_jail"]):
		# Quick Jail: leave immediately by paying M50 or using card
		if int(p["jail_cards"]) > 0:
			p["jail_cards"] = int(p["jail_cards"]) - 1
		else:
			p["cash"] = maxi(0, int(p["cash"]) - 50)
		p["in_jail"] = false
		p["jail_turns"] = 0
		_refresh_hud()
		if bool(p["is_ai"]):
			_execute_roll_for_current()
		else:
			awaiting_human_roll = true
			board3d.show_ready_dice(int(rules.get_player(rules.current_player)["dice_idx"]))
		return

	if bool(p["is_ai"]):
		if int(p["jail_cards"]) > 0:
			p["jail_cards"] = int(p["jail_cards"]) - 1
			p["in_jail"] = false
		elif int(p["cash"]) >= 120:
			p["cash"] = int(p["cash"]) - 50
			p["in_jail"] = false
		_refresh_hud()
		_execute_roll_for_current()
	else:
		_show_jail_choice_modal()

func _show_jail_choice_modal() -> void:
	_clear_ctrl(modal_layer)
	var p: Dictionary = rules.get_player(rules.current_player)
	var win = _make_clean_modal("In Jail", Vector2(560.0, 340.0))
	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30.0
	vb.offset_right = -30.0
	vb.offset_top = 86.0
	vb.offset_bottom = -24.0
	vb.add_theme_constant_override("separation", 14)
	win.add_child(vb)

	var b_pay: Button = _make_pill_btn("PAY M50 & ROLL", Color("E51C24"), Color.WHITE, 360.0, 58.0, 22)
	b_pay.disabled = int(p["cash"]) < 50
	b_pay.pressed.connect(func():
		p["cash"] = int(p["cash"]) - 50
		p["in_jail"] = false
		p["jail_turns"] = 0
		_clear_ctrl(modal_layer)
		_refresh_hud()
		_execute_roll_for_current()
	)
	vb.add_child(b_pay)

	if int(p["jail_cards"]) > 0:
		var b_card: Button = _make_pill_btn("USE GET OUT OF JAIL FREE", Color("1EA44B"), Color.WHITE, 360.0, 58.0, 20)
		b_card.pressed.connect(func():
			p["jail_cards"] = int(p["jail_cards"]) - 1
			p["in_jail"] = false
			p["jail_turns"] = 0
			_clear_ctrl(modal_layer)
			_refresh_hud()
			_execute_roll_for_current()
		)
		vb.add_child(b_card)

	var b_roll: Button = _make_pill_btn("TRY TO ROLL A DOUBLE", Color("343E4A"), Color.WHITE, 360.0, 58.0, 22)
	b_roll.pressed.connect(func():
		_clear_ctrl(modal_layer)
		_execute_roll_for_current()
	)
	vb.add_child(b_roll)

func _trigger_human_roll() -> void:
	if not awaiting_human_roll or is_animating:
		return
	awaiting_human_roll = false
	roll_btn.visible = false
	_execute_roll_for_current()

func _execute_roll_for_current() -> void:
	is_animating = true
	var p: Dictionary = rules.get_player(rules.current_player)
	var d1: int = randi_range(1, 6)
	var d2: int = randi_range(1, 6)
	var use_sd: bool = bool(rules.rules["speed_die"]) and bool(p["passed_go_once"]) and not bool(p["in_jail"])
	var sd_faces: Array[String] = ["1", "2", "3", "BUS", "MR_MONOPOLY", "1"]
	var sface: String = sd_faces[randi() % sd_faces.size()] if use_sd else ""
	if NetMultiplayer.is_connected and not bool(p["is_ai"]):
		NetMultiplayer.send_game_action({"act": "roll", "d1": d1, "d2": d2, "sf": sface})
	board3d.roll_3d_dice(int(p["dice_idx"]), d1, d2, use_sd, sface)

func _on_dice_finished(d1: int, d2: int, speed_face: String) -> void:
	rules.last_dice = [d1, d2]
	rules.last_speed_die = speed_face
	var p: Dictionary = rules.get_player(rules.current_player)
	var is_dbl: bool = (d1 == d2)

	if bool(p["in_jail"]):
		if is_dbl:
			p["in_jail"] = false
			p["jail_turns"] = 0
			_show_center_ribbon("Double! Out of Jail!", p["color"], 1.0, func(): _move_current_by(d1 + d2))
		else:
			p["jail_turns"] = int(p["jail_turns"]) + 1
			if int(p["jail_turns"]) >= 3:
				p["cash"] = maxi(0, int(p["cash"]) - 50)
				p["in_jail"] = false
				p["jail_turns"] = 0
				_refresh_hud()
				_move_current_by(d1 + d2)
			else:
				rules.has_rolled = true
				is_animating = false
				_finish_action_step(false)
		return

	if is_dbl:
		rules.doubles_streak += 1
		if rules.doubles_streak >= 3:
			_send_current_to_jail()
			return
		var dbl_txt: String = "Double!" if rules.doubles_streak == 1 else "2nd Double!"
		var extra: int = int(speed_face) if (speed_face == "1" or speed_face == "2" or speed_face == "3") else 0
		_show_center_ribbon(dbl_txt, p["color"], 0.9, func(): _move_current_by(d1 + d2 + extra))
	else:
		var extra: int = int(speed_face) if (speed_face == "1" or speed_face == "2" or speed_face == "3") else 0
		_move_current_by(d1 + d2 + extra)

func _move_current_by(steps: int) -> void:
	var p: Dictionary = rules.get_player(rules.current_player)
	var old_pos: int = int(p["pos"])
	var new_pos: int = (old_pos + steps) % 40
	# Skip Spaces rule (Quick Mode / Custom)
	if bool(rules.rules["skip_spaces"]):
		var guard: int = 0
		while guard < 5:
			var st: String = str(rules.spaces[new_pos]["type"])
			if st == "tax" or st == "chance" or st == "chest":
				new_pos = (new_pos + 1) % 40
				guard += 1
			else:
				break

	var passed_go: bool = (old_pos + steps >= 40)
	p["pos"] = new_pos
	rules.spaces[new_pos]["landed_on"] = int(rules.spaces[new_pos]["landed_on"]) + 1
	board3d.animate_token_move(rules.current_player, old_pos, new_pos, func():
		if passed_go:
			p["passed_go_once"] = true
			var bonus: int = 400 if (new_pos == 0 and bool(rules.rules["go_bonus_400"])) else 200
			p["cash"] = int(p["cash"]) + bonus
			if not bool(p["is_ai"]):
				ProfileStore.record_cash(int(p["cash"]))
			AudioSFX.play_sfx("cash", 18)
			_refresh_hud()
			_show_center_ribbon("Salary +M" + str(bonus), p["color"], 1.0, func(): _resolve_landing(new_pos))
		else:
			_resolve_landing(new_pos)
	)

func _send_current_to_jail() -> void:
	var p: Dictionary = rules.get_player(rules.current_player)
	p["pos"] = 10
	p["in_jail"] = true
	p["jail_turns"] = 0
	rules.doubles_streak = 0
	AudioSFX.play_sfx("jail", 40)
	board3d.snap_token(rules.current_player, 10)
	_show_center_ribbon(str(p["name"]) + " is going to jail!", Color("262B32"), 1.35, func():
		rules.has_rolled = true
		is_animating = false
		_finish_action_step(false)
	)

func _resolve_landing(tile_idx: int) -> void:
	var s: Dictionary = rules.spaces[tile_idx]
	var p: Dictionary = rules.get_player(rules.current_player)
	var stype: String = str(s["type"])
	rules.has_rolled = true

	if stype == "street" or stype == "station" or stype == "utility":
		var owner: int = int(s["owner"])
		if owner == -1:
			if bool(rules.rules["auction_only"]):
				_start_live_auction(tile_idx)
			elif bool(p["is_ai"]):
				if rules.ai_should_buy(rules.current_player, tile_idx):
					_complete_purchase(rules.current_player, tile_idx, int(s["price"]))
					_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
				elif not bool(rules.rules["no_auctions"]):
					_start_live_auction(tile_idx)
				else:
					_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
			else:
				_show_for_sale_modal(tile_idx)
		elif owner != rules.current_player and not bool(s["mortgaged"]):
			var dice_sum: int = int(rules.last_dice[0]) + int(rules.last_dice[1])
			var rent: int = rules.calculate_rent(tile_idx, dice_sum)
			if rent > 0:
				_pay_rent(rules.current_player, owner, tile_idx, rent)
			else:
				_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		else:
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
	elif stype == "tax":
		var amt: int = int(s.get("price", 100))
		_charge_player(rules.current_player, amt, -1)
		if bool(rules.rules["free_parking_bonus"]):
			rules.free_parking_pot += amt
		_show_center_ribbon(str(s["name"]).replace("\n", " ") + " -M" + str(amt), Color("D61F26"), 1.15, func():
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		)
	elif stype == "parking":
		if bool(rules.rules["free_parking_bonus"]) and rules.free_parking_pot > 0:
			var pot: int = rules.free_parking_pot
			rules.free_parking_pot = 0
			p["cash"] = int(p["cash"]) + pot
			AudioSFX.play_sfx("cash", 20)
			_refresh_hud()
			_show_center_ribbon("Free Parking Pot +M" + str(pot), Color("1EA44B"), 1.2, func():
				_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
			)
		else:
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
	elif stype == "go_jail":
		_send_current_to_jail()
	elif stype == "chance" or stype == "chest":
		_draw_action_card(stype)
	else:
		_finish_action_step(rules.last_dice[0] == rules.last_dice[1])

func _complete_purchase(player_idx: int, tile_idx: int, price: int) -> void:
	var p: Dictionary = rules.get_player(player_idx)
	var s: Dictionary = rules.spaces[tile_idx]
	p["cash"] = int(p["cash"]) - price
	s["owner"] = player_idx
	board3d.set_tile_owner_flag(tile_idx, player_idx)
	AudioSFX.play_sfx("buy", 20)
	_refresh_hud()
	var grp: String = str(s.get("group", ""))
	if str(s["type"]) == "street" and rules.owns_full_group(player_idx, grp):
		if not bool(p["is_ai"]):
			ProfileStore.record_set_complete(str(WorldMaps.GROUP_NAMES.get(grp, grp)))
		AudioSFX.play_sfx("fanfare", 25)
		_show_toast("You got a colour set!", p["color"])

func _pay_rent(payer_idx: int, owner_idx: int, tile_idx: int, rent: int) -> void:
	_charge_player(payer_idx, rent, owner_idx)
	rules.players[payer_idx]["rent_paid"] = int(rules.players[payer_idx]["rent_paid"]) + rent
	rules.players[owner_idx]["rent_received"] = int(rules.players[owner_idx]["rent_received"]) + rent
	rules.spaces[tile_idx]["earned"] = int(rules.spaces[tile_idx]["earned"]) + rent
	AudioSFX.play_sfx("rent", 22)
	_refresh_hud()
	var payer_name: String = str(rules.players[payer_idx]["name"])
	var owner_name: String = str(rules.players[owner_idx]["name"])
	_show_center_ribbon(payer_name + " paid M" + str(rent) + " rent to " + owner_name, rules.players[owner_idx]["color"], 1.35, func():
		_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
	)

func _charge_player(player_idx: int, amt: int, creditor_idx: int) -> void:
	var p: Dictionary = rules.get_player(player_idx)
	p["cash"] = int(p["cash"]) - amt
	if creditor_idx >= 0:
		rules.players[creditor_idx]["cash"] = int(rules.players[creditor_idx]["cash"]) + amt
		if not bool(rules.players[creditor_idx]["is_ai"]):
			ProfileStore.record_cash(int(rules.players[creditor_idx]["cash"]))
	if int(p["cash"]) < 0:
		# Auto-mortgage properties to cover debt if possible
		for s in rules.spaces:
			if int(p["cash"]) >= 0:
				break
			if int(s["owner"]) == player_idx and not bool(s["mortgaged"]) and int(s["houses"]) == 0:
				rules.mortgage_property(player_idx, int(s["idx"]))
		if int(p["cash"]) < 0:
			rules.declare_bankruptcy(player_idx, creditor_idx)
			for s in rules.spaces:
				board3d.set_tile_owner_flag(int(s["idx"]), int(s["owner"]))
				board3d.update_tile_buildings(int(s["idx"]), int(s["houses"]), bool(rules.rules["quick_hotels"]))
	_refresh_hud()

func _draw_action_card(kind: String) -> void:
	var deck: Array = WorldMaps.CHANCE_CARDS if kind == "chance" else WorldMaps.CHEST_CARDS
	var card: Dictionary = deck[randi() % deck.size()]
	AudioSFX.play_sfx("card", 15)
	var p: Dictionary = rules.get_player(rules.current_player)
	var apply_card: Callable = func():
		var act: String = str(card["action"])
		if act == "cash":
			var a: int = int(card["amount"])
			if a >= 0:
				p["cash"] = int(p["cash"]) + a
				AudioSFX.play_sfx("cash", 15)
			else:
				_charge_player(rules.current_player, -a, -1)
				if bool(rules.rules["free_parking_bonus"]):
					rules.free_parking_pot += -a
			_refresh_hud()
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		elif act == "jail_card":
			p["jail_cards"] = int(p["jail_cards"]) + 1
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		elif act == "go_jail":
			_send_current_to_jail()
		elif act == "move_to":
			var tgt: int = int(card["target"])
			var diff: int = (tgt - int(p["pos"]) + 40) % 40
			_move_current_by(diff)
		elif act == "move_rel":
			var np: int = (int(p["pos"]) + int(card["amount"]) + 40) % 40
			p["pos"] = np
			board3d.snap_token(rules.current_player, np)
			_resolve_landing(np)
		elif act == "nearest_station":
			var pos: int = int(p["pos"])
			var tgt: int = 5
			for st in [5, 15, 25, 35]:
				if st > pos:
					tgt = st
					break
			_move_current_by((tgt - pos + 40) % 40)
		elif act == "nearest_utility":
			var pos: int = int(p["pos"])
			var tgt: int = 12 if (pos < 12 or pos >= 28) else 28
			_move_current_by((tgt - pos + 40) % 40)
		elif act == "pay_each":
			var amt: int = int(card["amount"])
			for op in rules.players:
				if int(op["idx"]) != rules.current_player and not bool(op["bankrupt"]):
					_charge_player(rules.current_player, amt, int(op["idx"]))
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		elif act == "collect_each":
			var amt: int = int(card["amount"])
			for op in rules.players:
				if int(op["idx"]) != rules.current_player and not bool(op["bankrupt"]):
					_charge_player(int(op["idx"]), amt, rules.current_player)
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		else:
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])

	# Show crisp Marmalade Chance / Community Chest card modal
	_clear_ctrl(modal_layer)
	var hdr_col: Color = Color("F58220") if kind == "chance" else Color("1E88E5")
	var win = _make_clean_modal("CHANCE" if kind == "chance" else "COMMUNITY CHEST", Vector2(620.0, 340.0), hdr_col)
	var lbl = Label.new()
	lbl.text = str(card["text"])
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 36.0
	lbl.offset_right = -36.0
	lbl.offset_top = 80.0
	lbl.offset_bottom = -88.0
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color("1E242B"))
	win.add_child(lbl)

	if bool(p["is_ai"]):
		var t = get_tree().create_timer(1.25)
		t.timeout.connect(func():
			_clear_ctrl(modal_layer)
			apply_card.call()
		)
	else:
		var ok: Button = _make_pill_btn("OK", Color("222830"), Color.WHITE, 200.0, 56.0, 22)
		ok.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		ok.offset_left = -100.0
		ok.offset_right = 100.0
		ok.offset_top = -72.0
		ok.offset_bottom = -16.0
		ok.pressed.connect(func():
			_clear_ctrl(modal_layer)
			apply_card.call()
		)
		win.add_child(ok)

func _finish_action_step(roll_again: bool) -> void:
	is_animating = false
	if rules.game_over:
		_show_victory_sequence()
		return
	board3d.set_camera_mode("overview")
	_refresh_hud()
	var p: Dictionary = rules.get_player(rules.current_player)
	if bool(p["is_ai"]):
		# AI builds houses on any owned monopolies
		for s in rules.spaces:
			if rules.can_build_on(rules.current_player, int(s["idx"])) and int(p["cash"]) > 240:
				if rules.build_house(rules.current_player, int(s["idx"])):
					board3d.update_tile_buildings(int(s["idx"]), int(s["houses"]), bool(rules.rules["quick_hotels"]))
					AudioSFX.play_sfx("build", 10)
		_refresh_hud()
		var t = get_tree().create_timer(0.75)
		t.timeout.connect(func():
			if roll_again and not bool(p["in_jail"]) and not bool(p["bankrupt"]):
				_execute_roll_for_current()
			else:
				_advance_next_turn()
		)
	else:
		if roll_again and not bool(p["in_jail"]) and not bool(p["bankrupt"]):
			awaiting_human_roll = true
			board3d.show_ready_dice(int(rules.get_player(rules.current_player)["dice_idx"]))
			end_turn_btn.visible = false
		else:
			end_turn_btn.visible = true
			roll_btn.visible = false

func _on_end_turn_pressed() -> void:
	_clear_board_action_mode()
	end_turn_btn.visible = false
	claim_win_btn.visible = false
	if NetMultiplayer.is_connected:
		NetMultiplayer.send_game_action({"act": "end_turn"})
	_advance_next_turn()

func _advance_next_turn() -> void:
	rules.turn_count += 1
	rules.next_active_player()
	_begin_turn()

# ===================== TITLE DEED / FOR SALE / AUCTION MODALS =====================

func _make_clean_modal(title_txt: String, sz: Vector2, hdr_col: Color = Color("E51C24")) -> Panel:
	var dim = ColorRect.new()
	dim.color = Color(0.06, 0.10, 0.16, 0.48)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)

	var win = Panel.new()
	win.set_anchors_preset(Control.PRESET_CENTER)
	win.offset_left = -sz.x * 0.5
	win.offset_right = sz.x * 0.5
	win.offset_top = -sz.y * 0.5
	win.offset_bottom = sz.y * 0.5
	win.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 22, Color("DCE4EC"), 2, 16))
	modal_layer.add_child(win)

	var hdr = Panel.new()
	hdr.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hdr.offset_bottom = 64.0
	hdr.add_theme_stylebox_override("panel", _style_box(hdr_col, 18))
	win.add_child(hdr)

	var lbl = Label.new()
	lbl.text = title_txt
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr.add_child(lbl)
	return win

func _build_title_deed_card(tile_idx: int) -> Panel:
	var s: Dictionary = rules.spaces[tile_idx]
	var card = Panel.new()
	card.custom_minimum_size = Vector2(360.0, 470.0)
	card.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 16, Color("1E242B"), 3, 12))

	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 14.0
	vb.offset_right = -14.0
	vb.offset_top = 14.0
	vb.offset_bottom = -14.0
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var gcol: Color = WorldMaps.GROUP_COLORS.get(str(s.get("group", "")), Color("262B32"))
	var hdr = Panel.new()
	hdr.custom_minimum_size = Vector2(0.0, 74.0)
	hdr.add_theme_stylebox_override("panel", _style_box(gcol, 10, Color("1E242B"), 2, 0))
	vb.add_child(hdr)

	var nl = Label.new()
	nl.text = str(s["name"]).replace("\n", " ")
	nl.set_anchors_preset(Control.PRESET_FULL_RECT)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.add_theme_font_size_override("font_size", 22)
	nl.add_theme_color_override("font_color", Color("1E242B") if str(s.get("group", "")) == "yellow" or str(s.get("group", "")) == "light_blue" else Color.WHITE)
	hdr.add_child(nl)

	var rows: Array = [
		["Purchase Price", "M" + str(int(s["price"]))],
		["Mortgage Value", "M" + str(int(s["price"]) / 2)],
	]
	if str(s["type"]) == "street":
		var r: Array = s["rent"]
		rows.append(["Rent", "M" + str(int(r[0]))])
		rows.append(["Rent with colour set", "M" + str(int(r[0]) * 2)])
		rows.append(["Rent with 1 House", "M" + str(int(r[1]))])
		rows.append(["Rent with 2 Houses", "M" + str(int(r[2]))])
		rows.append(["Rent with 3 Houses", "M" + str(int(r[3]))])
		rows.append(["Rent with 4 Houses", "M" + str(int(r[4]))])
		rows.append(["Rent with Hotel", "M" + str(int(r[5]))])
		rows.append(["Houses cost", "M" + str(int(s["house_cost"]))])
	elif str(s["type"]) == "station":
		rows.append(["1 Station owned", "M25"])
		rows.append(["2 Stations owned", "M50"])
		rows.append(["3 Stations owned", "M100"])
		rows.append(["4 Stations owned", "M200"])
	else:
		rows.append(["1 Utility owned", "4x Dice Roll"])
		rows.append(["2 Utilities owned", "10x Dice Roll"])

	for rw in rows:
		var hb = HBoxContainer.new()
		var l1 = Label.new()
		l1.text = str(rw[0])
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.add_theme_font_size_override("font_size", 17)
		l1.add_theme_color_override("font_color", Color("2A323C"))
		hb.add_child(l1)
		var l2 = Label.new()
		l2.text = str(rw[1])
		l2.add_theme_font_size_override("font_size", 18)
		l2.add_theme_color_override("font_color", Color("14181E"))
		hb.add_child(l2)
		vb.add_child(hb)

	return card

func _show_for_sale_modal(tile_idx: int) -> void:
	_clear_ctrl(modal_layer)
	var s: Dictionary = rules.spaces[tile_idx]
	var p: Dictionary = rules.get_player(rules.current_player)
	var price: int = int(s["price"])

	var dim = ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.14, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)

	# Top "For sale" player-color ribbon
	var top_r = Panel.new()
	top_r.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_r.offset_left = -180.0
	top_r.offset_right = 180.0
	top_r.offset_top = 42.0
	top_r.offset_bottom = 98.0
	top_r.add_theme_stylebox_override("panel", _style_box(p["color"], 18, Color.WHITE, 2, 8))
	modal_layer.add_child(top_r)
	var tl = Label.new()
	tl.text = "For sale"
	tl.set_anchors_preset(Control.PRESET_FULL_RECT)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 28)
	tl.add_theme_color_override("font_color", Color.WHITE)
	top_r.add_child(tl)

	var mid = HBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_CENTER)
	mid.offset_left = -340.0
	mid.offset_right = 340.0
	mid.offset_top = -255.0
	mid.offset_bottom = 225.0
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 30)
	modal_layer.add_child(mid)

	mid.add_child(_build_title_deed_card(tile_idx))

	# Right Mr. Monopoly mascot + Price bubble
	var mvb = VBoxContainer.new()
	mvb.alignment = BoxContainer.ALIGNMENT_CENTER
	mvb.add_theme_constant_override("separation", 16)
	var bubble = Panel.new()
	bubble.custom_minimum_size = Vector2(180.0, 66.0)
	bubble.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 20, Color("D0DAE5"), 2, 8))
	var bl = Label.new()
	bl.text = "M" + str(price)
	bl.set_anchors_preset(Control.PRESET_FULL_RECT)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl.add_theme_font_size_override("font_size", 32)
	bl.add_theme_color_override("font_color", Color("1E242B"))
	bubble.add_child(bl)
	mvb.add_child(bubble)

	var mr = TextureRect.new()
	mr.texture = ProceduralArt.get_hud_icon("mr_monopoly")
	mr.custom_minimum_size = Vector2(210.0, 210.0)
	mr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mvb.add_child(mr)
	mid.add_child(mvb)

	# Bottom BUY M180 (red pill) + AUCTION (white pill)
	var btns = HBoxContainer.new()
	btns.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btns.offset_left = -310.0
	btns.offset_right = 310.0
	btns.offset_top = -112.0
	btns.offset_bottom = -34.0
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 26)
	modal_layer.add_child(btns)

	var buy_b: Button = _make_pill_btn("BUY M" + str(price), Color("E51C24"), Color.WHITE, 260.0, 72.0, 28)
	buy_b.disabled = int(p["cash"]) < price
	buy_b.pressed.connect(func():
		_clear_ctrl(modal_layer)
		_complete_purchase(rules.current_player, tile_idx, price)
		_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
	)
	btns.add_child(buy_b)

	if not bool(rules.rules["no_auctions"]):
		var auc_b: Button = _make_pill_btn("AUCTION", Color.WHITE, Color("1E242B"), 260.0, 72.0, 28)
		auc_b.pressed.connect(func():
			_clear_ctrl(modal_layer)
			_start_live_auction(tile_idx)
		)
		btns.add_child(auc_b)
	else:
		var skip_b: Button = _make_pill_btn("PASS", Color.WHITE, Color("1E242B"), 220.0, 72.0, 26)
		skip_b.pressed.connect(func():
			_clear_ctrl(modal_layer)
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		)
		btns.add_child(skip_b)

# ===================== LIVE AUCTION SCREEN (EXACT 47149.mp4 FLOW) =====================

func _start_live_auction(tile_idx: int) -> void:
	_clear_ctrl(modal_layer)
	auction_active = true
	auction_tile = tile_idx
	auction_bid = 10
	auction_leader = -1
	auction_countdown = 4.5

	var bg = ColorRect.new()
	bg.color = Color(0.84, 0.78, 0.90, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(bg)

	var mid = HBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_CENTER)
	mid.offset_left = -520.0
	mid.offset_right = 340.0
	mid.offset_top = -250.0
	mid.offset_bottom = 240.0
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 36)
	modal_layer.add_child(mid)

	# Left: Speech bubble + Mr. Monopoly + countdown
	var lvb = VBoxContainer.new()
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvb.add_theme_constant_override("separation", 14)
	var bub = Panel.new()
	bub.custom_minimum_size = Vector2(240.0, 110.0)
	bub.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 22, Color("D0DAE5"), 2, 10))
	auction_ask_lbl = Label.new()
	auction_ask_lbl.text = "Can I get\nM10"
	auction_ask_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	auction_ask_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auction_ask_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	auction_ask_lbl.add_theme_font_size_override("font_size", 28)
	auction_ask_lbl.add_theme_color_override("font_color", Color("1E242B"))
	bub.add_child(auction_ask_lbl)
	lvb.add_child(bub)

	var mr = TextureRect.new()
	mr.texture = ProceduralArt.get_hud_icon("mr_monopoly")
	mr.custom_minimum_size = Vector2(200.0, 200.0)
	mr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lvb.add_child(mr)

	auction_leader_lbl = Label.new()
	auction_leader_lbl.text = "No bids yet"
	auction_leader_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auction_leader_lbl.add_theme_font_size_override("font_size", 22)
	auction_leader_lbl.add_theme_color_override("font_color", Color("262B32"))
	lvb.add_child(auction_leader_lbl)

	auction_timer_lbl = Label.new()
	auction_timer_lbl.text = ""
	auction_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auction_timer_lbl.add_theme_font_size_override("font_size", 44)
	auction_timer_lbl.add_theme_color_override("font_color", Color("E51C24"))
	lvb.add_child(auction_timer_lbl)
	mid.add_child(lvb)

	# Center: Title Deed card
	mid.add_child(_build_title_deed_card(tile_idx))

	# Bottom: BIG BID + BID red pill buttons
	var btns = HBoxContainer.new()
	btns.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btns.offset_left = -330.0
	btns.offset_right = 270.0
	btns.offset_top = -108.0
	btns.offset_bottom = -32.0
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 24)
	modal_layer.add_child(btns)

	auction_big_btn = _make_pill_btn("BIG BID M100", Color("E51C24"), Color.WHITE, 260.0, 72.0, 24)
	auction_big_btn.pressed.connect(func():
		var next_big: int = ((auction_bid / 100) + 1) * 100
		_place_auction_bid(0, next_big)
	)
	btns.add_child(auction_big_btn)

	auction_bid_btn = _make_pill_btn("BID M10", Color("E51C24"), Color.WHITE, 240.0, 72.0, 26)
	auction_bid_btn.pressed.connect(func():
		var next_b: int = auction_bid if auction_leader == -1 else auction_bid + 10
		_place_auction_bid(0, next_b)
	)
	btns.add_child(auction_bid_btn)

func _place_auction_bid(player_idx: int, amount: int) -> void:
	if not auction_active:
		return
	if int(rules.players[player_idx]["cash"]) < amount:
		return
	auction_bid = amount
	auction_leader = player_idx
	auction_countdown = 3.6
	AudioSFX.play_sfx("click", 12)
	if auction_ask_lbl != null:
		auction_ask_lbl.text = "Can I get\nM" + str(auction_bid + 10)
	if auction_leader_lbl != null:
		auction_leader_lbl.text = "Highest bid: " + str(rules.players[player_idx]["name"]) + " (M" + str(auction_bid) + ")"
	if auction_bid_btn != null:
		auction_bid_btn.text = "BID M" + str(auction_bid + 10)
	if auction_big_btn != null:
		auction_big_btn.text = "BIG BID M" + str(((auction_bid / 100) + 1) * 100)

func _process(delta: float) -> void:
	if preview_turntable != null and is_instance_valid(preview_turntable):
		preview_turntable.rotation.y += delta * 0.85
	if in_game and board_action_mode != "" and board_badge_items.size() > 0:
		for item in board_badge_items:
			var btn: Button = item["btn"]
			var tidx: int = int(item["tile"])
			if is_instance_valid(btn):
				var sp: Vector2 = board3d.project_tile_to_screen(tidx)
				if sp.x < -100.0:
					btn.visible = false
				else:
					btn.visible = true
					btn.position = sp - btn.size * 0.5
	if not auction_active:
		return
	auction_countdown -= delta
	# AI bidding pulse
	if auction_countdown < 2.8 and auction_countdown > 1.2 and randf() < delta * 1.8:
		var next_b: int = auction_bid if auction_leader == -1 else auction_bid + 10
		for p in rules.players:
			var pidx: int = int(p["idx"])
			if bool(p["is_ai"]) and not bool(p["bankrupt"]) and pidx != auction_leader:
				if rules.ai_max_auction_bid(pidx, auction_tile) >= next_b:
					_place_auction_bid(pidx, next_b)
					break
	if auction_timer_lbl != null:
		if auction_countdown <= 3.0 and auction_countdown > 0.0:
			auction_timer_lbl.text = str(int(ceil(auction_countdown)))
		else:
			auction_timer_lbl.text = ""
	if auction_countdown <= 0.0:
		auction_active = false
		AudioSFX.play_sfx("gavel", 35)
		if auction_ask_lbl != null:
			auction_ask_lbl.text = "Sold!"
		var t = get_tree().create_timer(0.85)
		t.timeout.connect(func():
			_clear_ctrl(modal_layer)
			if auction_leader >= 0:
				_complete_purchase(auction_leader, auction_tile, auction_bid)
			_finish_action_step(rules.last_dice[0] == rules.last_dice[1])
		)

# ===================== TAP-TILE INSPECT / BUILD / MORTGAGE / TRADE =====================

func _show_tile_inspect_modal(tile_idx: int) -> void:
	_clear_ctrl(modal_layer)
	var s: Dictionary = rules.spaces[tile_idx]
	var dim = ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.14, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)

	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -330.0
	row.offset_right = 330.0
	row.offset_top = -245.0
	row.offset_bottom = 245.0
	row.add_theme_constant_override("separation", 20)
	modal_layer.add_child(row)

	row.add_child(_build_title_deed_card(tile_idx))

	# Side stats card (Earned & Landed on, matching 47148.mp4!)
	var st_card = Panel.new()
	st_card.custom_minimum_size = Vector2(240.0, 280.0)
	st_card.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 18, Color("D0DAE5"), 2, 10))
	var svb = VBoxContainer.new()
	svb.set_anchors_preset(Control.PRESET_FULL_RECT)
	svb.offset_left = 18.0
	svb.offset_right = -18.0
	svb.offset_top = 24.0
	svb.offset_bottom = -24.0
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 18)
	st_card.add_child(svb)

	var el = Label.new()
	el.text = "Earned\nM" + str(int(s.get("earned", 0)))
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	el.add_theme_font_size_override("font_size", 24)
	el.add_theme_color_override("font_color", Color("1E242B"))
	svb.add_child(el)

	var ll = Label.new()
	ll.text = "Landed on\n" + str(int(s.get("landed_on", 0)))
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.add_theme_font_size_override("font_size", 24)
	ll.add_theme_color_override("font_color", Color("1E242B"))
	svb.add_child(ll)

	var close_b: Button = _make_pill_btn("CLOSE", Color("262B32"), Color.WHITE, 170.0, 52.0, 20)
	close_b.pressed.connect(func(): _clear_ctrl(modal_layer))
	var cc = CenterContainer.new()
	cc.add_child(close_b)
	svb.add_child(cc)
	row.add_child(st_card)

func _show_property_action_modal(mode: String) -> void:
	_clear_ctrl(modal_layer)
	var pidx: int = rules.current_player
	if bool(rules.players[pidx]["is_ai"]):
		_show_toast("Wait for your turn!", Color("343E4A"))
		return
	var titles: Dictionary = {"build": "Buy Houses & Hotels", "sell": "Sell Houses & Hotels", "mortgage": "Mortgage / Unmortgage"}
	var win = _make_clean_modal(str(titles.get(mode, "Properties")), Vector2(760.0, 560.0))

	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 26.0
	sc.offset_right = -26.0
	sc.offset_top = 80.0
	sc.offset_bottom = -88.0
	win.add_child(sc)

	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)

	var found: int = 0
	for s in rules.spaces:
		if int(s["owner"]) != pidx:
			continue
		found += 1
		var idx: int = int(s["idx"])
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var chip = Panel.new()
		chip.custom_minimum_size = Vector2(24.0, 44.0)
		chip.add_theme_stylebox_override("panel", _style_box(WorldMaps.GROUP_COLORS.get(str(s.get("group", "")), Color("444")), 6))
		row.add_child(chip)

		var lbl = Label.new()
		lbl.text = str(s["name"]).replace("\n", " ") + (" [MORTGAGED]" if bool(s["mortgaged"]) else ("  |  Houses: " + str(int(s["houses"]))))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.add_theme_color_override("font_color", Color("1E242B"))
		row.add_child(lbl)

		if mode == "build":
			var b: Button = _make_pill_btn("+M" + str(int(s.get("house_cost", 0))), Color("1EA44B"), Color.WHITE, 140.0, 46.0, 18)
			b.disabled = not rules.can_build_on(pidx, idx)
			b.pressed.connect(func():
				if rules.build_house(pidx, idx):
					board3d.update_tile_buildings(idx, int(s["houses"]), bool(rules.rules["quick_hotels"]))
					AudioSFX.play_sfx("build", 15)
					_refresh_hud()
					_show_property_action_modal("build")
			)
			row.add_child(b)
		elif mode == "sell":
			var b: Button = _make_pill_btn("SELL +M" + str(int(s.get("house_cost", 0)) / 2), Color("E51C24"), Color.WHITE, 160.0, 46.0, 18)
			b.disabled = not rules.can_sell_house_on(pidx, idx)
			b.pressed.connect(func():
				if rules.sell_house(pidx, idx):
					board3d.update_tile_buildings(idx, int(s["houses"]), bool(rules.rules["quick_hotels"]))
					AudioSFX.play_sfx("cash", 12)
					_refresh_hud()
					_show_property_action_modal("sell")
			)
			row.add_child(b)
		else:
			if bool(s["mortgaged"]):
				var cost: int = rules.unmortgage_cost(idx)
				var b: Button = _make_pill_btn("REDEEM M" + str(cost), Color("1EA44B"), Color.WHITE, 180.0, 46.0, 18)
				b.disabled = int(rules.players[pidx]["cash"]) < cost
				b.pressed.connect(func():
					rules.unmortgage_property(pidx, idx)
					AudioSFX.play_sfx("buy", 12)
					_refresh_hud()
					_show_property_action_modal("mortgage")
				)
				row.add_child(b)
			else:
				var val: int = int(s["price"]) / 2
				var b: Button = _make_pill_btn("MORTGAGE +M" + str(val), Color("E51C24"), Color.WHITE, 200.0, 46.0, 18)
				b.disabled = not rules.can_mortgage(pidx, idx)
				b.pressed.connect(func():
					rules.mortgage_property(pidx, idx)
					AudioSFX.play_sfx("cash", 12)
					_refresh_hud()
					_show_property_action_modal("mortgage")
				)
				row.add_child(b)
		vb.add_child(row)

	if found == 0:
		var empty = Label.new()
		empty.text = "You do not own any properties yet."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		empty.add_theme_color_override("font_color", Color("5A6674"))
		vb.add_child(empty)

	var done: Button = _make_pill_btn("DONE", Color("262B32"), Color.WHITE, 220.0, 56.0, 22)
	done.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	done.offset_left = -110.0
	done.offset_right = 110.0
	done.offset_top = -72.0
	done.offset_bottom = -16.0
	done.pressed.connect(func(): _clear_ctrl(modal_layer))
	win.add_child(done)

func _show_trade_modal() -> void:
	_clear_ctrl(modal_layer)
	var pidx: int = rules.current_player
	if bool(rules.players[pidx]["is_ai"]):
		_show_toast("Wait for your turn to trade!", Color("343E4A"))
		return
	var win = _make_clean_modal("Trade Offer", Vector2(760.0, 560.0))
	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 28.0
	vb.offset_right = -28.0
	vb.offset_top = 80.0
	vb.offset_bottom = -88.0
	vb.add_theme_constant_override("separation", 14)
	win.add_child(vb)

	# Choose target player
	var tgt_opt = OptionButton.new()
	tgt_opt.custom_minimum_size = Vector2(300.0, 48.0)
	tgt_opt.add_theme_font_size_override("font_size", 20)
	var opp_ids: Array[int] = []
	for p in rules.players:
		if int(p["idx"]) != pidx and not bool(p["bankrupt"]):
			opp_ids.append(int(p["idx"]))
			tgt_opt.add_item("Trade with: " + str(p["name"]))
	vb.add_child(tgt_opt)

	var cash_lbl = Label.new()
	cash_lbl.text = "Offer Cash: M0"
	cash_lbl.add_theme_font_size_override("font_size", 22)
	cash_lbl.add_theme_color_override("font_color", Color("1E242B"))
	vb.add_child(cash_lbl)

	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = float(maxi(0, int(rules.players[pidx]["cash"])))
	slider.step = 10.0
	slider.value_changed.connect(func(v: float): cash_lbl.text = "Offer Cash: M" + str(int(v)))
	vb.add_child(slider)

	var prop_opt = OptionButton.new()
	prop_opt.custom_minimum_size = Vector2(400.0, 48.0)
	prop_opt.add_theme_font_size_override("font_size", 20)
	var req_tiles: Array[int] = []
	for s in rules.spaces:
		if int(s["owner"]) >= 0 and int(s["owner"]) != pidx and int(s["houses"]) == 0:
			req_tiles.append(int(s["idx"]))
			prop_opt.add_item("Request: " + str(s["name"]).replace("\n", " ") + " (Owner: " + str(rules.players[int(s["owner"])]["name"]) + ")")
	if req_tiles.is_empty():
		prop_opt.add_item("No tradable opponent properties yet")
	vb.add_child(prop_opt)

	var btns = HBoxContainer.new()
	btns.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btns.offset_left = -240.0
	btns.offset_right = 240.0
	btns.offset_top = -76.0
	btns.offset_bottom = -16.0
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 20)
	win.add_child(btns)

	var send_b: Button = _make_pill_btn("MAKE OFFER", Color("E51C24"), Color.WHITE, 220.0, 58.0, 22)
	send_b.disabled = req_tiles.is_empty()
	send_b.pressed.connect(func():
		var tile_id: int = req_tiles[prop_opt.selected]
		var owner_id: int = int(rules.spaces[tile_id]["owner"])
		var offer_c: int = int(slider.value)
		_clear_ctrl(modal_layer)
		if rules.ai_evaluate_trade(owner_id, offer_c, [], 0, [tile_id]):
			rules.players[pidx]["cash"] = int(rules.players[pidx]["cash"]) - offer_c
			rules.players[owner_id]["cash"] = int(rules.players[owner_id]["cash"]) + offer_c
			rules.spaces[tile_id]["owner"] = pidx
			board3d.set_tile_owner_flag(tile_id, pidx)
			AudioSFX.play_sfx("fanfare", 25)
			_refresh_hud()
			_show_center_ribbon("Trade successful!", Color("1EA44B"), 1.4)
		else:
			_show_center_ribbon(str(rules.players[owner_id]["name"]) + " rejected your offer!", Color("343E4A"), 1.3)
	)
	btns.add_child(send_b)

	var cancel_b: Button = _make_pill_btn("CANCEL", Color("262B32"), Color.WHITE, 180.0, 58.0, 22)
	cancel_b.pressed.connect(func(): _clear_ctrl(modal_layer))
	btns.add_child(cancel_b)

# ===================== SETTINGS, RULES, TYCOON STATS, VICTORY & CHAT =====================

func _show_settings_modal(during_game: bool) -> void:
	_clear_ctrl(modal_layer)
	var win = _make_clean_modal("Settings", Vector2(680.0, 480.0), Color("7A95B0"))
	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 44.0
	vb.offset_right = -44.0
	vb.offset_top = 86.0
	vb.offset_bottom = -96.0
	vb.add_theme_constant_override("separation", 18)
	win.add_child(vb)

	var vib = CheckButton.new()
	vib.text = "Vibration / Haptics"
	vib.button_pressed = bool(ProfileStore.data.get("vibration", true))
	vib.add_theme_font_size_override("font_size", 22)
	vib.add_theme_color_override("font_color", Color("1E242B"))
	vib.toggled.connect(func(v: bool):
		ProfileStore.data["vibration"] = v
		ProfileStore.save_profile()
		AudioSFX.apply_settings()
	)
	vb.add_child(vib)

	var ml = Label.new()
	ml.text = "Music Volume"
	ml.add_theme_font_size_override("font_size", 20)
	ml.add_theme_color_override("font_color", Color("1E242B"))
	vb.add_child(ml)
	var ms = HSlider.new()
	ms.min_value = 0.0
	ms.max_value = 1.0
	ms.step = 0.05
	ms.value = float(ProfileStore.data.get("music_vol", 0.65))
	ms.value_changed.connect(func(v: float):
		ProfileStore.data["music_vol"] = v
		ProfileStore.save_profile()
		AudioSFX.apply_settings()
	)
	vb.add_child(ms)

	var sl = Label.new()
	sl.text = "SFX Volume"
	sl.add_theme_font_size_override("font_size", 20)
	sl.add_theme_color_override("font_color", Color("1E242B"))
	vb.add_child(sl)
	var ss = HSlider.new()
	ss.min_value = 0.0
	ss.max_value = 1.0
	ss.step = 0.05
	ss.value = float(ProfileStore.data.get("sfx_vol", 0.85))
	ss.value_changed.connect(func(v: float):
		ProfileStore.data["sfx_vol"] = v
		ProfileStore.save_profile()
		AudioSFX.apply_settings()
	)
	vb.add_child(ss)

	var rules_b: Button = _make_pill_btn("MONOPOLY RULES", Color("EEF2F7"), Color("1E242B"), 280.0, 52.0, 20)
	rules_b.pressed.connect(func(): _show_rules_book_modal(during_game))
	var rc = CenterContainer.new()
	rc.add_child(rules_b)
	vb.add_child(rc)

	var row = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.offset_left = -260.0
	row.offset_right = 260.0
	row.offset_top = -78.0
	row.offset_bottom = -16.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	win.add_child(row)

	if during_game:
		var qb: Button = _make_pill_btn("QUIT GAME", Color("222830"), Color.WHITE, 220.0, 58.0, 22)
		qb.pressed.connect(func():
			NetMultiplayer.close_room()
			_show_home_screen()
		)
		row.add_child(qb)

	var res: Button = _make_pill_btn("RESUME" if during_game else "CLOSE", Color("E51C24"), Color.WHITE, 220.0, 58.0, 22)
	res.pressed.connect(func(): _clear_ctrl(modal_layer))
	row.add_child(res)

func _show_rules_book_modal(during_game: bool) -> void:
	_clear_ctrl(modal_layer)
	var win = _make_clean_modal("Classic MONOPOLY Rules", Vector2(820.0, 620.0), Color("E51C24"))
	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 30.0
	sc.offset_right = -30.0
	sc.offset_top = 80.0
	sc.offset_bottom = -84.0
	win.add_child(sc)

	var lbl = Label.new()
	lbl.custom_minimum_size = Vector2(740.0, 0.0)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color("1E242B"))
	lbl.text = "HOW TO WIN\nMove around the board buying Streets, Stations, and Utilities. Each player starts with M1500. Be the last player standing or claim victory with the greatest wealth!\n\nON YOUR TURN\n- Roll the dice and move forward. Rolling a double lets you roll again, but 3 doubles in a row sends you to Jail.\n- Unowned Street: Buy it or put it up for Auction starting at M10.\n- Owned Street: Pay rent to the owner (double rent when a full colour set is owned).\n\nBUILDINGS & SCARCITY\n- Once you own a full colour set, build Houses evenly (32 Houses and 12 Hotels in the Bank).\n- Upgrade to a Hotel after 4 Houses (or 3 in Quick Hotels mode).\n\nMORTGAGING & TRADES\n- Mortgage unimproved properties for half value; unmortgage for Mortgage Value + 10% interest.\n- Trade properties and cash with other players on your turn."
	sc.add_child(lbl)

	var back: Button = _make_pill_btn("BACK", Color("262B32"), Color.WHITE, 200.0, 54.0, 22)
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.offset_left = -100.0
	back.offset_right = 100.0
	back.offset_top = -70.0
	back.offset_bottom = -16.0
	back.pressed.connect(func(): _show_settings_modal(during_game))
	win.add_child(back)

func _show_tycoon_stats_modal() -> void:
	_clear_ctrl(modal_layer)
	var win = _make_clean_modal("Tycoon Stats", Vector2(820.0, 520.0), Color("E51C24"))
	var grid = GridContainer.new()
	grid.columns = 4
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 28.0
	grid.offset_right = -28.0
	grid.offset_top = 84.0
	grid.offset_bottom = -92.0
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	win.add_child(grid)

	var d: Dictionary = ProfileStore.data
	var items: Array = [
		["GAMES WON", str(int(d.get("games_won", 0)))],
		["MOST MONEY", "M" + str(int(d.get("most_money", 1500)))],
		["MOST USED TOKEN", str(d.get("most_used_token", "Kintsugi Snail"))],
		["MOST USED DICE", str(d.get("most_used_dice", "Bat Marble"))],
		["TOP COLOUR SET", str(d.get("most_collected_set", "Dark Blue"))],
		["GAMES PLAYED", str(int(d.get("games_played", 0)))],
		["HOUSES BUILT", str(int(d.get("houses_built", 0)))],
		["HOTELS BUILT", str(int(d.get("hotels_built", 0)))],
	]
	for it in items:
		var tile = Panel.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _style_box(Color("F1F4F8"), 14, Color("DCE4EC"), 2, 2))
		var l = Label.new()
		l.text = str(it[0]) + "\n\n" + str(it[1])
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color("1E242B"))
		tile.add_child(l)
		grid.add_child(tile)

	var cb: Button = _make_pill_btn("CLOSE", Color("222830"), Color.WHITE, 220.0, 56.0, 22)
	cb.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cb.offset_left = -110.0
	cb.offset_right = 110.0
	cb.offset_top = -74.0
	cb.offset_bottom = -18.0
	cb.pressed.connect(func(): _clear_ctrl(modal_layer))
	win.add_child(cb)

func _show_victory_sequence() -> void:
	in_game = false
	var widx: int = clampi(rules.winner_idx, 0, rules.players.size() - 1)
	var wp: Dictionary = rules.players[widx]
	if not bool(wp["is_ai"]):
		ProfileStore.record_win(rules.get_total_wealth(widx))
	AudioSFX.play_sfx("fanfare", 50)
	_show_center_ribbon(str(wp["name"]) + " is the winner!", wp["color"], 1.8, _show_wealth_leaderboard)

func _show_wealth_leaderboard() -> void:
	_clear_ctrl(modal_layer)
	# Exact 47153.jpg End-of-Game Leaderboard (Rent Received | Rent Paid | Total Wealth)
	var win = _make_clean_modal("Rent Received   |   Rent Paid   |   Total Wealth", Vector2(980.0, 540.0), Color("F4F7FA"))
	var hdr_lbl: Label = win.get_child(0).get_child(0) as Label
	if hdr_lbl != null:
		hdr_lbl.add_theme_color_override("font_color", Color("1E242B"))

	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30.0
	vb.offset_right = -30.0
	vb.offset_top = 84.0
	vb.offset_bottom = -100.0
	vb.add_theme_constant_override("separation", 16)
	win.add_child(vb)

	var sorted: Array = rules.players.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return rules.get_total_wealth(int(a["idx"])) > rules.get_total_wealth(int(b["idx"]))
	)
	for r_i in range(sorted.size()):
		var p: Dictionary = sorted[r_i]
		var pidx: int = int(p["idx"])
		var bar = Panel.new()
		bar.custom_minimum_size = Vector2(0.0, 74.0)
		var bcol: Color = p["color"] if r_i == 0 else Color("525C68")
		bar.add_theme_stylebox_override("panel", _style_box(bcol, 20, Color.WHITE, 2, 6))
		vb.add_child(bar)

		var hb = HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 24.0
		hb.offset_right = -24.0
		bar.add_child(hb)

		var cols: Array[String] = [
			str(p["name"]),
			"M" + str(int(p["rent_received"])),
			"M" + str(int(p["rent_paid"])),
			"M" + str(rules.get_total_wealth(pidx))
		]
		for txt in cols:
			var l = Label.new()
			l.text = txt
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 24)
			l.add_theme_color_override("font_color", Color.WHITE)
			hb.add_child(l)

	var cont: Button = _make_pill_btn("CONTINUE", Color("E51C24"), Color.WHITE, 280.0, 68.0, 26)
	cont.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cont.offset_left = -140.0
	cont.offset_right = 140.0
	cont.offset_top = -84.0
	cont.offset_bottom = -16.0
	cont.pressed.connect(_show_home_screen)
	win.add_child(cont)

func _show_chat_modal() -> void:
	_clear_ctrl(modal_layer)
	var win = _make_clean_modal("Room Chat", Vector2(620.0, 460.0), Color("1E88E5"))
	var log_l = RichTextLabel.new()
	log_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	log_l.offset_left = 24.0
	log_l.offset_right = -24.0
	log_l.offset_top = 78.0
	log_l.offset_bottom = -96.0
	log_l.add_theme_color_override("default_color", Color("1E242B"))
	log_l.text = "\n".join(chat_history)
	win.add_child(log_l)

	var hb = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hb.offset_left = 24.0
	hb.offset_right = -24.0
	hb.offset_top = -78.0
	hb.offset_bottom = -18.0
	hb.add_theme_constant_override("separation", 12)
	win.add_child(hb)

	var inp = LineEdit.new()
	inp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inp.placeholder_text = "Type a message..."
	hb.add_child(inp)

	var sb: Button = _make_pill_btn("SEND", Color("E51C24"), Color.WHITE, 130.0, 54.0, 20)
	sb.pressed.connect(func():
		var t: String = inp.text.strip_edges()
		if t != "":
			NetMultiplayer.send_chat(t)
			chat_history.append("You: " + t)
			_show_chat_modal()
	)
	hb.add_child(sb)

	var cb: Button = _make_pill_btn("X", Color("262B32"), Color.WHITE, 64.0, 54.0, 20)
	cb.pressed.connect(func(): _clear_ctrl(modal_layer))
	hb.add_child(cb)

func _on_net_action(act: Dictionary) -> void:
	var a: String = str(act.get("act", ""))
	if a == "roll":
		var p: Dictionary = rules.get_player(rules.current_player)
		board3d.roll_3d_dice(int(p["dice_idx"]), int(act.get("d1", 1)), int(act.get("d2", 1)), false, str(act.get("sf", "")))
	elif a == "end_turn":
		_advance_next_turn()

# ===================== LIVE 3D TURNTABLE SUBVIEWPORT PREVIEW =====================

func _make_3d_preview_viewport(sz: Vector2, is_token: bool, item_idx: int) -> SubViewportContainer:
	var svc = SubViewportContainer.new()
	svc.custom_minimum_size = sz
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sv = SubViewport.new()
	sv.size = Vector2i(int(sz.x), int(sz.y))
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var p_cam = Camera3D.new()
	p_cam.fov = 34.0
	var cam_pos: Vector3 = Vector3(0.0, 1.35, 3.15) if is_token else Vector3(0.0, 1.2, 3.4)
	p_cam.transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(Vector3(0.0, 0.35, 0.0), Vector3.UP)
	sv.add_child(p_cam)

	var key_l = DirectionalLight3D.new()
	key_l.light_energy = 1.5
	key_l.light_color = Color("FFF8EC")
	key_l.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	sv.add_child(key_l)

	var rim_l = DirectionalLight3D.new()
	rim_l.light_energy = 0.75
	rim_l.light_color = Color("B8DCFF")
	rim_l.rotation_degrees = Vector3(-25.0, -140.0, 0.0)
	sv.add_child(rim_l)

	var p_env = WorldEnvironment.new()
	var env = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("DCE9F8")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	p_env.environment = env
	sv.add_child(p_env)

	var turn = Node3D.new()
	sv.add_child(turn)
	if is_token:
		var t_mesh: Node3D = board3d.create_token_mesh(item_idx)
		t_mesh.scale = Vector3(1.55, 1.55, 1.55)
		turn.add_child(t_mesh)
	else:
		var d1: Node3D = board3d.create_die_mesh(item_idx, 5)
		d1.position = Vector3(-0.68, 0.36, 0.0)
		d1.rotation_degrees = Vector3(18.0, -24.0, 12.0)
		d1.scale = Vector3(1.22, 1.22, 1.22)
		turn.add_child(d1)
		var d2: Node3D = board3d.create_die_mesh(item_idx, 6)
		d2.position = Vector3(0.68, 0.36, 0.0)
		d2.rotation_degrees = Vector3(-16.0, 26.0, -10.0)
		d2.scale = Vector3(1.22, 1.22, 1.22)
		turn.add_child(d2)

	preview_turntable = turn
	return svc

# ===================== ON-BOARD FLOATING 3D TAP BADGES =====================

func _clear_board_action_mode() -> void:
	board_action_mode = ""
	board_badge_items.clear()
	if board_badges_layer != null and is_instance_valid(board_badges_layer):
		_clear_ctrl(board_badges_layer)
	if action_mode_pill != null and is_instance_valid(action_mode_pill):
		action_mode_pill.queue_free()
		action_mode_pill = null

func _toggle_board_action_mode(mode: String) -> void:
	if not in_game:
		return
	if board_action_mode == mode:
		_clear_board_action_mode()
		return
	_clear_board_action_mode()
	board_action_mode = mode
	board3d.set_camera_mode("overview")
	_rebuild_board_action_badges()

func _rebuild_board_action_badges() -> void:
	board_badge_items.clear()
	if board_badges_layer == null or not is_instance_valid(board_badges_layer):
		return
	_clear_ctrl(board_badges_layer)
	if action_mode_pill != null and is_instance_valid(action_mode_pill):
		action_mode_pill.queue_free()
		action_mode_pill = null

	var pidx: int = rules.current_player
	var title_map: Dictionary = {
		"build": "Buy House",
		"sell": "Sell House",
		"mortgage": "Mortgage / Unmortgage"
	}

	# Top-left floating white action status pill with List View & Close
	action_mode_pill = Panel.new()
	action_mode_pill.position = Vector2(124.0, 78.0)
	action_mode_pill.custom_minimum_size = Vector2(410.0, 56.0)
	action_mode_pill.add_theme_stylebox_override("panel", _style_box(Color.WHITE, 28, Color("E51C24"), 3, 10))
	hud_container.add_child(action_mode_pill)

	var hb = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 18.0
	hb.offset_right = -12.0
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	action_mode_pill.add_child(hb)

	var mlbl = Label.new()
	mlbl.text = str(title_map.get(board_action_mode, "Manage")) + "  <"
	mlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mlbl.add_theme_font_size_override("font_size", 20)
	mlbl.add_theme_color_override("font_color", Color("1E242B"))
	hb.add_child(mlbl)

	var list_btn: Button = _make_pill_btn("LIST", Color("1F8AE8"), Color.WHITE, 82.0, 38.0, 16)
	var cur_m: String = board_action_mode
	list_btn.pressed.connect(func():
		_clear_board_action_mode()
		_show_property_action_modal(cur_m)
	)
	hb.add_child(list_btn)

	var x_btn: Button = _make_pill_btn("X", Color("E51C24"), Color.WHITE, 42.0, 38.0, 18)
	x_btn.pressed.connect(_clear_board_action_mode)
	hb.add_child(x_btn)

	var eligible_count: int = 0
	for i in range(40):
		var s: Dictionary = rules.spaces[i]
		if int(s["owner"]) != pidx:
			continue
		var badge_txt: String = ""
		var badge_col: Color = Color("22A853")
		var can_act: bool = false
		if board_action_mode == "build" and rules.can_build_on(pidx, i):
			badge_txt = "+M" + str(int(s["house_cost"]))
			badge_col = Color("1FA64B")
			can_act = true
		elif board_action_mode == "sell" and rules.can_sell_house_on(pidx, i):
			badge_txt = "-M" + str(int(int(s["house_cost"]) / 2))
			badge_col = Color("E57C1C")
			can_act = true
		elif board_action_mode == "mortgage":
			if bool(s["mortgaged"]):
				var unm: int = rules.unmortgage_cost(i)
				if int(rules.players[pidx]["money"]) >= unm:
					badge_txt = "UNM M" + str(unm)
					badge_col = Color("1F8AE8")
					can_act = true
			elif rules.can_mortgage(pidx, i):
				badge_txt = "MORT +M" + str(int(int(s["price"]) / 2))
				badge_col = Color("E51C24")
				can_act = true

		if not can_act:
			continue
		eligible_count += 1
		var b = Button.new()
		b.text = badge_txt
		b.custom_minimum_size = Vector2(106.0, 40.0)
		b.size = Vector2(106.0, 40.0)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_stylebox_override("normal", _style_box(badge_col, 16, Color.WHITE, 2, 8))
		b.add_theme_stylebox_override("hover", _style_box(badge_col.lightened(0.12), 16, Color.WHITE, 3, 10))
		b.add_theme_stylebox_override("pressed", _style_box(badge_col.darkened(0.15), 16, Color.WHITE, 2, 4))
		var tile_capture: int = i
		var mode_capture: String = board_action_mode
		b.pressed.connect(func():
			if mode_capture == "build":
				if rules.build_house(pidx, tile_capture):
					AudioSFX.play_sfx("build", 20)
					board3d.update_tile_buildings(tile_capture, int(rules.spaces[tile_capture]["houses"]), bool(rules.rules.get("quick_hotels", false)))
			elif mode_capture == "sell":
				if rules.sell_house(pidx, tile_capture):
					AudioSFX.play_sfx("cash", 15)
					board3d.update_tile_buildings(tile_capture, int(rules.spaces[tile_capture]["houses"]), bool(rules.rules.get("quick_hotels", false)))
			elif mode_capture == "mortgage":
				if bool(rules.spaces[tile_capture]["mortgaged"]):
					if rules.unmortgage_property(pidx, tile_capture) > 0:
						AudioSFX.play_sfx("cash", 15)
				else:
					if rules.mortgage_property(pidx, tile_capture) > 0:
						AudioSFX.play_sfx("cash", 15)
			_refresh_hud()
			_rebuild_board_action_badges()
		)
		board_badges_layer.add_child(b)
		board_badge_items.append({"tile": i, "btn": b})

	if eligible_count == 0:
		_show_toast("No eligible properties for " + str(title_map.get(board_action_mode, "this action")), Color("4A5564"))
