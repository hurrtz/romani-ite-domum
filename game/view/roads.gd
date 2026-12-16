extends Node2D

const G = preload("../core/grid.gd")
var model
var drawn_revision := -1

func refresh(town) -> void:
	if model != town or drawn_revision != town.revision:
		model = town
		drawn_revision = town.revision
		queue_redraw()

func _draw() -> void:
	if not model:
		return
	var roads: Dictionary = model.s.roads
	var segments := []
	for cell in roads:
		for step in G.STEPS:
			var n: int = cell + step
			if (roads.has(n) and step > 0) or model.s.sites.has(n):
				segments.append([G.pos(cell), G.pos(n)])
	var rng := RandomNumberGenerator.new()
	rng.seed = model.s.seed
	for pair in [[24, "758538"], [21, "a58240"], [18, "bc8946"], [15, "d99f55"], [11, "e6b365"]]:
		var color := Color(pair[1])
		for segment in segments:
			var a: Vector2 = segment[0]
			var b: Vector2 = segment[1]
			draw_line(a, b, color, pair[0] * 0.75)
		for cell in roads:
			draw_circle(G.pos(cell), pair[0] * 0.39, color)
	for segment in segments:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		for i in 115:
			var point := a.lerp(b, rng.randf())
			var off := rng.randf_range(-10, 10)
			var color := Color("bd884977") if rng.randf() > 0.47 else Color("ffdb8d9f")
			if absf(off) > 8:
				color = Color("849036ab")
			if absf(off) < 6 and rng.randf() > 0.96:
				color = Color("94633b7a")
			draw_rect(Rect2((point + Vector2(0, off)).round(), Vector2(rng.randi_range(1, 4), 1)), color)
