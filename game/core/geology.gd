extends RefCounted

const G=preload("grid.gd")
const Terrain=preload("terrain.gd")
const Book=preload("catalog.gd")
const Research=preload("research.gd")
const MINES:=Research.MINES
const LABEL:={"mine":"Iron ore","coalpit":"Coal","goldpit":"Gold","granitepit":"Granite"}
# Ground resources per point as in Settlers II (RttR gameTypes/Resource.h):
# a kind and 0-15 units, packed into one byte of s.deposits. Code 0 is
# nothing.
const ORES:=["","mine","coalpit","goldpit","granitepit"]
# Shares of the mountain per code (RttR mapGenerator/MapSettings.h:47-50).
const SHARES:=[0,36,40,9,15]
# The landing's own ridge deals its points out in this order.
const RIDGE:=[1,2,4,1,2,3]
const UNITS:=15
# RttR gameData/JobConsts.h:49: a mine digs within two points.
const REACH:=2
# Units per mountain point by abundance. RttR's map generator draws 1-8
# (mapGenerator/Resources.cpp:228).
const AMOUNTS:=[Vector2i(1,5),Vector2i(1,8),Vector2i(3,11)]

# Mine points: all six triangles are mountain (BQCalculator.h:66-67).
static func formations(s:Dictionary) -> Dictionary:
	var veins:={}
	for cell in s.land:
		if Terrain.quality(s,cell)==Terrain.Point.MINE:veins[cell]=true
	return veins

# RttR mapGenerator/Resources.cpp:196-237: walk the mine points, pick an ore
# by its share and fill a cluster around the point where that ore is due.
# Nearer mountains first, so the landing's own ridge holds every ore. A
# cluster is the reach of one mine.
static func deposit(s:Dictionary) -> PackedByteArray:
	var ground:=PackedByteArray()
	ground.resize(G.COUNT)
	var points:Array=formations(s).keys()
	points.sort_custom(func(a,b):
		var da:=G.distance_squared(a,G.HOME)
		var db:=G.distance_squared(b,G.HOME)
		return da<db or (da==db and a<b))
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(s.seed,0x0e5))
	var amounts:Vector2i=AMOUNTS[s.options.resources]
	var budget:=[]
	budget.resize(ORES.size())
	budget.fill(0)
	var total:=0
	for share in SHARES:total+=share
	var turn:=0
	for cell in points:
		# Within the first claim the ores take turns point by point, so even
		# a short ridge beside the landing holds all of them.
		# The Hall claims a hexagon of nine edges (G.within).
		var home:=G.hops(cell,G.HOME)<=int(G.HALL_RADIUS)
		if home and ground[cell]:continue
		var code:int=RIDGE[turn%RIDGE.size()] if home else lot(rng.randi_range(1,total))
		turn+=1
		budget[code]+=1
		if not home and (budget[code]<=0 or ground[cell]):continue
		for n in reach(cell).slice(0,1 if home else 19):
			if ground[n] or not s.land.has(n) or Terrain.quality(s,n)!=Terrain.Point.MINE:continue
			budget[code]-=1
			ground[n]=code*16+rng.randi_range(amounts.x,amounts.y)
	return ground

static func lot(drawn:int) -> int:
	for code in SHARES.size():
		drawn-=SHARES[code]
		if drawn<=0 and code:return code
	return 1

# The point itself, then each ring outwards, in a fixed order (RttR
# getPointsInRadius with the centre first).
static func reach(cell:int) -> Array:
	var result:=[cell]
	for d in G.FAN:result.append(cell+d)
	for d in G.RING:result.append(cell+d)
	return result

static func ore(s:Dictionary,cell:int) -> String:
	if not s.has("deposits"):return ""
	return ORES[s.deposits[cell]>>4] if s.deposits[cell]&15 else ""

static func units(s:Dictionary,cell:int) -> int:
	return s.deposits[cell]&15 if s.has("deposits") else 0

static func mine_kind(s:Dictionary,cell:int,kind:="") -> String:
	if kind:return kind
	return s.sites[cell].kind if s.sites.has(cell) else ""

# Ore of the mine's kind still within its reach.
static func left(s:Dictionary,cell:int,kind:="") -> int:
	kind=mine_kind(s,cell,kind)
	var total:=0
	for n in reach(cell):
		if ore(s,n)==kind:total+=units(s,n)
	return total

# Nothing left to dig, and nobody who knows how to go deeper.
static func idle(s:Dictionary,cell:int) -> bool:
	return not Research.has(s,"galleries") and left(s,cell)==0

static func spent(s:Dictionary,b:Dictionary) -> bool:
	if Research.has(s,"galleries"):return false
	# The recipe interface knows the site record but not its grid address.
	for n in s.sites:
		if is_same(s.sites[n],b):return left(s,n)==0
	return false

# RttR figures/nofMiner.cpp:79-92 and 185-197: every unit comes from the
# nearest point within reach that still holds the mine's ore.
static func extract(town,cell:int) -> void:
	var s:Dictionary=town.s
	var kind:String=s.sites[cell].kind
	# On some islands the mines never run out (RttR has the same setting,
	# addons/AddonInexhaustibleMines.h).
	if s.get("options",{}).get("mines",0):return
	for i in Book.RECIPES[kind].units:
		for n in reach(cell):
			if ore(s,n)==kind:
				s.deposits[n]-=1
				break
	if not left(s,cell):
		town.notice("Land",cell,LABEL[kind]+(" worked out. The miners dig deeper, at a quarter of their pace." if Research.has(s,"galleries") else " worked out. The mine finds nothing more."))
		town.revision+=1

static func valid(s:Dictionary) -> bool:
	if not Terrain.valid(s):return false
	if not s.has("deposits"):return true
	if not s.deposits is PackedByteArray or s.deposits.size()!=G.COUNT:return false
	for cell in s.land:
		if s.deposits[cell]>>4>=ORES.size():return false
	return true
