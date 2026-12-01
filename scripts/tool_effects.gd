extends Node2D

var bursts: Array[Dictionary] = []
var patches: Array[Dictionary] = []
var ground := Node2D.new()

func _ready() -> void:
	z_index = 12
	ground.z_as_relative = false
	ground.z_index = 2
	add_child(ground)
	ground.draw.connect(_draw_ground)

func apply(tool: int, target: Vector2, on_soil: bool, on_tree: bool) -> void:
	bursts.append({"tool": tool, "at": target.round(), "age": 0.0,
		"material": on_soil if tool == 2 else on_tree})
	if on_soil and tool != 1:
		patches.append({"tool": tool, "at": target.round(), "life": 18.0 if tool == 0 else 45.0})
		if patches.size() > 48:
			patches.pop_front()

func scatter_leaves(at: Vector2) -> void:
	bursts.append({"tool": 3, "at": at - Vector2(0, 23), "age": 0.0, "material": true})

func _process(delta: float) -> void:
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].age += delta
		if bursts[i].age > 0.7:
			bursts.remove_at(i)
	for i in range(patches.size() - 1, -1, -1):
		patches[i].life -= delta
		if patches[i].life <= 0.0:
			patches.remove_at(i)
	queue_redraw()
	ground.queue_redraw()

func _draw_ground() -> void:
	for patch in patches:
		var color := Color("#463b32") if patch.tool == 0 else Color("#4e3329")
		color.a = minf(1, patch.life / 3.0) * 0.8
		ground.draw_rect(Rect2(patch.at - Vector2(5, 3), Vector2(10, 6)), color)
		if patch.tool == 2:
			for y in [-2, 0, 2]:
				ground.draw_rect(Rect2(patch.at + Vector2(-4, y), Vector2(8, 1)), Color("#a36f4a") * Color(1, 1, 1, color.a))

func _draw() -> void:
	for burst in bursts:
		var age: float = burst.age
		var fade := 1.0 - age / 0.7
		for i in range(9):
			var angle := float(i) * 2.4
			var offset := Vector2(cos(angle) * age * 17, sin(angle) * age * 9 - sin(age / 0.7 * PI) * 7)
			var color := Color("#9fd7d5")
			if burst.tool == 1:
				color = Color("#d5aa70") if burst.material else Color("#f0e2b2")
			elif burst.tool == 2:
				color = Color("#b7895e") if burst.material else Color("#e1cc93")
			elif burst.tool == 3:
				color = Color("#99b86c") if i % 2 == 0 else Color("#609355")
				offset *= 2.5
				offset.y += age * 29.0
			color.a = fade
			draw_rect(Rect2((burst.at + offset).round(), Vector2(1, 3) if burst.tool == 0 else Vector2(2, 1)), color)
