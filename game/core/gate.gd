extends RefCounted

# The old stone gate of a campaign chapter, after Settlers II (RttR
# MissionEvents, map objects 560 and 561). It sleeps on the island from the
# first day, hidden by the fog. Once the border takes in its point it wakes,
# and that alone wins the chapter. Its point and the six around it carry
# their own land value, so nothing is built, planted or walked there,
# whichever way the island is turned.
const G=preload("grid.gd")
const LAND:="gate"
const INSCRIPTION:="ROMANI ITE DOMVM"
# No tree stands this close, so the arch shows from every side.
const CLEARING:=3
# Once found it lights the ground around it, and stays in sight.
const GLOW:=4

static func at(s:Dictionary) -> int:
	return s.campaign.gate if s.has("campaign") else -1

static func ground(cell:int) -> Array:
	return [cell]+G.FAN.map(func(d):return cell+d)

static func found(s:Dictionary) -> bool:
	return s.has("campaign") and s.campaign.found>=0

static func awake(s:Dictionary) -> bool:
	return s.has("campaign") and s.campaign.done>0

# The point under a click or on the chart belongs to a gate already found.
static func covers(s:Dictionary,cell:int) -> bool:
	return s.land.get(cell)==LAND and found(s)

static func raise(town,cell:int) -> void:
	var s:Dictionary=town.s
	for n in ground(cell):
		assert(s.land.has(n) and s.land[n]!="field" and not s.sites.has(n) and not s.roads.has(n) and not s.landmarks.has(n))
		s.land[n]=LAND
	for n in G.within(cell,CLEARING):
		if s.land.get(n)=="tree":s.land[n]=""
	town.refresh_land()

# Seeing it for the first time only brings a message. Holding its ground
# wins, even if that ground is lost again later.
static func watch(town) -> void:
	var s:Dictionary=town.s
	var story:Dictionary=s.campaign
	var held:bool=town.territory.has(story.gate)
	if story.found<0 and (held or s.sight.has(story.gate)):
		story.found=s.tick
		town.update_sight()
		if not held:town.notice("Land",story.gate,"An old stone gate. Bring it inside your border.","discovery")
	if story.done<0 and held:
		story.done=s.tick
		town.notice("Land",story.gate,"The gate is open.")

# How many points the border still has to grow.
static func gap(town,cell:=-1) -> int:
	if cell<0:cell=at(town.s)
	if town.territory.has(cell):return 0
	var best:=G.SIDE
	for n in town.border:best=mini(best,G.hops(n,cell))
	return best

static func valid(s:Dictionary) -> bool:
	var marked:=0
	for cell in s.land:marked+=int(s.land[cell]==LAND)
	if not s.has("campaign"):return marked==0
	var story=s.campaign
	if not story is Dictionary:return false
	if not story.get("gate") is int or not story.get("found") is int or story.found<-1 or story.found>s.tick:return false
	return marked==7 and ground(story.gate).all(func(n):return s.land.get(n)==LAND)
