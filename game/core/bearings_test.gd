extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Relief=Town.Relief
const Approach=Town.Residents.Field.Way

func _init() -> void:
	var town:=Town.new()
	town.begin(144,"village")
	for i in 48:town.advance()
	var s:Dictionary=town.s
	var frozen:=s.duplicate(true)
	var n:=0
	var walks:=0
	for turn in 4:
		for cell in s.land:
			var p:=G.pos(cell,turn)
			assert(G.pick(p,turn)==cell and G.reorient(p,-turn).is_equal_approx(G.pos(cell)),str([cell,turn,G.pick(p,turn),G.reorient(p,-turn),G.pos(cell)]))
			# Rows lie RISE apart: the lift carries float rounding of about 1e-5.
			assert(Relief.lift(s,p,turn).distance_to(Relief.pos(s,cell,turn))<.001)
			for delta in [Vector2.ZERO,Vector2(7,-9),Vector2(-11,5)]:
				var world:Vector2=p+delta
				var at:=Relief.lift(s,world,turn)
				var flat:=Relief.flatten(s,at,turn)
				assert(flat.distance_to(world)<.01 and G.pick(flat,turn)==cell,str([cell,turn,world,at,flat]))
				n+=1
		for cell in s.sites:
			var front:=G.pos(town.front(cell),turn)-G.pos(cell,turn)
			# Rows lie RISE apart, so screen offsets are no longer exact integers.
			assert(front.is_equal_approx(G.pos(G.HOME+s.sites[cell].facing,turn)))
			assert(Approach.landing(s,cell,turn).is_equal_approx(front*.64))
			var gate:=Approach.entry(s,cell,turn)
			# A flag along a row lies between two drawn walls; the door uses
			# the wall G.side assigns, the front one at the first bearing.
			var wall:=G.wall(G.side(s.sites[cell].facing,turn))
			var vertical:=front.y if absf(front.y)>.01 else wall.y
			# The Hall's door is in the wall towards the flag, and its steps
			# lead down to it.
			if s.sites[cell].kind=="hall" and vertical>=0:
				var walls:=Approach.middle(s.culture,"hall",G.side(s.sites[cell].facing,turn))
				assert((gate-walls).x*wall.x>0 and (front-gate).x*wall.x>0 and front.y>gate.y,str([cell,turn,front,gate]))
			else:assert(gate.y<0 if vertical<0 else gate.y>=0,str([cell,turn,front,gate]))
		for p in s.people.values():
			if p.duty in ["shop","build"]:
				walks+=1
				var path:=Town.Residents.approach_path(s,p,turn)
				assert(path[0]==G.pos(p.site,turn)+Approach.entry(s,p.site,turn))
	# The walls of every Hall stand on the same ground from all four sides.
	for culture in Approach.HALLS.size():
		for step in G.FAN:
			var ground:=[]
			for turn in 4:
				var side:=G.side(step,turn)
				var middle:=Approach.middle(culture,"hall",side)
				var drawn:Vector2=Approach.seat(culture,"hall",side)+Approach.HALLS[culture]*Approach.direction(culture,"hall",side)
				assert(middle.distance_to(drawn)<1.)
				ground.append(G.reorient(middle,-turn))
				# Behind the door, seen from the flag.
				var way:=G.pos(G.HOME+step,turn)-G.pos(G.HOME,turn)
				assert(Vector2(middle.x,2*middle.y).dot(Vector2(way.x,2*way.y))<0.,str([culture,step,turn]))
			for place in ground:assert(place.distance_to(ground[0])<.01,str([culture,step,ground]))
	assert(s==frozen and walks>=4)
	print("PASS %d rotated ground picks, four doorway bearings, Halls on one spot of ground and immutable simulation"%n)
	quit()
