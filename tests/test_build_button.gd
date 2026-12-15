extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/main.gd")
	assert(script != null, "main scene script must load")
	var game = script.new()
	root.add_child(game)
	await process_frame
	assert(game.build_button != null, "Build must be a native GUI Button")
	assert(game.build_button.is_inside_tree(), "Build button must be attached to the GUI tree")
	assert(game.build_button.get_global_rect().size.x >= 100.0, "Build touch target must be at least 100px wide")
	assert(not game.tools_menu_open, "Build menu must start closed")
	game.build_button.emit_signal("pressed")
	assert(game.tools_menu_open, "Pressing the native Build button must open the menu")
	game.build_button.emit_signal("pressed")
	assert(not game.tools_menu_open, "Pressing Build again must close the menu")
	print("BUILD_BUTTON_GUI_TEST_OK")
	quit(0)
