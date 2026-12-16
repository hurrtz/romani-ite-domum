extends Node2D

const G = preload("../core/grid.gd")
const Life = preload("life.gd")
const Pen = preload("brush.gd")
const CORNERS := [Vector2(0, -32), Vector2(64, 0), Vector2(0, 32), Vector2(-64, 0)]
var game
var checked := []
var permitted := {}

func plots(sim, kind: String, automatic: bool) -> Dictionary:
	# Only re-run the route searches when the board or an unlock changes.
	var key := [sim,sim.revision,kind,automatic,sim.s.orders >= 3,sim.s.ribbon,sim.s.has("launch_tick")]
	if checked != key:
		permitted = {}
		for cell in sim.open_land:
			if sim.can_build(cell,kind,automatic) == "":
				permitted[cell] = true
		checked = key
	return permitted

func diamond(cell: int, color: Color, thickness := 1.0, fill := false) -> void:
	if cell < 0:
		return
	var p := G.pos(cell)
	var ring := PackedVector2Array()
	for d in CORNERS:
		ring.append(p+d)
	if fill:
		draw_colored_polygon(ring, Color(color, 0.2))
	ring.append(ring[0])
	draw_polyline(ring, color, thickness, true)

func _draw() -> void:
	if not game or game.hidden_ui:
		return
	var sim = game.shown()
	var cell: int = game.hover
	if game.traffic:
		for r in sim.s.roads:
			var pressure := clampf(sim.s.traffic.get(r, 0.0) / 8.0, 0, 1)
			var tone := Color("56e0bc").lerp(Color("ff743b"), pressure)
			draw_circle(G.pos(r), 7.0 + pressure * 6.0, Color(tone, 0.88))
		for p in sim.s.freight.values():
			if p.path.size() > 0 and p.good != "":
				for j in range(p.cursor+1,p.path.size()):
					draw_line(G.pos(p.path[j-1]), G.pos(p.path[j]), Color("fff0a790"), 2)
	if game.tool in ["build","road"]:
		var candidates := plots(sim,game.kind,game.auto_road) if game.tool == "build" else {}
		for n in sim.territory:
			var origin := G.pos(n)
			for i in range(4):
				var side: int = [-G.SIDE,1,G.SIDE,-1][i]
				if not sim.territory.has(n + side):
					draw_line(origin + CORNERS[i], origin + CORNERS[(i+1)%4], Color("ffe6a4b9"), 2, true)
			if not sim.open_land.has(n) or sim.s.roads.has(n):
				continue
			if game.tool == "road" or candidates.has(n):
				draw_circle(origin, 4, Color("2c4d38b3"))
				draw_circle(origin, 2.5, Color("e0f6a0d4"))
	if game.resident >= 0 and game.resident < sim.s.carriers.size():
		var person: Dictionary = sim.s.carriers[game.resident]
		var point := Life.person_pos(person,sim,game.accumulator/sim.STEP)
		var a := G.pos(person.line.front())
		var b := G.pos(person.line.back())
		draw_line(a,b,Color("472a3981"),3.5,true)
		draw_dashed_line(a,b,Color("fff29c"),2,5)
		for stop in [a,b]:
			draw_circle(stop,6,Color("382535"))
			draw_circle(stop,4,Color("ffe376"))
		draw_set_transform(point,0,Vector2(1,.48))
		draw_circle(Vector2.ZERO,14,Color("411e30ae"))
		draw_arc(Vector2.ZERO,12,0,TAU,30,Color("ffea89"),2.2,true)
		draw_set_transform(Vector2.ZERO)
	if game.suggested >= 0:
		diamond(game.suggested,Color("ffe16d"),3.0,true)
		draw_arc(G.pos(game.suggested),9,0,TAU,24,Color("ffea92"),2.5)
	if game.selected >= 0:
		diamond(game.selected, Color("fff4a8"), 2.4)
	if game.road_start >= 0:
		diamond(game.road_start, Color("ffd361"), 2.4, true)
	if cell < 0 or game.modal != "":
		return
	if game.tool == "build":
		var ok: bool = sim.can_build(cell, game.kind, game.auto_road) == ""
		var color := Color("baffb5") if ok else Color("ff7352")
		if ok and game.kind in sim.Book.GARRISONS:
			var cap: int = sim.Book.GARRISONS[game.kind].capacity
			var first: float = sim.Garrison.radius(game.kind,1)
			for n in G.near(cell,sim.Garrison.radius(game.kind,cap)):
				if sim.s.land.has(n) and not sim.territory.has(n):
					var early := G.offset(cell).distance_to(G.offset(n)) <= first
					var p := G.pos(n)
					draw_circle(p,6.0,Color("325140c4"))
					draw_circle(p,4.0 if early else 2.5,Color("74f8df") if early else Color("faca78"))
		if ok and game.auto_road:
			trace(sim.spur(cell))
		diamond(cell, color, 2.2, true)
		Pen.house(self, game.kind, G.pos(cell), sim.s.culture, 1.0, Color(color, 0.78))
		if game.kind == "mill":
			Pen.house(self,"sails",G.pos(cell)+Vector2(-6,-55),sim.s.culture,1.0,Color(color,0.78))
	elif game.tool == "road":
		diamond(cell, Color("fff1a6") if sim.road_point(cell) else Color("ff7352"), 2.2)
		if game.road_start >= 0:
			trace(sim.plan_road(game.road_start, cell))
	elif game.tool == "remove":
		diamond(cell, Color("ff7256"), 2.1, true)
	elif sim.s.sites.has(cell):
		diamond(cell, Color("ffeda2b8"), 1.6)

func trace(path: Array) -> void:
	for i in range(1, path.size()):
		var a := G.pos(path[i-1])
		var b := G.pos(path[i])
		draw_line(a, b, Color("543a2aa1"), 8.0)
		draw_dashed_line(a, b, Color("ffed99"), 4.0, 9.0)
