extends RefCounted

const G=preload("../core/grid.gd")
const SIDE:=37
const COUNT:=SIDE*SIDE
const HALL:=684
const PLOTS:=["land","sites","markers","traffic","roads","paving","landmarks","posts","cuts","stumps","regrowth","plots"]
const EDGES:=["links","fortified","wear"]

# Before v9 a cell was a row-major address in a 37 by 37 square.
# Numeric ids for staff, lanes, consignments and orders are independent.
static func plot(n:Variant) -> int:
	if not n is int or n<0 or n>=COUNT:return -1
	return G.at(n%SIDE-18,floori(n/float(SIDE))-18)

static func link(key:Variant) -> int:
	if not key is int or key<0 or key>=COUNT*COUNT:return -1
	var a:=floori(key/float(COUNT))
	var b:int=key%COUNT
	if a>=b:return -1
	return G.edge(plot(a),plot(b))

static func record(value:Variant, points:=[], paths:=[]) -> bool:
	if not value is Dictionary:return false
	for field in points:
		if not value.has(field):continue
		if field in ["site","from","to"] and is_same(value[field],-1):continue
		var cell:=plot(value[field])
		if cell<0:return false
		value[field]=cell
	for field in paths:
		if not value.has(field):continue
		if not value[field] is Array:return false
		var route:=[]
		for n in value[field]:
			var cell:=plot(n)
			if cell<0:return false
			route.append(cell)
		value[field]=route
	return true

static func town(s:Variant) -> bool:
	if not s is Dictionary or not s.get("sites") is Dictionary:return false
	if not s.sites.has(HALL):return s.sites.has(G.HOME)
	if s.get("options") is Dictionary and s.options.get("size")==2:s.original_coast=true
	for field in PLOTS+EDGES:
		if not s.has(field):continue
		if not s[field] is Dictionary:return false
		var table:={}
		for key in s[field]:
			var n:=link(key) if field in EDGES else plot(key)
			if n<0:return false
			table[n]=s[field][key]
		s[field]=table
	for field in ["plots","turns","shift"]:
		if s.has(field) and (not s[field] is Dictionary or not record(s[field],s[field].keys())):return false
	if not record(s,["last_supplier"]):return false
	if not record(s.get("report",{}),["cell"]):return false
	if not record(s.get("mission",{}),["cell","post"],["route"]):return false
	if not record(s.get("fair",{}),["site"],["path"]):return false
	for cell in s.sites:
		var b=s.sites[cell]
		if not b is Dictionary:return false
		if b.has("facing"):
			if not b.facing is int or b.facing not in [-SIDE,-1,0,1,SIDE]:return false
			if absi(b.facing)==SIDE:b.facing=signi(b.facing)*G.SIDE
		for task in ["hunt","harvest","tending","hiring","builders"]:
			if b.has(task) and not record(b[task],["tree"],["trail","route"]):return false
	for field in ["freight","people"]:
		if s.has(field) and not s[field] is Dictionary:return false
	for field in ["guards","carriers","wildlife","mules","returning"]:
		if s.has(field) and not s[field] is Array:return false
	for q in s.get("freight",{}).values():
		if not record(q,["from","to"],["path"]):return false
	for lane in s.get("carriers",[]):
		if not record(lane,["post","cell","from","to"],["line","trip","path"]):return false
	for member in s.get("people",{}).values()+s.get("mules",[]):
		if not record(member,["home","site"],["path"]):return false
		if member.has("outing") and not record(member.outing,[],["trail"]):return false
	for g in s.get("guards",[]):
		if not record(g,["station"],["path"]):return false
	for a in s.get("wildlife",[]):
		if not record(a,["home","from","cell","hunter"]):return false
	for team in s.get("returning",[]):
		if not record(team,[],["route"]):return false
	return true

static func upgrade(s:Variant) -> bool:
	return town(s) and (not s.has("opponent") or town(s.opponent))
