extends RefCounted

# Settlers II divides a scarce good among the trades that want it by fixed
# weights (RttR distributionMap, GamePlayer::findClientForWare). Trades that
# Settlers II lacks take the usual share.
const WEIGHTS := {
	"grain":{"mill":5,"ranch":3,"brew":3,"stable":2},
	"log":{"saw":8,"kiln":3},
	"board":{"smith":4,"toolwright":4},
	"water":{"brew":3,"ranch":2,"stable":2},
	"iron":{"swordsmith":8,"armourer":8,"smith":4},
	"coal":{"mint":10,"swordsmith":8,"armourer":8,"foundry":7},
	# One row for all food, as in RttR (GamePlayer.cpp:1052).
	"fish":{"mine":7,"copperpit":7},
	"meat":{"mine":7,"copperpit":7},
	"bread":{"mine":7,"copperpit":7}
}
const USUAL := 3

static func weight(good: String, kind: String) -> int:
	return WEIGHTS[good].get(kind,USUAL)

# Smooth weighted turns: everybody who wants the good gains credit, the
# highest credit is served and pays for the round. Nobody starves.
static func choose(credit: Dictionary, good: String, kinds: Array) -> String:
	var total := 0
	var best := ""
	for kind in kinds:
		var w := weight(good,kind)
		total += w
		credit[kind] = credit.get(kind,0)+w
		if best=="" or credit[kind]>credit[best]:best = kind
	credit[best] -= total
	return best

# Who gets the next unit: the trade by its share, then the emptiest of its
# workshops, then the nearest. claims maps a cell to [held, travel time].
static func pick(s: Dictionary, good: String, claims: Dictionary) -> int:
	var trade := ""
	if WEIGHTS.has(good):
		var kinds := {}
		for cell in claims:kinds[s.sites[cell].kind] = true
		if kinds.size()>1:
			if not s.has("shares"):s.shares = {}
			if not s.shares.has(good):s.shares[good] = {}
			trade = choose(s.shares[good],good,kinds.keys())
	var best := -1
	for cell in claims:
		if trade and s.sites[cell].kind!=trade:continue
		if best<0 or claims[cell][0]<claims[best][0] or (claims[cell][0]==claims[best][0] and claims[cell][1]<claims[best][1]):best = cell
	return best

# Book whatever the operating workshops cannot all have. Returns the goods
# settled here; everything else goes through the ordinary rotation.
static func divide(town, group: Array, capacity: int) -> Dictionary:
	var s: Dictionary = town.s
	var settled := {}
	var supply := {}
	for cell in s.sites:
		for good in s.sites[cell].stock:
			if WEIGHTS.has(good) and town.supplies(cell,good):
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
			var cell := pick(s,good,claims)
			town.request(sources[cell],cell,good)
			wants[good][cell][0] -= 1
			wants[good][cell][1] += 1
			if wants[good][cell][0]<=0:wants[good].erase(cell)
	return settled

static func valid(s: Dictionary) -> bool:
	var shares = s.get("shares",{})
	if not shares is Dictionary:return false
	for good in shares:
		if not WEIGHTS.has(good) or not shares[good] is Dictionary:return false
		for kind in shares[good]:
			if not kind is String or not shares[good][kind] is int:return false
	return true
