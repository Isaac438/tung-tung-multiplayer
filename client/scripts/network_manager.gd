extends HTTPRequest

func _ready() -> void:
	request_completed.connect(join_completed)

	var payload = {
		"username": global.username
	}
	
	request(global.url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, json.stringify(payload))


func join_completed(result, response_code, headers, body) -> void:
	pass
