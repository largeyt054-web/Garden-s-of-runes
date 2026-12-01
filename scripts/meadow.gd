extends Node2D

const GardenPlot := preload("res://scripts/garden_plot.gd")
const GRASS_SHADER := preload("res://shaders/grass.gdshader")
const SIZE := Vector2(704, 432)
const SPAWN := Vector2(350, 217)
const POOL := Vector2(540, 147)
const BASIN := Vector2(76, 48)
const TREES := [Vector2(70, 91), Vector2(102, 70), Vector2(134, 89), Vector2(197, 50),
	Vector2(377, 67), Vector2(403, 55), Vector2(620, 79), Vector2(664, 100),
	Vector2(81, 345), Vector2(118, 357), Vector2(169, 396), Vector2(458, 366),
	Vector2(496, 390), Vector2(592, 343), Vector2(664, 350)]
const STONES := [Vector2(296, 240), Vector2(398, 200), Vector2(452, 185), Vector2(312, 277), Vector2(246, 165)]
const GREENS := [Color("#538656"), Color("#5d935b"), Color("#60965c"),
	Color("#65985d"), Color("#568951"), Color("#4a7c50")]
const BLADES := [Color("#88ab62"), Color("#719e56"), Color("#9bbb6d"), Color("#669251")]
const FLOWERS := [Color("#f5d992"), Color("#efad9a"), Color("#c8b3e1"), Color("#e8e4ae")]

var plot := GardenPlot.new()
var tree_hits: Array[int] = []
var cleared_grass := {}
var grass_ids: Array[Vector2i] = []
var grass_positions := PackedVector2Array()
var grass_mesh: MultiMesh
var grass: ShaderMaterial
var foreground_grass: ShaderMaterial
var dust := Node2D.new()
var clock := 0.0
var particles: Array[Vector4] = []
var wakes := PackedVector3Array()
var wake_index := 0
var step_distance := 0.0

func _ready() -> void:
	wakes.resize(8)
	tree_hits.resize(TREES.size())
	plot.z_index = 1
	add_child(plot)
	var background := _grass_layer()
	add_child(background)
	var foreground := MultiMeshInstance2D.new()
	foreground.multimesh = background.multimesh
	foreground.texture = background.texture
	foreground_grass = grass.duplicate()
	foreground_grass.set_shader_parameter("foreground", true)
	foreground.material = foreground_grass
	foreground.z_index = 10
	add_child(foreground)
	dust.z_index = 11
	add_child(dust)
	dust.draw.connect(_draw_dust)
	set_process(true)

func path_y(x: float) -> float:
	return 224.0 + sin(x * 0.0105 + 0.6) * 27.0 + sin(x * 0.023 + 1.7) * 9.0

func water_distance(at: Vector2) -> float:
	return ((at - POOL) / BASIN).length()

func can_walk(at: Vector2) -> bool:
	if not Rect2(Vector2(15, 20), SIZE - Vector2(30, 34)).has_point(at):
		return false
	if water_distance(at) < 1.04:
		return false
	for i in range(TREES.size()):
		if tree_hits[i] < 3 and at.distance_squared_to(TREES[i]) < 73.0:
			return false
	return true

