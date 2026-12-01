extends Node

const Meadow := preload("res://scripts/meadow.gd")
const Gardener := preload("res://scripts/gardener.gd")
const SaveSlot := preload("res://scripts/save_slot.gd")
const Items := preload("res://scripts/items.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Sound := preload("res://scripts/sound.gd")
const INK := Color("#272f2b")
const MUTED := Color("#566454")
const PARCHMENT := Color("#f3e7c7")
const LIGHT := Color("#fff1cc")
const DARK := Color("#1b362e")
const MOSS := Color("#416450")
const JOY_HOME := Vector2(59, 66)
const JOY_RADIUS := 39.0

enum Screen { CREATOR, TITLE, FIELD, PAUSED, BAG }

var world: Node2D
var meadow: Node2D
var player: Node2D
var camera: Camera2D
var ui: Control
var overlay: Control
var preview: Node2D
var error_label: Label
var sound: AudioStreamPlayer
var name_field: LineEdit
var theme: Theme

var screen := Screen.CREATOR
var slot: Dictionary
var draft: Dictionary
var editing := false
var movement := Vector2.ZERO
var joystick := Vector2.ZERO
var stick_origin := Vector2.ZERO
var touch_id := -1
var mouse_held := false
var has_started := false
var audio_enabled := true
var save_tick := 0.0
var footstep_count := 0
var tool_buttons: Array[Button] = []
var action_button: Button
var bag_button: Button
var notice: Label
var notice_time := 0.0
var inventory := {}
var save_pending := false
var fishing := Fishing.new()
var tool_effects := preload("res://scripts/tool_effects.gd").new()

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	world = Node2D.new()
	add_child(world)
	meadow = Meadow.new()
	world.add_child(meadow)
	player = Gardener.new()
	player.z_index = 9
	player.position = Meadow.SPAWN
	world.add_child(player)
	world.add_child(tool_effects)
	fishing.z_index = 12
	world.add_child(fishing)
	player.tool.impact.connect(_tool_impact)
	camera = Camera2D.new()
	camera.zoom = Vector2(2.0, 2.0)
	camera.position = Meadow.SPAWN + Vector2(40, -8)
	world.add_child(camera)
	camera.make_current()

	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui)
	ui.resized.connect(_layout_preview)
	sound = Sound.new()
	add_child(sound)
	_build_theme()
	slot = SaveSlot.load_slot()
	inventory = slot.get("inventory", {})
	meadow.restore_harvests(slot.get("trees", []), slot.get("grass", []))
	_show_title() if not slot.is_empty() else _show_creator(false)

func _build_theme() -> void:
	theme = Theme.new()
	theme.default_font_size = 16
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_stylebox("normal", "Button", _box(Color("#e1d4ae"), Color("#b9ab81"), 1, 5))
	theme.set_stylebox("hover", "Button", _box(Color("#fdf0ca"), Color("#8d9568"), 1, 5))
	theme.set_stylebox("pressed", "Button", _box(Color("#c5d3a7"), Color("#4b6e52"), 2, 5))
	theme.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, MOSS, 2, 5))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("caret_color", "LineEdit", INK)
	var input_style := _box(Color("#fff2d6"), Color("#b9ab81"), 1, 5)
	input_style.content_margin_left = 12.0
	input_style.content_margin_right = 12.0
	theme.set_stylebox("normal", "LineEdit", input_style)
	theme.set_stylebox("focus", "LineEdit", _box(Color.TRANSPARENT, MOSS, 2, 5))
	ui.theme = theme

func _box(fill: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	return style

func _reset_ui() -> void:
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	preview = null
	error_label = null
	name_field = null
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_overlay)

func _right_panel(width: float, height: float) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(PARCHMENT, Color("#a49771"), 2, 13))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	_pin(panel, Control.PRESET_CENTER_RIGHT, Rect2(-width - 23.0, -height * 0.5, width, height))
	return panel

func _pin(control: Control, anchor: Control.LayoutPreset, rect: Rect2) -> void:
	control.set_anchors_preset(anchor)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func _label(parent: Node, words: String, at: Vector2, width: float, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.position = at
	label.size.x = width
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Node, words: String, rect: Rect2, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = words
	button.position = rect.position
	button.custom_minimum_size = rect.size
	button.size = rect.size
	button.pressed.connect(func() -> void:
		if audio_enabled:
			sound.click()
		action.call()
	)
	if primary:
		button.add_theme_stylebox_override("normal", _box(MOSS, DARK, 2, 6))
		button.add_theme_stylebox_override("hover", _box(Color("#547960"), DARK, 2, 6))
		button.add_theme_stylebox_override("pressed", _box(DARK, DARK, 2, 6))
		button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color("#dfbc70"), 2, 6))
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(color_name, LIGHT)
	parent.add_child(button)
	return button

