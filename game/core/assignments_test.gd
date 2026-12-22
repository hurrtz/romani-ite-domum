extends SceneTree

const Sim = preload("voyage.gd")
const Modest = preload("../tests/modest.gd")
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
	Modest.shrink(sim)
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
	# A helper takes his spade from the Hall he lives in (Settlers II).
	assert(digger.role=="Surveyor" and digger.home==G.HOME,str(digger))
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
				assert(found[id].has_all(["out","ready"]))
			# Keep working while another log is ready.
			assert(b.crew==first_output and sim.Assignments.ready(b))
			# Stopping production keeps the workers inside (Settlers II);
			# giving the building up sends them to the Hall.
			b.paused=true
			for k in 20:sim.advance()
			assert(b.crew==first_output)
			assert(sim.retire(plot)=="")
			assert(not b.has("crew"))
			for id in first_output:
				var p:Dictionary=s.people[id]
				assert(p.phase=="back" and p.return_hall==G.HOME and p.tool and p.trade)
			break
	assert(b.output>0)
	for i in 200: sim.advance()
	# Workers keep their trade and tool and move into the Hall.
	for id in built+first_output:
		var p: Dictionary=s.people[id]
		assert((p.phase=="idle" or p.duty=="flag") and p.home==G.HOME,str(p))
	for id in first_output:assert(s.people[id].trade!="")
	var second:=G.at(-2,2)
	sim.put(second,"saw",true)
	sim.reindex()
	var c:Dictionary=s.sites[second]
	for i in 100:
		sim.advance()
		if c.has("crew"): break
	assert(c.crew.size()==2)
	# The trained crew walks straight out, without a new tool.
	var qualified:Dictionary=s.people[c.crew[0]]
	assert(qualified.id in first_output and qualified.phase=="out" and qualified.path.front()==G.HOME)
	assert(sim.retire(second)=="")
	sim.advance()
	assert(not c.has("crew") and qualified.phase in ["back","idle"])
	# Only house-sized sites on uneven ground need a surveyor (RttR).
	# The trained surveyor takes one; the one spare spade trains a helper
	# for the next, and the third waits for a spade.
	var sites:=[]
	for kind in ["mill","brew","smith"]:
		var plot_:=uneven(sim,kind)
		assert(plot_>=0 and sim.build(plot_,kind)=="")
		s.sites[plot_].priority=true
		sites.append(plot_)
	s.equipment.spade=1
	for i in 10: sim.advance()
	var crews:=sites.filter(func(c):return s.sites[c].has("crew"))
	assert(crews.size()==2,str(sites.map(func(c):return s.sites[c].get("lacking",""))))
	var waiting:int=sites.filter(func(c):return not s.sites[c].has("crew")).front()
	assert(s.sites[waiting].lacking=="spade")
	var surveyors:=crews.map(func(c):return s.people[s.sites[c].crew.front()])
	assert(digger in surveyors)
	var grading:Dictionary=surveyors[1] if surveyors[0]==digger else surveyors[0]
	while not grading.tool and s.tick<6000:sim.advance()
	assert(grading.tool=="spade" and s.equipment.spade==0)
	# Giving a site up does not return the spade: he keeps it and takes
	# the waiting site himself.
	assert(sim.retire(crews[crews.find(grading.site)])=="")
	for i in 300:
		sim.advance()
		if s.sites[waiting].has("crew"):break
	assert(s.sites[waiting].crew.size()==1 and s.people[s.sites[waiting].crew.front()].trade=="Surveyor")
	assert(s.equipment.spade==0)
	print("PASS surveyor before grading, building crew, real shop arrivals, shift home, priority and scarce shovel reuse")
	quit()
