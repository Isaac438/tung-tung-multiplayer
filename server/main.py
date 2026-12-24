from flask import Flask, request
from flask_sock import Sock
import threading
from random import randrange
import json
import math
import time

TUNG_SPEED = 100
TUNG_VISION_DIST = 500
TUNG_COLLISION_DIST = 20
peint = print
prnt = print
PLAYER_HOMESCREEN_STATE = 0
PLAYER_LOBBY_STATE = 1
PLAYER_INGAME_STATE = 2
PLAYER_SPECTATE_STATE = 3

app = Flask(__name__)
sock = Sock(app)

players_joined = 0
player_registry = {
    "0": {
        "position": {
            "x": 0.0,
            "y": 0.0
        },
        "id": "0",
        "username": "tung",
        "state": PLAYER_INGAME_STATE
    }
}
registry_lock = threading.Lock()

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
            "your_state": PLAYER_INGAME_STATE}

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
    try:
        print("tung thread started", flush=True)
    except Exception as e:
        print(e)
    target: dict = {
        "x": 0.0,
        "y": 0.0,
        "id": "0"
    }

    last_loop = time.perf_counter()
    while True:
        now = time.perf_counter()
        delta = now - last_loop
        last_loop = now

        closest_player = {}
        with registry_lock:
            for player in player_registry.values():
                if player["id"] == "0": #if is triple t
                    continue
                #print(player)
                distance = math.dist((player["position"]["x"], player["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"]))
                if distance > TUNG_VISION_DIST:
                    continue
                elif distance < TUNG_COLLISION_DIST and player["state"] == PLAYER_INGAME_STATE:
                    player["state"] = PLAYER_SPECTATE_STATE
                    player["position"] = {
                        "x": 100000,
                        "y": 100000
                    }

                if closest_player == {}: #if no closest player has been decided
                    closest_player = player
                else:
                    closest_distance = math.dist((closest_player["position"]["x"], closest_player["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"]))
                    #print(closest_distance, distance)
                    if closest_distance >= distance:
                        closest_player = player

            if closest_player != {}:
                #print(closest_player)
                if target["id"] != closest_player["id"]:
                    print("changing target to player: ", closest_player["id"], " at pos: (", target["x"], ",", target["y"], ")")
                elif target["x"] != closest_player["position"]["x"] or target["y"] != closest_player["position"]["y"]:
                    peint("target moved to: ", closest_player["position"])

                target = closest_player["position"]
                target["id"] = closest_player["id"]

            #moving tung to target
            tung_pos = player_registry["0"]["position"]

            dx = target["x"] - tung_pos["x"]
            dy = target["y"] - tung_pos["y"]

            distance = math.hypot(dx, dy)

            if distance > 0:
                step = min(TUNG_SPEED * delta, distance)

                tung_pos["x"] += (dx / distance) * step
                tung_pos["y"] += (dy / distance) * step




print("starting multithreading")
# daemon=True ensures the thread stops when the main Flask server stops
thread = threading.Thread(target=tung_update, daemon=True)
thread.start()