func _branding() -> void:
	var brand := Control.new()
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(brand)
	brand.position = Vector2(31, 26)
	var eyebrow := _label(brand, "M E A D O W   P R O L O G U E", Vector2(1, 0), 300, 13, Color("#e6bc76"))
	var title := TextureRect.new()
	title.position = Vector2(-1, 21)
	title.texture = preload("res://title.svg")
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(title)
	eyebrow.add_theme_color_override("font_shadow_color", Color("#20382c"))
	eyebrow.add_theme_constant_override("shadow_offset_x", 2)
	eyebrow.add_theme_constant_override("shadow_offset_y", 2)
	preview = Gardener.new()
	preview.stage_preview = true
	preview.scale = Vector2(5, 5)
	ui.add_child(preview)
	_layout_preview()

func _layout_preview() -> void:
	if not is_instance_valid(preview):
		return
	preview.position = Vector2((ui.size.x - 365.0) * 0.53, ui.size.y * 0.76)

func _show_creator(wardrobe: bool) -> void:
	screen = Screen.CREATOR
	editing = wardrobe
	draft = slot.profile.duplicate() if wardrobe else Gardener.DEFAULT_PROFILE.duplicate()
	_menu_camera()
	_reset_ui()
	_branding()
	preview.configure(draft)
	var panel := _right_panel(340, 403)
	_label(panel, "Create your gardener" if not wardrobe else "Your gardener", Vector2(22, 16), 300, 25, INK)
	_label(panel, "Name", Vector2(23, 58), 285, 14, MUTED)
	name_field = LineEdit.new()
	name_field.name = "GardenerName"
	name_field.text = draft.name
	name_field.placeholder_text = "Enter a name"
	name_field.max_length = 16
	name_field.position = Vector2(22, 80)
	name_field.size = Vector2(296, 40)
	name_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	name_field.text_changed.connect(func(value: String) -> void:
		draft.name = value
		error_label.text = ""
	)
	name_field.text_submitted.connect(func(_value: String) -> void: name_field.release_focus())
	panel.add_child(name_field)
	_swatch_row(panel, "Skin tone", "skin", Gardener.SKIN, 133)
	_swatch_row(panel, "Hair color", "hair", Gardener.HAIR, 176)
	_swatch_row(panel, "Coat color", "coat", Gardener.COAT, 219)
	_label(panel, "Hairstyle", Vector2(22, 273), 104, 15, INK)
	var style := OptionButton.new()
	style.position = Vector2(132, 264)
	style.size = Vector2(186, 36)
	for title in Gardener.STYLES:
		style.add_item(title)
	style.select(int(draft.style))
	style.item_selected.connect(func(index: int) -> void:
		draft.style = index
		preview.configure(draft)
	)
	panel.add_child(style)
	error_label = _label(panel, "", Vector2(23, 307), 296, 13, Color("#8d4838"))
	var save_button := _button(panel, "Save & enter meadow" if not wardrobe else "Save changes",
		Rect2(22, 330, 296, 44), _commit_profile, true)
	save_button.name = "SaveAndEnter"
	if wardrobe:
		_button(panel, "Back", Rect2(243, 19, 75, 34), _show_title)

func _swatch_row(panel: Panel, title: String, field: String, colors: Array, y: float) -> void:
	_label(panel, title, Vector2(22, y + 5), 104, 15, INK)
	var group := ButtonGroup.new()
	for i in range(colors.size()):
		var button := Button.new()
		button.position = Vector2(132 + i * 38, y)
		button.size = Vector2(33, 35)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = draft[field] == i
		button.tooltip_text = "%s %d" % [title, i + 1]
		var color := Color(colors[i])
		button.add_theme_stylebox_override("normal", _box(color, color.darkened(0.22), 2, 6))
		button.add_theme_stylebox_override("hover", _box(color.lightened(0.13), INK, 2, 6))
		button.add_theme_stylebox_override("pressed", _box(color, INK, 4, 6))
		button.add_theme_stylebox_override("hover_pressed", _box(color, INK, 4, 6))
		button.pressed.connect(func() -> void:
			draft[field] = i
			preview.configure(draft)
			if audio_enabled:
				sound.click()
		)
		panel.add_child(button)

