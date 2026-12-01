extends RefCounted

const Gardener := preload("res://scripts/gardener.gd")
const PATH := "user://meadow.cfg"

static func load_slot() -> Dictionary:
	var file := ConfigFile.new()
	if file.load(PATH) != OK or file.get_value("save", "version", 0) != 1:
		return {}
	var profile: Dictionary = Gardener.DEFAULT_PROFILE.duplicate()
	profile.name = str(file.get_value("gardener", "name", "")).strip_edges().left(16)
	if profile.name.is_empty():
		return {}
	var counts := {"skin": Gardener.SKIN.size(), "hair": Gardener.HAIR.size(),
		"coat": Gardener.COAT.size(), "style": Gardener.STYLES.size()}
	for key in counts:
		var value: Variant = file.get_value("gardener", key, profile[key])
		if value is int and value >= 0 and value < counts[key]:
			profile[key] = value
	var position: Variant = file.get_value("save", "position", Vector2.ZERO)
	if not position is Vector2 or not (position as Vector2).is_finite():
		position = Vector2.ZERO
	return {"profile": profile, "position": position}

static func write(profile: Dictionary, position: Vector2) -> Error:
	var file := ConfigFile.new()
	file.set_value("save", "version", 1)
	file.set_value("save", "position", position)
	for key in profile:
		file.set_value("gardener", key, profile[key])
	var temp := PATH + ".tmp"
	var error := file.save(temp)
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(PATH))
