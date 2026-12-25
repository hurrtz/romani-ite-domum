extends RefCounted

const G = preload("grid.gd")
const Atlas = preload("landmarks.gd")
const Book = preload("catalog.gd")
const Research = preload("research.gd")
const Terrain = preload("terrain.gd")

# Settlers II work radii in edges from the building (RttR
# figures/nofFarmhand.cpp:40-65 with the first value of each
# addons/*ReachRadius.h; the hunter from gameData/JobConsts.h:53).
const REACH := {"lodge":6,"quarry":8,"forester":6,"pier":7,"farm":2,"hunter":19}
# Longest walk out to a work point and back to the flag
# (figures/nofFarmhand.cpp:122,252) and of a hunt (figures/nofHunter.cpp:26).
const OUT := 20
const HOME := 40
const HUNT := 50
# Rings searched beyond the first ring with a work point
# (figures/nofFarmhand.cpp:98-113): the stonemason keeps to the nearest.
const MORE := {"lodge":1,"quarry":0,"forester":1,"pier":1,"farm":1,"hunter":1}
# Before every trip the worker waits inside for wait1 game frames
# (gameData/JobConsts.cpp:19-58, figures/nofBuildingWorker.cpp:180).
# The same wait follows a search that found nothing (nofFarmhand.cpp:181).
const REST_GF := {"lodge":789,"quarry":825,"pier":825,"forester":304,"hunter":300,"farm":106}
# One flat edge takes a third of a game second for every walker.
const EDGE_SECONDS := G.EDGE_TICKS/10.

# Game frames to ticks: 20 GF are one second at normal speed, a tick is
# 0.3 seconds.
# How far this trade of this town goes, with what the academy found out.
static func span(s:Dictionary,kind:String) -> int:
	return REACH[kind]+Research.spread(s,kind)

static func ticks(gf:float) -> int:
	return roundi(gf/6.)

static func seconds(gf:float) -> float:
	return gf/60.

# The worker rests inside before each trip. A worker who has never
# rested starts with a full rest, as RttR does on arrival.
static func rested(s:Dictionary,b:Dictionary) -> bool:
	if not b.has("rest_until"):
		rest(s,b)
		return false
	return s.tick>=b.rest_until

static func rest(s:Dictionary,b:Dictionary) -> void:
	b.rest_until=s.tick+ticks(REST_GF[b.kind])

# One deterministic draw per building and tick, so replays repeat.
static func random(s:Dictionary,salt:int,count:int) -> int:
	if count<=1:return 0
	return posmod(hash(Vector4i(s.seed,salt,s.tick,count)),count)

# PathConditionHuman.h:19-26: people cross trees, flags and roads. A
# building, a fire, granite, a grain field, a landmark or water stops them,
# and so do pure swamp and the edge of lava and snow (PathConditionReachable.h).
static func passable(s:Dictionary,n:int) -> bool:
	return s.land.has(n) and clear(s,n) and Terrain.passable(s,n)

static func clear(s:Dictionary,n:int) -> bool:
	var land:String=s.land[n]
	return (land=="" or land=="tree") and not G.occupied(s,n) and not Atlas.blocks(s,n)

# Breadth-first walk off the road, as findHumanPath: every edge counts
# once. From a building the first step always leads to its flag
# (nofFarmhand.cpp:175-176), so nobody walks round the house. The goal
# itself may be blocked (a tree, granite or a field), so record blocked
# points but never walk on through them.
static func reach(s:Dictionary,start:int,limit:int) -> Dictionary:
	var parent:={start:-1}
	var depth:={start:0}
	var queue:=[start]
	var b:Dictionary=s.sites.get(start,{})
	if b.has("facing") and b.facing in G.STEPS:
		var flag:int=start+b.facing
		parent[flag]=start
		depth[flag]=1
		queue=[flag]
	var ground:=Terrain.footing(s)
	var cursor:=0
	while cursor<queue.size():
		var prev:int=queue[cursor]
		cursor+=1
		var d:int=depth[prev]+1
		if d>limit:continue
		if not ground[prev]:ground[prev]=Terrain.footed(s,prev)
		var ways:=ground[prev]
		for k in 6:
			if not ways&1<<k:continue
			var n:int=prev+G.STEPS[k]
			if parent.has(n) or n<0 or n>=G.COUNT or absi(n%G.SIDE-prev%G.SIDE)>1 or not s.land.has(n):continue
			parent[n]=prev
			depth[n]=d
			if not ground[n]:ground[n]=Terrain.footed(s,n)
			if ground[n]&Terrain.STAND and clear(s,n):queue.append(n)
	return {"parent":parent,"depth":depth}

