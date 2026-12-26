extends CheckButton

func _toggled(toggled_on: bool) -> void:
	global.touchscreen = toggled_on
