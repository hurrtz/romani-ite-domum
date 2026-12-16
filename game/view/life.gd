extends Node2D

const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Activity = preload("activity.gd")
const Anchors = preload("../art/sockets.gd")
var model
var visible_area: Rect2
var elapsed := 0.0
var fraction := 0.0
var scenery := []
var tours := {}
var channels := {}
var static_revision := -1
var season := -1
var carriers := {}

func refresh(town, bounds: Rect2, alpha: float) -> void:
	if town != model or static_revision != town.revision or season != town.season():
		model = town
		static_revision = town.revision
		season = town.season()
		create_groves()
	visible_area = bounds.grow(140)
	fraction = alpha
	elapsed = (model.s.tick + alpha) * model.STEP
	queue_redraw()

func prop(point: Vector2, id: int, size: float) -> void:
	scenery.append([point.y, "prop", point, id, size])

func create_groves() -> void:
	scenery.clear()
	tours.clear()
	channels.clear()
	for site in model.s.sites:
		if model.s.sites[site].kind in ["wharf","yard"]:
			channels[site] = Activity.channel(model,site)
		if Activity.WORKERS.has(model.s.sites[site].kind):
			tours[site] = Activity.tour(model,site)
	var rng := RandomNumberGenerator.new()
	rng.seed = model.s.seed
	for cell in model.s.land:
		var p := G.pos(cell)
		match model.s.land[cell]:
			"tree":
				var type: int = [0, 0, 1, 1, 2, 3, 3, 4, 5][rng.randi_range(0, 8)]
				var scale_factor := rng.randf_range(0.82, 1.16)
				if type < 2 and season == 2:
					type = 2 if cell % 2 == 0 else 5
				if cell % 4 == 0:
					prop(p + Vector2(23, -10), 3, 0.74)
				prop(p + Vector2(rng.randi_range(-12, 12), rng.randi_range(-6, 6)), type, scale_factor)
				if cell % 3 == 0:
					prop(p + Vector2(-23, 10), 8, 0.75)
			"rock":
				prop(p, 6 + (cell % 2), rng.randf_range(0.86, 1.2))
			_:
				var patch := rng.randf()
				var delta := Vector2(rng.randi_range(-24, 24), rng.randi_range(-11, 11))
				if model.s.sites.has(cell) or model.s.roads.has(cell):
					continue
				var fields := false
				for d in [1, -1, G.SIDE, -G.SIDE]:
					var b: Dictionary = model.s.sites.get(cell + d, {})
					if b.get("kind") == "farm" and b.ready:
						prop(p, 10, 0.98)
						fields = true
						break
				if fields:
					continue
				if patch < 0.64:
					prop(p + delta, 9 if cell % 2 == 0 else 15, 0.88)
				elif patch > 0.74:
					prop(p + delta, 8 if cell % 4 != 0 else 11, 0.78)
	for cell in model.s.roads:
		var degree := 0
		for d in G.STEPS:
			if model.s.roads.has(cell + d):
				degree += 1
		if degree >= 3:
			prop(G.pos(cell) + Vector2(-18, 1), 12, 0.91)

func _draw() -> void:
	if not model:
		return
	var objects := []
	for obj in scenery:
		if visible_area.has_point(obj[2]):
			objects.append(obj)
	for cell in model.s.sites:
		var p := G.pos(cell)
		if visible_area.has_point(p):
			objects.append([p.y, "house", p, cell])
			if tours.has(cell) and model.producing(cell):
				objects.append(Activity.worker(model,cell,tours[cell],fraction))
	for cell in channels:
		var site: Dictionary = model.s.sites[cell]
		if not site.ready:
			continue
		var vessel := Activity.sailing(model,cell,elapsed,channels[cell]) if site.kind == "wharf" else Activity.skylark(model,cell,elapsed,channels[cell])
		if not vessel.is_empty() and visible_area.has_point(vessel[2]):
			objects.append(vessel)
	for r in model.s.roads:
		var lamp := G.pos(r) + Vector2(0, -13)
		if r % 4 == 2 and visible_area.has_point(lamp):
			objects.append([lamp.y, "lamp", lamp])
	carriers.clear()
	for person in model.s.carriers:
		if person.path.is_empty():
			continue
		var v := (G.pos(person.path[person.cursor+1]) - G.pos(person.cell)).normalized()
		var p := person_pos(person,model,fraction)
		if not visible_area.has_point(p):
			continue
		carriers[person.id] = p
		objects.append([p.y + 2.0, "person", p, person, v])
	objects.sort_custom(func(a, b): return a[0] < b[0])
	for obj in objects:
		match obj[1]:
			"work": Activity.draw_worker(self,obj,elapsed)
			"boat": Activity.draw_ship(self,obj,elapsed)
			"skylark": Activity.draw_skylark(self,obj,elapsed)
			"lamp":
				var base: Vector2 = obj[2]
				draw_rect(Rect2(base-Vector2(1,14),Vector2(3,15)),Color("533631"))
				draw_rect(Rect2(base-Vector2(3,19),Vector2(7,7)),Color("493338"))
				draw_rect(Rect2(base-Vector2(2,18),Vector2(5,5)),Color("ffe082"))
				draw_rect(Rect2(base-Vector2(4,20),Vector2(9,2)),Color("663d31"))
			"prop": Pen.sprite(self, Pen.NATURE, obj[3], obj[2], obj[4])
			"house": draw_house(obj[3], obj[2])
			"person": draw_person(obj[2], obj[3], obj[4])
	draw_wildlife()

