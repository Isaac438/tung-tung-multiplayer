extends CanvasLayer

@onready var player := $/root/World/Player
@onready var url_input := $/root/World/ui/title/CenterContainer/VBoxContainer/URLInput
@onready var network_manager := $/root/World/NetworkManager
@onready var title_screen: Node = $/root/World/ui/title
@onready var lobby_screen: Control = $/root/World/ui/lobby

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
	title_screen.visible = false
	lobby_screen.visible = false
	
func back_to_title() -> void:
	player.set_process(false)
	player.global_position = Vector2(0.0,0.0)
	title_screen.visible = true
	
func lose() -> void:
	player.set_process(false)
	player.global_position = Vector2(0.0,0.0)
	lobby_screen.visible = true
