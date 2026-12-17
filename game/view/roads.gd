extends Node2D

const Doors = preload("doors.gd")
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
	boundary()
	var roads: Dictionary = model.s.roads
	var segments := []
	for cell in roads:
		for step in G.ROADS:
			var n: int = cell + step
			if model.sections.owner.has(G.edge(cell,n)) and (step > 0 or model.s.sites.has(n)):
				var end:=G.pos(n)
				if model.s.sites.has(n):end+=Doors.entry(model.s,n)*.76
				segments.append([G.pos(cell),end])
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
		var side:=(b-a).orthogonal().normalized()
		for i in roundi(a.distance_to(b)*1.6):
			var point := a.lerp(b, rng.randf())
			var off := rng.randf_range(-10, 10)
			var color := Color("bd884977") if rng.randf() > 0.47 else Color("ffdb8d9f")
			if absf(off) > 8:
				color = Color("849036ab")
			if absf(off) < 6 and rng.randf() > 0.96:
				color = Color("94633b7a")
			draw_rect(Rect2((point+side*off).round(), Vector2(rng.randi_range(1, 4), 1)), color)
	for cell in model.s.paving:
		var here := G.pos(cell)
		draw_circle(here,8,Color("636355"))
		for step in G.ROADS:
			var other: int = cell + step
			if model.sections.owner.has(G.edge(cell,other)):
				stone_lane(here,here.lerp(G.pos(other),0.5),rng)
		paver(here,Color("d4c6a9"))

	for key in model.s.fortified:
		var a := G.pos(floori(key / float(G.COUNT)))
		var b := G.pos(key % G.COUNT)
		stone_lane(a,a.lerp(b,0.5),rng)
		stone_lane(b,b.lerp(a,0.5),rng)
		var side := (b-a).orthogonal().normalized() * 8.5
		for delta in [side,-side]:
			draw_dashed_line(a+delta,b+delta,Color("52493aca"),3,5)
			draw_dashed_line(a+delta-Vector2(0,1),b+delta-Vector2(0,1),Color("ebcc8d"),1.5,5)

func boundary() -> void:
	var corners := [Vector2(0,-32),Vector2(64,0),Vector2(0,32),Vector2(-64,0)]
	var accent := Color(model.Communities.ACCENTS[model.s.culture])
	for n in model.territory:
		var origin := G.pos(n)
		for i in 4:
			var side: int = [-G.SIDE,1,G.SIDE,-1][i]
			if model.territory.has(n+side) or not model.s.land.has(n+side):
				continue
			var a: Vector2 = origin+corners[i]
			var b: Vector2 = origin+corners[(i+1)%4]
			var peg := a.lerp(b,0.5)
			draw_dashed_line(a,b,Color("d4d1839e"),1.4,6)
			draw_line(peg,peg+Vector2(7,1),Color("37413374"),4)
			draw_rect(Rect2(peg-Vector2(3,10),Vector2(7,11)),Color("4e503c"))
			draw_rect(Rect2(peg-Vector2(2,9),Vector2(3,9)),Color("daba7e"))
			draw_rect(Rect2(peg-Vector2(3,8),Vector2(7,4)),accent)
			draw_rect(Rect2(peg-Vector2(2,10),Vector2(5,2)),Color("ffedac"))

func stone_lane(a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	draw_line(a,b,Color("625c4e"),14)
	draw_line(a,b,Color("8f8878"),11)
	var count:=maxi(1,roundi(a.distance_to(b)/6.))
	var step:=(b-a)/count
	var row:=step.orthogonal().normalized()*4.6
	for i in count:
		for j in range(-1,2):
			var site := a + (i + (0.25 if j == 0 else 0.75)) * step + j * row
			var shade := Color("a99e8b").lerp(Color("e5d7b6"),rng.randf())
			paver(site.round(), shade)

func paver(p: Vector2, tone: Color) -> void:
	draw_rect(Rect2(p.x-4,p.y-1,8,2),tone)
	draw_rect(Rect2(p.x-2,p.y-2,4,1),tone.lightened(0.25))
	draw_rect(Rect2(p.x-2,p.y+1,4,1),tone.darkened(0.25))
