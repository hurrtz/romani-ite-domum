extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G

func uneven(sim,kind:String) -> int:
	var order:Array=sim.open_land.keys()
	order.sort_custom(func(a,b):return G.distance_squared(a,G.HOME)<G.distance_squared(b,G.HOME))
	for cell in order:
		if sim.can_build(cell,kind)!="":continue
		var link:Array=sim.Entrances.plan(sim,cell,true,sim.Entrances.AUTO,kind)
		if sim.Blueprint.uneven(sim.s,cell,kind,link[1]-cell):return cell
	return -1

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"village")
	var s:=sim.s
	# A medium plot between the two southern streets of the prepared village.
	var plot:=G.at(1,2)
	assert(sim.build(plot,"saw")=="")
	var b: Dictionary=s.sites[plot]
	for entry in s.sites.values():
		if entry!=b:
			entry.paused=true
	for i in 12:
		sim.advance()
		assert(b.progress==0 and b.crew.size()==1)
	var digger: Dictionary=s.people[b.crew[0]]
	assert(digger.role=="Surveyor" and not digger.tool and digger.phase=="fetch")
	assert(digger.path.front()==digger.home and digger.path.back()==G.HOME)
	var found:={}
	var built:=[]
	var ready:=false
	var first_output:=[]
	for i in 3200:
		sim.advance()
		for p in s.people.values():
			if p.site==plot:
				if not found.has(p.id): found[p.id]={}
				found[p.id][p.phase]=true
		if not b.ready:
			if b.progress>0 and sim.Blueprint.grading(b):
				assert(digger.phase=="ready" and digger.tool=="spade")
			if b.progress>sim.Blueprint.grade(b.kind):
				assert(sim.Assignments.ready(b) and b.crew.size()==4 and b.present==15)
				built=b.crew.duplicate()
		elif not ready:
			ready=true
			assert(built.size()==4)
			for id in built: assert(s.people[id].phase=="back")
			assert(b.progress==0.0 and b.output==0)
		elif b.output==0 and b.progress:
			assert(b.crew.size()==2 and b.present==3)
			first_output=b.crew.duplicate()
		elif b.output:
			assert(first_output.size()==2)
			for id in first_output:
				assert(found[id].has_all(["fetch","collect","out","ready"]))
			# Keep working while another log is ready.
			assert(b.crew==first_output and sim.Assignments.ready(b))
			b.paused=true
			sim.advance()
			assert(not b.has("crew"))
			for id in first_output:
				var p:Dictionary=s.people[id]
				assert(p.phase=="back" and p.return_hall==G.HOME and p.tool and p.trade)
			break
	assert(b.output>0)
	for i in 200: sim.advance()
	for id in built+first_output:
		var p: Dictionary=s.people[id]
		assert((p.phase=="idle" or p.duty=="flag") and not p.tool and not p.trade,str(p))
	b.paused=false
	for i in 100:
		sim.advance()
		if b.has("crew"): break
	assert(b.crew.size()==2)
	var qualified:Dictionary=s.people[b.crew[0]]
	assert(qualified.phase=="fetch")
	assert(qualified.path.front()==qualified.home and qualified.path.back()==G.HOME)
	b.paused=true
	sim.advance()
	assert(not b.has("crew") and qualified.phase in ["back","idle"])
	# One available shovel can never train two workers while both walk.
	# Only house-sized sites on uneven ground need a surveyor (RttR).
	var one:=uneven(sim,"mill")
	assert(one>=0 and sim.build(one,"mill")=="")
	var two:=uneven(sim,"brew")
	assert(two>=0 and sim.build(two,"brew")=="")
	s.equipment.spade=1
	s.sites[two].priority=true
	for i in 10: sim.advance()
	var grading:Dictionary=s.people[s.sites[two].crew.front()]
	assert(not s.sites[one].has("crew") and s.sites[one].lacking=="spade")
	while not grading.tool and s.tick<4000:sim.advance()
	assert(grading.tool=="spade" and s.equipment.spade==0)
	for i in 4:sim.advance()
	assert(sim.retire(two)=="")
	for i in 150:
		if grading.tool:assert(not s.sites[one].has("crew"))
		sim.advance()
		if s.sites[one].has("crew"):break
	assert(not grading.tool and s.sites[one].crew.size()==1)
	assert(s.people[s.sites[one].crew.front()].phase=="fetch")
	print("PASS surveyor before grading, building crew, real shop arrivals, shift home, priority and scarce shovel reuse")
	quit()
