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
			# The Hall's door is above the middle of its plot, on the side of
			# the flag, and its steps lead down to it.
			if s.sites[cell].kind=="hall" and vertical>=0:assert(gate.y<0 and gate.x*wall.x>0,str([cell,turn,front,gate]))
			else:assert(gate.y<0 if vertical<0 else gate.y>=0,str([cell,turn,front,gate]))
		for p in s.people.values():
			if p.duty in ["shop","build"]:
				walks+=1
				var path:=Town.Residents.approach_path(s,p,turn)
				assert(path[0]==G.pos(p.site,turn)+Approach.entry(s,p.site,turn))
	assert(s==frozen and walks>=4)
	print("PASS %d rotated ground picks, four doorway bearings and immutable simulation"%n)
	quit()
