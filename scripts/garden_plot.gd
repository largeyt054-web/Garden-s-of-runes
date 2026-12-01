extends Node2D

const BOUNDS := Rect2(330, 286, 88, 58)
const SOIL := Rect2(335, 291, 78, 46)
const MARK_LIFETIME := 9.0

var marks: Array[Vector4] = []
var crumbs: Array[Vector4] = []
var effects := Node2D.new()
var step_distance := 0.0
var left_foot := false

func _ready() -> void:
	effects.z_index = 1
	add_child(effects)
	effects.draw.connect(_draw_effects)

func contains(at: Vector2) -> bool:
	return SOIL.has_point(at)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 246
	draw_rect(Rect2(BOUNDS.position + Vector2(-2, 4), BOUNDS.size + Vector2(4, 3)), Color("#3d6547"))
	draw_rect(BOUNDS, Color("#4c382e"))
	draw_rect(SOIL, Color("#75503b"))
	# Long furrows catch light along one edge and shade along the other.
	for y in range(295, 335, 8):
		draw_rect(Rect2(337, y, 74, 3), Color("#5d3d30"))
		draw_rect(Rect2(338, y + 3, 73, 2), Color("#926247"))
		draw_rect(Rect2(339, y + 5, 70, 1), Color("#a36f4a"))
	for i in range(210):
		var at := Vector2(rng.randi_range(336, 411), rng.randi_range(292, 335))
		var color := Color("#b17d52") if i % 4 == 0 else Color("#634331")
		draw_rect(Rect2(at, Vector2(1 + i % 2, 1)), color)
	# Chunky warm boards with grain, joints, and iron nail heads.
	for board in [Rect2(330, 286, 88, 5), Rect2(330, 337, 88, 7),
		Rect2(330, 291, 5, 46), Rect2(413, 291, 5, 46)]:
		draw_rect(board, Color("#aa784b"))
		draw_rect(Rect2(board.position, Vector2(board.size.x, 1)), Color("#ddb577"))
		draw_rect(Rect2(board.position + Vector2(0, board.size.y - 2), Vector2(board.size.x, 2)), Color("#704b34"))
	for x in [331, 414]:
		draw_rect(Rect2(x, 292, 1, 42), Color("#c5925a"))
		draw_rect(Rect2(x + 2, 303, 1, 16), Color("#835836"))
	for y in [288, 339]:
		for x in [339, 366, 393]:
			draw_rect(Rect2(x, y, 15, 1), Color("#875a39"))
		draw_rect(Rect2(372, y - 1, 1, 3), Color("#704b34"))
	for at in [Vector2(332, 288), Vector2(415, 288), Vector2(332, 339), Vector2(415, 339)]:
		draw_rect(Rect2(at, Vector2(2, 2)), Color("#4a4941"))
		draw_rect(Rect2(at, Vector2.ONE), Color("#c8c0a1"))

func react(at: Vector2, heading: Vector2, distance: float) -> void:
	if not contains(at):
		step_distance = 0.0
		return
	step_distance += distance
	if step_distance < 15.0:
		return
	step_distance -= 15.0
	left_foot = not left_foot
	var foot := (at + heading.orthogonal() * (2.0 if left_foot else -2.0)).round()
	if not SOIL.grow(-3).has_point(foot):
		return
	marks.append(Vector4(foot.x, foot.y, heading.angle(), MARK_LIFETIME))
	for i in range(6):
		var angle := heading.angle() + PI + randf_range(-1.2, 1.2)
		crumbs.append(Vector4(foot.x, foot.y, angle, 0.55))
	if marks.size() > 40:
		marks.pop_front()

func _process(delta: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		marks[i].w -= delta
		if marks[i].w <= 0.0:
			marks.remove_at(i)
	for i in range(crumbs.size() - 1, -1, -1):
		crumbs[i].w -= delta
		if crumbs[i].w <= 0.0:
			crumbs.remove_at(i)
	effects.queue_redraw()

func _draw_effects() -> void:
	for mark in marks:
		var at := Vector2(mark.x, mark.y)
		var heading := Vector2.from_angle(mark.z)
		var side := heading.orthogonal()
		var fade := minf(1.0, mark.w / 3.0)
		var shadow := Color("#3e2c26")
		shadow.a = fade * 0.70
		effects.draw_set_transform(at, mark.z)
		effects.draw_rect(Rect2(-2, -1, 4, 2), shadow)
		effects.draw_rect(Rect2(1, -1, 1, 2), Color(0.73, 0.51, 0.33, fade * 0.6))
		effects.draw_set_transform(Vector2.ZERO)
		var age := MARK_LIFETIME - mark.w
		if age < 0.45:
			var spread := 2.0 + age * 10.0
			for direction in [side, -side]:
				var p: Vector2 = (at + direction * spread).round()
				effects.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.77, 0.58, 0.39, (1.0 - age / 0.45) * 0.45))
	for crumb in crumbs:
		var age := 0.55 - crumb.w
		var at := Vector2(crumb.x, crumb.y) + Vector2.from_angle(crumb.z) * age * 15.0
		at.y -= sin(age / 0.55 * PI) * 4.0
		if SOIL.has_point(at):
			effects.draw_rect(Rect2(at.round(), Vector2(2, 1)), Color(0.77, 0.54, 0.34, minf(1.0, crumb.w * 4)))
