from flask import Flask, request
from flask_sock import Sock
import json

app = Flask(__name__)
sock = Sock(app)

players_joined = 0
player_registry = {
    0: {
        "position": {
            "x": 0.0,
            "y": 0.0,
            "z": 0.0
        },
        "name": "slender"
    }
}

def gen_id():
    global players_joined
    players_joined += 1
    return players_joined

@app.route("/monitor")
def players():
    return player_registry

@app.post("/join")
def join():
    data = json.loads(request.get_json())
    name = data.get("name")
    id = gen_id()
    player_registry[id] = {
        "position": {
            "x": 0.0,
            "y": 0.0
        },
        "name": name
    }
    return {"your_id": id}

@sock.route("/ws")
def talk_to(ws):
    while True:
        data = json.loads(ws.receive())
        id = data.get("id")
        player = player_registry[id]
        position = player["position"]
        remote_player_position = data.get("position")
        position["x"] = remote_player_position["x"]
        position["y"] = remote_player_position["y"]
        ws.send(json.dumps(player_registry))

@app.route("/leave", methods=["POST"])
def leave():
    data = request.get_json()
    id = data.get("id")
    player_registry.pop(id)
    return {
        "OK": True
    }
