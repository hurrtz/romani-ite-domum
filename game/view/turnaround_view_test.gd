extends SceneTree

const Sim = preload("../core/voyage.gd")
const G = Sim.G
const Life = preload("life.gd")
const Relay = Sim.Relay
# A turn of the feet, in pixels, and the reach of the pile along a
# road: within it a carrier steps from one place on the pile to another.
const SLACK:=3.
const PILE:=Life.Freight.REACH+SLACK

var sim: Sim
var watch:={}
var kept:=0
var onward:=0
var widest:=0.

func foot(lane: Dictionary, alpha: float) -> Vector2:
	if lane.has("staff"):
		return Life.stance(lane,sim,alpha).feet[0]
	return Life.Errands.locate(sim.s,sim.s.people[lane.crew[0]],alpha)

# From the moment a carrier lets go of a load until the next one is in
# their hands, measure how far along the road, away from the flag just
# reached, their feet are drawn. With the next load at that flag they
# never step farther out than where they stood or where they lift.
# With the next load at the other end they never turn back once they
# have left the pile.
func look() -> void:
	var s:=sim.s
	for lane in s.carriers:
		if lane.mule or not sim.Posts.road(s,lane) or not lane.crew:
			watch.erase(lane.badge)
			continue
		var w: Dictionary=watch.get(lane.badge,{})
		if w.is_empty():
			w={"job":lane.job,"open":false}
			watch[lane.badge]=w
		var flag:=Relay.FlagStore.target(lane.line,lane.forward)
		# The town notes the place to turn at when it has more to carry.
		if not w.open and w.job>=0 and lane.job<0 and lane.has("staff") and s.people[lane.crew[0]].get("turn",{}).get("flag",-1)==flag:
			var line: Array=lane.line
			var next: int=line[1] if flag==line.front() else line[-2]
			w.open=true
			w.flag=flag
			w.origin=Life.Lens.pos(flag)
			w.axis=(Life.Lens.pos(next)-Life.Lens.pos(flag)).normalized()
			w.first=INF
			w.far=-INF
			w.back=0.
		w.job=lane.job
		# With nothing left for this road the carrier goes to the place
		# between calls. That walk is no part of a turn.
		if w.open and lane.job<0 and sim.Posts.loads(sim,lane).is_empty():
			w.open=false
		if not w.open:
			continue
		for alpha in [.5,1.]:
			var along: float=(foot(lane,alpha)-w.origin).dot(w.axis)
			if w.first==INF: w.first=along
			if w.far>PILE: w.back=maxf(w.back,w.far-along)
			w.far=maxf(w.far,along)
			w.last=along
		if lane.job>=0 and lane.loaded:
			var q: Dictionary=s.freight[lane.job]
			w.open=false
			if lane.position==Relay.FlagStore.track(lane).find(w.flag):
				# Lifted at the flag just reached.
				kept+=1
				var out: float=w.far-maxf(w.first,w.last)
				widest=maxf(widest,out)
				assert(out<=SLACK,str([s.tick,lane.line,w]))
			else:
				onward+=1
				assert(w.back<=SLACK,str([s.tick,lane.line,w]))

func town() -> void:
	sim=Sim.new()
	sim.begin(144,"shore")
	for b in sim.s.sites.values(): b.paused=true
	watch={}

func lodge(door: int, stock: Dictionary) -> void:
	sim.put(door,"lodge",true)
	sim.s.sites[door].paused=true
	sim.s.sites[door].stock=stock

func run(limit: int, goal: int) -> void:
	for i in limit:
		sim.advance()
		look()
		if sim.s.deliveries==goal: break
	assert(sim.s.deliveries==goal,str(sim.s.deliveries))

func reversals() -> void:
	var view:=Life.new()
	var home:=G.HOME
	var lane:={"line":[home,home+1,home+2+G.SIDE],"crew":[3]}
	for turn in 4:
		Life.Lens.turn=turn
		var place:=Life.Errands.roadside(lane,home+1,0)
		var next:=Life.Lens.pos(lane.line.back())-Life.Lens.pos(home+1)
		assert(place.is_zero_approx()) # Both links are one edge. The bend is the midpoint.
		for id in [3,-4]:
			view.trail_step=1.
			view.trail.clear()
			view.drifts.clear()
			var pace:float=next.length()
			view.follow(id,place,pace)
			view.follow(id,place+next,pace)
			assert(view.heading(id,-next).dot(next)>0.)
			view.follow(id,place,pace)
			assert(view.heading(id,next).dot(next)<0.)
			view.trail_step=0.
			view.follow(id,place,pace)
			assert(view.heading(id,next).dot(next)<0.)
			# A new duty that begins behind them: they walk on at once, a
			# little slower until both agree, and never turn back.
			view.trail_step=.1
			var from:Vector2=view.trail[id]
			view.follow(id,place-next*.5,pace)
			assert(view.trail[id].is_equal_approx(from))
			for i in range(1,31):
				view.follow(id,place+next*(-.5+.1*i),pace)
				var step:float=(view.trail[id]-from).dot(next.normalized())
				assert(step>=.099*pace*(1.-Life.CATCH_UP) and step<=.101*pace,str([i,step,pace]))
				from=view.trail[id]
			assert(from.is_equal_approx(place+next*2.5))
	Life.Lens.turn=0
	view.free()

func _init() -> void:
	reversals()
	var a:=G.at(-3,1)
	var b:=G.at(0,1)
	var door:=G.at(-3,0)
	# Sacks at both ends of one road between two doors.
	town()
	assert(sim.pave(b,a)=="") # Roads start at a flag.
	lodge(door,{"grain":3})
	sim.s.sites[G.HOME].stock.bread=3
	sim.reindex()
	for i in 3:
		sim.request(door,G.HOME,"grain")
		sim.request(G.HOME,door,"bread")
	run(900,6)
	assert(kept>=4,str([kept,onward]))
	var doors:=kept
	# Sacks at one end only.
	town()
	assert(sim.pave(b,a)=="") # Roads start at a flag.
	lodge(door,{"grain":4})
	sim.reindex()
	for i in 4: sim.request(door,G.HOME,"grain")
	run(900,4)
	assert(onward>=2,str([kept,onward]))
	var single:=onward
	# Through traffic over plain flags, where neighbours share a pile.
	# Flags stand two edges apart: the shore street has them at x=0, 2
	# and 4 on row one. Extend it west to a door at x=-5 with a plain flag
	# at x=-2, and use a door beside the eastern end.
	town()
	var west:=G.at(-5,1)
	var east:=G.at(5,1)
	assert(sim.pave(b,G.at(-2,1))=="" and sim.pave(G.at(-2,1),G.at(-4,1))=="")
	lodge(west,{"grain":3})
	lodge(east,{"board":3})
	sim.reindex()
	assert(sim.front(west)==G.at(-4,1) and sim.front(east)==G.at(4,1))
	for i in 3:
		sim.request(west,east,"grain")
		sim.request(east,west,"board")
	run(1600,6)
	assert(kept-doors>=4,str([kept,onward]))
	print("PASS %d turns at the flag just reached drawn without a step out to the road and back (at most %.1f px), %d of them between two doors, and %d walks straight on to the other end"%[kept,widest,doors,onward])
	quit()
