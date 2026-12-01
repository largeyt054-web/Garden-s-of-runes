extends Node2D

const SKIN := ["f3b987", "d69566", "a96647", "754537"]
const HAIR := ["613a34", "352829", "bc6140", "ecd187", "536765"]
const COAT := ["d77958", "477c80", "8f6598", "d5a74e", "66844e"]
const STYLES := ["Crop", "Bob", "Bun", "Curls"]
const INK := Color("#34343c")
const DEFAULT_PROFILE := {"name": "", "skin": 0, "hair": 1, "coat": 0, "style": 2}
const STRIDE := [0, 1, 2, 1, 0, -1, -2, -1]
const LIFT := [0, 1, 1, 0, 0, 0, 0, 0]

var profile := DEFAULT_PROFILE.duplicate()
var facing := Vector2.DOWN
var walking := false
var stage_preview := false
var clock := 0.0
var walk_clock := 0.0
var frame := 0
var last_frame := -1
var last_facing := Vector2.ZERO
var was_walking := false
var tool := preload("res://scripts/hand_tool.gd").new()
var flip := false
var body_y := 0

func _ready() -> void:
	add_child(tool)
	tool.visible = not stage_preview

func _process(delta: float) -> void:
	tool.owner_facing = facing
	if tool.active:
		walking = false
		queue_redraw()
	clock += delta
	if stage_preview:
		var cycle := fmod(clock, 14.0)
		walking = cycle >= 3.0 and cycle < 12.0
		if cycle < 5.3:
			facing = Vector2.DOWN
		elif cycle < 7.6:
			facing = Vector2.RIGHT
		elif cycle < 9.9:
			facing = Vector2.UP
		elif cycle < 12.0:
			facing = Vector2.LEFT
		else:
			facing = Vector2.DOWN
	if walking:
		walk_clock += delta
	else:
		walk_clock = 0.0
	frame = int(walk_clock * 12.0) % 8 if walking else 8 + int(clock * 8.0) % 40
	if frame != last_frame or facing != last_facing or walking != was_walking:
		last_frame = frame
		last_facing = facing
		was_walking = walking
		queue_redraw()

func configure(values: Dictionary) -> void:
	profile = values.duplicate()
	queue_redraw()

func pixel(x: int, y: int, w: int, h: int, color: Color) -> void:
	if flip:
		x = -x - w
	draw_rect(Rect2(x, y + body_y, w, h), color)

func _boot(x: int, y: int, shade: float) -> void:
	var boot := Color("#695442").lightened(shade)
	pixel(x, y - 5, 4, 5, INK)
	pixel(x, y - 5, 3, 3, Color("#647575").lightened(shade))
	pixel(x - 1, y - 2, 5, 3, INK)
	pixel(x, y - 2, 4, 2, boot)
	pixel(x, y, 4, 1, Color("#baa77a"))

func _arm(x: int, offset: int, coat: Color, skin: Color) -> void:
	pixel(x, -14 + offset, 3, 7, INK)
	pixel(x, -14 + offset, 2, 4, coat)
	pixel(x, -10 + offset, 2, 1, coat.lightened(0.25))
	pixel(x, -9 + offset, 2, 2, skin)

