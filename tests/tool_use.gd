extends SceneTree

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = load("res://main.tscn").instantiate()
	game.audio_enabled = false
	root.add_child(game)
	await process_frame
	game.draft.name = "Tool Test"
	game._commit_profile()
	game.player.position = Vector2(370, 312)
	game.player.facing = Vector2.DOWN
	var impacts := [0]
	game.player.tool.impact.connect(func(_tool: int) -> void: impacts[0] += 1)
	for tool in range(3):
		game.ui.find_child("Tool%d" % tool, true, false).pressed.emit()
		assert(game.player.tool.selected == tool)
		var action: Button = game.ui.find_child("UseTool", true, false)
		assert(Rect2(Vector2.ZERO, game.ui.size).encloses(action.get_global_rect()))
		action.pressed.emit()
		action.pressed.emit()
		assert(game.player.tool.active)
		game._select_tool((tool + 1) % 3)
		assert(game.player.tool.selected == tool, "An active swing must keep its tool")
		var before: Vector2 = game.player.position
		await create_timer(0.35).timeout
		assert(game.player.position == before)
		game._pause()
		var elapsed: float = game.player.tool.elapsed
		await create_timer(0.12).timeout
		assert(game.player.tool.elapsed == elapsed, "Pause must freeze the swing")
		game._show_field()
		await create_timer(0.7).timeout
		assert(not game.player.tool.active)
		assert(impacts[0] == tool + 1, "Each use must apply exactly one impact")
	assert(game.tool_effects.patches.size() == 2, "Water and hoe should affect the dirt")
	print("Tool switching, action button, three animations, pause, and single impacts passed")
	quit()
