extends RefCounted

# The buried find of a campaign island. A heap of old stones marks it, as far
# out as the gate but on another side, and the letter says where to look.
# Its point carries a land value of its own, so nothing is built, planted or
# walked there. Once the border takes it in, the Hall can send a carrier, who
# digs it up and brings it home as with the chests (expedition.gd). The
# record has the shape of a landmark's, with an id beyond all of them.
const G=preload("grid.gd")
const LAND:="cairn"
const ID:=8
# Trees keep off the points around it.
const CLEARING:=1

static func record(s:Dictionary) -> Dictionary:
	return s.campaign.get("cairn",{}) if s.has("campaign") else {}

static func at(s:Dictionary) -> int:
	return record(s).get("cell",-1)

static func found(s:Dictionary) -> bool:
	return record(s).get("found",-1)>=0

static func taken(s:Dictionary) -> bool:
	return record(s).get("resolved",-1)>=0

# The heap that is still there to be opened and that the player has seen.
static func covers(s:Dictionary,cell:int) -> bool:
	return cell>=0 and at(s)==cell and found(s) and not taken(s)

static func raise(town,cell:int) -> void:
	var s:Dictionary=town.s
	assert(s.land.get(cell) in ["","tree"] and not s.sites.has(cell) and not s.roads.has(cell) and not s.landmarks.has(cell))
	for n in G.within(cell,CLEARING):
		if s.land.get(n)=="tree":s.land[n]=""
	s.land[cell]=LAND
	s.campaign.cairn={"cell":cell,"id":ID,"found":-1,"resolved":-1,"choice":"","attempts":0}
	town.refresh_land()

static func watch(town) -> void:
	var s:Dictionary=town.s
	var heap:=record(s)
	if not heap or heap.found>=0 or not (town.territory.has(heap.cell) or s.sight.has(heap.cell)):return
	heap.found=s.tick
	town.notice("Council",heap.cell,"An old cairn. Bring it inside your border and see what lies beneath.","discovery")

# The carrier is home. The ground is a meadow like any other again.
static func clear(town) -> void:
	town.s.land[at(town.s)]=""
	town.refresh_land()

static func valid(s:Dictionary) -> bool:
	var marked:=0
	for cell in s.land:marked+=int(s.land[cell]==LAND)
	if not s.has("campaign") or not s.campaign is Dictionary or not s.campaign.has("cairn"):return marked==0
	var heap=s.campaign.cairn
	if not heap is Dictionary or not is_same(heap.get("id"),ID) or not heap.get("cell") is int or not s.land.has(heap.cell):return false
	for key in ["found","resolved"]:
		if not heap.get(key) is int or heap[key]<-1 or heap[key]>s.tick:return false
	if heap.resolved>=0 and (heap.found<0 or heap.found>heap.resolved):return false
	if heap.get("choice")!=("search" if heap.resolved>=0 else "") or not is_same(heap.get("attempts"),0):return false
	return marked==int(heap.resolved<0) and (heap.resolved>=0 or s.land[heap.cell]==LAND)
