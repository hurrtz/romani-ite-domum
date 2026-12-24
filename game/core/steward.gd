extends RefCounted

# The housekeeping of a computer player. Building alone leaves one narrow
# tree of roads with every load at the Hall's flag, worked-out mines and
# wells nobody drinks from. Each function does one thing at most and tells
# whether it did.
const G:=preload("grid.gd")
const Streets:=preload("streets.gd")
const Entrances:=Streets.Entrances
const Geology:=preload("geology.gd")
const Granite:=preload("granite.gd")
const Fishery:=preload("fishery.gd")
# Flags looked at for a shortcut, and how much shorter it has to be (RttR
# ai/aijh/AIConstruction.cpp:570 has ten points and five times). Our plots
# leave less room between the streets.
const AROUND:=10
const SHORTER:=2.5
# Stores of a good at which its makers rest, and start again.
const PLENTY:=48
const ENOUGH:=24
# Nobody but the scholar and a few buildings want these.
const RARE:=12
const SCARCE:=6
const LUXURY:={"sandpit":"sand","glassworks":"glass","fold":"wool","loom":"cloth","saddler":"harness","olive":"olives","claypit":"clay","potter":"pot","oil":"oil"}
const RATIONED:={"well":"water","lodge":"log","quarry":"stone","farm":"grain","kiln":"coal","tanner":"leather","cordwainer":"boots","brew":"ale"}

# A flag on every second point, so that each stretch has a carrier of its
# own (AIConstruction.cpp:116).
static func plant(town) -> bool:
	var s:Dictionary=town.s
	var set:=false
	for index in town.sections.lines.size():
		var line:Array=town.sections.lines[index]
		if line.size()<5 or town.sections.ferries.has(index):continue
		for i in range(2,line.size()-2):
			var n:int=line[i]
			if s.markers.has(n) or town.flag_issue(n):continue
			s.markers[n]=true
			set=true
	if set:town.reindex()
	return set

# → the number of links from a flag to every point, over the roads or over
# free ground up to a distance.
static func reach(from:int,open:Callable,limit:int) -> Dictionary:
	var steps:={from:0}
	var queue:=[from]
	var cursor:=0
	while cursor<queue.size():
		var here:int=queue[cursor]
		cursor+=1
		if steps[here]>=limit:continue
		for d in G.STEPS:
			var n:int=here+d
			if steps.has(n) or not open.call(here,n):continue
			steps[n]=steps[here]+1
			queue.append(n)
	return steps

# A second way where the first one is a long detour. Busy flags come first.
static func shorten(town) -> bool:
	var s:Dictionary=town.s
	var waiting:={}
	for q in s.freight.values():
		if q.aboard and q.runner<0:waiting[q.path[q.cursor]]=waiting.get(q.path[q.cursor],0)+1
	var flags:Array=town.sections.flags.keys().filter(func(n):return town.linked.has(n))
	if not flags:return false
	var from:int=flags[posmod(hash([s.seed,s.tick,s.home]),flags.size())]
	if waiting:
		var busy:=waiting.keys().filter(func(n):return town.linked.has(n))
		if busy and s.tick%2:from=busy.reduce(func(a,b):return a if waiting[a]>=waiting[b] else b)
	var ground:=Entrances.ground(town)
	var over:=reach(from,func(a,b):return ground.has(b) or s.markers.has(b) and not s.links.has(G.edge(a,b)) and not s.roads.has(a) or a==from and ground.has(b),AROUND)
	var along:=reach(from,func(a,b):return town.sections.walking.has(G.edge(a,b)),1<<20)
	var best:=-1
	var gain:=0.
	for n in over:
		if n==from or not s.markers.has(n) or not along.has(n) or over[n]<2:continue
		var worth:float=along[n]-SHORTER*over[n]
		if worth>gain:
			gain=worth
			best=n
	if best<0:return false
	var line:=G.path(from,best,ground,{},false,{},null,s)
	return line.size()>2 and town.lay_road(line)==""

# A mine without ore, a quarry without stone and a pier without fish go, so
# that the next one is built elsewhere (AIPlayerJH.cpp:1255).
static func clear(town) -> bool:
	var s:Dictionary=town.s
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.ready or b.closing:continue
		if b.kind in Geology.MINES and not Geology.left(s,cell) or \
				b.kind=="quarry" and not b.has("cutting") and Granite.path(town,cell).is_empty() or \
				b.kind=="pier" and not b.has("fishing") and not Fishery.reachable(town,cell):
			town.raze(cell)
			return true
	return false

# Whoever makes what nobody needs only fills the roads
# (AIPlayerJH.cpp:1494, there for granite).
static func ration(town) -> void:
	for b in town.s.sites.values():
		if not b.ready or b.closing or not (RATIONED.has(b.kind) or LUXURY.has(b.kind)):continue
		var rare:=LUXURY.has(b.kind)
		var stock:int=town.reserve(LUXURY[b.kind] if rare else RATIONED[b.kind])
		if stock>=(RARE if rare else PLENTY):b.paused=true
		elif stock<=(SCARCE if rare else ENOUGH):b.paused=false

static func keep(town) -> void:
	ration(town)
	if plant(town) or clear(town):return
	shorten(town)
