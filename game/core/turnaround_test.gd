extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")
const FlagStore = preload("flag_store.gd")

var sim: Sim
var disk:=Disk.new()
var turned:={}
var kept:=0
var through:=0
var steps:=0

func sound() -> bool:
	return disk.valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0})

# What a road could carry on at this moment, by the flag it lies at.
func pending(lane: Dictionary) -> Dictionary:
	var s:=sim.s
	var found:={}
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		if q.runner>=0 or not q.aboard:
			continue
		var cell: int=q.path[q.cursor]
		if sim.sections.owner.get(G.edge(cell,q.path[q.cursor+1]),-1)==lane.id:
			if not found.has(cell): found[cell]=[]
			found[cell].append(key)
	return found

# Follow every road. When a carrier sets a load down, note the flag just
# reached and what the road still has to carry. Settlers II: with
# anything waiting they are on the next errand one tick later, from that
# very flag, and take what lies there first. After a delivery at a door
# they walk back to the flag and go on from there just the same.
func watch() -> void:
	var s:=sim.s
	for lane in s.carriers:
		if not sim.Posts.road(s,lane) or lane.mule or not lane.crew:
			continue
		var was: Dictionary=turned.get(lane.badge,{"runs":lane.runs,"open":false})
		var person: Dictionary=s.people[lane.crew[0]]
		if lane.runs>was.runs:
			var todo:=pending(lane)
			var known:=[]
			for keys in todo.values():known.append_array(keys)
			var flag:=FlagStore.target(lane.line,lane.forward)
			was={"runs":lane.runs,"open":not todo.is_empty(),"flag":flag,"here":todo.get(flag,[]),"known":known,
				"tick":s.tick,"door":FlagStore.target(FlagStore.track(lane),lane.forward)!=flag}
		elif was.open and lane.job<0:
			assert(was.door and person.phase=="post" and person.path.size()==2 and person.path.back()==was.flag,str([s.tick,was,person]))
			if s.tick==was.tick+1:steps+=1
		elif was.open:
			var q: Dictionary=s.freight[lane.job]
			var departure:float=FlagStore.track(lane).find(was.flag)
			assert(was.door or s.tick==was.tick+1,str([s.tick,was]))
			assert(is_equal_approx(lane.position-lane.velocity,departure),str([lane.line,lane.position,was]))
			if was.here:
				assert(lane.job in was.here and q.path[q.cursor]==was.flag,str([lane.job,was]))
				kept+=1
			elif q.path[q.cursor]==was.flag:
				# Through traffic: a ware that reached this flag from the
				# next road after the release is lifted right here.
				assert(lane.job not in was.known)
				kept+=1
			else:
				through+=1
			was.open=false
		turned[lane.badge]=was

func run(limit: int, goal: int) -> void:
	var s:=sim.s
	var stock:=sim.total_stock()
	for i in limit:
		sim.advance()
		watch()
		if i%25==0: assert(sound() and sim.total_stock()==stock)
		if s.deliveries==goal: break
	assert(s.deliveries==goal and not s.freight,str([s.deliveries,s.freight.keys()]))

func town() -> void:
	sim=Sim.new()
	sim.begin(144,"shore")
	for b in sim.s.sites.values(): b.paused=true
	turned={}

func lodge(door: int, stock: Dictionary) -> void:
	sim.put(door,"lodge",true)
	sim.s.sites[door].paused=true
	sim.s.sites[door].stock=stock

# With nothing left to do the carrier walks back to the middle of the
# road. A load that turns up on the way is theirs at once: they go on or
# turn round from the very spot, and do not walk to the middle first.
func recalled(behind:bool) -> void:
	town()
	var s:=sim.s
	var a:=G.at(-4,1)
	var b:=G.at(0,1)
	var door:=G.at(-4,0)
	assert(sim.pave(b,a)=="")
	sim.s.land[door]=""
	lodge(door,{"grain":2})
	s.sites[G.HOME].stock.bread=1
	sim.reindex()
	var road:Dictionary=s.carriers[sim.sections.owner[G.edge(a,a+1)]]
	sim.request(door,G.HOME,"grain")
	var at:=-1.
	for i in 900:
		sim.advance()
		if s.deliveries<1 or road.crew.is_empty():continue
		at=sim.Posts.underway(s,road,s.people[road.crew[0]])
		var home:float=sim.Posts.middle(road.line)
		if at>=0. and absf(at-home)>.5 and absf(at-home)<1.5:break
	assert(s.deliveries==1 and at>=0. and road.job<0,str([s.deliveries,at]))
	if behind:sim.request(G.HOME,door,"bread")
	else:sim.request(door,G.HOME,"grain")
	# It lies at its flag already.
	var ware:Dictionary=s.freight.values().front()
	sim.Relay.pickup(s,ware)
	sim.Relay.pass_edge(sim,ware)
	sim.Relay.unload(s,s.freight.keys().front())
	assert(ware.path[ware.cursor]==(b if behind else a))
	var badge:int=road.crew[0]
	var rested:=false
	var moved:=0.
	for i in 400:
		var before:=at
		sim.advance()
		if road.job>=0:
			# The road takes over at the end of the walker's own step.
			var from:float=road.position-road.velocity-FlagStore.track(road).find(road.line.front())
			moved=absf(from-before)
			break
		at=sim.Posts.underway(s,road,s.people[badge])
		if at<0.:
			rested=true
			break
	assert(not rested and road.job>=0 and road.staff==[badge],str([behind,rested,road.job]))
	assert(moved<.34,str([behind,moved]))
	assert(road.forward!=behind and absf(road.velocity)>.2,str([behind,road.forward,road.velocity]))
	for i in 600:
		if s.deliveries==2:break
		sim.advance()
		assert(i%25 or sound())
	assert(s.deliveries==2 and not s.freight)

