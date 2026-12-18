extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

var sim: Sim
var disk:=Disk.new()
var where:={}
var moves:=[]

# Whoever changes from one road straight to another, without going
# home in between, was lent.
func watch() -> void:
	var s:=sim.s
	var now:={}
	for lane in s.carriers:
		for id in lane.crew: now[id]=lane.id
	for id in now:
		if where.has(id) and where[id]!=now[id]:
			var from: Dictionary=s.carriers[where[id]]
			moves.append([id,where[id],now[id],s.tick-from.last,from.quota])
			# They walk over from the place where they stood, and a save
			# in the middle of that walk keeps both ends of it.
			var p: Dictionary=s.people[id]
			var record:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(p.phase=="post" and p.path.size()>1 and p.road==from.badge and p.stood in [0,1,2] and disk.valid(record),str(p))
			assert(sim.Posts.road(s,from) and from.line.has(p.path.front()) and not s.carriers[now[id]].line.has(p.path.front()))
			var stood: int=p.stood
			p.stood=3
			assert(not disk.valid(record))
			p.stood=stood
			p.erase("road")
			assert(not disk.valid(record))
			p.road=from.badge
	for p in s.people.values():
		if p.has("stood"): assert(p.phase=="post")
	where=now

func carry(door: int, limit:=700) -> void:
	var s:=sim.s
	var done: int=s.deliveries
	s.sites[door].stock={"grain":1}
	var key: int=s.serial
	sim.request(door,G.HOME,"grain")
	for i in limit:
		sim.advance()
		watch()
		if i%50==0: assert(disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
		if not s.freight.has(key): break
	assert(not s.freight.has(key) and s.deliveries==done+1,str([s.freight.keys(),s.deliveries]))

# Three automatic roads in a row with a lodge at each of the first two
# flags. A sack from the second lodge brings carriers to the second and
# third road. When they have rested, a sack from the first lodge needs
# hands at its door and on the first road: the rested carriers move
# over before anybody is called from home.
func _init() -> void:
	sim=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var first:=G.at(-3,0)
	var second:=G.at(-2,0)
	assert(sim.pave(start,G.at(0,1))=="")
	for cell in [G.at(-2,1),G.at(-1,1)]: assert(sim.add_flag(cell)=="")
	for door in [first,second]:
		sim.put(door,"lodge",true)
		s.sites[door].paused=true
	sim.reindex()
	var posts:=sim.Posts
	var roads: Array=s.carriers.filter(func(lane): return posts.road(s,lane) and lane.line.any(func(cell): return cell in [start,G.at(-2,1),G.at(-1,1)]))
	assert(roads.size()==3,str(s.carriers.map(func(lane): return [lane.line.map(func(c): return G.offset(c)),posts.road(s,lane)])))
	for lane in roads: assert(lane.quota==posts.AUTO)
	carry(second)
	# Nobody was lent while every road had only just been used.
	assert(moves.is_empty(),str(moves))
	var out: Array=where.keys()
	assert(out.size()>=2 and roads[0].crew.is_empty())
	for i in posts.REST+10:
		sim.advance()
		watch()
	assert(moves.is_empty() and where.keys()==out)
	carry(first)
	# The rested carriers moved over. Each came from an automatic road
	# that had been quiet for the whole rest.
	assert(moves.size()>=1,str(moves))
	for move in moves: assert(move[0] in out and move[3]>=posts.REST and move[4]==posts.AUTO,str(moves))
	var lent: int=moves.size()
	# A road with a number keeps its people.
	var kept: Dictionary=roads[2]
	assert(posts.quota(sim,kept.id,1)=="")
	for i in posts.REST+60:
		sim.advance()
		watch()
	assert(kept.crew.size()==1)
	var guard: int=kept.crew[0]
	moves.clear()
	carry(first)
	for i in posts.REST+10:
		sim.advance()
		watch()
		assert(kept.crew==[guard])
	carry(second)
	assert(kept.crew==[guard])
	for move in moves: assert(move[0]!=guard and move[1]!=kept.id and move[3]>=posts.REST and move[4]==posts.AUTO,str(moves))
	for i in posts.QUIET+200: sim.advance()
	for lane in s.carriers: assert(lane.crew.is_empty() or lane.id==kept.id)
	for p in s.people.values(): assert(not p.has("stood") and not p.has("road"))
	print("PASS rested carriers walked over to the road that needed them %d times, never before the rest was over, and a numbered road kept its own"%lent)
	quit()