func _show_title() -> void:
	screen = Screen.TITLE
	_menu_camera()
	_reset_ui()
	_branding()
	preview.configure(slot.profile)
	var panel := _right_panel(340, 256)
	_label(panel, "Your meadow", Vector2(22, 21), 294, 28, INK)
	_label(panel, "Continue as %s" % slot.profile.name, Vector2(23, 67), 294, 17, MUTED)
	var resume_button := _button(panel, "Continue", Rect2(22, 111, 296, 45), _start_field, true)
	resume_button.name = "Continue"
	_button(panel, "Customize gardener", Rect2(22, 168, 296, 42), func() -> void: _show_creator(true))

func _commit_profile() -> void:
	draft.name = str(draft.name).strip_edges()
	if str(draft.name).is_empty():
		error_label.text = "Enter a name to start your save."
		return
	var position: Vector2 = slot.position if editing else Meadow.SPAWN
	if SaveSlot.write(draft, position, _meadow_state()) != OK:
		error_label.text = "Couldn’t save. Tap to try again."
		return
	slot = {"profile": draft.duplicate(), "position": position}
	if name_field.has_focus():
		name_field.release_focus()
	if editing:
		_show_title()
	else:
		_start_field()

func _menu_camera() -> void:
	player.hide()
	camera.position = Meadow.SPAWN + Vector2(42, -4)
	camera.reset_smoothing()

func _start_field() -> void:
	player.configure(slot.profile)
	player.position = slot.position if meadow.can_walk(slot.position) else Meadow.SPAWN
	player.show()
	camera.position = player.position
	camera.reset_smoothing()
	movement = Vector2.ZERO
	has_started = true
	_show_field()

func _show_field() -> void:
	screen = Screen.FIELD
	player.tool.set_process(true)
	save_tick = 0.0
	_reset_ui()
	var badge := Panel.new()
	badge.add_theme_stylebox_override("panel", _box(Color("#244437"), Color("#668169"), 1, 7))
	badge.position = Vector2(15, 14)
	badge.size = Vector2(152, 40)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(badge)
	_label(badge, "Rune Meadow", Vector2(15, 7), 128, 16, LIGHT)
	var pause_button := _button(ui, "Ⅱ", Rect2(0, 0, 52, 40), _pause, true)
	_pin(pause_button, Control.PRESET_TOP_RIGHT, Rect2(-68, 14, 52, 40))
	pause_button.tooltip_text = "Pause"
	pause_button.focus_mode = Control.FOCUS_NONE
	bag_button = _button(ui, "Bag", Rect2(0, 0, 72, 40), _show_bag, true)
	bag_button.name = "Inventory"
	bag_button.focus_mode = Control.FOCUS_NONE
	_pin(bag_button, Control.PRESET_TOP_RIGHT, Rect2(-148, 14, 72, 40))
	notice = _label(ui, "", Vector2.ZERO, 420, 16, LIGHT)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_shadow_color", DARK)
	notice.add_theme_constant_override("shadow_offset_y", 2)
	_pin(notice, Control.PRESET_CENTER_TOP, Rect2(-210, 22, 420, 28))
	notice_time = 0.0
	_build_tools()
	_update_action()
	if not OS.has_feature("mobile"):
		var hint := _label(ui, "WASD move  ·  Space use", Vector2.ZERO, 210, 14, LIGHT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_pin(hint, Control.PRESET_BOTTOM_RIGHT, Rect2(-250, -140, 230, 22))
		hint.add_theme_color_override("font_shadow_color", DARK)
		hint.add_theme_constant_override("shadow_offset_y", 1)

func _save_position() -> Error:
	if not has_started or slot.is_empty():
		return OK
	var error := SaveSlot.write(slot.profile, player.position, _meadow_state())
	save_pending = error != OK
	if error == OK:
		slot.position = player.position
	return error

func _pause() -> void:
	if screen != Screen.FIELD:
		return
	var save_error := _save_position()
	screen = Screen.PAUSED
	_cancel_fishing()
	_clear_stick()
	movement = Vector2.ZERO
	player.walking = false
	player.tool.set_process(false)
	_reset_ui()
	var panel := _right_panel(305, 265)
	_pin(panel, Control.PRESET_CENTER, Rect2(-152.5, -132.5, 305, 265))
	_label(panel, "Meadow paused", Vector2(19, 17), 263, 23, INK)
	var status := "Progress saved" if save_error == OK else "Couldn’t save. Try again."
	_label(panel, status, Vector2(20, 52), 263, 15, MUTED)
	_button(panel, "Resume", Rect2(19, 82, 267, 41), _show_field, true)
	var audio_button := _button(panel, "Sound on" if audio_enabled else "Sound off",
		Rect2(19, 133, 267, 39), _toggle_sound)
	audio_button.name = "AudioToggle"
	_button(panel, "Save & return to title", Rect2(19, 182, 267, 41), func() -> void:
		if _save_position() == OK:
			has_started = false
			_show_title()
		else:
			_label(panel, "Couldn’t save. Tap to retry.", Vector2(19, 228), 263, 13, Color("#8d4838"))
	)

func _toggle_sound() -> void:
	audio_enabled = not audio_enabled
	if not audio_enabled:
		sound.stop()
	var button: Button = ui.find_child("AudioToggle", true, false)
	button.text = "Sound on" if audio_enabled else "Sound off"

func _move_vector() -> Vector2:
	var keyboard := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"))
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"))
			- float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"))
	)
	return (keyboard + joystick).limit_length()

