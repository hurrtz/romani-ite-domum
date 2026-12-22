extends SceneTree

const Town=preload("../core/voyage.gd")
const G=Town.G
const R=Town.Residents
const E=preload("errands.gd")
const FRAMES:=6
var fastest:=0.
var at:=[]
var legs:=0

# Sample the same road twice, including the first corner, a fraction
# of a tick at a time. Coordinates are ground pixels, before projection
# onto the relief. A bend may shorten one step. It cannot lengthen it.
func check(s:Dictionary,cell:int,seat:int,back:bool) -> void:
	var b:Dictionary=s.sites[cell]
	var flag:int=cell+b.facing
	var edge:int=Town.Entrances.turn(b.facing,1)
	var route:=[cell,flag,flag+edge,flag+edge*2]
	if not back:route.reverse()
	# Everybody lives in the Hall; the far end is an open road point.
	var p:={"home":G.HOME,"phase":"back" if back else "out",
		"site":cell,"kind":b.kind,"duty":"shop" if b.ready else "build","id":2,"path":route,
		"seat":seat,"since":0,"pace":10.,"position":0. if back else 1.65}
	var station:=G.pos(cell)+E.station(s,p)
	var before:=E.locate(s,p,0.)
	if back:assert(before.is_equal_approx(station))
	for step in 90:
		for frame in range(1,FRAMES+1):
			var foot:=E.locate(s,p,frame/float(FRAMES))
			var d:=foot.distance_to(before)
			if d>fastest:
				fastest=d
				at=[b.kind,b.facing,p.duty,p.phase,seat,p.position,before,foot]
			before=foot
		p.position=R.distance(s,p,1.)
		assert(before.is_equal_approx(E.locate(s,p,0.)))
		if back and p.position>=1.35 or not back and p.position==3.:
			if not back:assert(before.is_equal_approx(station))
			legs+=1
			return
	assert(false,"Incomplete walk")

func interrupted() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	# The nearest plot of the prepared village where a mill needs levelling.
	var site:=-1
	var order:Array=sim.open_land.keys()
	order.sort_custom(func(a,z):return G.distance_squared(a,G.HOME)<G.distance_squared(z,G.HOME))
	for cell in order:
		if sim.can_build(cell,"mill")!="":continue
		var link:Array=Town.Entrances.plan(sim,cell,true,Town.Entrances.AUTO,"mill")
		if Town.Blueprint.uneven(sim.s,cell,"mill",link[1]-cell):
			site=cell
			break
	assert(site>=0 and sim.build(site,"mill")=="")
	var b:Dictionary=sim.s.sites[site]
	assert(preload("../tests/shift.gd").until(sim,func():return b.progress>=1.2))
	var p:Dictionary=sim.s.people[b.crew[0]]
	var dig:Vector2=G.pos(site)+Town.Relief.surveyor(b.progress,b.facing).foot
	b.paused=true
	Town.Assignments.release(sim,b)
	assert(p.phase=="back" and E.locate(sim.s,p,0.).is_equal_approx(dig))
	var copy:Dictionary=bytes_to_var(var_to_bytes(sim.s))
	assert(preload("../storage/settlement.gd").valid(copy))
	var who:Dictionary=copy.people[p.id]
	assert(E.locate(copy,who,0.).is_equal_approx(dig))
	who.level_at=INF
	assert(not preload("../storage/settlement.gd").valid(copy))
	b.paused=false
	assert(preload("../tests/shift.gd").until(sim,func():return b.ready))
	print("PASS interrupted dig returns from its exact position and recovers after reload")

func _init() -> void:
	interrupted()
	var town:=Town.new()
	town.begin(144,"village")
	var site:=G.at(-4,-4)
	var s:=town.s
	for nation in Town.Communities.NAMES.size():
		s.culture=nation
		for face in G.STEPS:
			for kind in ["well","saw","brew","armourer","barracks","mill","smith","oven","fitter","tanner","tailor","stall","potter","mine","loom","glassworks","foundry","kitchen","quartermaster","papermill","dyer","shieldmaker","smeltery","hunter","fold","store"]:
				town.put(site,kind,true,false,face)
				for seat in Town.Assignments.jobs(s.sites[site]).size():
					for back in [true,false]:check(s,site,seat,back)
			for kind in ["well","lodge","saw","fort","citadel","forum"]:
				town.put(site,kind,false,false,face)
				for seat in Town.Blueprint.crew(kind):
					for back in [true,false]:check(s,site,seat,back)
	print("%d workplace legs, %.2f px peak at 60 Hz, %s"%[legs,fastest,at])
	# The bound was set for the old pace of 1.22; everyone now walks at
	# the one Settlers II pace.
	assert(legs>1500 and fastest<2.1*R.PACE/1.22)
	print("PASS workshop and building arrivals, corners and returns through all six approaches")
	quit()