func terrain_at(at: Vector2) -> Color:
	var sweep := sin(at.x * 0.026 + sin(at.y * 0.032)) + cos(at.y * 0.051 + sin(at.x * 0.041))
	var d := absf(at.y - path_y(at.x))
	if d < 12.0 + sin(at.x * 0.07) * 2.0:
		return Color("#ba9d65").lerp(Color("#9c8756"), (sweep + 2.0) * 0.16)
	if d < 16.0 + sin(at.x * 0.05) * 1.6:
		return Color("#879253").lerp(Color("#99a064"), (sweep + 2.0) * 0.19)
	return GREENS[clampi(int((sweep + 2.0) * 1.42), 0, GREENS.size() - 1)]

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	draw_rect(Rect2(Vector2(-160, -160), SIZE + Vector2(320, 320)), Color("#315e49"))
	for y in range(0, int(SIZE.y), 4):
		var run_start := 0
		var previous := terrain_at(Vector2(0, y))
		for x in range(4, int(SIZE.x) + 4, 4):
			var color := terrain_at(Vector2(x, y))
			if color != previous or x == int(SIZE.x):
				draw_rect(Rect2(run_start, y, x - run_start, 4), previous)
				previous = color
				run_start = x

	for i in range(4500):
		var at := Vector2(rng.randi_range(1, int(SIZE.x) - 3), rng.randi_range(1, int(SIZE.y) - 3))
		if water_distance(at) > 1.09:
			var color := terrain_at(at)
			color = color.lightened(0.13) if i % 3 == 0 else color.darkened(0.12)
			draw_rect(Rect2(at, Vector2(rng.randi_range(1, 4), 1)), color)

	_draw_pool(rng)
	for i in range(TREES.size()):
		var tree: Vector2 = TREES[i]
		var tree_rng := RandomNumberGenerator.new()
		tree_rng.seed = 2250 + i
		if tree_hits[i] < 3:
			_draw_tree(tree, tree_rng)
		else:
			_draw_stump(tree)
	for i in range(128):
		var center := Vector2(rng.randi_range(9, 693), rng.randi_range(20, 415))
		if absf(center.y - path_y(center.x)) > 21.0 and water_distance(center) > 1.11 and not GardenPlot.BOUNDS.grow(9).has_point(center):
			var color: Color = FLOWERS[i % FLOWERS.size()]
			for j in range(1 + i % 4):
				var at := center + Vector2(rng.randi_range(-6, 6), rng.randi_range(-4, 5))
				draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 3)), Color("#427752"))
				draw_rect(Rect2(at + Vector2(-1, 0), Vector2(3, 1)), color)
				draw_rect(Rect2(at + Vector2(0, -1), Vector2(1, 3)), color)
				draw_rect(Rect2(at, Vector2.ONE), Color("#e6b461"))
	for at in STONES:
		_draw_stone(at)

func _draw_pool(rng: RandomNumberGenerator) -> void:
	for y in range(-52, 54, 2):
		var slope := float(y) / 54.0
		var half_width := floori(sqrt(1.0 - slope * slope) * (80.0 + sin(y * 0.13) * 1.3))
		var at := POOL + Vector2(-half_width, y)
		draw_rect(Rect2(at, Vector2(half_width * 2, 2)), Color("#85a364"))
		if absf(y) < 48:
			draw_rect(Rect2(at + Vector2(4, 0), Vector2(maxi(0, half_width * 2 - 8), 2)), Color("#396e69"))
		if absf(y) < 43:
			var water := Color("#4d857d").lerp(Color("#6d9d89"), (y + 43.0) / 86.0)
			draw_rect(Rect2(at + Vector2(8, 0), Vector2(maxi(0, half_width * 2 - 17), 2)), water)
	for i in range(88):
		var at := POOL + Vector2(rng.randi_range(-70, 70), rng.randi_range(-40, 40))
		if water_distance(at) < 0.89:
			draw_rect(Rect2(at, Vector2(rng.randi_range(2, 10), 1)), Color("#84ad96") if i % 3 == 0 else Color("#609689"))
	for at in [POOL + Vector2(-40, 21), POOL + Vector2(17, 26), POOL + Vector2(11, 33), POOL + Vector2(44, -15)]:
		draw_rect(Rect2(at, Vector2(8, 3)), Color("#326f5d"))
		draw_rect(Rect2(at + Vector2(1, -1), Vector2(6, 3)), Color("#80a35f"))
		draw_rect(Rect2(at + Vector2(3, -3), Vector2(2, 2)), Color("#edc2a0"))

func _draw_tree(at: Vector2, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(at + Vector2(-18, -3), Vector2(39, 9)), Color("#447451"))
	draw_rect(Rect2(at + Vector2(-4, -26), Vector2(8, 27)), Color("#634d3d"))
	draw_rect(Rect2(at + Vector2(-3, -19), Vector2(3, 19)), Color("#8d7048"))
	draw_rect(Rect2(at + Vector2(-6, -2), Vector2(14, 3)), Color("#5d5740"))
	var shade := Color("#2d634c")
	var leaf := Color("#3d7853")
	var light := Color("#578a55")
	for part in [Rect2(-21, -32, 41, 12), Rect2(-17, -38, 35, 21), Rect2(-10, -43, 21, 29), Rect2(-24, -27, 45, 6)]:
		draw_rect(Rect2(at + part.position, part.size), shade)
	for part in [Rect2(-21, -33, 38, 8), Rect2(-15, -39, 29, 13), Rect2(-8, -42, 18, 12), Rect2(-12, -30, 30, 12)]:
		draw_rect(Rect2(at + part.position, part.size), leaf)
	for i in range(36):
		var p := at + Vector2(rng.randi_range(-15, 12), rng.randi_range(-37, -22))
		draw_rect(Rect2(p, Vector2(rng.randi_range(1, 5), 1)), light if i % 3 == 0 else shade)

