extends SceneTree

const Sim = preload("../core/voyage.gd")
const G = Sim.G
const Disk = preload("saves.gd")

# The crews of a version 9 town, as that version kept them: one table
# of posts at flags, every member standing at their flag.
func earlier(s: Dictionary, crews: Dictionary, numbers: Dictionary) -> Dictionary:
	var old: Dictionary=s.duplicate(true)
	old.posts={}
	for flag in old.markers:
		old.posts[flag]={"quota":numbers.get(flag,-1),"crew":crews.get(flag,[]).duplicate(),"last":old.tick,"need":0}
		for id in old.posts[flag].crew:
			old.people[id].site=flag
	for lane in old.carriers:
		for field in ["quota","crew","last","need","finishing"]:
			lane.erase(field)
	for p in old.people.values():
		p.erase("rank")
		p.erase("road")
	return {"version":9,"state":old,"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var disk:=Disk.new()
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var end:=G.at(0,1)
	var door:=G.at(-3,0)
	var middle:=G.at(-2,1)
	var halfway:=G.at(-1,1)
	assert(sim.pave(start,end)=="")
	assert(sim.add_flag(middle)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	s.sites[door].stock={"log":1,"grain":1}
	sim.reindex()
	var posts:=sim.Posts
	var short: int=sim.sections.owner[G.edge(start,middle)]
	var long: int=sim.sections.owner[G.edge(middle,halfway)]
	var step: int=sim.sections.owner[G.edge(start,door)]
	var test=preload("../tests/crews.gd")
	test.post(sim,s.carriers[short],2)
	test.post(sim,s.carriers[long],3)
	for i in 150:test.move(sim)
	assert(s.carriers[short].crew.size()==2 and s.carriers[long].crew.size()==3)
	# Reproduce the first flag lending one carrier to the doorstep.
	var id_at_door:int=s.carriers[short].crew.pop_back()
	s.carriers[step].crew=[id_at_door]
	sim.request(door,G.HOME,"grain")
	test.move(sim)
	s.carriers[short].crew.append(id_at_door)
	s.carriers[step].crew=[]
	sim.request(door,G.HOME,"log")
	assert(s.carriers[step].has("staff") and s.people[s.carriers[step].staff[0]].phase=="carry")
	for id in s.carriers[long].crew: assert(s.people[id].phase=="ready")
	var everyone: Array=s.carriers[short].crew+s.carriers[long].crew
	# In version 9 the short road's people belonged to its first flag
	# and the long road's to the flag between the two.
	var crews:={start:s.carriers[short].crew,middle:s.carriers[long].crew}
	var record:=earlier(s,crews,{start:2,middle:3})
	assert(not disk.valid(record))
	assert(disk.migrate(record) and record.version==Disk.VERSION and disk.valid(record))
	var t: Dictionary=record.state
	assert(not t.has("posts"))
	# Old human quotas never turn into orders for animals.
	for lane in t.carriers:assert(lane.quota==posts.AUTO)
	var placed:=[]
	for lane in t.carriers:
		var seats:={}
		for id in lane.crew:
			var p: Dictionary=t.people[id]
			assert(lane.line.has(p.site) and not seats.has(p.seat))
			seats[p.seat]=true
			placed.append(id)
	placed.sort()
	everyone.sort()
	assert(placed==everyone)
	# Whoever was carrying kept the load and serves the door directly.
	var carrier: int=t.carriers[step].staff[0]
	assert(t.people[carrier].phase=="carry" and carrier in t.carriers[step].crew)
	# Play on: the grain arrives, and with three on the short road the
	# log that needed them is fetched too.
	var town:=Sim.new()
	town.restore(t)
	for i in 700:
		town.advance()
		if i%50==0:
			assert(disk.valid({"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}))
	assert(town.amount(door,"log")==0 and town.amount(door,"grain")==0 and town.s.freight.is_empty())
	# A converted record converts to itself.
	var again: Dictionary=record.duplicate(true)
	assert(disk.migrate(again) and again==record)
	# A previously disabled road also resumes automatic service.
	var none:=earlier(s,crews,{start:0,middle:0})
	assert(disk.migrate(none) and none.state.carriers[short].quota==posts.AUTO)
	# Reject tables that the old version could not have written.
	for fault in 4:
		var broken:=earlier(s,crews,{start:2,middle:3})
		var post: Dictionary=broken.state.posts[start]
		match fault:
			0: post.quota=4
			1: post.crew.append(-7)
			2: broken.state.people[post.crew[0]].site=end
			3: broken.state.posts[start]=[]
		assert(not disk.migrate(broken))
	print("PASS version 9 flag crews become road crews with preserved seats and loads, and play on")
	quit()
