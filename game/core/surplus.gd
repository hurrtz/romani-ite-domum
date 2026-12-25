extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const Research = preload("research.gd")
const RESERVES := [4,8,16,24,30]
const LOT := 2
const SECONDS := 9

static func start() -> Dictionary:
	return {"good":"","keep":16,"pair":false}

# Two parcels leave with a visitor and one useful item comes back.
# Returning a different good preserves room on a blocked output rack.
static func proceeds(good:String) -> Dictionary:
	if good not in Book.GOODS:return {}
	match good:
		"grain","wool","fish","clay","water","sand":return {"board":1}
		"hide","cattle","leather","iron","pot","stone","coal":return {"grain":1}
		"board","ore","honey","fruit","salt","log":return {"bread":1}
		_:return {"log":1}

# What this town gets for a pair.
static func brings(s:Dictionary,good:String) -> Dictionary:
	var goods:=proceeds(good)
	if Research.has(s,"granary"):
		for one in goods:goods[one]+=1
	return goods

static func list_goods(town, cell: int, good: String, keep: int) -> String:
	var b: Dictionary=town.s.sites.get(cell,{})
	if b.get("kind")!="stall" or not b.ready or b.closing:
		return "Choose an open exchange"
	if (good!="" and not Book.GOODS.has(good)) or keep not in RESERVES:
		return "Choose a good and reserve"
	if good!=b.sale.good or keep!=b.sale.keep:
		# Goods already on the road still arrive. Return them to the
		# Hall the same way as cancelled ingredients at a trading house.
		if b.progress>0.:town.Assignments.release(town,b)
		b.sale.good=good
		b.sale.keep=keep
		b.sale.pair=false
		b.progress=0.0
	return ""

static func needs(b: Dictionary) -> Dictionary:
	return {b.sale.good:LOT} if b.sale.pair else {}

static func book(town, cell: int, b: Dictionary) -> void:
	var good: String=b.sale.good
	if not good or b.sale.pair:
		return
	if town.reserve(good,cell)<b.sale.keep+LOT:
		return
	# A quick change back to an earlier choice must not turn a
	# cancelled load into a second reservation for this sale.
	if town.amount(cell,good) or town.incoming(cell,good):
		return
	b.sale.pair=true
	for i in LOT:
		town.request(town.Warehouses.nearest(town,cell,func(hub):return town.available(hub,good)>0 and town.open_trip(hub,cell)),cell,good)

static func work(town, cell: int, b: Dictionary) -> void:
	if not b.sale.pair or not town.missing(cell).is_empty():
		return
	b.progress+=town.STEP*town.pace(cell)
	if b.progress+.0001<SECONDS:
		return
	var goods:=brings(town.s,b.sale.good)
	town.consume(b,needs(b))
	b.progress=0.0
	b.output+=1
	b.sale.pair=false
	town.receive(b,goods)

static func status(town, cell: int, b: Dictionary) -> String:
	if b.sale.pair:
		return "Deliveries to the exchange" if not town.missing(cell).is_empty() else "Serving a customer"
	if not b.sale.good:
		return "Choose surplus to sell"
	var minimum: int=b.sale.keep+LOT
	if town.reserve(b.sale.good,cell)<minimum:
		return "Waiting for %d free in store"%minimum
	return "Waiting for delivery slots"

# Freight and individual sites have already passed structural checks.
static func valid(s: Dictionary) -> bool:
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		if b.kind!="stall":
			if b.has("sale"):
				return false
			continue
		var offer=b.get("sale")
		if not offer is Dictionary or not offer.get("good") is String or not offer.get("pair") is bool:
			return false
		if not offer.get("keep") is int or offer.keep not in RESERVES:
			return false
		if offer.has("paid"):return false
		if not b.ready:
			if offer!=start() or b.output:
				return false
			continue
		if offer.good and not Book.GOODS.has(offer.good):
			return false
		if not offer.pair:
			if b.progress:
				return false
			continue
		if not offer.good or b.closing or (b.has("hiring") and b.progress>0) or b.progress>=SECONDS:
			return false
		var count: int=b.stock.get(offer.good,0)
		if b.progress and count!=LOT:
			return false
		for cargo in s.freight.values():
			if cargo.good==offer.good:
				if cargo.to==cell:
					if s.sites.get(cargo.from,{}).get("kind") not in ["hall","store","harbour"]:
						return false
					count+=1
				if cargo.from==cell and not cargo.aboard:
					return false
		if count!=LOT:
			return false
	return true
