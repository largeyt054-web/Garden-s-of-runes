extends SceneTree

const GAME := preload("res://main.tscn")
const SAVE := preload("res://scripts/save_slot.gd")

func _initialize() -> void:
	call_deferred("_test_game")

func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _test_game() -> void:
	if not _check(SAVE.load_slot().is_empty(), "Use a fresh Godot user data folder for this test."):
		return
	var game = GAME.instantiate()
	game.audio_enabled = false
	root.add_child(game)
	await process_frame
	if not _check(game.screen == game.Screen.CREATOR and game.preview.stage_preview, "A fresh launch should open the animated creator."):
		return
	var save_button: Button = game.ui.find_child("SaveAndEnter", true, false)
	if not _check(Rect2(Vector2.ZERO, game.ui.size).encloses(save_button.get_global_rect()), "The save button must fit on screen."):
		return
	save_button.pressed.emit()
	if not _check(game.screen == game.Screen.CREATOR and not game.error_label.text.is_empty(), "An empty name must keep the creator open."):
		return

	game.name_field.text = "Lina"
	game.name_field.text_changed.emit("Lina")
	game.draft.coat = 3
	game.draft.style = 1
	game.ui.find_child("SaveAndEnter", true, false).pressed.emit()
	if not _check(game.screen == game.Screen.FIELD and SAVE.load_slot().profile.coat == 3, "The selected gardener should save and enter the field."):
		return

	var begin: Vector2 = game.player.position
	var start := Vector2(90, game.ui.size.y - 65)
	var touch := InputEventScreenTouch.new()
	touch.position = start
	touch.index = 4
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.position = start + Vector2(41, 0)
	drag.index = touch.index
	root.push_input(drag, true)
	for i in range(24):
		await physics_frame
	if not _check(game.player.position.x > begin.x + 12.0, "Drag on the touch stick should move the player."):
		return
	if not _check(game.meadow.wakes[0].z > 0.0, "Walking should leave a fading grass trail."):
		return
	touch.pressed = false
	root.push_input(touch, true)
	if not _check(game.joystick == Vector2.ZERO, "Releasing the touch stick should clear input."):
		return

	game._pause()
	var saved := SAVE.load_slot()
	if not _check(saved.position == game.player.position, "Pausing should save the player’s location."):
		return
	root.remove_child(game)
	game.queue_free()
	game = GAME.instantiate()
	game.audio_enabled = false
	root.add_child(game)
	await process_frame
	if not _check(game.screen == game.Screen.TITLE, "Relaunch should show the saved gardener."):
		return
	game.ui.find_child("Continue", true, false).pressed.emit()
	if not _check(game.player.position == saved.position and game.player.profile.style == 1, "Continue should restore position and appearance."):
		return
	print("Creator, touch movement, grass trail, pause save, and relaunch passed.")
	quit()
