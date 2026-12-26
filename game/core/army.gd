extends "charter.gd"

const Planner:=preload("planner.gd")
const Steward:=preload("steward.gd")
const Invasion:=preload("invasion.gd")

func settle(world:Dictionary,seat:int,order:Dictionary) -> void:
	empty_town(world.seed,order.culture,world.options)
	uncover()
	Frontier.bind(s,world)
	s.mode="army"
	s.home=world.camps[seat-1]
	s.seat=seat
	s.level=order.level
	s.ships=[]
	Garrison.start(s)
	Research.bring(self)
	put(s.home,"hall",true,true,G.SIDE)
	found(s.home,false)
	# Assign a strong watch even before the first two claims meet.
	s.command=Garrison.Command.START.duplicate()
	s.command.middle=[5,7,8][s.level]
	s.command.inner=[4,6,8][s.level]
	s.command.attack=[3,4,5][s.level]

const INTERVAL:=[179,127,83]
const OPENINGS:=[
	["lodge","saw","quarry","forester","post","lodge","farm","fort","well","mill","oven"],
	["lodge","fort","saw","quarry","forester","lodge","post","farm","well","mill","oven"],
	["fort","lodge","saw","lodge","quarry","post","forester","lodge","farm","well","mill","oven"]
]

# The council knows starting positions from the map. Reconnaissance is
# still required for a strike. A threatened frontier comes first.
func objective(players:Array) -> int:
	var target:=-1
	var best:=INF
	for town in players:
		if town==self:continue
		var hall:=G.home(town.s)
		var distance:=G.hops(s.home,hall)
		if distance<best:
			target=hall
			best=distance
	return target

func think(players:Array) -> void:
	if s.tick%INTERVAL[s.level]!=s.seat*11:return
	ToolOrders.restock(self)
	if reconnect():return
	Steward.keep(self)
	Planner.study(self)
	var busy:=0
	var posts:=0
	var camps:=0
	for b in s.sites.values():
		if not b.ready and b.kind not in Book.CIVIC:busy+=1
		if b.kind in Book.GARRISONS:
			posts+=1
			if not b.ready:camps+=1
	if busy>=2+s.level+(2 if reserve("board")>20 else 0):return
	var target:=objective(players)
	if target<0:return
	var listed:={}
	for kind in OPENINGS[s.level]:
		listed[kind]=listed.get(kind,0)+1
		if count(kind,false)>=listed[kind] or kind in ["post","fort"] and posts>=2:continue
		if attempt(kind,target):return
	# Then houses and garrisons by turns. Each post needs its soldiers.
	var needs:=Planner.lacking(self,posts)
	var houses:int=s.sites.size()-posts
	var advance:bool=camps<2 and posts*3<Garrison.living(s).size() and not s.has("marches")
	if advance and posts*3<houses and expand(target,needs):return
	for kind in needs.slice(0,3):
		# Save up for a dear one instead of building the cheap ones first.
		if not Planner.affordable(self,kind) or attempt(kind,target):return
	if advance and expand(target,needs):return
	# Catapults come last, with six posts and fifty stones (RttR
	# ai/aijh/BuildingPlanner.cpp:361), and never two close together.
	# Nor before the first attack is due.
	if posts<6 or amount(s.home,"stone")<50 or s.tick<Invasion.peace(s):return
	for fort in forts:
		if sees(fort) and not s.sites.keys().any(func(n):return s.sites[n].kind=="catapult" and G.hops(n,fort)<=Catapult.REACH) and attempt("catapult",fort):return

# If expansion changed the road network, reconnect the surviving outposts,
# and lay a road to whatever the army has taken. Where none leads, look again
# some other time. A Hall that was taken has roads of its own to join.
const SEARCHES:=3
func reconnect() -> bool:
	var ours:=G.connected(s.roads,sections.walking,[s.home])
	var loose:Array=s.sites.keys().filter(func(cell):return cell!=s.home and not s.sites[cell].closing and not (ours.has(front(cell)) or connected(cell) and not G.hall(s,cell)))
	if not loose:return false
	var clear:=Entrances.ground(self)
	var goals:={}
	for n in sections.flags:
		if ours.has(n):goals[n]=true
	var first:int=s.tick/INTERVAL[s.level]
	for i in mini(SEARCHES,loose.size()):
		var line:=G.path(front(loose[(first+i)%loose.size()]),-1,clear,goals,false,{},null,s)
		if line and not lay_road(line):return true
	return false

# Towards the ore that is lacking, otherwise towards the enemy.
func expand(target:int,needs:Array) -> bool:
	for kind in ["coalpit","mine"]:
		if kind in needs:
			var ore:=Planner.seam(self,kind)
			if ore>=0:
				target=ore
				break
	for kind in ["fort","post","picket"]:
		if attempt(kind,target):return true
	return false

# Once the ground around the Hall is taken, look around any garrison (RttR
# AIPlayerJH.cpp:530, a random warehouse or military building). Foresters
# belong to the woodcutters.
func quarter(kind:String) -> int:
	if kind=="bath":
		# In the middle of those who would otherwise be cold.
		var open:=Planner.exposed(self)
		var centre:=s.home as int
		var most:=0
		for n in open:
			var near_by:int=open.filter(func(m):return G.hops(n,m)<=Climate.reach(s,n)-2).size()
			if near_by>most:
				most=near_by
				centre=n
		return centre
	var near:=[s.home]
	if kind=="forester":near=s.sites.keys().filter(func(n):return s.sites[n].kind=="lodge")
	elif s.sites.size()>12:near+=s.sites.keys().filter(func(n):return s.sites[n].has("secured"))
	return near[posmod(hash([s.seed,s.tick,s.seat]),near.size())] if near else s.home

# Spend real construction goods and let normal crews deliver and build.
# Bound the costly entrance searches, rotating retries around obstructions.
func attempt(kind:String,target:int) -> bool:
	if not Planner.affordable(self,kind):return false
	var military:bool=kind in Book.GARRISONS or kind=="lookout"
	var focus:int=target if military or kind=="catapult" else quarter(kind)
	var scores:={}
	var want:=Blueprint.size_of(kind)
	for n in open_land:
		if s.roads.has(n) or entrances.has(n):continue
		if military and G.hops(n,target)>=G.hops(s.home,target):continue
		if kind=="catapult" and G.hops(n,target)>Catapult.REACH:continue
		if kind in Geology.MINES and (Lots.terrain(s,veins,n)!=Lots.Terrain.MINE or Geology.left(s,n,kind)<12):continue
		var bias:=posmod(hash(Vector3i(s.tick,n,s.seed)),20)*.1
		scores[n]=G.hops(n,focus)+bias
	var cells:=scores.keys()
	cells.sort_custom(func(a,b):return scores[a]<scores[b])
	var tries:=0
	var scanned:=0
	var branch:=-1
	for n in cells:
		if Lots.capacity(s,n)<want:continue
		scanned+=1
		if scanned>40:break
		if can_build(n,kind,false):continue
		if kind in Book.RESOURCE:
			var resource:String=Book.RESOURCE[kind]
			if not G.within(n,Trails.REACH[kind]).any(func(p):return territory.has(p) and s.land.get(p)==resource):continue
		if kind=="pier" and not Fishery.reachable(self,n) or kind=="farm" and Fields.room(self,n)<4:continue
		if Book.SHORE_WORK.has(kind) and not Fishery.shore(s,n,Book.SHORE_WORK[kind]-1):continue
		if not build(n,kind):return true
		if tries==0:branch=branch_point(n)
		tries+=1
		if tries>=6:break
	if branch>=0 and not add_flag(branch):return true
	return false
