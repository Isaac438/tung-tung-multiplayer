extends CanvasLayer

@onready var player := $/root/World/Player
@onready var url_input := $/root/World/ui/CenterContainer/VBoxContainer/URLInput
@onready var network_manager := $/root/World/NetworkManager

var url_text := ""

func _ready() -> void:
	player.set_process(false)
	
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("quickjoin"):
		_on_join_button_pressed("127.0.0.1:5000")

func _on_url_text_changed(new_text: String):
	url_text = new_text

func _on_join_button_pressed(url=url_text) -> void:
	global.url = url
	player.set_process(true)
	network_manager.start()
	visible = false
