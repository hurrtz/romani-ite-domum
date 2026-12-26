extends RefCounted

const Equipment=preload("../core/equipment.gd")
const Reports=preload("../core/reports.gd")
const Annals=preload("../core/annals.gd")
const G = preload("../core/grid.gd")
const Sea=preload("../core/waterways.gd")
const Book = preload("../core/catalog.gd")
const Warehouses=preload("../core/warehouses.gd")
const Peoples=preload("../core/communities.gd")

# All save versions use these base fields. Read them before graph
# construction, landmark placement or any processing that assumes a type.
static func stock(goods: Variant, maker:="") -> bool:
	if not goods is Dictionary:
		return false
	for good in goods:
		if not goods[good] is int or goods[good]<0:return false
		if not Book.GOODS.has(good) and (goods[good]>1 or not Equipment.valid_delivery(good,maker,"hall")):
			return false
	return true

static func site(s: Dictionary, cell: int, b: Variant) -> bool:
	if not b is Dictionary or not Book.NAMES.has(b.get("kind")):
		return false
	# Taken from other people, whose look it keeps (charter.gd, occupy).
	if b.has("origin") and (not b.origin is int or b.origin not in range(Peoples.NAMES.size()) or b.origin==s.get("culture") or b.get("ready")!=true):return false
	if (b.kind=="hall")!=G.hall(s,cell) or not stock(b.get("stock"),b.kind if b.get("ready")==true else ""):
		return false
	if not b.get("progress") is float or not is_finite(b.progress) or b.progress<0:
		return false
	if b.has("making"):
		if not Equipment.LABELS.has(b.making) or Equipment.shop(b.making)!=b.kind or b.get("ready")!=true or b.progress<=0:return false
		if b.stock.get(Equipment.cargo(b.making),0)>0:return false
	if not Book.RECIPES.has(b.kind) and (b.has("turned") or b.has("errand") and b.kind not in ["yard","forester"]):return false
	for flag in ["priority","ready","paused","closing"]:
		if not b.get(flag) is bool:
			return false
	for field in ["output","served"]:
		if not b.get(field) is int or b[field]<0:
			return false
	if b.kind=="factor":
		if not b.get("repeat") is bool or not b.get("order") is int or b.order < -1 or b.order>=Book.COMMISSIONS.size():
			return false
		if (b.order<0 and b.repeat) or (not b.ready and b.order>=0):
			return false
	elif b.has("order") or b.has("repeat"):
		return false
	if not Warehouses.valid(b):return false
	if Book.HOMES.get(b.kind,0)>1:
		if not b.get("meals") is Array or b.meals.size()!=Book.HOMES[b.kind]:
			return false
		for until in b.meals:
			if not until is int or until<0 or (not b.ready and until!=0):
				return false
	elif b.has("meals"):
		return false
	if b.has("dishes"):
		if b.kind not in Book.HOMES or not b.ready or not b.dishes is Array or b.dishes.size()!=Book.HOMES[b.kind]:
			return false
		for food in b.dishes:
			if not food is String or (food!="" and not food in Book.SUPPER):
				return false
	if b.has("banquet") and (b.kind!="inn" or not b.ready or not b.banquet is bool):
		return false
	if b.kind=="hall" and (not b.ready or b.closing):
		return false
	if b.kind not in Book.GARRISONS and b.has("beds"):
		return false
	if b.kind == "yard":
		if not b.get("stage") is int or b.stage < 0 or b.stage > Book.STAGES.size() or (b.stage and not s.ribbon):
			return false
		if (b.stage == Book.STAGES.size() and not s.has("launch_tick")) or (b.stage > 0 and not b.ready):
			return false
		if b.has("ships")!=b.has("stage_work") or b.has("ships") and (not b.ships is int or b.ships<0 or b.ships>=preload("../core/ships.gd").STEPS or not b.stage_work is float):
			return false
	return true

