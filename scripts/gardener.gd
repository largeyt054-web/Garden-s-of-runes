extends Node2D

const SKIN := ["f3b987", "d69566", "a96647", "754537"]
const HAIR := ["613a34", "352829", "bc6140", "ecd187", "536765"]
const COAT := ["d77958", "477c80", "8f6598", "d5a74e", "66844e"]
const STYLES := ["Crop", "Bob", "Bun", "Curls"]
const INK := Color("#282a2d")

const DEFAULT_PROFILE := {"name": "", "skin": 0, "hair": 1, "coat": 0, "style": 2}

var profile := DEFAULT_PROFILE.duplicate()
var facing := Vector2.DOWN
var walking := false
var stage_preview := false
var clock := 0.0
var frame := 0
var last_frame := -1

func _process(delta: float) -> void:
	clock += delta
	if stage_preview:
		var cycle := fmod(clock, 9.0)
		facing = Vector2.RIGHT if cycle > 3.8 and cycle < 5.2 else Vector2.LEFT if cycle > 6.0 and cycle < 7.4 else Vector2.DOWN
		walking = facing != Vector2.DOWN
	frame = int(clock * 10.0) % 8 if walking else 8 + int(clock * 4.0) % 12
	if frame != last_frame:
		last_frame = frame
		queue_redraw()

func configure(values: Dictionary) -> void:
	profile = values.duplicate()
	queue_redraw()

func pixel(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)

func _draw() -> void:
	var skin := Color(SKIN[int(profile.skin)])
	var hair := Color(HAIR[int(profile.hair)])
	var coat := Color(COAT[int(profile.coat)])
	var dark := hair.darkened(0.27)
	var lit := hair.lightened(0.23)
	var shadow_skin := skin.darkened(0.20)
	var boots := Color("#553d39")
	var trousers := Color("#3d4c50")
	var walk_step := 0
	if walking:
		walk_step = [0, -1, -2, -1, 0, 1, 2, 1][frame % 8]
	var bob := -1 if (walking and frame % 4 == 2) or (not walking and frame >= 16) else 0
	var side := absi(roundi(facing.x)) > 0
	var back := facing.y < 0 and not side
	var turn := roundi(facing.x)
	if stage_preview:
		pixel(-9, 0, 18, 3, Color(0.07, 0.16, 0.13, 0.36))
		pixel(-6, -1, 12, 5, Color(0.07, 0.16, 0.13, 0.42))
	else:
		pixel(-6, 0, 12, 2, Color(0.07, 0.16, 0.13, 0.40))
		pixel(-4, -1, 8, 4, Color(0.07, 0.16, 0.13, 0.40))

	var leg_shift := signi(walk_step) if side else 0
	pixel(-4 - leg_shift, -5 + walk_step, 4, 5, trousers)
	pixel(1 + leg_shift, -5 - walk_step, 4, 5, trousers.lightened(0.12))
	pixel(-5 - leg_shift, -2 + walk_step, 5, 2, boots)
	pixel(1 + leg_shift, -2 - walk_step, 5, 2, boots.lightened(0.09))
	pixel(-6, -12 + bob, 12, 7, INK)
	pixel(-5, -12 + bob, 10, 6, coat)
	pixel(-4, -7 + bob, 8, 2, coat.darkened(0.22))
	pixel(-7, -11 + bob + signi(walk_step), 3, 5, coat.darkened(0.19))
	pixel(5, -11 + bob - signi(walk_step), 3, 5, coat.lightened(0.22))
	pixel(-7, -7 + bob + signi(walk_step), 2, 2, shadow_skin)
	pixel(6, -7 + bob - signi(walk_step), 2, 2, skin)
	pixel(-4, -11 + bob, 2, 1, coat.lightened(0.39))
	if back:
		pixel(-3, -11 + bob, 6, 5, Color("#6a5246"))
		pixel(-2, -11 + bob, 4, 3, Color("#b59262"))
		pixel(0, -8 + bob, 1, 1, Color("#efcb85"))
	else:
		pixel(-3 + turn, -11 + bob, 7 - absi(turn), 2, Color("#f1d899"))
		pixel(1 + turn, -9 + bob, 2, 2, Color("#dcb274"))
		pixel(-1, -7 + bob, 1, 1, Color("#eed9a4"))

	var x := turn
	var y := bob
	pixel(-5 + x, -25 + y, 10, 13, dark)
	pixel(-6 + x, -23 + y, 12, 10, dark)
	pixel(-4 + x, -26 + y, 8, 2, dark)
	pixel(-5 + x, -24 + y, 10, 10, hair)
	pixel(-4 + x, -24 + y, 6, 1, lit)
	if not back:
		pixel(-4 + x, -20 + y, 8, 7, skin)
		pixel(-3 + x, -14 + y, 6, 2, shadow_skin)
		pixel(-5 + x, -17 + y, 2, 2, shadow_skin)
		pixel(4 + x, -17 + y, 1, 2, skin)
		pixel(-4 + x, -21 + y, 5, 2, hair)
		pixel(-5 + x, -21 + y, 2, 4, hair)
		var blink := frame == 18 or frame == 19
		if not side or turn < 0:
			pixel(-2 + x + turn, -18 + y + int(blink), 1, 1 if blink else 2, INK)
		if not side or turn > 0:
			pixel(2 + x + turn, -18 + y + int(blink), 1, 1 if blink else 2, INK)
		pixel(-3 + x, -15 + y, 2, 1, Color("#d9857a").lerp(skin, 0.40))
		pixel(2 + x, -15 + y, 2, 1, Color("#d9857a").lerp(skin, 0.40))
		pixel(x + turn, -15 + y, 1, 1, shadow_skin)
	match int(profile.style):
		1:
			pixel(-6 + x, -20 + y, 2, 9, dark)
			pixel(4 + x, -21 + y, 2, 10, hair)
			pixel(-5 + x, -21 + y, 1, 7, lit)
		2:
			pixel(2 + x, -29 + y, 5, 4, dark)
			pixel(3 + x, -29 + y, 3, 3, hair)
			pixel(3 + x, -26 + y, 3, 1, Color("#e6bc71"))
		3:
			pixel(-6 + x, -23 + y, 3, 4, hair)
			pixel(-4 + x, -26 + y, 3, 3, hair)
			pixel(1 + x, -27 + y, 3, 4, hair)
			pixel(4 + x, -23 + y, 3, 5, dark)
			pixel(-5 + x, -23 + y, 2, 1, lit)
			pixel(2 + x, -25 + y, 2, 1, lit)
