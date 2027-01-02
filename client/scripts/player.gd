extends CharacterBody2D

@onready var flashlight: PointLight2D = $Flashlight

const SPEED = 300.0
const SPRINT_SPEED = 600.0

func _ready() -> void:
	set_physics_process(false)

func _physics_process(_delta: float) -> void:
	var direction = Input.get_vector("left", "right", "up", "down")
	var sprinting = Input.is_action_pressed("sprint")
	if direction and sprinting:
		velocity = direction * SPRINT_SPEED
	elif direction:
		velocity = direction * SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight_toggle"):
		global.my_info["flashlight"]["on"] = !global.my_info["flashlight"]["on"]
		flashlight.enabled = global.my_info["flashlight"]["on"]