static func base(s: Variant) -> bool:
	if not s is Dictionary or not s.get("seed") is int:
		return false
	if s.has("options") and not G.Options.valid(s.options):
		return false
	if not s.get("commissions",{}) is Dictionary:
		return false
	for order in s.get("commissions",{}):
		if not order is int or order<0 or order>=Book.COMMISSIONS.size():
			return false
		if not s.commissions[order] is int or s.commissions[order]<1:
			return false
	if s.has("emergency") and not is_same(s.emergency,true):return false
	if s.has("priority_good") and s.priority_good not in Book.GOODS:return false
	if s.has("defer_priority") and (not s.has("priority_good") or not is_same(s.defer_priority,true)):return false
	if not s.get("turns",{}) is Dictionary:
		return false
	for rank in s.get("turns",{}):
		var cell = s.turns[rank]
		if not rank is int or rank<0 or rank>3 or not cell is int or cell<0 or cell>=G.COUNT:
			return false
	if not preload("../core/shares.gd").valid(s) or not preload("../core/haulage.gd").valid(s) or not preload("../core/tool_orders.gd").valid(s):return false
	if s.has("next_collection") and (not s.next_collection is int or not s.get("serial") is int or s.next_collection<0 or s.next_collection>s.serial+3):return false
	if s.has("last_supplier") and (not s.last_supplier is int or s.last_supplier<0 or s.last_supplier>=G.COUNT):
		return false
	for field in ["tick","chapter","orders","deliveries","eaten"]:
		if not s.get(field) is int or s[field]<0:
			return false
	if not s.get("ribbon") is bool or s.chapter > 7 or s.ribbon != (s.chapter == 7):
		return false
	for field in ["finished_tick","launch_tick","last_sailing"]:
		if s.has(field) and (not s[field] is int or s[field] < 0 or s[field] > s.tick):
			return false
	if not s.ribbon and (s.has("launch_tick") or s.has("finished_tick")):
		return false
	for field in ["land","sites","roads","traffic"]:
		if not s.get(field) is Dictionary:
			return false
	if not s.get("carriers") is Array or not s.get("paving",{}) is Dictionary:
		return false
	for cell in s.land:
		if not cell is int or cell<G.SIDE or cell>=G.COUNT-G.SIDE or cell%G.SIDE in [0,G.SIDE-1] or s.land[cell] not in ["","rock","tree","field","gate","cairn"]:
			return false
	# Buildings and planting change a plot's contents. Their locations
	# survive a reload only if the chart still shows the same dry land.
	if s.has("original_coast") and (not is_same(s.original_coast,true) or not s.has("options") or s.options["size"]!=2):return false
	if s.get("mode") not in ["battle","army"]:
		for field in ["camps","domain","foreign","foes","marches","held","under_attack","defeated","orders_of_battle"]:
			if s.has(field):return false
		if s.get("options",{}).has("opponents"):return false
	if not s.has("home") and s.has("options") and (s.options.has("opponents") or s.options.has("landscape") or s.has("campaign") or s.options["size"]==2):
		var coast := G.generate(s.seed,s.options,s.has("original_coast"))
		if coast.size()!=s.land.size() or not s.land.has_all(coast.keys()):
			return false
	if not s.get("home",G.HOME) is int or (s.has("home") and s.get("mode")!="army"):return false
	if s.has("second"):return false
	if s.has("landings"):
		if not s.landings is Array or s.landings.is_empty():return false
		var roots:={G.home(s):true}
		for hall in s.landings:
			if not hall is int or roots.has(hall) or not s.sites.has(hall):return false
			roots[hall]=true
	if not s.sites.has(G.home(s)):
		return false
	for cell in s.sites:
		if not cell is int or s.land.get(cell)!="" or not site(s,cell,s.sites[cell]):
			return false
		var kind:String=s.sites[cell].kind
		if kind in Book.CIVIC and Book.CIVIC[kind].shore!=s.sites[cell].get("origin",s.get("culture")):return false
	# Every finished storehouse is a warehouse, and nothing else.
	var stores:=Warehouses.stores(s)
	if stores!=s.get("stores",[]) or (s.has("stores") and not stores):return false
	for road in s.roads:
		if not road is int or s.sites.has(road):return false
		if Sea.channel(s,road):
			if not Sea.wet(s,road) or G.stone(s.get("paving",{}),road):return false
		elif s.land.get(road)!="":return false
	for key in s.get("paving",{}):
		if not key is int or not is_same(s.paving[key],true) or not s.get("links",{}).has(key):
			return false
	for road in s.traffic:
		var hits = s.traffic[road]
		if not s.roads.has(road) or not hits is float or not is_finite(hits) or hits<0:
			return false
	if not Reports.valid(s) or not Annals.valid(s):return false
	if not stock(s.get("made")) or not s.get("history") is Array:
		return false
	for frame in s.history:
		if not stock(frame):
			return false
	return true

# Until 2026-12-21 stone belonged to points and a link counted as paved
# when both ends were. Keep that meaning for the links of an older save.
static func link_stone(state: Variant) -> void:
	if not state is Dictionary:return
	for s in [state,state.get("opponent")]:
		if not s is Dictionary or not s.get("paving") is Dictionary or not s.get("links") is Dictionary:continue
		if not s.paving.keys().any(func(key):return key is int and key<G.COUNT):continue
		var stone:={}
		for key in s.links:
			if key is int and s.paving.has(floori(key/float(G.COUNT))) and s.paving.has(key%G.COUNT):stone[key]=true
		s.paving=stone

static func towns(state: Variant) -> Array:
	if not base(state) or state.get("mode","village") not in ["village","shore","race"]:
		return []
	if state.get("mode") != "race":
		return [] if state.has("opponent") else [state]
	var other = state.get("opponent")
	if not base(other) or other.get("mode")!="guild" or other.has("opponent"):
		return []
	if other.seed!=state.seed or (other.tick!=state.tick and not state.has("siege")) or other.get("culture")!=state.get("culture"):
		return []
	if other.get("options")!=state.get("options") or other.has("original_coast")!=state.has("original_coast"):
		return []
	return [state,other]
