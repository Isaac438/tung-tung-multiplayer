from flask import Flask, request
from flask_sock import Sock
import threading
from random import randrange
import json
import math
import time

TUNG_SPEED = 100
TUNG_VISION_DIST = 500
TUNG_BLIND_DIST = 1000
TUNG_COLLISION_DIST = 100
peint = print
prnt = print
false = False
true = True
PLAYER_HOMESCREEN_STATE = 0
PLAYER_LOBBY_STATE = 1
PLAYER_INGAME_STATE = 2
PLAYER_SPECTATE_STATE = 3
closest_player: str = "-1"

app = Flask(__name__)
sock = Sock(app)

players_joined = 0
player_registry = {
    "0": {
        "position": {
            "x": 0.0,
            "y": 100.0
        },
        "id": "0",
        "username": "tung",
        "state": PLAYER_INGAME_STATE
    }
}
registry_lock = threading.Lock()

def lose():
    global player_registry
    player_registry["0"]["position"] = {
        "x": 0.0,
        "y": 100.0
    }
    for player in player_registry.values():
        if player["id"] != "0":
            player["state"] = PLAYER_LOBBY_STATE

def gen_id():
    global players_joined
    players_joined += 1
    return str(players_joined)

@app.route("/monitor")
def players():
    return player_registry

@app.post("/join")
def join():
    data = request.get_json()
    name = data.get("username")
    id = gen_id()
    with registry_lock:
        player_registry[id] = {
            "position": {
                "x": 0.0,
                "y": 0.0
            },
            "id": id,
            "username": name,
            "state": PLAYER_INGAME_STATE
        }
    return {"your_id": id,
            "your_state": PLAYER_INGAME_STATE} #change this tto lobby state when thats added

@sock.route("/ws")
def talk_to(ws):
    while True:
        data = json.loads(ws.receive())
        id = data.get("id")
        with registry_lock:
            player = player_registry[id]
            position = player["position"]
            remote_player_position = data.get("position")
        
            position["x"] = remote_player_position["x"]
            position["y"] = remote_player_position["y"]
        ws.send(json.dumps(player_registry))

@app.post("/leave")
def leave():
    data = request.get_json()
    id = data.get("id")
    with registry_lock:
        player_registry.pop(id)
    return {
        "OK": True
    }

def tung_update():
    global closest_player
    try:
        print("tung thread started", flush=True)
    except Exception as e:
        print(e)
    target: dict = {
        "x": 0.0,
        "y": 200.0,
        "id": "0"
    }

    last_loop = time.perf_counter()
    
    while True:
        now = time.perf_counter()
        delta = now - last_loop
        last_loop = now
        with registry_lock:
            
            for player in player_registry.values():
                
                if player["id"] == "0" or player["state"] != PLAYER_INGAME_STATE: #if is triple t or not in game
                    continue
                #print(player)
                distance = math.dist((player["position"]["x"], player["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"]))
                if distance > TUNG_VISION_DIST:
                    continue
                elif distance < TUNG_COLLISION_DIST and player["state"] == PLAYER_INGAME_STATE:
                    #decide if the player should spectate or go to lobby
                    should_spectate = False
                    for search_player in player_registry.values():
                        if search_player["id"] != "0" and search_player["id"] != player["id"]:
                            if search_player["state"] == PLAYER_INGAME_STATE:
                                should_spectate = true
                                break

                    if should_spectate:
                        print("setting player", player["id"], "to spectator")
                        player["state"] = PLAYER_SPECTATE_STATE
                    else:
                        lose()
                    player["position"] = {
                        "x": 100000,
                        "y": 100000
                    }

                if closest_player == "-1": #if no closest player has been decided
                    closest_player = player["id"]
                else:
                    closest_distance = math.dist((player_registry[closest_player]["position"]["x"], player_registry[closest_player]["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"]))
                    if closest_distance >= distance:
                        closest_player = player["id"]
                    if closest_distance > TUNG_BLIND_DIST:
                        closest_player = "-1"
                        target = {
                            "x": randrange(-100.0, 100.0),
                            "y": randrange(-100.0, 100.0),
                        }

            if closest_player != "-1":
                #print(closest_player)
                if target["x"] != player_registry[closest_player]["position"]["x"] or target["y"] != player_registry[closest_player]["position"]["y"]:
                    peint("target moved to: ", player_registry[closest_player]["position"])

                target = player_registry[closest_player]["position"]
            

            #moving tung to target
            tung_pos = player_registry["0"]["position"]

            dx = target["x"] - tung_pos["x"]
            dy = target["y"] - tung_pos["y"]

            distance = math.hypot(dx, dy)

            if distance > TUNG_BLIND_DIST:
                target["x"] = randrange(-100.0, 100.0)
                target["y"] = randrange(-100.0, 100.0)
            elif distance > 0:
                step = min(TUNG_SPEED * delta, distance)

                tung_pos["x"] += (dx / distance) * step
                tung_pos["y"] += (dy / distance) * step




print("starting multithreading")
# daemon=True ensures the thread stops when the main Flask server stops
thread = threading.Thread(target=tung_update, daemon=True)
thread.start()



