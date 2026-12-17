extends HTTPRequest

func _ready() -> void:
	request_completed.connect(join_completed)

	var payload = {
		"username": global.username
	}
	
	request(global.url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))


func join_completed(result, response_code, headers, body: PackedByteArray) -> void:
	var received = JSON.parse_string(body.get_string_from_utf8())
	global.my_info["id"] = received["your_id"]
	
