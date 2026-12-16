extends RefCounted

const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const WORKERS := {"lodge":0,"quarry":5,"farm":2,"pier":1,"fold":4}

static func seaward(town, cell: int) -> Vector2:
	var direction := Vector2(1,0)
	var best := -1
	for step in G.STEPS:
		var distance := 0
		while distance < 5 and not town.s.land.has(cell+step*(distance+1)):
			distance += 1
		if distance > best:
			direction = G.pos(cell+step) - G.pos(cell)
			best = distance
	return direction

# Routes for the gathering phase are local to the job. A finished load enters
# the workplace stock before an actual road carrier can take it elsewhere.
static func tour(town, cell: int) -> PackedVector2Array:
	var home := G.pos(cell)
	var kind: String = town.s.sites[cell].kind
	var points := PackedVector2Array()
	if kind == "pier":
		var v := seaward(town,cell)
		points.append(home + v*0.28)
		points.append(home + v*0.65)
	elif kind == "fold":
		points.append(home + Vector2(-14,10))
		points.append(home + Vector2(18,9))
	elif kind == "farm":
		points.append(home + Vector2(2,15))
		for step in G.STEPS:
			if town.open_land.has(cell+step) and not town.s.roads.has(cell+step):
				points.append(G.pos(cell+step) + Vector2(0,12))
				break
	elif Book.RESOURCE.has(kind):
		var shortest := []
		for dest in G.near(cell,3.1):
			if town.s.land.get(dest) != Book.RESOURCE[kind]:
				continue
			var path := G.path(cell,dest,town.open_land)
			if not path.is_empty() and (shortest.is_empty() or path.size() < shortest.size()):
				shortest = path
		for n in shortest:
			points.append(G.pos(n))
		if points.size() > 1:
			var diff := points[1]-home
			points[0] = home + Vector2(signf(diff.x)*21,signf(diff.y)*12)
			var toward := (points[-2]-points[-1]).normalized()
			points[-1] += Vector2(toward.x*19,12)
	if points.size() < 2:
		points = PackedVector2Array([home+Vector2(-12,10),home+Vector2(12,21)])
	return points

static func worker(town, cell: int, path: PackedVector2Array, alpha: float) -> Array:
	var site: Dictionary = town.s.sites[cell]
	var phase: float = (site.progress + town.STEP * alpha) / town.work_seconds(site)
	var amount := clampf(minf(phase, 1.0-phase)*3.2,0.0,1.0)
	var pos := amount * (path.size()-1)
	var j := mini(floori(pos),path.size()-2)
	var point := path[j].lerp(path[j+1],pos-j)
	var direction := (path[j+1]-path[j]).normalized()
	if phase > 0.68:
		direction *= -1.0
	return [point.y+2,"work",point,site.kind,direction,phase]

static func draw_worker(on: Node2D, obj: Array, t: float) -> void:
	var p: Vector2 = obj[2]
	var kind: String = obj[3]
	var v: Vector2 = obj[4]
	var phase: float = obj[5]
	var busy := phase >= 0.3125 and phase <= 0.6875
	var side := signf(v.x)
	var angle := (1 if v.x<0 else 0) + (2 if v.y<0 and not busy else 0)
	var frame := 0 if busy else int(t*8)%6
	on.draw_line(p-Vector2(5,0),p+Vector2(5,0),Color("2d242567"),3)
	if busy and kind != "pier":
		p.y += roundf(1.7*absf(sin(t*4.25)))
	Pen.person(on,WORKERS[kind]*24+angle*6+frame,p)
	if phase>0.6875:
		Pen.icon(on,Book.RECIPES[kind].out,p+Vector2(5*side,-11),13)
	elif busy:
		var hand := p+Vector2(4*side,-11)
		if kind == "pier":
			var tip := hand + Vector2(20*side,-12+sin(t*2.7)*1.8)
			var bob := p+v*45.0+Vector2(0,sin(t*2.8))
			on.draw_line(hand,tip,Color("542e27"),1.4)
			on.draw_line(tip,bob,Color("fff2c483"),0.7)
			on.draw_arc(bob,4.0+2.0*sin(t*3),0,TAU,14,Color("ecfff998"),0.7)
			on.draw_rect(Rect2(bob-Vector2(1,1),Vector2(3,3)),Color("ff7c37"))
		else:
			var tint := Color("e1e3cc") if kind in ["quarry","fold"] else Color("f4c664")
			for i in 4:
				var age := fmod(t*1.3+i*0.25,1.0)
				var debris := Vector2(side*(8.0+age*7),2.0+age*9.0-sin(age*PI)*7.0)
				on.draw_rect(Rect2((hand+debris).round(),Vector2(2,2)),Color(tint,1.0-age))

static func sailing(town, cell: int, elapsed: float) -> Array:
	var out := seaward(town,cell)
	var since: float = elapsed-town.s.get("last_sailing",-300)*town.STEP
	var sail := clampf(minf(since,10.0-since)*0.20,0.0,1.0)
	var point := G.pos(cell) + out * (1.56 + 2.45*sail)
	point += Vector2(3.0*cos(elapsed),sin(elapsed*1.4)*2.0)
	return [point.y,"boat",point,1.0-smoothstep(0.65,1.0,sail),out.normalized(),sail]

static func draw_ship(on: Node2D,obj: Array, t: float) -> void:
	var p: Vector2 = obj[2]
	var alpha: float = obj[3]
	for i in 9:
		var point := p + Vector2(sin(1.07*i+t)*36,5 + i*0.7)
		on.draw_line(point,point+Vector2(11,0),Color(0.87,1.0,0.9,0.52*alpha),1.2)
	Pen.sprite(on, Pen.NATURE, 13, p, 1.0, Color(Color.WHITE,alpha))