func _physics_process(delta: float) -> void:
	if screen != Screen.FIELD:
		return
	var input := _move_vector()
	if fishing.phase != Fishing.Phase.IDLE and input.length_squared() > 0.05:
		_cancel_fishing()
	var previous_phase := fishing.phase
	fishing.advance(delta)
	if previous_phase == Fishing.Phase.BITE and fishing.phase == Fishing.Phase.IDLE:
		_cancel_fishing()
		_notify("The fish got away")
	if notice_time > 0.0:
		notice_time -= delta
		if notice_time <= 0.0:
			notice.text = ""
	var target := input * 72.0
	if player.tool.active or fishing.phase != Fishing.Phase.IDLE:
		target = Vector2.ZERO
		movement = Vector2.ZERO
	movement = movement.move_toward(target, (610.0 if input.length() > 0.0 else 680.0) * delta)
	var before := player.position
	var next := before + Vector2(movement.x * delta, 0)
	if meadow.can_walk(next):
		player.position = next
	next = player.position + Vector2(0, movement.y * delta)
	if meadow.can_walk(next):
		player.position = next
	var traveled: Vector2 = player.position - before
	var heading := traveled.normalized()
	player.walking = traveled.length_squared() > 0.025
	if target.length_squared() > 1.0:
		player.facing = Vector2(signf(input.x), 0) if absf(input.x) > absf(input.y) else Vector2(0, signf(input.y))
	_update_action()
	var stepped: bool = meadow.react(player.position, heading, traveled.length(), clampf(traveled.length() * 1.5, 0, 1))
	if stepped:
		footstep_count += 1
		if audio_enabled and footstep_count % 3 == 1:
			if meadow.plot.contains(player.position):
				sound.soil_step()
			else:
				sound.step(absf(player.position.y - meadow.path_y(player.position.x)) > 15.0)

	var margin := get_viewport().get_visible_rect().size / (camera.zoom * 2.0)
	var max_point := Meadow.SIZE - margin
	var goal := player.position.clamp(margin.min(Meadow.SIZE * 0.5), max_point.max(Meadow.SIZE * 0.5))
	camera.position = camera.position.lerp(goal, 1.0 - exp(-delta * 9.0))
	save_tick += delta
	if save_tick >= 4.0:
		save_tick = 0.0
		if save_pending or slot.position != player.position:
			_save_position()

func _clear_stick() -> void:
	touch_id = -1
	mouse_held = false
	joystick = Vector2.ZERO
	if is_instance_valid(overlay):
		overlay.queue_redraw()

func _inside_stick(point: Vector2) -> bool:
	return point.x >= 0.0 and point.x < minf(272.0, ui.size.x * 0.42) and point.y > ui.size.y * 0.53

