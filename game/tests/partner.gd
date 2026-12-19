extends RefCounted

const G = preload("../core/grid.gd")
const Atlas = preload("../core/landmarks.gd")
const Watch = preload("../core/garrison.gd")
const Party = preload("../core/expedition.gd")

# Isolate visits from ordinary production. Build one garrison and use
# measured Hall inventory so every change of goods is attributable.
static func meet(town, culture := 0, tier := 0, kind := "fort") -> Dictionary:
	town.begin(144,"shore",culture)
	var cell: int = town.s.landmarks.keys()[tier*2+1]
	var e: Dictionary = town.s.landmarks[cell]
	var post := -1
	var best := INF
	for n in town.open_land:
		var d := G.offset(cell).distance_to(G.offset(n))
		if d < best and town.can_build(n,kind)=="":
			best = d
			post = n
	var capacity: int = town.Book.GARRISONS[kind].capacity
	assert(best <= Watch.radius(kind,capacity))
	for i in range(4,capacity):
		Watch.recruit(town.s,G.HOME,[],(culture+i-3)%preload("res://core/communities.gd").NAMES.size())
	assert(Party.begin(town,cell,post,"caravan")!="")
	add(town,town.Book.COST[kind])
	assert(town.build(post,kind)=="")
	# Budget deliveries and the walk separately from the real building clock.
	for i in 5600+town.Blueprint.seconds(kind)*town.HZ:
		town.advance()
		if Watch.roster(town.s,post).size()==capacity:
			break
	assert(post in Atlas.posts(town,cell))
	assert(Party.begin(town,cell,post,"caravan")!="")
	return {"post":post,"cell":cell,"place":e}

static func add(town, supply: Dictionary) -> void:
	var store: Dictionary = town.s.sites[G.HOME].stock
	for good in supply:
		store[good] = store.get(good,0)+supply[good]

static func ally(town, pair: Dictionary, choice := "offer") -> void:
	add(town, Party.cost(pair.place.id,choice,3))
	assert(Party.begin(town,pair.cell,pair.post,choice,3)=="")
	for i in 3000:
		town.advance()
		if town.s.mission.is_empty() and town.s.freight.is_empty() and town.s.tick%5==0:
			break
	assert(pair.place.choice==choice and pair.place.resolved>=0)
	assert(Party.begin(town,pair.cell,pair.post,"offer")!="")
	assert(Party.begin(town,pair.cell,pair.post,"battle",1)!="")
	assert(Party.begin(town,pair.cell,pair.post,"search")!="")
