extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const RESERVES := [4,8,16,24,30]
const LOT := 2
const SECONDS := 9

static func start() -> Dictionary:
	return {"good":"","keep":16,"pair":false,"paid":0}

# A local customer pays less than an overseas commission. Even the
# cheapest pair must cost more to import than it earns here.
static func price(good: String) -> int:
	return value(Book.PRICES[good])

static func value(import_price: int) -> int:
	return maxi(1,floori(import_price*LOT*.30))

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
	if town.available(town.depot(cell),good)<b.sale.keep+LOT:
		return
	# A quick change back to an earlier choice must not turn a
	# cancelled load into a second reservation for this sale.
	if town.amount(cell,good) or town.incoming(cell,good):
		return
	b.sale.pair=true
	for i in LOT:
		town.request(town.depot(cell),cell,good)

static func work(town, cell: int, b: Dictionary) -> void:
	if not b.sale.pair or not town.missing(cell).is_empty():
		return
	b.progress+=town.STEP
	if b.progress+.0001<SECONDS:
		return
	var pay:=price(b.sale.good)
	town.consume(b,needs(b))
	b.progress=0.0
	b.output+=1
	b.sale.pair=false
	b.sale.paid+=pay
	town.s.shells+=pay
	if b.output==1:
		town.notify("First sale at the exchange   ·   +%d %s"%[pay,"shell" if pay==1 else "shells"],"trade")

static func status(town, cell: int, b: Dictionary) -> String:
	if b.sale.pair:
		return "Deliveries to the exchange" if not town.missing(cell).is_empty() else "Serving a customer"
	if not b.sale.good:
		return "Choose surplus to sell"
	var minimum: int=b.sale.keep+LOT
	if town.available(town.depot(cell),b.sale.good)<minimum:
		return "Waiting for %d free at the Hall"%minimum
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
		if not offer.get("paid") is int or offer.paid<b.output or offer.paid>b.output*value(Book.PRICES.values().max()):
			return false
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
					if not G.hall(s,cargo.from):
						return false
					count+=1
				if cargo.from==cell and not cargo.aboard:
					return false
		if count!=LOT:
			return false
	return true
