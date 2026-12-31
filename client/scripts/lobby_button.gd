extends Button

@onready var network_manager: HTTPRequest = $/root/World/NetworkManager
@onready var ui: CanvasLayer = $/root/World/ui

func _pressed() -> void:
	global.lobby_code = text
	ui._on_join_button_pressed()
	