static func route(area:Dictionary,goal:int) -> Array:
	if not area.parent.has(goal):return []
	var path:=[goal]
	while area.parent[path.front()]>=0:
		path.push_front(area.parent[path.front()])
	return path

# The shortest walk between two points within a limit, or none.
static func walk(s:Dictionary,from:int,to:int,limit:int) -> Array:
	if from==to:return [from]
	if G.hops(from,to)>limit:return []
	return route(reach(s,from,limit),to)

# Points by edge distance from a centre: ring r holds every point r
# edges away, the order RttR searches (nofFarmhand.cpp:117-121).
static func rings(cell:int,radius:int) -> Array:
	var result:=[]
	for r in radius+1:result.append([])
	var p:=G.offset(cell)
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var h:=maxi(absi(x),absi(y)) if x*y>=0 else absi(x)+absi(y)
			if h<1 or h>radius:continue
			var n:=G.at(int(p.x)+x,int(p.y)+y)
			if n>=0:result[h].append(n)
	return result

# RttR's choice of a work point (nofFarmhand.cpp:95-165): take every
# usable point in the first ring that has any, and in the next ring
# with one (none for the stonemason). Pick at random among the best
# quality class. quality returns 0 (best), 1 or -1 (not possible).
# Returns the walk from the building to the point, or [].
static func choose(s:Dictionary,start:int,kind:String,quality:Callable,taken:={},limit:=OUT) -> Array:
	var area:=reach(s,start,limit)
	var classes:=[[],[]]
	var found:=0
	var all:=rings(start,span(s,kind))
	for r in range(1,all.size()):
		var any:=false
		for n in all[r]:
			if taken.has(n) or not area.depth.has(n):continue
			if s.has("domain") and not s.domain.has(n):continue
			var q:int=quality.call(n)
			if q<0:continue
			classes[q].append(n)
			any=true
		if any:
			found+=1
			if found>MORE[kind]:break
	for options in classes:
		if options:return route(area,options[random(s,G.seed_key(start),options.size())])
	return []

# Every point a worker could use now, nearest first; for planning views
# and for the question whether a hut has anything to do.
static func targets(s:Dictionary,start:int,kind:String,quality:Callable,limit:=OUT) -> Array:
	var area:=reach(s,start,limit)
	var result:=[]
	var all:=rings(start,span(s,kind))
	for r in range(1,all.size()):
		for n in all[r]:
			if area.depth.has(n) and quality.call(n)>=0:result.append(route(area,n))
	return result

# A fully grown tree or a granite pile, for the woodcutter and the
# stonemason (nofWoodcutter.cpp:89-101, nofStonemason.cpp:70-75).
static func resource(s:Dictionary,kind:String) -> Callable:
	var wanted:String=Book.RESOURCE[kind]
	return func(n:int) -> int:
		if s.land.get(n)!=wanted:return -1
		if wanted=="tree" and s.regrowth.has(n):return -1
		return 0

static func paths(s:Dictionary,start:int,kind:String) -> Array:
	return targets(s,start,kind,resource(s,kind))

# A point whose six triangles are meadow: no water, mountain, sand or swamp.
# This is where trees and grain grow (TerrainDesc::isVital).
static func vital(s:Dictionary,veins:Dictionary,n:int) -> bool:
	return s.land.has(n) and not veins.has(n) and Terrain.meadow(s,n)