func _draw_stone(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-8, 8), Vector2(17, 3)), Color("#497450"))
	draw_rect(Rect2(at + Vector2(-6, -9), Vector2(12, 19)), Color("#697a6d"))
	draw_rect(Rect2(at + Vector2(-4, -13), Vector2(8, 19)), Color("#8b9b80"))
	draw_rect(Rect2(at + Vector2(-4, -9), Vector2(2, 15)), Color("#a5aa87"))
	draw_polyline(PackedVector2Array([at + Vector2(-1, -4), at + Vector2(2, -1), at + Vector2(-1, 3), at + Vector2(-1, 5)]), Color("#e5d893"), 1.0)
	draw_rect(Rect2(at + Vector2(-7, 7), Vector2(5, 2)), Color("#65965c"))

func _grass_layer() -> MultiMeshInstance2D:
	var texture_image := Image.create_empty(12, 13, false, Image.FORMAT_RGBA8)
	var bases := [4, 5, 6, 7, 8]
	var heights := [6, 9, 7, 10, 5]
	for blade in range(bases.size()):
		for i in range(heights[blade]):
			var x: int = bases[blade] + roundi((blade - 2) * i * 0.20)
			var tint := 0.53 + 0.44 * float(i) / float(heights[blade])
			texture_image.set_pixel(x, 12 - i, Color(tint * 0.90, tint, tint * 0.80))
			if i < 3 and x < 11:
				texture_image.set_pixel(x + 1, 12 - i, Color(tint * 0.8, tint * 0.88, tint * 0.69))

	var layer := MultiMeshInstance2D.new()
	layer.texture = ImageTexture.create_from_image(texture_image)
	grass = ShaderMaterial.new()
	grass.shader = GRASS_SHADER
	layer.material = grass
	var quad := []
	quad.resize(Mesh.ARRAY_MAX)
	quad[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-6, -13, 0), Vector3(6, -13, 0), Vector3(6, 0, 0), Vector3(-6, 0, 0)
	])
	quad[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN
	])
	quad[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, quad)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1806
	var transforms: Array[Transform2D] = []
	var colors := PackedColorArray()
	for y in range(12, int(SIZE.y) - 4, 5):
		for x in range(5, int(SIZE.x) - 4, 6):
			var at := Vector2(x + rng.randi_range(-3, 3), y + rng.randi_range(-2, 2))
			var d := absf(at.y - path_y(at.x))
			var density := 0.55 + sin(at.y * 0.098 + cos(at.x * 0.071) * 2.0) * 0.26
			# Leave room for the whole tuft and its animated sway.
			if water_distance(at) < 1.20 or d < 27.0 or GardenPlot.BOUNDS.grow(12).has_point(at) or rng.randf() > density:
				continue
			var blocked := false
			for tree in TREES:
				if Rect2(tree + Vector2(-32, -49), Vector2(64, 69)).has_point(at):
					blocked = true
					break
			if not blocked:
				for stone in STONES:
					if Rect2(stone + Vector2(-17, -19), Vector2(34, 39)).has_point(at):
						blocked = true
						break
			if blocked:
				continue
			var height := rng.randf_range(0.54, 1.15)
			var width := rng.randf_range(0.65, 1.06)
			grass_ids.append(Vector2i(x, y))
			grass_positions.append(at)
			transforms.append(Transform2D(Vector2(width, 0), Vector2(0, height), at))
			colors.append(BLADES[rng.randi_range(0, BLADES.size() - 1)])

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform_2d(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	grass_mesh = multimesh
	layer.multimesh = multimesh
	return layer

func react(at: Vector2, heading: Vector2, distance: float, intensity: float) -> bool:
	plot.react(at, heading, distance)
	for material in [grass, foreground_grass]:
		material.set_shader_parameter("feet", to_global(at))
		material.set_shader_parameter("direction", heading)
		material.set_shader_parameter("stride", intensity)
	step_distance += distance
	if step_distance < 6.0:
		return false
	step_distance -= 6.0
	var point := to_global(at)
	wakes[wake_index] = Vector3(point.x, point.y, 1.0)
	wake_index = (wake_index + 1) % wakes.size()
	if absf(at.y - path_y(at.x)) > 15.0 and not GardenPlot.BOUNDS.has_point(at):
		for i in range(3):
			var side := heading.orthogonal() * randf_range(-4.0, 4.0)
			var p := at + side - heading * randf_range(0.0, 3.0)
			particles.append(Vector4(p.x, p.y, randf_range(0.0, TAU), randf_range(0.30, 0.58)))
	return true

func _process(delta: float) -> void:
	clock += delta
	for i in range(wakes.size()):
		wakes[i].z = maxf(0.0, wakes[i].z - delta * 1.5)
	grass.set_shader_parameter("wakes", wakes)
	foreground_grass.set_shader_parameter("wakes", wakes)
	for i in range(particles.size() - 1, -1, -1):
		particles[i].w -= delta
		if particles[i].w <= 0.0:
			particles.remove_at(i)
	dust.queue_redraw()

func _draw_dust() -> void:
	for p in particles:
		var age := 0.58 - p.w
		var kick := Vector2.from_angle(p.z) * age * 12.0
		var at := (Vector2(p.x, p.y) + kick + Vector2(0, -sin(age * PI) * 5.0)).round()
		dust.draw_rect(Rect2(at, Vector2(2, 1)), Color(0.83, 0.84, 0.49, minf(1.0, p.w * 4.0)))
	for i in range(29):
		var phase := i * 3.72
		var at := Vector2(24 + fposmod(i * 83.8 + clock * (7.0 + i % 3), 655.0),
			32 + fposmod(i * 31.7, 365.0) + sin(clock * 1.14 + phase) * 8.0).round()
		var alpha := (sin(clock * 1.8 + phase) + 1.0) * 0.27
		dust.draw_rect(Rect2(at, Vector2(2, 1)), Color(0.98, 0.92, 0.65, alpha))

func _draw_stump(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-7, -1), Vector2(14, 4)), Color("#45714d"))
	draw_rect(Rect2(at + Vector2(-5, -5), Vector2(10, 7)), Color("#694b35"))
	draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 4)), Color("#c59862"))
	draw_rect(Rect2(at + Vector2(-3, -5), Vector2(5, 2)), Color("#936a48"))
	draw_rect(Rect2(at + Vector2(-2, -5), Vector2(3, 1)), Color("#e1b478"))

