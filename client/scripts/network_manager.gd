extends HTTPRequest

@onready var player := $/root/World/Player
@export var other_player: PackedScene
@export var tung: PackedScene
@onready var other_players: Node2D = $/root/World/other_players

const SMOOTHING := 80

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
	global.my_info["id"] = str(received["your_id"])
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
					if received_id != "0" and received_player["id"] != global.my_info["id"]:
						var local_player = other_players.get_node_or_null(str(received_player["id"]))
						if local_player:
							#player already exists locally
							local_player.global_position = Vector2(
								move_toward(local_player.global_position.x, received_player["position"]["x"], delta*SMOOTHING*abs(received_player["position"]["x"]-local_player.global_position.x)),
								move_toward(local_player.global_position.y, received_player["position"]["y"], delta*SMOOTHING*abs(received_player["position"]["y"]-local_player.global_position.y)),
							)
						else:
							#create new player
							print("creating new player: ", received_player["id"])
							var new_player = other_player.instantiate()
							other_players.add_child(new_player)
							new_player.name = str(received_player["id"])
							new_player.global_position = Vector2(
								received_player["position"]["x"],
								received_player["position"]["y"]
							)
				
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
			
		t = 0.0
	
func _exit_tree() -> void:
	socket.close()
