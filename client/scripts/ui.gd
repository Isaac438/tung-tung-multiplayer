extends CanvasLayer

@onready var player := $/root/World/Player
@onready var lobby_code_input := $/root/World/ui/VBoxContainer/LobbyCodeInput
@onready var network_manager := $/root/World/NetworkManager
@onready var other_players: Node2D = $/root/World/other_players
@onready var spectating_label := $SpectatingLabel
@onready var pause_menu := $/root/World/ui/PauseMenu
@onready var lobby_finder_screen := $/root/World/ui/LobbyFinder
@export var lobby_button: PackedScene
var spectating := "-1"

var lobby_code := ""
var url_text := ""

func _ready() -> void:
	player.set_physics_process(false)
	for child in get_children():
		if !child.is_in_group("title"):
			child.visible = false
	
func _input(event: InputEvent) -> void:
	#if event.is_action_pressed("quickjoin"):
	#	_on_join_button_pressed("127.0.0.1:5001")
	if event.is_action_pressed("pause"):
		pause_menu.visible = !pause_menu.visible

func _on_lobby_code_changed(new_text: String):
	global.lobby_code = new_text

func show_find_lobby_screen() -> void:
	for child in get_children():
		child.visible = false
			
	lobby_finder_screen.visible = true
	for lobby_button_node in lobby_finder_screen.get_node("VBoxContainer").get_children():
		lobby_button_node.queue_free()
	for found_lobby_code in await network_manager.query_available_lobbies():
		var new_button = lobby_button.instantiate()
		lobby_finder_screen.get_node("VBoxContainer").add_child(new_button)
		new_button.text = str(found_lobby_code)

func _on_join_button_pressed() -> void:
	network_manager.get_url_from_lobby_code()
	await network_manager.lobby_code_received
	print("got url and will sart loading game")

	player.get_node("Camera2D").enabled = true
	player.set_physics_process(true)
	network_manager.start()
	player.visible = true
	global.ui_state = global.UI_LOBBY_STATE
	for child in get_children():
		if !child.is_in_group("lobby"):
			child.visible = false
		else:
			child.visible = true
	
func back_to_title() -> void:
	for child in get_children():
		if child.name.begins_with("ColorRect"):
			child.get_node("username").text = "player"
			child.get_node("CenterContainer/TextureRect").visible = false
	player.get_node("Camera2D").enabled = true
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	global.ui_state = global.UI_HOMESCREEN_STATE
	for child in get_children():
		if child.is_in_group("title"):
			child.visible = true
		else:
			child.visible = false
	
func lose() -> void:
	player.get_node("Flashlight").enabled = false
	player.get_node("Camera2D").enabled = true
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	global.ui_state = global.UI_LOBBY_STATE
	for child in get_children():
		if child.is_in_group("lobby"):
			child.visible = true
		else:
			child.visible = false
			
func start_spectate() -> void:
	player.set_physics_process(false)
	player.global_position = Vector2(0.0,0.0)
	player.visible = false
	global.ui_state = global.UI_SPECTATE_STATE
	for child in get_children():
		if child.is_in_group("spectator"):
			child.visible = true
		else:
			child.visible = false
			
	
	player.get_node("Camera2D").enabled = false
	for other_player in other_players.get_children():
		if other_player.get_meta("state") == global.UI_INGAME_STATE:
			other_player.get_node("Camera2D").enabled = true
			spectating_label.text = "Spectating: " + other_player.name
			spectating = other_player.name
			break
		
func set_spectating(other_player_id: String) -> void:
	var other_camera: Camera2D = other_players.get_node_or_null(spectating+"/Camera2D")
	if other_camera:
		other_camera.enabled = false
	global.spectating = other_player_id
	$SpectatingLabel.text = "Spectating: " + other_player_id
	other_players.get_node(other_player_id).get_node("Camera2D").enabled = true

func enter_game() -> void:
	player.set_physics_process(true)
	player.get_node("Camera2D").enabled = true
	player.visible = true
	player.global_position = Vector2(randf_range(-100, 100), randf_range(-100, 100))
	global.ui_state = global.UI_INGAME_STATE
	for other_player in other_players.get_children():
		other_player.get_node("Camera2D").enabled = false
		other_player.visible = true
		
	for child in self.get_children():
		if child.is_in_group("game") and child.is_in_group("touchscreen") and global.touchscreen:
			child.visible = true
		elif child.is_in_group("game") and !child.is_in_group("touchscreen"):
			child.visible = true
		else:
			child.visible = false
			

func _on_username_input_text_changed(new_text: String) -> void:
	global.my_info["username"] = new_text

		
