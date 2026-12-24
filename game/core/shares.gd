extends RefCounted

const Book = preload("catalog.gd")

# Settlers II divides a scarce good among the trades that want it by fixed
# weights (RttR distributionMap, GamePlayer::findClientForWare). Trades and
# goods that Settlers II lacks take the usual share. Without turns the nearest
# of two empty workshops would get every single piece.
# The player may change every one of them (iwDistribution.cpp).
const WEIGHTS := {
	# One row for all food, as in RttR (GamePlayer.cpp:1052).
	"food":{"granitepit":3,"coalpit":5,"mine":7,"goldpit":10},
	"grain":{"mill":5,"ranch":3,"brew":3,"stable":2},
	"iron":{"swordsmith":8,"armourer":8,"smith":4},
	"coal":{"mint":10,"swordsmith":8,"armourer":8,"foundry":7,"bath":6},
	"log":{"saw":8,"kiln":3,"bath":6},
	"board":{"site":10,"smith":4,"toolwright":4,"yard":2},
	"water":{"oven":6,"brew":3,"ranch":2,"stable":2,"bath":6}
}
const FOOD := ["fish","meat","bread"]
const USUAL := 3
const MOST := 10
# Building sites take planks as one more trade.
const SITE := "site"
const BUILD := -2

static func line(good: String) -> String:
	return "food" if good in FOOD else good

static func usual(row: String, kind: String) -> int:
	return WEIGHTS.get(row,{}).get(kind,USUAL)

static func setting(s: Dictionary, row: String, kind: String) -> int:
	return s.get("portions",{}).get(row,{}).get(kind,usual(row,kind))

static func weight(s: Dictionary, good: String, kind: String) -> int:
	var row := line(good)
	return setting(s,row,kind)

# Everybody the sliders of a row speak of, those of Settlers II first.
static func trades(row: String) -> Array:
	var goods: Array = FOOD if row=="food" else [row]
	var found: Array = WEIGHTS[row].keys()
	for kind in Book.RECIPES:
		if kind not in found and goods.any(func(good):return Book.RECIPES[kind].needs.has(good)):found.append(kind)
	return found

static func change(s: Dictionary, row: String, kind: String, value: int) -> String:
	if not WEIGHTS.has(row) or kind not in trades(row) or value<0 or value>MOST:return "Choose a step on the scale"
	var portions: Dictionary = s.get("portions",{})
	var mine: Dictionary = portions.get(row,{})
	if value==usual(row,kind):mine.erase(kind)
	else:mine[kind] = value
	if mine:portions[row] = mine
	else:portions.erase(row)
	if portions:s.portions = portions
	else:s.erase("portions")
	# The turns start again (GamePlayer::recalcDistributionOfWare).
	if s.has("shares"):
		s.shares.erase(row)
		if not s.shares:s.erase("shares")
	return ""

# Smooth weighted turns: everybody who wants the good gains credit, the
# highest credit is served and pays for the round. Nobody starves.
# A trade set to nothing gets its turn only after all the others.
static func choose(s: Dictionary, credit: Dictionary, good: String, kinds: Array) -> String:
	var total := 0
	var best := ""
	var wanted := kinds.filter(func(kind):return weight(s,good,kind)>0)
	for kind in (wanted if wanted else kinds):
		var w := maxi(1,weight(s,good,kind))
		total += w
		credit[kind] = credit.get(kind,0)+w
		if best=="" or credit[kind]>credit[best]:best = kind
	credit[best] -= total
	return best

# Who gets the next unit: the trade by its share, then the emptiest of its
# workshops, then the nearest. claims maps a cell to [held, travel time].
# Looking changes nothing: settle counts the turn once the good is booked.
# With building, sites compete too: BUILD says that it is their turn.
static func pick(s: Dictionary, good: String, claims: Dictionary, turn:={}, building:=false) -> int:
	var trade := ""
	var kinds := {}
	var row := line(good)
	for cell in claims:kinds[s.sites[cell].kind] = true
	if building:kinds[SITE] = true
	if kinds.size()>1:
		turn[row] = s.get("shares",{}).get(row,{}).duplicate()
		trade = choose(s,turn[row],good,kinds.keys())
	if trade==SITE or (building and not claims):return BUILD
	var best := -1
	for cell in claims:
		if trade and s.sites[cell].kind!=trade:continue
		if best<0 or claims[cell][0]<claims[best][0] or (claims[cell][0]==claims[best][0] and claims[cell][1]<claims[best][1]):best = cell
	return best

static func settle(s: Dictionary, turn: Dictionary) -> void:
	for row in turn:
		if not s.has("shares"):s.shares = {}
		s.shares[row] = turn[row]

# Book whatever the operating workshops cannot all have. Returns the goods
# settled here; everything else goes through the ordinary rotation.
static func divide(town, group: Array, capacity: int) -> Dictionary:
	var s: Dictionary = town.s
	var settled := {}
	var supply := {}
	for cell in s.sites:
		for good in s.sites[cell].stock:
			if town.Book.GOODS.has(good) and town.supplies(cell,good):
				var free: int = town.available(cell,good)
				if free>0:supply[good] = supply.get(good,0)+free
	if not supply:return settled
	var coming := {}
	for q in s.freight.values():
		if supply.has(q.good):
			var key := [q.to,q.good]
			coming[key] = coming.get(key,0)+1
	var wants := {}
	for cell in group:
		if s.sites[cell].kind in town.Book.HOMES:continue
		var target: Dictionary = town.wanted(cell)
		for good in target:
			if not supply.has(good):continue
			# Garrisons get their coins by a rule of their own.
			if good=="coin" and s.sites[cell].has("beds"):continue
			var held: int = town.input_count(cell,good)+coming.get([cell,good],0)
			if target[good]<=held:continue
			if not wants.has(good):wants[good] = {}
			wants[good][cell] = [target[good]-held,held]
	for good in wants:
		var total := 0
		for cell in wants[good]:total += wants[good][cell][0]
		if total<=supply[good] or wants[good].size()<2:continue
		settled[good] = true
		while wants[good]:
			if s.freight.size()>=capacity:return settled
			# Only a workshop that a free unit can reach has a claim.
			var sources := {}
			var claims := {}
			for cell in wants[good]:
				var src: int = town.source_for(cell,good)
				if src<0:continue
				sources[cell] = src
				claims[cell] = [wants[good][cell][1],town.shipment(src,cell).time]
			if not claims:break
			var turn := {}
			var cell := pick(s,good,claims,turn)
			settle(s,turn)
			town.request(sources[cell],cell,good)
			wants[good][cell][0] -= 1
			wants[good][cell][1] += 1
			if wants[good][cell][0]<=0:wants[good].erase(cell)
	return settled

static func valid(s: Dictionary) -> bool:
	var shares = s.get("shares",{})
	if not shares is Dictionary:return false
	for row in shares:
		if not (Book.GOODS.has(row) or row=="food") or not shares[row] is Dictionary:return false
		for kind in shares[row]:
			if not kind is String or not shares[row][kind] is int:return false
	if not s.has("portions"):return true
	var portions = s.portions
	if not portions is Dictionary or portions.is_empty():return false
	for row in portions:
		if not WEIGHTS.has(row) or not portions[row] is Dictionary or portions[row].is_empty():return false
		var known := trades(row)
		for kind in portions[row]:
			var value = portions[row][kind]
			if kind not in known or not value is int or value<0 or value>MOST or value==usual(row,kind):return false
	return true
