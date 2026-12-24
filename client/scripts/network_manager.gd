extends HTTPRequest

@onready var player := $/root/World/Player
@export var other_player: PackedScene
@onready var other_players: Node2D = $/root/World/other_players
@onready var tungtung: CharacterBody2D = $/root/World/Tung
@onready var ui: CanvasLayer = $/root/World/ui

const SMOOTHING := 35

var local_player_registry = {
	"0": {
		"position": {
			"x": 0.0,
			"y": 0.0
		},
		"id": "0",
		"username": "tungtung"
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
	
	var join_url = "http://" + global.url + "/join"
	print("attempting to join: ", join_url)
	request(join_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))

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
	local_player_registry[player.name] = {
		"position": {
			"x": 0.0,
			"y": 0.0
		},
		"username": global.my_info["username"],
		"id": global.my_info["id"],
		"state": received["your_state"]
	}
	print("received player id")
	var error := socket.connect_to_url("ws://"+global.url+"/ws")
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
		var from: Vector2 = local_player.global_position
		var to: Dictionary = local_player_registry[local_player_id]["position"]
		local_player.global_position = Vector2(
			move_toward(from.x, to["x"], delta*SMOOTHING*abs(to["x"]-from.x)),
			move_toward(from.y, to["y"], delta*SMOOTHING*abs(to["y"]-from.y)),
		)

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
					if received_id != global.my_info["id"]:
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
								"id": received_player["id"]
							}
					elif received_player["state"] != local_player_registry[global.my_info["id"]]:
						#if a different state is received
						var new_state = received_player["state"]
						print(new_state)
						
				
			#sending
			socket.send_text(JSON.stringify({
				"position": {
					"x": player.global_position.x,
					"y": player.global_position.y
				},
				"username": global.my_info["username"],
				"id": global.my_info["id"]
			}))
			
		elif state == WebSocketPeer.STATE_CLOSED:
			var code := socket.get_close_code()
			var reason := socket.get_close_reason()
			print("WebSocket closed with code: %d, reason: %s" % [code, reason])
			set_process(false)
			ui.back_to_title()
			
		t = 0.0
	
func _exit_tree() -> void:
	socket.close()
