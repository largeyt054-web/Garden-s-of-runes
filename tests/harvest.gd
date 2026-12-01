extends SceneTree

const GAME := preload("res://main.tscn")
const SAVE := preload("res://scripts/save_slot.gd")
const GARDENER := preload("res://scripts/gardener.gd")
const MEADOW := preload("res://scripts/meadow.gd")
const ITEMS := preload("res://scripts/items.gd")
const FISHING := preload("res://scripts/fishing.gd")

func _initialize() -> void:
	call_deferred("_test")

func _require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _tap(game: Node, name: String) -> void:
	var button: Button = game.ui.find_child(name, true, false)
	button.pressed.emit()

func _test() -> void:
	seed(1988)
	# A save from before bag contents and harvested terrain were added.
	var profile := GARDENER.DEFAULT_PROFILE.duplicate()
	profile.name = "Harvester"
	if not _require(SAVE.write(profile, MEADOW.SPAWN) == OK, "Could not write old-style save"):
		return
	var game = GAME.instantiate()
	game.audio_enabled = false
	root.add_child(game)
	await process_frame
	_tap(game, "Continue")
	if not _require(game.inventory.is_empty(), "An older save must start with an empty bag"):
		return

	var trunk: Vector2 = MEADOW.TREES[0]
	game.player.position = trunk + Vector2(0, 12)
	game.player.facing = Vector2.UP
	_tap(game, "Tool1")
	for i in range(3):
		_tap(game, "UseTool")
		game.player.tool._process(0.8)
	if not _require(game.meadow.can_walk(trunk) and game.inventory == {"apple": 2, "log": 3, "sap": 1},
		"Three swings should remove the trunk collision and grant each resource"):
		return
	_tap(game, "UseTool")
	game.player.tool._process(0.8)
	if not _require(game.inventory.log == 3, "A stump must not award more resources"):
		return

	var grass: Vector2 = game.meadow.grass_positions[90]
	game.player.position = grass + Vector2(0, 13)
	game.player.facing = Vector2.UP
	_tap(game, "Tool2")
	_tap(game, "UseTool")
	game.player.tool._process(0.8)
	var cleared: Dictionary = game.meadow.cleared_grass.duplicate()
	if not _require(not cleared.is_empty() and game.inventory.get("base_seeds") == 1
		and game.inventory.get("grass_essence") == 1, "The hoe must clear grass and grant both resources"):
		return

	game.player.position = MEADOW.POOL - Vector2(84, 0)
	game.player.facing = Vector2.RIGHT
	_tap(game, "UseTool")
	game.fishing.advance(1.0)
	game.fishing.advance(3.0)
	game.fishing.advance(3.0)
	if not _require(game.fishing.phase == FISHING.Phase.IDLE and game.inventory.size() == 5,
		"A missed bite should not award a fish"):
		return
	for i in range(40):
		_tap(game, "UseTool")
		game.fishing.advance(1.0)
		game.fishing.advance(3.0)
		_tap(game, "UseTool")
	var total := 0
	for fish in ITEMS.FISH:
		if not _require(game.inventory.has(fish), "The pond must yield all three fish"):
			return
		total += int(game.inventory[fish])
	if not _require(total == 40, "Each successful reel must give exactly one fish"):
		return

	_tap(game, "Inventory")
	if not _require(game.screen == game.Screen.BAG, "The bag button must open the inventory"):
		return
	var saved: Dictionary = game.inventory.duplicate()
	root.remove_child(game)
	game.queue_free()
	game = GAME.instantiate()
	game.audio_enabled = false
	root.add_child(game)
	await process_frame
	_tap(game, "Continue")
	if not _require(game.inventory == saved and game.meadow.cleared_grass == cleared
		and game.meadow.can_walk(trunk), "The bag, cleared grass, and stump should survive relaunch"):
		return
	print("Old save, harvesting, all three fish, bag, and relaunch passed.")
	quit()