func _move_stick(point: Vector2) -> void:
	var offset := (point - stick_origin) / JOY_RADIUS
	joystick = Vector2.ZERO if offset.length() < 0.12 else offset.limit_length()
	overlay.queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if screen == Screen.FIELD:
			_pause()
		elif screen == Screen.PAUSED or screen == Screen.BAG:
			_show_field()
		elif screen == Screen.CREATOR and editing:
			_show_title()
		return
	if screen == Screen.BAG and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I:
		_show_field()
		get_viewport().set_input_as_handled()
		return
	if screen != Screen.FIELD:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			_use_tool()
		elif event.physical_keycode == KEY_I:
			_show_bag()
			get_viewport().set_input_as_handled()
			return
		elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_3:
			_select_tool(event.physical_keycode - KEY_1)
	if event is InputEventScreenTouch:
		if event.pressed and _touch_field_button(event.position):
			get_viewport().set_input_as_handled()
			return
		if event.pressed and touch_id < 0 and _inside_stick(event.position):
			touch_id = event.index
			stick_origin = event.position.clamp(Vector2(JOY_RADIUS + 4, ui.size.y * 0.53), ui.size - Vector2(44, 44))
			_move_stick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == touch_id:
			_clear_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == touch_id:
		_move_stick(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
		if event.pressed and _inside_stick(event.position):
			mouse_held = true
			stick_origin = event.position.clamp(Vector2(JOY_RADIUS + 4, ui.size.y * 0.53), ui.size - Vector2(44, 44))
			_move_stick(event.position)
		elif not event.pressed and mouse_held:
			_clear_stick()
	elif event is InputEventMouseMotion and mouse_held:
		_move_stick(event.position)

func _draw_overlay() -> void:
	var bounds := Rect2(Vector2.ZERO, overlay.size)
	match screen:
		Screen.CREATOR, Screen.TITLE:
			overlay.draw_rect(bounds, Color(0.08, 0.19, 0.14, 0.25))
			var left_dark := Color(0.07, 0.17, 0.12, 0.38)
			var right_clear := Color(left_dark, 0.0)
			overlay.draw_polygon(PackedVector2Array([
				Vector2.ZERO, Vector2(bounds.size.x, 0), bounds.size, Vector2(0, bounds.size.y)
			]), PackedColorArray([left_dark, right_clear, right_clear, left_dark]))
			overlay.draw_line(Vector2(33, 169), Vector2(125, 169), Color("#c0ae70"))
			overlay.draw_rect(Rect2(130, 167, 4, 4), Color("#dfbc70"))
		Screen.PAUSED, Screen.BAG:
			overlay.draw_rect(bounds, Color(0.08, 0.15, 0.11, 0.58))
		Screen.FIELD:
			var center := stick_origin if touch_id >= 0 or mouse_held else Vector2(JOY_HOME.x, bounds.size.y - JOY_HOME.y)
			overlay.draw_circle(center, JOY_RADIUS + 1, Color(0.08, 0.20, 0.14, 0.47), true, -1.0, true)
			overlay.draw_arc(center, JOY_RADIUS, 0, TAU, 48, Color(0.92, 0.90, 0.70, 0.54), 1.5, true)
			overlay.draw_circle(center + joystick * 24.0, 14.0, Color(0.91, 0.89, 0.72, 0.62), true, -1.0, true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_stick()
		if screen == Screen.FIELD:
			_save_position()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == Screen.FIELD:
			_pause()
		elif screen == Screen.PAUSED or screen == Screen.BAG:
			_show_field()
		elif screen == Screen.CREATOR and editing:
			_show_title()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if has_started:
			_save_position()
		get_tree().quit()

func _build_tools() -> void:
	tool_buttons.clear()
	for i in range(3):
		var button := _button(ui, ["Can", "Axe", "Hoe"][i], Rect2(0, 0, 68, 51),
			_select_tool.bind(i), player.tool.selected == i)
		button.name = "Tool%d" % i
		button.tooltip_text = player.tool.NAMES[i]
		button.focus_mode = Control.FOCUS_NONE
		_pin(button, Control.PRESET_CENTER_BOTTOM, Rect2(-108 + i * 74, -68, 68, 51))
		tool_buttons.append(button)
	action_button = _button(ui, ["Water", "Chop", "Dig"][player.tool.selected],
		Rect2(0, 0, 96, 80), _use_tool, true)
	action_button.name = "UseTool"
	action_button.focus_mode = Control.FOCUS_NONE
	_pin(action_button, Control.PRESET_BOTTOM_RIGHT, Rect2(-116, -104, 96, 80))

func _select_tool(index: int) -> void:
	if screen != Screen.FIELD or player.tool.active:
		return
	_cancel_fishing()
	player.tool.selected = index
	_show_field()

func _use_tool() -> void:
	if screen != Screen.FIELD or player.tool.active:
		return
	player.walking = false
	movement = Vector2.ZERO
	match fishing.phase:
		Fishing.Phase.BITE:
			_reel_fish()
		Fishing.Phase.IDLE:
			var spot: Vector2 = meadow.fishing_target(player.position, player.facing)
			if spot.is_finite():
				fishing.cast(player.position, player.facing, spot)
				player.tool.hide()
				_clear_stick()
				_update_action()
			else:
				player.tool.use(player.facing)

func _tool_impact(tool: int) -> void:
	var target: Vector2 = player.position + player.tool.heading * 13.0
	var on_tree := false
	var felled := false
	var rewards := {}
	if tool == 1:
		var tree: int = meadow.chop_tree(player.position, player.tool.heading)
		if tree >= 0:
			target = Meadow.TREES[tree]
			on_tree = true
			felled = meadow.tree_hits[tree] == 3
			save_pending = true
			if felled:
				rewards = {"apple": 2, "log": 3, "sap": 1}
	var on_soil: bool = meadow.plot.contains(target)
	if on_soil:
		target = target.clamp(meadow.plot.SOIL.position + Vector2(5, 3), meadow.plot.SOIL.end - Vector2(5, 3))
	elif tool == 2:
		var cut: Vector2 = meadow.clear_grass(player.position, player.tool.heading)
		if cut.is_finite():
			target = cut
			rewards = {"base_seeds": 1, "grass_essence": 1}
	tool_effects.apply(tool, target, on_soil, on_tree)
	if felled:
		tool_effects.scatter_leaves(target)
	if not rewards.is_empty():
		_collect(rewards)
	elif save_pending:
		_save_position()
	if audio_enabled:
		sound.soil_step() if tool == 2 else sound.click()

func _meadow_state() -> Dictionary:
	return {"inventory": inventory, "trees": meadow.tree_hits, "grass": meadow.cleared_grass.keys()}

func _collect(rewards: Dictionary) -> void:
	var labels := PackedStringArray()
	for key in rewards:
		var amount: int = rewards[key]
		inventory[key] = int(inventory.get(key, 0)) + amount
		labels.append("+%d %s" % [amount, Items.LABELS[key]])
	var result := _save_position()
	_notify("   ·   ".join(labels) if result == OK else "Collected. Saving will retry.")

func _notify(message: String) -> void:
	notice.text = message
	notice_time = 3.2

func _update_action() -> void:
	match fishing.phase:
		Fishing.Phase.BITE:
			action_button.text = "Reel in!"
		Fishing.Phase.CASTING, Fishing.Phase.WAITING:
			action_button.text = "Wait…"
		Fishing.Phase.IDLE:
			var spot: Vector2 = meadow.fishing_target(player.position, player.facing)
			action_button.text = "Fish" if spot.is_finite() else ["Water", "Chop", "Dig"][player.tool.selected]

func _cancel_fishing() -> void:
	fishing.cancel()
	player.tool.show()

func _reel_fish() -> void:
	var roll := randf()
	var fish: String = Items.FISH[0] if roll < 0.50 else Items.FISH[1] if roll < 0.85 else Items.FISH[2]
	var splash := fishing.target
	_cancel_fishing()
	tool_effects.apply(0, splash, false, false)
	_collect({fish: 1})
	_update_action()

func _touch_field_button(at: Vector2) -> bool:
	for button in tool_buttons + [action_button, bag_button]:
		if button.get_global_rect().has_point(at):
			button.pressed.emit()
			return true
	return false

func _show_bag() -> void:
	if screen != Screen.FIELD:
		return
	_cancel_fishing()
	_clear_stick()
	movement = Vector2.ZERO
	player.walking = false
	player.tool.set_process(false)
	screen = Screen.BAG
	_reset_ui()
	var panel := _right_panel(462, 340)
	_pin(panel, Control.PRESET_CENTER, Rect2(-231, -170, 462, 340))
	_label(panel, "Inventory", Vector2(19, 17), 310, 26, INK)
	var close := _button(panel, "Close", Rect2(369, 17, 74, 42), _show_field, true)
	close.focus_mode = Control.FOCUS_NONE
	for i in range(Items.LABELS.size()):
		var key: String = Items.LABELS.keys()[i]
		var at := Vector2(19 + (i % 2) * 216, 72 + floori(i / 2.0) * 57)
		var count: int = inventory.get(key, 0)
		var card := Panel.new()
		card.position = at
		card.size = Vector2(207, 48)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", _box(Color("#e8dcb9"), Color("#c7b98e"), 1, 5))
		panel.add_child(card)
		var icon := Control.new()
		icon.position = Vector2(8, 17)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)
		icon.draw.connect(Items.draw_icon.bind(icon, key))
		_label(card, Items.LABELS[key], Vector2(30, 12), 127, 15, INK)
		var amount := _label(card, str(count), Vector2(153, 12), 45, 15, MUTED if count == 0 else INK)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