func _draw() -> void:
	var skin := Color(SKIN[int(profile.skin)])
	var hair := Color(HAIR[int(profile.hair)])
	var coat := Color(COAT[int(profile.coat)])
	var hair_dark := hair.darkened(0.28)
	var hair_light := hair.lightened(0.20)
	var skin_shadow := skin.darkened(0.19)
	var linen := Color("#eadab2")
	var side := absf(facing.x) > 0.0
	var back := facing.y < 0 and not side
	var stride: int = STRIDE[frame % 8] if walking else 0
	var lift_a: int = LIFT[frame % 8] if walking else 0
	var lift_b: int = LIFT[(frame + 4) % 8] if walking else 0
	var bounce := -1 if walking and frame % 4 == 1 else 0
	var breath := -1 if not walking and frame >= 31 and frame < 42 else 0
	flip = false
	body_y = 0
	pixel(-6, 0, 12, 2, Color(0.08, 0.16, 0.14, 0.33))
	pixel(-4, -1, 8, 4, Color(0.08, 0.16, 0.14, 0.25))
	flip = facing.x < 0
	if side:
		_boot(-3 - stride, -lift_b, -0.07)
		_arm(-3 - stride, 0, coat.darkened(0.18), skin_shadow)
		_boot(-1 + stride, -lift_a, 0.03)
	else:
		_boot(-4, stride - lift_a, -0.03)
		_boot(1, -stride - lift_b, 0.04)

	body_y = bounce + breath
	# Rolled sleeves, a cream gardening apron, and a cross-body seed satchel.
	if not side:
		_arm(-7, -signi(stride), coat.darkened(0.12), skin_shadow)
		_arm(4, signi(stride), coat.lightened(0.10), skin)
	pixel(-5, -15, 10, 9, INK)
	pixel(-4, -15, 8, 8, coat)
	pixel(-4, -14, 2, 5, coat.lightened(0.15))
	pixel(-4, -7, 8, 1, coat.darkened(0.22))
	pixel(-2, -16, 4, 3, skin_shadow)
	if back:
		pixel(-4, -14, 1, 7, linen.darkened(0.15))
		pixel(3, -14, 1, 7, linen)
		pixel(-3, -8, 6, 1, linen)
		pixel(2, -11, 4, 5, Color("#665644"))
		pixel(2, -11, 4, 2, Color("#b69c6a"))
		pixel(3, -9, 1, 1, Color("#eed18d"))
	elif side:
		pixel(2, -14, 2, 7, linen)
		pixel(3, -11, 2, 4, linen.darkened(0.14))
		pixel(-4, -10, 4, 4, Color("#6a5747"))
		pixel(-4, -11, 4, 2, Color("#b69c6a"))
		pixel(-3, -9, 1, 1, Color("#eed18d"))
		_arm(-1 - stride, signi(stride), coat.lightened(0.12), skin)
	else:
		pixel(-3, -14, 1, 4, linen)
		pixel(2, -14, 1, 4, linen)
		pixel(-3, -11, 6, 5, linen)
		pixel(-2, -9, 3, 2, linen.darkened(0.19))
		pixel(-2, -9, 3, 1, linen.lightened(0.13))
		pixel(3, -10, 3, 4, Color("#876a4d"))
		pixel(3, -11, 3, 2, Color("#c2a371"))

	# A wider, rounded head gives the face room for eyes and expressions.
	var head_sway := signi(stride) if walking and frame % 4 == 2 else 0
	body_y += head_sway
	pixel(-4, -30, 8, 1, hair_dark)
	pixel(-6, -29, 12, 2, hair_dark)
	pixel(-7, -27, 14, 8, hair_dark)
	pixel(-6, -28, 12, 9, hair)
	pixel(-4, -29, 8, 2, hair)
	pixel(-4, -28, 7, 1, hair_light)
	pixel(-5, -27, 3, 1, hair_light)
	if back:
		pixel(-6, -22, 12, 4, hair)
		pixel(-4, -19, 8, 2, hair_dark)
		pixel(-4, -23, 1, 3, hair_light)
		pixel(3, -24, 1, 3, hair_dark)
	else:
		pixel(-5, -23, 10, 6, skin_shadow)
		pixel(-4, -24, 8, 8, skin)
		pixel(-3, -16, 6, 1, skin_shadow)
		pixel(-6, -21, 2, 3, skin_shadow)
		pixel(4, -21, 2, 3, skin)
		pixel(-5, -25, 4, 3, hair)
		pixel(-2, -25, 3, 2, hair)
		pixel(2, -25, 3, 2, hair)
		pixel(-6, -24, 2, 4, hair_dark)
		var blink := not walking and frame == 45
		if side:
			pixel(3, -22 if not blink else -21, 1, 2 if not blink else 1, INK)
			pixel(5, -20, 1, 2, skin_shadow)
			pixel(1, -19, 2, 1, skin.lerp(Color("#dd8c79"), 0.38))
		else:
			for eye_x in [-3, 2]:
				pixel(eye_x, -22 if not blink else -21, 2, 2 if not blink else 1, INK)
				if not blink:
					pixel(eye_x, -22, 1, 1, Color("#fff1d2"))
			pixel(-4, -19, 2, 1, skin.lerp(Color("#dd8c79"), 0.40))
			pixel(3, -19, 2, 1, skin.lerp(Color("#dd8c79"), 0.40))
			pixel(0, -18, 1, 1, skin_shadow)

	var hair_swing := signi(stride) if walking else 0
	match int(profile.style):
		1:
			pixel(-7, -23, 2, 7 + hair_swing, hair_dark)
			pixel(5, -24, 2, 8 - hair_swing, hair)
			pixel(5, -23, 1, 5, hair_light)
			if back:
				pixel(-5, -19, 10, 3, hair)
		2:
			pixel(1 + hair_swing, -34, 4, 1, hair_dark)
			pixel(hair_swing, -33, 6, 4, hair_dark)
			pixel(1 + hair_swing, -33, 4, 3, hair)
			pixel(1 + hair_swing, -33, 3, 1, hair_light)
			pixel(1, -30, 4, 1, Color("#dcbf7c"))
		3:
			pixel(-7, -28, 3, 4, hair)
			pixel(-5, -30, 3, 3, hair)
			pixel(0, -31, 4, 3, hair)
			pixel(4, -28, 3, 5, hair)
			pixel(-7, -22, 2, 3, hair_dark)
			pixel(5, -23, 2, 4, hair_dark)
			pixel(-4, -29, 2, 1, hair_light)
			pixel(1, -30, 2, 1, hair_light)
	if tool.active:
		var hand_y := -18 if tool.elapsed < 0.25 and tool.selected != 0 else -12
		pixel(3, hand_y, 3, 4, coat)
		pixel(4, hand_y + 3, 2, 2, skin)
	body_y = 0
	flip = false
