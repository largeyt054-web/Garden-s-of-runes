extends Node2D

enum Phase { IDLE, CASTING, WAITING, BITE }

const CAST_TIME := 0.32
const BITE_TIME := 2.0

var phase := Phase.IDLE
var age := 0.0
var wait_time := 0.0
var start := Vector2.ZERO
var tip := Vector2.ZERO
var target := Vector2.ZERO

func cast(feet: Vector2, facing: Vector2, water: Vector2) -> void:
	start = feet + Vector2(6 if facing.x >= 0 else -6, -11)
	tip = start + facing * 13 + Vector2(0, -9)
	target = water
	age = 0.0
	wait_time = randf_range(1.3, 2.7)
	phase = Phase.CASTING
	queue_redraw()

func advance(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	age += delta
	match phase:
		Phase.CASTING:
			if age >= CAST_TIME:
				age -= CAST_TIME
				phase = Phase.WAITING
		Phase.WAITING:
			if age >= wait_time:
				age -= wait_time
				phase = Phase.BITE
		Phase.BITE:
			if age >= BITE_TIME:
				cancel()
	queue_redraw()

func cancel() -> void:
	phase = Phase.IDLE
	queue_redraw()

func _draw() -> void:
	if phase == Phase.IDLE:
		return
	var bobber := target
	if phase == Phase.CASTING:
		var travel := clampf(age / CAST_TIME, 0.0, 1.0)
		bobber = tip.lerp(target, travel) - Vector2(0, sin(travel * PI) * 13.0)
	elif phase == Phase.BITE:
		bobber.y += sin(age * 30.0) * 2.0
	bobber = bobber.round()
	draw_line(start, tip, Color("#6a4e36"), 2)
	draw_line(tip, bobber, Color("#e8e3c2"), 1)
	if phase != Phase.CASTING:
		var ripple := fmod(age * 12.0, 8.0)
		draw_arc(target, 3.0 + ripple, 0, TAU, 18, Color(0.73, 0.91, 0.86, 0.7 - ripple * 0.07), 1)
	draw_rect(Rect2(bobber - Vector2(1, 2), Vector2(3, 4)), Color("#eee3ba"))
	draw_rect(Rect2(bobber, Vector2(2, 2)), Color("#bc5549"))
	if phase == Phase.BITE:
		draw_rect(Rect2(target + Vector2(0, -15), Vector2(2, 5)), Color("#ffe39a"))
		draw_rect(Rect2(target + Vector2(0, -9), Vector2(2, 2)), Color("#ffe39a"))
