extends "charter.gd"

func settle(world:Dictionary,seat:int,order:Dictionary) -> void:
	empty_town(world.seed,order.culture,world.options)
	Frontier.bind(s,world)
	s.mode="army"
	s.home=world.camps[seat-1]
	s.seat=seat
	s.level=order.level
	s.wildlife=[]
	s.ships=[]
	Garrison.start(s)
	put(s.home,"hall",true,true,G.SIDE)
	found(s.home,false)
	# Assign a strong watch even before the first two claims meet.
	s.command=Garrison.Command.START.duplicate()
	s.command.middle=[5,7,8][s.level]
	s.command.inner=[4,6,8][s.level]
	s.command.attack=[3,4,5][s.level]

const INTERVAL:=[179,127,83]
const OPENINGS:=[
	["lodge","saw","quarry","forester","post","farm","fort","well","mill","oven"],
	["lodge","fort","saw","quarry","forester","post","farm","well","mill","oven"],
	["fort","lodge","saw","quarry","post","forester","farm","well","mill","oven"]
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
	# If expansion changed the road network, reconnect the surviving outposts.
	for cell in s.sites:
		if cell==s.home or connected(cell) or s.sites[cell].closing:continue
		var gate:=front(cell)
		var clear:=Entrances.ground(self)
		var goals:={}
		for n in sections.flags:
			if linked.has(n):goals[n]=true
		var line:=G.path(gate,-1,clear,goals,false,{},null,s)
		if line and not lay_road(line):return
	var busy:=0
	var posts:=0
	for b in s.sites.values():
		if not b.ready:busy+=1
		if b.kind in Book.GARRISONS:posts+=1
	if busy>=2+s.level:return
	var target:=objective(players)
	if target<0:return
	var plan:Array=OPENINGS[s.level]
	var skipped:=0
	for kind in plan:
		if count(kind,false):continue
		if kind=="post" and posts>=2:continue
		if kind=="fort" and posts>=2:continue
		if attempt(kind,target):return
		skipped+=1
		if skipped>=2:break
	if posts<6 and (posts<2 or not sees(target) or s.tick>=2300 and not s.has("marches")):
		for kind in ["fort","post","picket"]:
			if attempt(kind,target):return
	for kind in ["lookout","barracks","brew","ranch","tanner","smith"]:
		if not count(kind,false) and attempt(kind,target):return
	# Catapults come last, with six posts and fifty stones (RttR
	# ai/aijh/BuildingPlanner.cpp:361), and never two close together.
	if posts<6 or amount(s.home,"stone")<50:return
	for fort in forts:
		if sees(fort) and not s.sites.keys().any(func(n):return s.sites[n].kind=="catapult" and G.hops(n,fort)<=Catapult.REACH) and attempt("catapult",fort):return

# Spend real construction goods and let normal crews deliver and build.
# Bound the costly entrance searches, rotating retries around obstructions.
func attempt(kind:String,target:int) -> bool:
	for good in Book.COST[kind]:
		if reserve(good)<Book.COST[kind][good]:return false
	var military:bool=kind in Book.GARRISONS or kind=="lookout"
	var focus:int=target if military or kind=="catapult" else s.home
	if kind=="forester" and count("lodge"):focus=of_kind("lodge")
	var scores:={}
	var want:=Blueprint.size_of(kind)
	for n in open_land:
		if s.roads.has(n) or entrances.has(n):continue
		if military and G.hops(n,target)>=G.hops(s.home,target):continue
		if kind=="catapult" and G.hops(n,target)>Catapult.REACH:continue
		var bias:=posmod(hash(Vector3i(s.tick,n,s.seed)),20)*.1
		scores[n]=G.hops(n,focus)+bias
	var cells:=scores.keys()
	cells.sort_custom(func(a,b):return scores[a]<scores[b])
	var tries:=0
	var scanned:=0
	var branch:=-1
	for n in cells:
		scanned+=1
		if scanned>96:break
		if Lots.capacity(s,n)<want or can_build(n,kind,false):continue
		if kind in Book.RESOURCE:
			var resource:String=Book.RESOURCE[kind]
			if not G.within(n,Trails.REACH[kind]).any(func(p):return territory.has(p) and s.land.get(p)==resource):continue
		if not build(n,kind):return true
		if tries==0:branch=branch_point(n)
		tries+=1
		if tries>=6:break
	if branch>=0 and not add_flag(branch):return true
	return false
