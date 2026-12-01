extends Node2D

signal impact(tool: int)

const NAMES := ["Watering can", "Axe", "Hoe"]
const DURATION := [0.85, 0.65, 0.72]
var selected := 0
var active := false
var elapsed := 0.0
var hit := false
var heading := Vector2.DOWN
var owner_facing := Vector2.DOWN

func use(facing: Vector2) -> void:
	if active:
		return
	heading = facing
	elapsed = 0.0
	hit = false
	active = true
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		heading = owner_facing
		z_index = -1 if heading.y < 0 else 1
		queue_redraw()
		return
	elapsed += delta
	if not hit and elapsed >= DURATION[selected] * 0.48:
		hit = true
		impact.emit(selected)
	if elapsed >= DURATION[selected]:
		active = false
	z_index = -1 if heading.y < 0 else 1
	queue_redraw()

func _draw() -> void:
	var progress: float = clampf(elapsed / DURATION[selected], 0, 1) if active else 0.0
	var side := -1.0 if heading.x < 0 else 1.0
	var grip := Vector2(6 * side, -10)
	var angle := 0.2 * side
	if heading.y < 0:
		grip = Vector2(5, -17)
	if active:
		if selected == 0:
			grip += Vector2(heading.x * 4, -2 + heading.y * 2)
			angle = side * sin(progress * PI) * 0.8
		else:
			var swing := smoothstep(0.0, 0.48, progress)
			var recover := smoothstep(0.66, 1.0, progress)
			angle = side * lerpf(-1.9, 0.9, swing - recover)
			grip += Vector2(heading.x * sin(progress * PI) * 6, -sin(progress * PI) * 3)
	draw_set_transform(grip.round(), angle, Vector2(side, 1))
	var outline := Color("#34343c")
	var wood := Color("#bf925d")
	var steel := Color("#b5c5b8")
	if selected == 0:
		draw_rect(Rect2(-4, -6, 8, 8), outline)
		draw_rect(Rect2(-3, -5, 6, 6), Color("#5d9c99"))
		draw_rect(Rect2(-2, -4, 3, 1), Color("#a5ceba"))
		draw_rect(Rect2(-6, -5, 2, 6), outline)
		draw_rect(Rect2(-5, -4, 2, 4), Color("#6aaba3"))
		draw_rect(Rect2(3, -3, 4, 2), outline)
		draw_rect(Rect2(6, -5, 2, 3), Color("#8ab9a6"))
		draw_rect(Rect2(-2, -8, 4, 2), outline)
		draw_rect(Rect2(-1, -7, 2, 1), Color("#8ab9a6"))
		if active and progress > 0.22 and progress < 0.8:
			for i in range(5):
				var drop := fposmod(progress * 23 + i * 2.8, 11)
				draw_rect(Rect2(9 + i % 2, -3 + drop, 1, 2), Color("#a8ded6"))
	else:
		draw_rect(Rect2(-1, -13, 3, 17), outline)
		draw_rect(Rect2(0, -12, 1, 15), wood)
		if selected == 1:
			draw_rect(Rect2(-2, -13, 8, 6), outline)
			draw_rect(Rect2(1, -12, 4, 4), steel)
			draw_rect(Rect2(4, -12, 2, 4), Color("#e1e4ce"))
			draw_rect(Rect2(-2, -12, 2, 3), Color("#7d918c"))
		else:
			draw_rect(Rect2(-3, -14, 9, 4), outline)
			draw_rect(Rect2(-2, -13, 7, 2), steel)
			draw_rect(Rect2(3, -12, 3, 4), Color("#7d918c"))
	draw_rect(Rect2(-2, -1, 4, 3), Color("#d39d74"))
	draw_set_transform(Vector2.ZERO)