func _init() -> void:
	recalled(false)
	recalled(true)
	# One road between the entrance flags of a lodge and the Hall, with
	# sacks waiting at both. Every delivery goes through the far flag
	# and in at the door.
	town()
	var s:=sim.s
	var a:=G.at(-3,1)
	var b:=G.at(0,1)
	var door:=G.at(-3,0)
	# A road starts at a flag, so it runs out from the Hall's.
	assert(sim.pave(b,a)=="")
	lodge(door,{"grain":3})
	s.sites[G.HOME].stock.bread=3
	sim.reindex()
	var road: Dictionary=s.carriers[sim.sections.owner[G.edge(a,G.at(-2,1))]]
	assert(road.line==[a,G.at(-2,1),G.at(-1,1),b] and sim.Posts.station(road)==G.at(-2,1))
	for i in 3:
		sim.request(door,G.HOME,"grain")
		sim.request(G.HOME,door,"bread")
	var snapshot:={}
	var begun: int=s.tick
	for i in 900:
		sim.advance()
		watch()
		if i%25==0: assert(sound())
		if kept==2 and not snapshot and not road.has("staff"): snapshot=s.duplicate(true)
		if s.deliveries==6: break
	assert(s.deliveries==6 and not s.freight and snapshot,str([s.deliveries,s.freight.keys()]))
	assert(kept>=4 and steps>=4,str([kept,through,steps]))
	var both:=[kept,through,steps,s.tick-begun]
	var copy:=Sim.new()
	copy.restore(snapshot)
	while copy.s.tick<s.tick: copy.advance()
	assert(copy.s==s)
	# Sacks at one end only: after each delivery the carrier walks
	# straight back from the far flag without a rest at the middle.
	town()
	s=sim.s
	assert(sim.pave(b,a)=="")
	lodge(door,{"grain":4})
	sim.reindex()
	kept=0
	through=0
	steps=0
	for i in 4: sim.request(door,G.HOME,"grain")
	run(900,4)
	assert(through>=2 and kept==0,str([kept,through,steps]))
	var one:=[kept,through,steps]
	# Through traffic: two lodges at the ends of a longer road with the
	# Hall's flag and two more in between. The middle roads put down
	# and lift at plain flags. Flags stand two edges apart, so the west
	# lodge moves one point out and the east one uses the shore street
	# with its plain flag at (2,1).
	town()
	s=sim.s
	a=G.at(-4,1)
	door=G.at(-5,0)
	var far:=G.at(4,1)
	var east:=G.at(4,0)
	assert(sim.pave(b,a)=="" and s.roads.has(far) and s.markers.has(far))
	assert(sim.add_flag(G.at(-2,1))=="" and s.markers.has(G.at(2,1)))
	sim.put(door,"lodge",true,true,G.SIDE+1)
	sim.s.sites[door].paused=true
	sim.s.sites[door].stock={"grain":3}
	sim.put(east,"lodge",true,true,G.SIDE)
	sim.s.sites[east].paused=true
	sim.s.sites[east].stock={"board":3}
	sim.reindex()
	var plain: Dictionary=s.carriers[sim.sections.owner[G.edge(G.at(-2,1),G.at(-1,1))]]
	assert(plain.line==[G.at(-2,1),G.at(-1,1),b] and sim.Posts.station(plain)==G.at(-1,1))
	kept=0
	through=0
	steps=0
	for i in 3:
		sim.request(door,east,"grain")
		sim.request(east,door,"board")
	run(1600,6)
	assert(kept>=4,str([kept,through,steps]))
	print("PASS a carrier between two doors lifted the next sack at the flag just reached %d times in %d ticks, walked straight back for sacks at one end %d times, and %d lifts at the flag just reached in through traffic, with exact replay"%[both[0],both[3],one[1],kept])
	quit()
