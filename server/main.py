from flask import Flask, request
from flask_sock import Sock
import json

app = Flask(__name__)
sock = Sock(app)

players_joined = 0
player_registry = {}

def gen_id():
    global players_joined
    players_joined += 1
    return players_joined

@app.route("/players")
def players():
    return player_registry

@app.route("/join")
def join():
    id = gen_id()
    player_registry[id] = {
        "position": {
            "x": 0.0,
            "y": 0.0
        }
    }
    return {"your_id": id}

@app.route("/")
def all():
    return {
        "players": player_registry
    }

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
