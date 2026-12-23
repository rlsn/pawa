extends Node3D
func _ready() -> void:
	var w := World.new(); add_child(w)
	await w.setup()
	if OS.get_cmdline_user_args().has("--shots"):
		add_child(load("res://tools/shots.gd").new())
