extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const FRAMES:=6
# The fastest anybody is drawn, in pixels a step: an ordinary walk covers
# 19.2 along the road and up to 22 where the drawn path rounds a bend. A
# figure that has fallen behind its place adds a fifth of its pace.
const PACE:=26.5

func site(sim,kind:String,fresh:=false) -> void:
	var best:=-1
	var gap:=INF
	for cell in G.near(G.HOME,7.):
		if sim.can_build(cell,kind)!="" or fresh and sim.s.roads.has(cell+G.SIDE):continue
		var d:float=G.pos(cell).distance_to(G.pos(G.HOME))
		if d<gap:
			gap=d
			best=cell
	if best>=0:sim.build(best,kind)

func kind(s:Dictionary,id:int) -> String:
	if id<0:return "animal"
	var p:Dictionary=s.people[id]
	if p.phase!="carry":return p.phase
	for lane in s.carriers:
		if id in lane.get("staff",[]):
			if lane.job<0:return "letting go"
			if lane.loaded:return "lifting" if lane.wait else "loaded"
			return "fetching"
	return "carry"

# Watch the feet of everybody on road duty as the real view draws them,
# six frames a step, through hiring, gathering, lifting, the walk, the
# hand-over and the way back. Nobody is drawn faster than the road
# allows, whatever they did a moment before.
func run() -> void:
	start()
	game.hidden_ui=true
	game.sim.begin(144,"village")
	var sim=game.sim
	for name in ["saw","well","court","oven"]:site(sim,name)
	game.center=G.pos(G.HOME)
	game.magnification=.52
	for tick in 700:sim.advance()
	# Open one new section after the original carriers have taken up duty.
	var sections:int=sim.s.carriers.size()
	site(sim,"mill",true)
	assert(sim.s.carriers.size()>sections)
	await process_frame
	var life=game.world.life
	var previous:={}
	var seen:={}
	var lifting:=0
	var moving:=0
	var top:=0.
	var before: int=sim.s.deliveries
	for tick in 310:
		sim.advance()
		var s:Dictionary=sim.s
		for i in range(1,FRAMES+1):
			game.accumulator=sim.STEP*minf(i/float(FRAMES),.9999)
			await process_frame
			var now:Dictionary=life.trail.duplicate()
			for id in now:
				if not previous.has(id):continue
				var d:float=now[id].distance_to(previous[id])
				if d<=.01:
					# One carrier can raise a parcel without moving either foot.
					if kind(s,id)=="lifting":lifting+=1
					continue
				moving+=1
				var what:=kind(s,id)
				seen[what]=seen.get(what,0)+1
				assert(d<=PACE/FRAMES,str([tick,i,id,what,d,previous[id],now[id]]))
				top=maxf(top,d)
			previous=now
	assert(lifting>0,str(seen))
	assert(seen.has_all(["out","post","fetching","loaded","letting go"]),str(seen))
	assert(moving>4000 and sim.s.deliveries-before>=8,str([moving,sim.s.deliveries-before]))
	print("PASS %d moving figures on road duty in %d steps of the real view, none faster than %.1f pixels a step: %s"%[moving,310,top*FRAMES,str(seen)])
	await finish()
