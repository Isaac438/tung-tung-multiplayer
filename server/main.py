from flask import Flask, request
from flask_sock import Sock
from flask_cors import CORS
import threading
from random import uniform
import json
import math
import time
import requests

# change these two vars to change your lobby registry and provide your own. url
GLOBAL_LOBBY_REGISTRY_URL = "http://127.0.0.1:5002"
MY_URL = "http://127.0.0.1:5001"

TUNG_SPEED = 100
TUNG_VISION_DIST = 500
TUNG_BLIND_DIST = 1000
TUNG_COLLISION_DIST = 100
TUNG_SPAWN_X = 0
TUNG_SPAWN_Y = -500
PLAYER_SPAWN_X = 0
PLAYER_SPAWN_Y = 1500
peint = print
prnt = print
false = False
true = True
PLAYER_HOMESCREEN_STATE = 0
PLAYER_LOBBY_STATE = 1
PLAYER_INGAME_STATE = 2
PLAYER_SPECTATE_STATE = 3

app = Flask(__name__)
sock = Sock(app)
CORS(app, resources={
	r"/*": {
		"origins": "*"
	}
})

players_joined = 0
player_registry = {
    "0": {
        "position": {
            "x": TUNG_SPAWN_X,
            "y": TUNG_SPAWN_Y
        },
        "id": "0",
        "username": "tung",
        "state": PLAYER_INGAME_STATE,
        "requests start": false,
        "flashlight": {
            "on": False,
            "rotation": 0.0
        }
    }
}
registry_lock = threading.Lock()

def register_self_to_global():
    response = requests.post(GLOBAL_LOBBY_REGISTRY_URL+"/add", json={"url": MY_URL})
    if response.ok:
        data: dict = response.json()
        print("Lobby code: ", data.get("your_lobby_code"))
    else:
        print("registry failed")

def lose():
    global player_registry
    for player in player_registry.values():
        if player["id"] != "0":
            print("sending player", player["id"], "to lobby")
            player["state"] = PLAYER_LOBBY_STATE

def start():
    print("activating start sequence")
    global player_registry

    for player in player_registry.values():
        if player["id"] != "0":
            player["state"] = PLAYER_INGAME_STATE
            player["position"] = {
                "x": PLAYER_SPAWN_X + uniform(-100, 100),
                "y": PLAYER_SPAWN_Y + uniform(-100, 100)
            }
            player["requests start"] = False
        else:
            player["position"] = {
                "x": TUNG_SPAWN_X,
                "y": TUNG_SPAWN_Y
            }

def gen_id():
    loops = 1
    while str(loops) in player_registry:
        loops += 1
    return str(loops)

@app.route("/monitor")
def players():
    return player_registry

@app.post("/join")
def join():
    print("someone wants to join")
    data = request.get_json()
    name = data.get("username")
    id = gen_id()
    with registry_lock:
        player_registry[id] = {
            "position": {
                "x": PLAYER_SPAWN_X + uniform(-100, 100),
                "y": PLAYER_SPAWN_Y + uniform(-100, 100)
            },
            "id": id,
            "username": name,
            "state": PLAYER_LOBBY_STATE,
            "requests start": false,
            "flashlight": {
                "on": False,
                "rotation": 0.0
            }
        }
    return {"your_id": id,
            "your_pos": player_registry[id]["position"],
            "your_state": PLAYER_LOBBY_STATE}

@sock.route("/ws")
def talk_to(ws):
    while True:
        with registry_lock:
            data = json.loads(ws.receive())
            id = data.get("id")
        
            local_player = player_registry[id]
            remote_player_position = data["position"]
            local_player["requests start"] = data["requests start"]
            local_player["position"]["x"] = remote_player_position["x"]
            local_player["position"]["y"] = remote_player_position["y"]
            local_player["flashlight"] = data["flashlight"]
        ws.send(json.dumps(player_registry))

@app.post("/leave")
def leave():
    data = request.get_json()
    id = data.get("id")
    with registry_lock:
        print("removing player", id)
        player_registry.pop(id)
    return {
        "OK": True
    }

def tung_update():
    target = None
    target_player_id = None

    last_loop = time.perf_counter()

    while True:
        now = time.perf_counter()
        delta = now - last_loop
        last_loop = now

        with registry_lock:
            tung_pos = player_registry["0"]["position"]

            valid_targets = []

            # Find valid players and handle collisions
            for player in player_registry.values():
                if player["requests start"]:
                    print("Player ", player["id"], " requessted to start")
                    player["requests start"] = false
                    start()
                    break
                if player["id"] == "0":
                    continue

                if player["state"] != PLAYER_INGAME_STATE:
                    continue

                distance = math.dist(
                    (player["position"]["x"], player["position"]["y"]),
					(tung_pos["x"], tung_pos["y"])
				)

				# Collision
                if distance < TUNG_COLLISION_DIST:
                    other_players_alive = any(
						p["id"] != "0"
						and p["id"] != player["id"]
						and p["state"] == PLAYER_INGAME_STATE
						for p in player_registry.values()
					)

                    if other_players_alive:
                        player["state"] = PLAYER_SPECTATE_STATE
                    else:
                        lose()

                    continue

				# Only consider players within vision
                if distance <= TUNG_VISION_DIST:
                    valid_targets.append((distance, player))

			# Select closest valid player
            if valid_targets:
                _, closest = min(valid_targets, key=lambda p: p[0])

                target_player_id = closest["id"]
                target = {
					"x": closest["position"]["x"],
					"y": closest["position"]["y"]
				}

            else:
				# No valid players: abandon previous target
                if target_player_id is not None:
                    target_player_id = None
                    target = None

			# Wander when no player is available
            if target is None:
                target = {
					"x": tung_pos["x"] + uniform(-500, 500),
					"y": tung_pos["y"] + uniform(-500, 500)
				}

			# Move towards target
            dx = target["x"] - tung_pos["x"]
            dy = target["y"] - tung_pos["y"]

            distance = math.hypot(dx, dy)

            if distance < 10 and target_player_id is None:
                target = {
					"x": tung_pos["x"] + uniform(-500, 500),
					"y": tung_pos["y"] + uniform(-500, 500)
				}

            elif distance > 0:
                step = min(TUNG_SPEED * delta, distance)

                tung_pos["x"] += (dx / distance) * step
                tung_pos["y"] += (dy / distance) * step

        #time.sleep(0.01)

if __name__ == "__main__":
    print("starting multithreading")
    # daemon=True ensures the thread stops when the main Flask server stops
    thread = threading.Thread(target=tung_update, daemon=True)
    thread.start()
    register_self_to_global()
    app.run(host="0.0.0.0", port=5001)



