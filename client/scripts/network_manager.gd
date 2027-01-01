extends HTTPRequest

@onready var player := $/root/World/Player
@export var other_player: PackedScene
@onready var other_players: Node2D = $/root/World/other_players
@onready var tungtung: CharacterBody2D = $/root/World/Tung
@onready var ui: CanvasLayer = $/root/World/ui

const MOVEMENT_SMOOTHING := 15
const FLASHLIGHT_SMOOTHING := 15
const PLAYER_HOMESCREEN_STATE = 0
const PLAYER_LOBBY_STATE = 1
const PLAYER_INGAME_STATE = 2
const PLAYER_SPECTATE_STATE = 3
const LOBBY_REGISTRY_URL = "http://127.0.0.1:5002/lobbies" #change when website is set up

signal lobby_code_received

var local_player_registry = {
	"0": {
		"position": {
			"x": 0.0,
			"y": 0.0
		},
		"id": "0",
		"username": "tungtung",
		"state": PLAYER_INGAME_STATE,
		"requests start": false,
		"flashlight": {
			"on": false,
			"rotation": 0.0
		}
	}
}
var socket := WebSocketPeer.new()

func _ready() -> void:
	set_process(false)

func start() -> void:
	request_completed.connect(join_completed)
	
	var payload = {
		"username": global.my_info["username"]
	}
	
	var join_url = global.url + "/join"
	print("attempting to join: ", join_url)
	var error := request(join_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	await request_completed
	request_completed.disconnect(join_completed)
	if error != null:
		ui.back_to_title()
		print("error is ", error)

func join_completed(result, response_code, _headers, body: PackedByteArray) -> void:
	if result != Result.RESULT_SUCCESS:
		print("post request to join failed")
		return
	if response_code != 200:
		print("unusual response code received: ", response_code)
	
	var received = JSON.parse_string(body.get_string_from_utf8())
	print(received)
	if received == null:
		set_process(false)
		print("unable to join server")
		ui.back_to_title()
		return
		
	global.my_info["id"] = str(received["your_id"])
	player.collision_layer = int(global.my_info["id"])
	player.global_position = Vector2(received["your_pos"]["x"], received["your_pos"]["y"])
	local_player_registry[global.my_info["id"]] = {
		"position": {
			"x": 0.0,
			"y": 0.0
		},
		"username": global.my_info["username"],
		"id": global.my_info["id"],
		"state": received["your_state"],
		"requests start": false,
		"flashlight": {
			"on": false,
			"rotation": 0.0
		}
	}
	print("received player id")
	var ws_url: String
	if global.url.left(7) == "http://":
		ws_url = "ws://" + global.url.lstrip("http://") + "/ws"
	else:
		ws_url = "ws://" + global.url + "/ws"
	var error := socket.connect_to_url(ws_url)
	if error != OK:
		print("bro something was bad")
		set_process(false)
		return
	print("connected to websocket")
	set_process(true)
	
var t := 0.0
func _process(delta: float) -> void:
	#region smoothing
	for local_player_id in local_player_registry:
		var local_player: Node
		if local_player_id == "0":
			local_player = tungtung
		else:
			local_player = other_players.get_node_or_null(str(local_player_id))
		if !local_player:
			continue
		
		if local_player_registry[local_player_id]["state"] == PLAYER_LOBBY_STATE or local_player_registry[local_player_id]["state"] == PLAYER_SPECTATE_STATE:
			local_player.visible = false
		var from: Vector2 = local_player.global_position
		var to: Dictionary = local_player_registry[local_player_id]["position"]
		local_player.global_position = Vector2(
			move_toward(from.x, to["x"], delta*MOVEMENT_SMOOTHING*abs(to["x"]-from.x)),
			move_toward(from.y, to["y"], delta*MOVEMENT_SMOOTHING*abs(to["y"]-from.y)),
		)
		
		#smooth flashlights
		var flashlight := local_player.get_node_or_null("Flashlight")
		if !flashlight:
			continue
			
		flashlight.enabled = local_player_registry[local_player_id]["flashlight"]["on"]
		var beginning: float = flashlight.global_rotation
		var end: float = local_player_registry[local_player_id]["flashlight"]["rotation"]
		flashlight.global_rotation = move_toward(beginning, end, delta*FLASHLIGHT_SMOOTHING*abs(end-beginning))

	#endregion
	
	t += delta
	if t > 0.05:
		socket.poll()
		var state = socket.get_ready_state()
		
		if state == socket.STATE_OPEN:
			#receiveing
			while socket.get_available_packet_count() > 0:
				var packet := socket.get_packet()
				var received_dict = JSON.parse_string(packet.get_string_from_utf8())
				for received_id in received_dict:
					var received_player: Dictionary = received_dict[received_id]
					if received_id == global.my_info["id"]:
						local_player_registry[received_id]["state"] = received_player["state"]
					else:
						var local_player: CharacterBody2D
						if received_id == "0":
							local_player = tungtung
						else:
							local_player = other_players.get_node_or_null(str(received_id))
						if local_player:
							#player already exists locally
							local_player_registry[received_id]["position"] = {
								"x": received_player["position"]["x"],
								"y": received_player["position"]["y"]
							}
							local_player_registry[received_id]["flashlight"] = received_player["flashlight"]
							local_player_registry[received_id]["state"] = received_player["state"]
						else:
							#create new player
							print("creating new player: ", received_player["id"])
							var new_player = other_player.instantiate()
							other_players.add_child(new_player)
							new_player.name = str(received_player["id"])
							new_player.collision_layer = int(player.name)
							new_player.global_position = Vector2(
								received_player["position"]["x"],
								received_player["position"]["y"]
							)
							local_player_registry[new_player.name] = {
								"position": {
									"x": received_player["position"]["x"],
									"y": received_player["position"]["y"]
								},
								"username": received_player["username"],
								"id": received_player["id"],
								"state": received_player["state"],
								"requests start": false,
								"flashlight": {
									"on": true,
									"rotation": 0.0
								}
							}
												
				
				if len(local_player_registry) > len(received_dict):
					#find player that should leave
					for local_player in local_player_registry.values():
						if local_player["id"] in received_dict:
							continue
						else:
							#DESTROY THE JUICER
							delete_player(local_player["id"])
				
			#sending
			var requesting_start = local_player_registry[global.my_info["id"]]["requests start"]

			socket.send_text(JSON.stringify({
				"position": {
					"x": player.global_position.x,
					"y": player.global_position.y
				},
				"username": global.my_info["username"],
				"id": global.my_info["id"],
				"state": local_player_registry[global.my_info["id"]]["state"],
				"requests start": requesting_start,
				"flashlight": global.my_info["flashlight"]
			}))

			if requesting_start:
				local_player_registry[global.my_info["id"]]["requests start"] = false
			
		elif state == WebSocketPeer.STATE_CLOSED:
			var code := socket.get_close_code()
			var reason := socket.get_close_reason()
			print("WebSocket closed with code: %d, reason: %s" % [code, reason])
			set_process(false)
			ui.back_to_title()
			
			
		#region update lobby screen and player states
		for local_player in local_player_registry.values():
			if local_player["id"] == "0":
				continue
				
			if local_player["id"] != global.my_info["id"]:
				var other_player_node: CharacterBody2D = other_players.get_node_or_null(local_player["id"])
				if other_player_node:
					other_player_node.set_meta("state", local_player["state"])
				else:
					local_player_registry.erase(local_player["id"])
					#other_player_node.queue_free()
		
			if local_player_registry[global.my_info["id"]]["state"] == PLAYER_SPECTATE_STATE:
				for other_player_node in other_players.get_children():
					if other_player_node.get_meta("state") == PLAYER_INGAME_STATE:
						ui.set_spectating(other_player_node.name)
						break
		
			if int(local_player["id"]) > 8:
				continue
			
			var icon: ColorRect = ui.get_node("ColorRect"+local_player["id"])
			icon.get_node("username").text = local_player["id"]+": "+local_player["username"]
			icon.get_node("CenterContainer/TextureRect").visible = true
		#endregion

		var player_state = local_player_registry[global.my_info["id"]]["state"]
		if player_state != global.ui_state:
			if player_state == PLAYER_INGAME_STATE:
				print("starting game")
				ui.enter_game()
			elif player_state == PLAYER_LOBBY_STATE:
				ui.lose()
				print("activating lose sequence")
			elif player_state == PLAYER_HOMESCREEN_STATE:
				print("going to home screen")
				ui.back_to_title()
			elif player_state == PLAYER_SPECTATE_STATE:
				ui.start_spectate()
				print("starting spectate")
			else:
				ui.back_to_title()
				print("unrecognized player state received")
		t = 0.0
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		print("intercepting close request")
		leave_current_game()
		socket.close()
		
func _exit_tree() -> void:
	leave_current_game()
	socket.close()

func leave_current_game() -> void:
	socket.close()
	set_process(false)
	var payload := JSON.stringify({"id": global.my_info["id"]})
	request(global.url+"/leave", ["Content-Type: application/json"], HTTPClient.METHOD_POST, payload)
	ui.back_to_title()

func get_url_from_lobby_code(lobby_code=global.lobby_code) -> void:
	var payload = JSON.stringify({"lobby_code": lobby_code})
	print("finding lobby: ", lobby_code)

	if request_completed.is_connected(_on_lobby_code_request_completed):
		request_completed.disconnect(_on_lobby_code_request_completed)

	request_completed.connect(_on_lobby_code_request_completed)

	var error = request(
		global.lobby_registry_url + "/lobby",
		["Content-Type: application/json"],
		HTTPClient.METHOD_POST,
		payload
	)

	if error != OK:
		print("Lobby request failed: ", error)

func _on_lobby_code_request_completed(result, _response_code, _headers, body: PackedByteArray) -> void:
	if request_completed.is_connected(_on_lobby_code_request_completed):
		request_completed.disconnect(_on_lobby_code_request_completed)

	if result != HTTPRequest.RESULT_SUCCESS:
		print("requesting global server failed")
		return

	var received = JSON.parse_string(body.get_string_from_utf8())

	if not received is Dictionary or not received.has("lobby_url"):
		print("Invalid lobby response: ", received)
		return

	print(received["lobby_url"])
	global.url = received["lobby_url"]

	lobby_code_received.emit()

func _on_start_game_button_pressed() -> void:
	print("requesting start")
	local_player_registry[global.my_info["id"]]["requests start"] = true

func query_available_lobbies():
	var error := request(LOBBY_REGISTRY_URL, ["Content-Type: application/json"], HTTPClient.METHOD_GET)
		
	var data = await request_completed
	
	if data[0] != HTTPRequest.RESULT_SUCCESS:
		print("unable to reach global lobby server")
		return data[0]
	var response = JSON.parse_string(data[3].get_string_from_utf8())
	return response
	
func delete_player(id: String) -> void:
	print("deleting player: ", id)
	local_player_registry.erase(id)
	var rendered_player: CharacterBody2D = other_players.get_node_or_null(id)
	if rendered_player:
		rendered_player.queue_free()
		
	var player_lobby_icon: ColorRect = ui.get_node_or_null("ColorRect"+id)
	if player_lobby_icon:
		player_lobby_icon.get_node("CenterContainer/TextureRect").visible = false
		player_lobby_icon.get_node("username").text = "player"
		
	
	
