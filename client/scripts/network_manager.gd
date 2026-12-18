extends HTTPRequest

@export var player: PackedScene
@export var other_player: PackedScene
@export var slender: PackedScene
@onready var other_players: Node2D = $/root/World/other_players

const SMOOTHING := 1

var socket := WebSocketPeer.new()

func _ready() -> void:
	set_process(false)

func start() -> void:
	request_completed.connect(join_completed)
	
	var payload = {
		"username": global.my_info["username"]
	}
	
	print("attempting to join: ", global.url)
	request(global.url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))

func join_completed(result, response_code, _headers, body: PackedByteArray) -> void:
	if result != Result.RESULT_SUCCESS:
		print("post request to join failed")
		return
	if response_code != 200:
		print("unusual response code received: ", response_code)
	
	var received = JSON.parse_string(body.get_string_from_utf8())
	global.my_info["id"] = received["your_id"]
	print("received player id")
	var error := socket.connect_to_url("ws://"+global.url)
	if error != OK:
		print("bro something was bad")
		set_process(false)
		return
	set_process(true)
	
func _process(delta: float) -> void:
	socket.poll()
	var state = socket.get_ready_state()
	
	if state == socket.STATE_OPEN:
		#receiveing
		while socket.get_available_packet_count() > 0:
			var packet := socket.get_packet()
			var received_dict = JSON.parse_string(packet.get_string_from_utf8())
			
			for received_player in received_dict:
				if received_player["id"] != global.my_info["id"]:
					var local_player = get_node_or_null(str(received_player["id"]))
					if local_player:
						#player already exists locally
						local_player.global_position = Vector3(
							move_toward(local_player.global_position.x, received_player["x"], delta*SMOOTHING),
							move_toward(local_player.global_position.x, received_player["y"], delta*SMOOTHING),
							move_toward(local_player.global_position.x, received_player["z"], delta*SMOOTHING),
						)
					else:
						#create new player
						var new_player = other_player.instantiate()
						other_players.add_child(new_player)
						new_player.global_position = Vector3(
							received_player["position"]["x"],
							received_player["position"]["y"],
							received_player["position"]["z"]
						)
			
		#sending
		socket.send_text(JSON.stringify({
			"position": {
				"x": 0.0,
				"y": 0.0
			},
			"username": global.my_info["username"],
			"id": global.my_info["id"]
		}))
			
	elif state == WebSocketPeer.STATE_CLOSED:
		var code := socket.get_close_code()
		var reason := socket.get_close_reason()
		print("WebSocket closed with code: %d, reason: %s" % [code, reason])
		set_process(false)
	
func _exit_tree() -> void:
	socket.close()
