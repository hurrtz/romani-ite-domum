extends RefCounted

const G=preload("grid.gd")
const MINES:=["mine","copperpit"]
const Book=preload("catalog.gd")
const LABEL:={"mine":"Iron","copperpit":"Copper"}
# Plots of the prepared district in village.gd: its buildings, flags,
# streets and the open ground behind its large buildings.
const PREPARED:=[Vector2(-4,1),Vector2(-3,1),Vector2(-2,1),Vector2(-1,1),Vector2(0,1),Vector2(1,1),
	Vector2(2,1),Vector2(3,1),Vector2(4,1),Vector2(5,1),Vector2(-3,0),Vector2(-1,2),Vector2(0,2),
	Vector2(0,3),Vector2(0,-3),Vector2(1,-2),Vector2(2,-1),Vector2(2,0),Vector2(2,2),Vector2(2,3),
	Vector2(3,3),Vector2(3,2),Vector2(4,3),Vector2(4,4),Vector2(1,-1),Vector2(3,-2),Vector2(3,-1),
	Vector2(3,0),Vector2(2,-3),Vector2(3,-3),Vector2(4,-2)]

# Read the undisturbed island. Clearing trees or grading a foundation
# must never reroll a vein. On low coasts use the local high ground.
static func formations(s:Dictionary) -> Dictionary:
	var options:Dictionary=s.options
	# All three abundance settings on one island share the same ridge.
	# An extra grove must not move the tree line or lower the ore band.
	if s.get("bare_seams",false):
		options=s.options.duplicate()
		options.resources=1
	var ground:=G.generate(s.seed,options,s.has("original_coast"),false)
	var head:=[]
	var launch:={}
	for cell in ground:
		if ground[cell]=="" and G.distance(cell)<=G.HALL_RADIUS:launch[cell]=true
	var linked:=G.connected(launch)
	for n in G.near(G.HOME,G.HALL_RADIUS):
		if not linked.has(n) or not ground.has(n) or G.coast(ground,n) or s.rise[n]<8:continue
		var p:=G.offset(n)
		if p in PREPARED:continue
		head.append(n)
	head.sort_custom(func(a,b):return s.rise[a]>s.rise[b])
	var level:=22
	if head:level=mini(level,s.rise[head[mini(head.size()-1,13)]])
	var veins:={}
	for cell in ground:
		if s.rise[cell]<level:continue
		var p:=G.offset(cell)
		# A low landing needs reachable starting ore. That local exemption
		# should not make every low ridge inland a mine instead of a meadow.
		if s.get("hinterland",false) and G.distance(cell)>G.HALL_RADIUS and s.rise[cell]<31:continue
		var band:=floori((p.x+2+s.seed%4)/4.)+floori((p.y+s.seed%3)/4.)
		veins[cell]=MINES[posmod(band,2)]
	# A tilted island can have only one band above the landing. Expose
	# a second seam there rather than requiring iron to reach iron.
	for ore in MINES:
		var count:=0
		for n in head:
			if veins.get(n)==ore:count+=1
		for n in head:
			if count>=3:break
			if veins.has(n) and veins[n]!=ore:
				veins[n]=ore
				count+=1
	# Starter groves are the guaranteed source of building timber, even
	# on a lean island. Preserve earlier maps and their completed assays.
	if s.get("bare_seams",false):
		for p in G.FIRST_GROVES:veins.erase(G.at(p.x,p.y))
	return veins

# Measure reserves in units of ore, rounded to whole mine shifts. Only
# changes are saved. A cleared pit still sits over the same deposit.
static func capacity(s:Dictionary,cell:int) -> int:
	var lots:int=[20,40,60][s.options.resources]+posmod(hash(Vector2i(s.seed,G.seed_key(cell))),17)
	return lots*2

static func left(s:Dictionary,cell:int) -> int:
	if s.has("ore_left") and s.ore_left.has(cell):return s.ore_left[cell]
	return capacity(s,cell)

static func spent(s:Dictionary,b:Dictionary) -> bool:
	# The recipe interface knows the site record but not its grid address.
	# Equal stocks at two different mines must not share a reserve.
	for n in s.get("ore_left",{}):
		if s.ore_left[n]==0 and is_same(s.sites.get(n),b):return true
	return false

static func extract(town,cell:int) -> void:
	var s:Dictionary=town.s
	var kind:String=s.sites[cell].kind
	var units:int=Book.RECIPES[kind].units
	var remaining:=left(s,cell)-units
	assert(remaining>=0)
	if not s.has("ore_left"):s.ore_left={}
	s.ore_left[cell]=remaining
	if not remaining:
		town.notice("Land",cell,LABEL[kind]+" seam depleted")
		town.revision+=1

static func issue(town,cell:int,kind:String) -> String:
	if not town.veins.has(cell):return "Choose striped mountain ground"
	var ore:String=town.s.get("assays",{}).get(cell,"")
	if ore=="":return "Send a geologist from a flag to test this ground"
	if not left(town.s,cell):return "This seam is depleted"
	return "" if ore==kind else "Only %s was found here"%LABEL[ore].to_lower()

static func valid(s:Dictionary) -> bool:
	if s.has("bare_seams") and not s.bare_seams is bool:return false
	if not s.get("ore_left",{}) is Dictionary:return false
	for cell in s.get("ore_left",{}):
		var units=s.ore_left[cell]
		if not cell is int or not s.land.has(cell) or not units is int:return false
		if units<0 or units%2 or units>=capacity(s,cell):return false
		var b:Dictionary=s.sites.get(cell,{})
		if b.get("kind") in MINES and units==0 and (not b.ready or b.progress!=0.):return false
	if not s.has("assays"):return true
	if not s.assays is Dictionary or s.assays.size()>s.land.size():return false
	var veins:=formations(s)
	for cell in s.assays:
		if not cell is int or not veins.has(cell) or s.assays[cell]!=veins[cell]:return false
	return true
