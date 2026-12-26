extends CanvasLayer

@onready var player := $/root/World/Player
@onready var url_input := $/root/World/ui/CenterContainer/VBoxContainer/URLInput
@onready var network_manager := $/root/World/NetworkManager
@onready var other_players: Node2D = $/root/World/other_players
@onready var spectating_label := $SpectatingLabel
var spectating := "-1"

var url_text := ""

func _ready() -> void:
	player.set_physics_process(false)
	for child in get_children():
		if child.is_in_group("lobby") or child.is_in_group("spectator"):
			child.visible = false
	
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("quickjoin"):
		_on_join_button_pressed("127.0.0.1:5000")

func _on_url_text_changed(new_text: String):
	url_text = new_text

func _on_join_button_pressed(url=url_text) -> void:
	global.url = url
	player.get_node("Camera2D").enabled = true
	player.set_physics_process(true)
	network_manager.start()
	player.visible = true
	global.ui_state = global.UI_INGAME_STATE
	for child in get_children():
		if child.is_in_group("title") or child.is_in_group("lobby") or child.is_in_group("spectator"):
			child.visible = false
	
func back_to_title() -> void:
	player.get_node("Camera2D").enabled = true
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	global.ui_state = global.UI_HOMESCREEN_STATE
	for child in get_children():
		if child.is_in_group("title"):
			child.visible = true
		elif child.is_in_group("lobby") or child.is_in_group("spectator"):
			child.visible = false
	
func lose() -> void:
	player.get_node("Camera2D").enabled = true
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	global.ui_state = global.UI_LOBBY_STATE
	for child in get_children():
		if child.is_in_group("lobby"):
			child.visible = true
		elif child.is_in_group("title") or child.is_in_group("spectator"):
			child.visible = false
			
func start_spectate() -> void:
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	player.visible = false
	global.ui_state = global.UI_SPECTATE_STATE
	for child in get_children():
		if child.is_in_group("title") or child.is_in_group("lobby"):
			child.visible = false
		elif child.is_in_group("spectator"):
			child.visible = true
			
	
	player.get_node("Camera2D").enabled = false
	for other_player in other_players.get_children():
		other_player.get_node("Camera2D").enabled = true
		spectating_label.text = "Spectating: " + other_player.name
		spectating = other_player.name
		break
		
func enter_game() -> void:
	player.set_physics_process(true)
	player.get_node("Camera2D").enabled = true
	player.visible = true
	player.global_position = Vector2(randf_range(-100, 100), randf_range(-100, 100))
	global.ui_state = global.UI_INGAME_STATE
	for other_player in other_players.get_children():
		other_player.get_node("Camera2D").enabled = false
		
	for child in self.get_children():
		child.visible = false


func _on_username_input_text_changed(new_text: String) -> void:
	global.my_info["username"] = new_text
