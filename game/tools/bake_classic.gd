extends SceneTree
## Writes down what World.once() is asked for on the classic map: ./gd.sh --headless -s tools/bake_classic.gd      build.sh does it before every export
func _init() -> void: _go.call_deferred(); create_timer(300.0).timeout.connect(quit.bind(1))      # an error in there would leave it waiting for ever
func _go() -> void:
	load("res://world/geo.gd").shuffle(0); var W: GDScript = load("res://world/world.gd"); W.notes = {}; var w: Node = W.new(); w.process_mode = Node.PROCESS_MODE_DISABLED; root.add_child(w); await w.setup()      # by path, because the autoloads are not there yet when this file is read
	var f := FileAccess.open(W.KNOWN, FileAccess.WRITE); f.store_buffer(var_to_bytes(W.notes)); f.close()
	print("classic map: %d answers in %d KB" % [W.notes.size(), FileAccess.get_file_as_bytes(W.KNOWN).size() / 1024]); quit()
