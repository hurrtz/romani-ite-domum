extends RefCounted

const G=preload("grid.gd")
const Research=preload("research.gd")
const WATER:="channel"

# Only the flags are on land. A point off the land has six water triangles.
static func wet(s:Dictionary,cell:int) -> bool:
	return cell>=0 and cell<G.COUNT and not s.land.has(cell) and s.has("options")

static func channel(s:Dictionary,n:int) -> bool:
	return is_same(s.roads.get(n),WATER)

# Test the entire wet part against the coastline so the rower cannot cut across a headland.
static func edge(s:Dictionary,a:int,b:int) -> bool:
	if not G.adjacent(a,b):return false
	if s.land.has(a) and s.land.has(b):return false
	var start:=G.offset(b if s.land.has(a) else a)
	var end:=G.offset(a if s.land.has(a) else b)
	var dock:bool=s.land.has(a) or s.land.has(b)
	var shape:=G.Shores.profile(s.seed,s.options)
	var sand:=false
	for i in range(1,6):
		var spot:=start.lerp(end,i/6.)
		if G.elevation(spot,s.seed,G.Options.chart(s),shape)>=0.:
			if not dock:return false
			sand=true
		elif sand:return false
	return true

# Apply the land claim radii on the sea without adding a single
# offshore tile to the settlement's ordinary buildable territory.
static func owned(town,n:int) -> bool:
	for hall in G.halls(town.s):
		if G.hops(n,hall)<=town.hall_reach(hall):return true
	for cell in town.havens():
		if G.hops(n,cell)<=town.Harbours.REACH:return true
	for cell in town.s.sites:
		var guards:int=town.on_watch(cell)
		if guards and G.hops(n,cell)<=town.Garrison.radius(town.s.sites[cell].kind,guards):return true
	return false

static func landing(town,n:int) -> bool:
	return town.s.land.has(n) and G.coast(town.s.land,n) and not town.Streets.flag_issue(town,n)

static func open(town,n:int) -> bool:
	return n>=0 and n<G.COUNT and not town.s.roads.has(n) and owned(town,n) and wet(town.s,n)

static func can_launch(town,n:int) -> bool:
	if not town.s.markers.has(n) or not landing(town,n):return false
	for d in G.STEPS:
		if open(town,n+d) and edge(town.s,n,n+d):return true
	return false

# Settlers II: a boat road is at most five links long (RttR
# GameWorldBase::GetMaxRoadLength for water roads).
const MAX_LINKS := 5

# With canal boats it may be longer (research.gd).
static func longest(s:Dictionary) -> int:
	return Research.FERRY if Research.has(s,"canal") else MAX_LINKS

static func warning(town,path:Array,finish:=true) -> String:
	var s:Dictionary=town.s
	if not path or not s.markers.has(path.front()) or not landing(town,path.front()):return "Start at an owned shore flag"
	if path.size()-1>longest(s):return "A ferry spans at most %s links"%["nine" if longest(s)==Research.FERRY else "five"]
	if finish:
		if path.size()<3:return "Add at least two links"
		if not landing(town,path.back()):return "End at a clear shore flag site"
		if path.back()-path.front() in G.STEPS:return "Leave one point between flags"
	var seen:={path.front():true}
	var links:Dictionary=s.links.duplicate()
	for i in range(1,path.size()):
		var n:int=path[i]
		var last:int=path[i-1]
		if seen.has(n):return "Undo a section before turning back"
		seen[n]=true
		if (not finish or i<path.size()-1) and not open(town,n):return "Choose open water inside your border"
		var key:=G.edge(n,last)
		if links.has(key) or not edge(s,last,n):return "Choose a clear channel"
		links[key]=true
	return ""

# Stop a leg at the first clicked shore. A buoy is a bend only. The
# only permitted land inside the draft is its starting flag.
static func extend(town,draft:Array,end:int) -> Array:
	if not draft or draft.has(end):return []
	var shore:bool=town.s.land.has(end)
	if not (landing(town,end) if shore else open(town,end)):return []
	if shore and end-draft.front() in G.STEPS:return []
	var s:Dictionary=town.s
	var prev:={}
	for i in draft.size():
		prev[draft[i]]=-1
	var queue:=[draft.back()]
	var cursor:=0
	var water:={}
	while cursor<queue.size():
		var a:int=queue[cursor]
		cursor+=1
		for d in G.STEPS:
			var n:int=a+d
			if prev.has(n):continue
			if not water.has(n):water[n]=n==end or open(town,n)
			if not water[n] or not edge(s,a,n):continue
			prev[n]=a
			if n==end:
				var path:=draft.duplicate()
				while n!=draft.back():
					path.insert(draft.size(),n)
					n=prev[n]
				return [] if warning(town,path,shore) else path
			queue.append(n)
	return []

static func lay(town,path:Array) -> String:
	var why:=warning(town,path)
	if why:return why
	town.Streets.lay(town.s,path)
	for cell in path.slice(1,-1):town.s.roads[cell]=WATER
	town.reindex()
	return ""