static func person_pos(person: Dictionary,town,alpha: float) -> Vector2:
	var a := G.pos(person.cell)
	if person.path.is_empty():
		return a
	var next: int = person.path[person.cursor+1]
	var b := G.pos(next)
	var step := (b-a).sign()
	var v := (b-a).normalized()
	if town.s.sites.has(person.cell):
		a += Vector2(step.x * 17, step.y * 16)
	if town.s.sites.has(next):
		b -= Vector2(step.x * 17, step.y * 16)
	var part := clampf(person.part + alpha * person.get("stride",0.0),0.0,1.0)
	return a.lerp(b,part) + Vector2(-v.y,v.x) * (2.0 + person.id % 3)

func find_person(at: Vector2) -> int:
	var nearest := -1
	var closest := 1.0
	for index in carriers:
		var delta: Vector2 = (carriers[index]-at-Vector2(0,12)) / Vector2(9,14)
		if delta.length_squared() < closest:
			nearest = index
			closest = delta.length_squared()
	return nearest

func draw_person(p: Vector2, person: Dictionary, direction: Vector2) -> void:
	var angle := (1 if direction.x < 0 else 0) + (2 if direction.y < 0 else 0)
	var frame := int(elapsed * 9.0 + person.id) % 6
	var step := Vector2(signf(direction.x) * 6.0, -11 - (1 if frame % 3 != 0 else 0))
	draw_line(p - Vector2(5, 0), p + Vector2(6, 0), Color("36233563"), 3)
	Pen.person(self, person.id % 6 * 24 + angle * 6 + frame, p)
	if person.aboard:
		if direction.y < 0:
			step = Vector2(-signf(direction.x) * 3.0, -12.0)
		Pen.icon(self, person.good, p + step, 14)
		draw_rect(Rect2((p + step + Vector2(-2, 2)).round(), Vector2(3, 2)), Color("f4b76d"))

func draw_house(cell: int, p: Vector2) -> void:
	var site: Dictionary = model.s.sites[cell]
	var kind: String = site.kind if site.ready else "site"
	var active: bool = not site.paused and model.connected(cell)
	Pen.house(self, kind, p, 1.0, Color.WHITE if active else Color("c6b8a6"))
	if kind == "mill":
		var hub := p + Vector2(-6, -55)
		var progress: float = site.progress + (fraction*model.STEP if model.producing(cell) else 0.0)
		draw_set_transform(hub, fmod(site.output * 4.8 + progress * 0.8, TAU), Vector2.ONE)
		Pen.house(self, "sails", Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	if kind == "fold":
		Pen.sprite(self, Pen.NATURE, 14, p + Vector2(10 + 3 * sin(elapsed * 0.4), 12), 0.95)
	if kind == "light":
		for radius in [24, 15, 9]:
			draw_circle(p + Vector2(1, -83), radius, Color(1.0, 0.82, 0.3, 0.1 + 0.025 * sin(elapsed * 2)))
	if active:
		for flue in Anchors.FLUES.get(Pen.TYPES.find(kind),[]):
			for n in range(6):
				var age := fmod(elapsed * 0.55 + n / 6.0 + cell * 0.1, 1.0)
				var pos: Vector2 = p + flue + Vector2(age*13 + sin(age*5.2)*2.8, -age*30)
				var r := 2.0 + age * 3.7
				draw_rect(Rect2(pos.round() - Vector2(r, r), Vector2(r*2, r*1.6)), Color(0.98, 0.93, 0.79, 0.55 * (1.0-age)))
	if not site.ready and not site.closing:
		var bar := p + Vector2(-19, 22)
		var all := 0
		var present := 0
		for good in model.Book.COST[site.kind]:
			all += model.Book.COST[site.kind][good]
			present += model.amount(cell, good)
		var supplied := float(present) / maxi(1, all)
		var ratio: float = 0.72 * supplied + 0.28 * site.progress / model.work_seconds(site)
		draw_rect(Rect2(bar, Vector2(38, 5)), Color("37272a"))
		draw_rect(Rect2(bar + Vector2.ONE, Vector2(36*ratio, 3)), Color("f7c74d"))
	if not active:
		var badge := p + Vector2(0, -55)
		draw_circle(badge, 8, Color("502a28"))
		if site.paused:
			for dx in [-3, 1]:
				draw_rect(Rect2(badge + Vector2(dx, -4), Vector2(2, 8)), Color("ffd97c"))
		else:
			draw_rect(Rect2(badge + Vector2(-1, -5), Vector2(2, 6)), Color("ff9c6a"))
			draw_circle(badge + Vector2(0, 4), 1.4, Color("ffba78"))

func draw_wildlife() -> void:
	for i in 6:
		var a := fmod(elapsed * 0.074 + i * 0.29, TAU)
		var p := Vector2(408 + sin(a) * 217, 115 + cos(a) * 95 + i * 7)
		var h := sin(elapsed * 3.4 + i * 5.2) * 3
		for dx in [-1, 1]:
			draw_line(p, p + Vector2(dx * 5, h-2), Color("2c505c9f"), 2.8)
			draw_line(p + Vector2(0, -1), p + Vector2(dx * 5, h-3), Color("fff7cd"), 1.4)
