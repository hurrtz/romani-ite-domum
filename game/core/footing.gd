extends RefCounted

# The ground a fight takes place on (owner, 2026-12-24): what lies within
# four points of the gate decides, for both sides alike. Trees that are felled
# or planted there change it.
const G:=preload("grid.gd")
const Terrain:=preload("terrain.gd")
const Communities:=preload("communities.gd")

enum Ground { OPEN, FOREST, COAST, MOUNTAIN, WETLAND }
const NAMES:=["Open ground","Forest","Coast","Mountains","Wetland"]
# In a sentence: "strong …".
const WHERE:=["on open ground","in forest","on the coast","in the mountains","in wetland"]
const REACH:=4
# So many of the 61 points make a forest, a coast, mountains or a wetland.
# Where several do, the one furthest beyond its number names the place.
const NEED:={Ground.FOREST:12,Ground.COAST:10,Ground.MOUNTAIN:10,Ground.WETLAND:6}

static func at(s:Dictionary,cell:int) -> int:
	var found:={Ground.FOREST:0,Ground.COAST:0,Ground.MOUNTAIN:0,Ground.WETLAND:0}
	for n in G.within(cell,REACH):
		match Terrain.kind(s,2*n):
			Terrain.WATER:found[Ground.COAST]+=1
			Terrain.SWAMP:found[Ground.WETLAND]+=1
			Terrain.MOUNTAIN,Terrain.LAVA,Terrain.SNOW:found[Ground.MOUNTAIN]+=1
		# A young tree hides nobody.
		if s.land.get(n,"")=="tree" and not s.regrowth.has(n):found[Ground.FOREST]+=1
	var best:=Ground.OPEN
	for kind in NEED:
		if found[kind]<NEED[kind]:continue
		if best==Ground.OPEN or found[kind]*NEED[best]>found[best]*NEED[kind]:best=kind
	return best

# 1 where these people fight best, -1 where they fight worst, else 0.
static func suits(culture:int,ground:int) -> int:
	return int(ground in Communities.STRONG[culture])-int(ground in Communities.WEAK[culture])
