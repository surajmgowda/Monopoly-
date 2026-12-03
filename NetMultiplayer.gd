extends Node

signal connected_to_relay()
signal disconnected_from_relay()
signal room_created(room_code: String)
signal room_joined(room_code: String, players: Array)
signal room_updated(players: Array)
signal game_started(payload: Dictionary)
signal action_received(action: Dictionary)
signal chat_received(sender: String, text: String)
signal relay_error(msg: String)

var ws: WebSocketPeer = WebSocketPeer.new()
var is_connected: bool = false
var is_connecting: bool = false
var is_host: bool = false
var room_code: String = ""
var local_name: String = "FlushLion584"
var pending_action: Dictionary = {}
var room_players: Array = []

func _process(_delta: float) -> void:
	if not is_connecting and not is_connected:
		return
	ws.poll()
	var st: int = ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not is_connected:
			is_connected = true
			is_connecting = false
			connected_to_relay.emit()
			if not pending_action.is_empty():
				send_packet(pending_action)
				pending_action = {}
		while ws.get_available_packet_count() > 0:
			var raw: String = ws.get_packet().get_string_from_utf8()
			var parsed = JSON.parse_string(raw)
			if typeof(parsed) == TYPE_DICTIONARY:
				_handle_packet(parsed)
	elif st == WebSocketPeer.STATE_CLOSED:
		if is_connected or is_connecting:
			is_connected = false
			is_connecting = false
			disconnected_from_relay.emit()

func connect_and_create(player_name: String, token_idx: int, dice_idx: int) -> void:
	local_name = player_name
	is_host = true
	pending_action = {
		"type": "create_room",
		"name": player_name,
		"token": token_idx,
		"dice": dice_idx
	}
	_open_socket()

func connect_and_join(code: String, player_name: String, token_idx: int, dice_idx: int) -> void:
	local_name = player_name
	is_host = false
	room_code = code.strip_edges()
	pending_action = {
		"type": "join_room",
		"room": room_code,
		"name": player_name,
		"token": token_idx,
		"dice": dice_idx
	}
	_open_socket()

func _open_socket() -> void:
	close_room()
	var url: String = str(ProfileStore.data.get("relay_url", "wss://monopoly-world-relay.onrender.com"))
	ws = WebSocketPeer.new()
	var err: int = ws.connect_to_url(url)
	if err != OK:
		relay_error.emit("Could not connect to relay server.")
		return
	is_connecting = true

func close_room() -> void:
	if ws != null:
		ws.close()
	is_connected = false
	is_connecting = false
	room_code = ""
	room_players.clear()

func send_packet(dict: Dictionary) -> void:
	if is_connected:
		ws.send_text(JSON.stringify(dict))

func send_game_action(act: Dictionary) -> void:
	if is_connected and room_code != "":
		send_packet({"type": "game_action", "room": room_code, "payload": act})

func send_start_game(payload: Dictionary) -> void:
	if is_connected and room_code != "":
		send_packet({"type": "start_game", "room": room_code, "payload": payload})

func send_chat(text: String) -> void:
	if is_connected and room_code != "":
		send_packet({"type": "chat", "room": room_code, "sender": local_name, "text": text})

func _handle_packet(pkt: Dictionary) -> void:
	var t: String = str(pkt.get("type", ""))
	match t:
		"room_created":
			room_code = str(pkt.get("room", ""))
			room_players = pkt.get("players", [])
			room_created.emit(room_code)
			room_updated.emit(room_players)
		"room_joined":
			room_code = str(pkt.get("room", ""))
			room_players = pkt.get("players", [])
			room_joined.emit(room_code, room_players)
		"room_updated":
			room_players = pkt.get("players", [])
			room_updated.emit(room_players)
		"start_game":
			game_started.emit(pkt.get("payload", {}))
		"game_action":
			action_received.emit(pkt.get("payload", {}))
		"chat":
			chat_received.emit(str(pkt.get("sender", "Player")), str(pkt.get("text", "")))
		"error":
			relay_error.emit(str(pkt.get("message", "Relay error")))
