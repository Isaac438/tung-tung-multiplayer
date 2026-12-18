extends CanvasLayer

@onready var player := $/root/World/Player
@onready var url_input := $/root/World/ui/CenterContainer/VBoxContainer/URLInput
@onready var network_manager := $/root/World/NetworkManager

var url_text := ""

func _ready() -> void:
	player.set_process(false)
	

func _on_url_text_changed(new_text: String):
	url_text = new_text

func _on_join_button_pressed() -> void:
	global.url = url_text
	player.set_process(true)
	network_manager.start()
	visible = false