func restore_harvests(trees: Array, grass_cells: Array) -> void:
	for i in range(mini(trees.size(), TREES.size())):
		if trees[i] is int:
			tree_hits[i] = clampi(trees[i], 0, 3)
	for cell in grass_cells:
		if cell is Vector2i:
			cleared_grass[cell] = true
	for i in range(grass_ids.size()):
		if cleared_grass.has(grass_ids[i]):
			_hide_grass(i)
	queue_redraw()

func chop_tree(at: Vector2, facing: Vector2) -> int:
	var chosen := -1
	var closest := 21.0
	for i in range(TREES.size()):
		var offset: Vector2 = TREES[i] - at
		var distance := offset.length()
		if tree_hits[i] < 3 and offset.dot(facing) >= 3.0 and distance < closest:
			chosen = i
			closest = distance
	if chosen >= 0:
		tree_hits[chosen] += 1
		if tree_hits[chosen] == 3:
			queue_redraw()
	return chosen

func clear_grass(at: Vector2, facing: Vector2) -> Vector2:
	var target := at + facing * 13.0
	var nearest := -1
	var distance := 64.0
	for i in range(grass_ids.size()):
		if cleared_grass.has(grass_ids[i]):
			continue
		var origin := grass_positions[i]
		var distance_squared := origin.distance_squared_to(target)
		if (origin - at).dot(facing) > 2.0 and distance_squared < distance:
			distance = distance_squared
			nearest = i
	if nearest < 0:
		return Vector2.INF
	var center := grass_positions[nearest]
	for i in range(grass_ids.size()):
		if cleared_grass.has(grass_ids[i]):
			continue
		if grass_positions[i].distance_squared_to(center) <= 36.0:
			cleared_grass[grass_ids[i]] = true
			_hide_grass(i)
	return center

func _hide_grass(index: int) -> void:
	# Both draw layers share this mesh. Collapse the tuft in both passes.
	var origin := grass_positions[index]
	grass_mesh.set_instance_transform_2d(index, Transform2D(Vector2.ZERO, Vector2.ZERO, origin))

func fishing_target(at: Vector2, facing: Vector2) -> Vector2:
	if water_distance(at) > 1.55:
		return Vector2.INF
	for distance in range(18, 37, 3):
		var spot := at + facing * distance
		if water_distance(spot) <= 0.84:
			return spot
	return Vector2.INF
