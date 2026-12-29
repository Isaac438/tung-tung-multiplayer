extends Button

@onready var network_manager: HTTPRequest = $/root/World/NetworkManager

func _pressed() -> void:
	network_manager.leave_current_game()
