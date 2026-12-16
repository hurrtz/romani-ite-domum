extends RefCounted

const G = preload("../core/grid.gd")
const Atlas = preload("../core/landmarks.gd")
const Watch = preload("../core/garrison.gd")
const Party = preload("../core/expedition.gd")

# Isolate visits from ordinary production. Build a single fort and use
# measured Hall inventory so every change of goods is attributable.
static func meet(town, culture := 0, tier := 0) -> Dictionary:
	town.begin(144,"shore",culture)
	var cell: int = town.s.landmarks.keys()[tier*2+1]
	var e: Dictionary = town.s.landmarks[cell]
	var post := -1
	var best := INF
	for n in town.open_land:
		var d := G.offset(cell).distance_to(G.offset(n))
		if d < best and town.can_build(n,"fort")=="":
			best = d
			post = n
	assert(best <= Watch.radius("fort",4))
	assert(Party.begin(town,cell,post,"caravan")!="")
	add(town,town.Book.COST.fort)
	assert(town.build(post,"fort")=="")
	for i in 1500:
		town.advance()
		if Watch.roster(town.s,post).size()==4:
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
