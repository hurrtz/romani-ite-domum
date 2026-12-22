extends RefCounted

# The order in which carriers lift what lies at a flag. The player may put
# the groups of goods in another order (RttR ingameWindows/iwTransport.cpp,
# gameData/SettingTypeConv.cpp:13).
const Book=preload("catalog.gd")
const TOOLS:=13
const NAMES:=["Coins","Weapons","Ale","Iron","Gold","Iron ore","Charcoal","Leather",
	"Planks","Stone","Logs","Water","Food and other goods","Tools","Boats"]
const ICONS:=["coin","sword","ale","iron","gold","ore","coal","leather",
	"board","stone","log","water","bread","kit/hammer","boat"]
static var groups:={}

static func group(good:String) -> int:
	if not groups:
		for i in Book.TRANSPORT.size():
			for name in Book.TRANSPORT[i]:groups[name]=i
	return TOOLS if good.begins_with("kit/") else groups.get(good,Book.STAPLES)

# The groups, most urgent first.
static func order(s:Dictionary) -> Array:
	return s.get("haulage",range(NAMES.size()))

# The place of each group in that order.
static func places(s:Dictionary) -> Array:
	var line:=order(s)
	return range(line.size()).map(func(i):return line.find(i))

static func move(s:Dictionary,who:int,to:int) -> void:
	var line:=order(s).duplicate()
	if who not in line:return
	line.erase(who)
	line.insert(clampi(to,0,line.size()),who)
	if line==range(NAMES.size()):s.erase("haulage")
	else:s.haulage=line

static func valid(s:Dictionary) -> bool:
	if not s.has("haulage"):return true
	if not s.haulage is Array or s.haulage.size()!=NAMES.size():return false
	for i in NAMES.size():
		if s.haulage.count(i)!=1:return false
	return s.haulage.all(func(i):return i is int) and s.haulage!=range(NAMES.size())
