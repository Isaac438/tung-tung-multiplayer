from flask import Flask, request
from flask_sock import Sock
import threading
from random import randrange
import json
import math
import time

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
        "username": "tung"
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
            "username": name
        }
    return {"your_id": id}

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
        "y": 0.0
    }

    last_loop = 0.0
    while True:
        now = time.perf_counter()
        delta = now - last_loop
        last_loop = now

        closest_player = {}
        with registry_lock:
            for player in player_registry.values():
                if player["id"] == "0" or player["id"]:
                    continue
                distance = math.dist((player["position"]["x"], player["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"]))
                if distance > 100:
                    continue

                if closest_player == {}:
                    closest_player = player
                elif math.dist((closest_player["position"]["x"], closest_player["position"]["y"]), (player_registry["0"]["position"]["x"], player_registry["0"]["position"]["y"])) < distance:
                    closest_player = player

            if closest_player != {}:
                target = closest_player["position"]
                print("changing target to player: ", closest_player["id"], " at pos: (", closest_player["position"]["x"], ",", closest_player["position"]["y"], ")")

            #moving tung to target
            if target["x"] > player_registry["0"]["position"]["x"]:
                player_registry["0"]["position"]["x"] += 1*delta
            elif target["x"] < player_registry["0"]["position"]["x"]:
                player_registry["0"]["position"]["x"] -= 1*delta

            if target["y"] > player_registry["0"]["position"]["y"]:
                player_registry["0"]["position"]["y"] += 1*delta
            elif target["y"] < player_registry["0"]["position"]["y"]:
                player_registry["0"]["position"]["y"] -= 1*delta




print("starting multithreading")
# daemon=True ensures the thread stops when the main Flask server stops
thread = threading.Thread(target=tung_update, daemon=True)
thread.start()



