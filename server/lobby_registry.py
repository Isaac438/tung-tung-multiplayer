from flask import Flask, request, send_from_directory
from flask_cors import CORS
import random

app = Flask(__name__)
CORS(app, resources={
	r"/*": {
		"origins": "*"
	}
})

lobby_registry = {}

def gen_code():
    global lobby_registry
    new_code = str(random.randint(0, 9999))

    while lobby_registry.get(new_code) != None:
        new_code = str(random.randint(0, 9999))

    return new_code


#serving the web export
DIRECTORY = input("input the directory of the web export ")
if DIRECTORY == "":
    DIRECTORY = "/Users/isaacflenner/Coding/tung-tung-multiplayer/web_export"

@app.route("/", defaults={"path": "index.html"})
@app.route("/<path:path>")
def serve(path):
	return send_from_directory(DIRECTORY, path)

@app.post("/add")
def register_lobby():
    global lobby_registry
    data = request.get_json()

    lobby_url = data.get("url")
    lobby_code = gen_code()
    lobby_registry[lobby_code] = lobby_url
    print("successfully registered ", lobby_code, " as ", lobby_url)
    return {"your_lobby_code": lobby_code}

@app.post("/lobby")
def lobby():
    global lobby_registry
    data = request.get_json()

    lobby_code = data.get("lobby_code")
    data = {"lobby_url": lobby_registry.get(lobby_code)}
    print("received code: ", lobby_code, ", reeturning ", data)
    return data

@app.get("/lobbies")
def lobbies():
     global lobby_registry
     return lobby_registry

@app.route("/monitor")
def monitor():
    return lobby_registry

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5002)
