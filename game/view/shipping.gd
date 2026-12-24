extends RefCounted

# The town's own ships on the water: moored at a quay, under way along
# their lane, or lying off a harbour point.
const Lens=preload("lens.gd")
const Fleet=preload("fleet.gd")
const Ships=preload("../core/ships.gd")
const G=preload("../core/grid.gd")
const BOX:=Rect2(-46,-84,92,100)

# Ships that share a mooring ride at anchor around it, each on open water
# of its own. The first keeps the quay.
const APART:=2
static func berth(town,ship:Dictionary) -> Vector2:
	var rank:=0
	for other in town.s.ships:
		if other.id<ship.id and other.at==ship.at and other.path.size()<2:rank+=1
	if not rank:return Lens.pos(ship.at)
	var sea:PackedByteArray=town.waters()
	var taken:=[ship.at]
	for d in [2,3,4,5]:
		for cell in G.within(ship.at,d):
			if G.hops(cell,ship.at)!=d or not sea[cell]:continue
			if not G.FAN.all(func(side):return sea[cell+side]):continue
			if taken.any(func(n):return G.hops(n,cell)<APART):continue
			taken.append(cell)
			if taken.size()>rank:return Lens.pos(cell)
	return Lens.pos(ship.at)

static func way(ship:Dictionary,at:float) -> Vector2:
	var last:int=ship.path.size()-1
	var i:=clampi(floori(at),0,last)
	return Lens.pos(ship.path[i]).lerp(Lens.pos(ship.path[mini(i+1,last)]),clampf(at-i,0.,1.))

# Where a ship is, which way it points and whether it moves.
static func pose(town,ship:Dictionary,alpha:float) -> Dictionary:
	if ship.path.size()<2:
		return {"pos":berth(town,ship),"axis":Vector2(1,.5),"sail":0.}
	var at:=minf(ship.path.size()-1.,ship.position+alpha*Ships.knots(town.s))
	# Look a little ahead and behind so that the bow comes round at a bend
	# and does not flick between two edges of the lattice.
	var axis:=way(ship,at+1.5)-way(ship,at-1.5)
	return {"pos":way(ship,at),"axis":axis if axis.length_squared()>1. else Vector2(1,.5),"sail":1.}

static func collect(on,objects:Array) -> void:
	var town=on.model
	for ship in town.s.get("ships",[]):
		var look:=pose(town,ship,on.fraction)
		if not on.visible_area.has_point(look.pos):continue
		var crates:Array=ship.cargo.goods.keys().slice(0,3)
		objects.append([look.pos.y,"skylark",look.pos,3,look.axis,1.,look.sail,1.,crates,-1])
		Fleet.water(on,objects[-1],on.elapsed)

static func at(town,pos:Vector2,alpha:float) -> int:
	var best:=-1
	var depth:=-INF
	for ship in town.s.get("ships",[]):
		var spot:Vector2=pose(town,ship,alpha).pos
		if BOX.has_point(pos-spot) and spot.y>depth:
			best=ship.id
			depth=spot.y
	return best
