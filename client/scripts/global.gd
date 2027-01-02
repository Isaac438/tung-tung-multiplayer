extends Node

const UI_HOMESCREEN_STATE = 0
const UI_LOBBY_STATE = 1
const UI_INGAME_STATE = 2
const UI_SPECTATE_STATE = 3
var ui_state = UI_HOMESCREEN_STATE
var touchscreen = false

var my_info = {
	"username": "",
	"id": "",
	"flashlight": {
		"on": false,
		"rotation": 0.0
	}
}

var lobby_registry_url := "http://127.0.0.1:5002"
var lobby_code: String = ""
var url: String = ""
var spectating: String = ""
