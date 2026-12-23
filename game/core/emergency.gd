extends RefCounted

# Settlers II's emergency programme (RttR GamePlayer::testForEmergencyProgramm):
# with few planks or stones left and no woodcutter or no sawmill, both goods
# go to these two buildings only, or the town could never make another plank.
const G=preload("grid.gd")
const LOW:=10
const KEEP:=["board","stone"]
const FIRST:=["lodge","saw"]
const HOLD:="Woodcutter and sawmill first"

static func due(town) -> bool:
	if not KEEP.any(func(good):return town.hall_stock(good)<=LOW):return false
	var working:={}
	for b in town.s.sites.values():
		if b.ready and not b.closing:working[b.kind]=true
	return not FIRST.all(func(kind):return working.has(kind))

static func active(s:Dictionary) -> bool:
	return s.has("emergency")

# Whether this site may have the good now.
static func allows(s:Dictionary,cell:int,good:String) -> bool:
	return not active(s) or good not in KEEP or G.hub(s,cell) or s.sites[cell].kind in FIRST

# Whether the rule is what keeps this site waiting.
static func holds(town,cell:int) -> bool:
	return active(town.s) and town.missing(cell,true).keys().any(func(good):return not allows(town.s,cell,good))

static func update(town) -> void:
	var s:Dictionary=town.s
	if due(town)==active(s):return
	if active(s):
		s.erase("emergency")
		town.notice("Town",G.HOME,"Planks and stone go to every site again.")
		return
	s.emergency=true
	town.notice("Town",G.HOME,"Planks or stone are running out. A woodcutter and a sawmill come first now.")
	# What nobody has fetched from a store yet stays there.
	for key in s.freight.keys():
		var q:Dictionary=s.freight[key]
		if G.hub(s,q.from) and q.cursor==0 and not q.aboard and q.runner<0 and not allows(s,q.to,q.good):s.freight.erase(key)
