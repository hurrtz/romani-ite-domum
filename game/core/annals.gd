extends RefCounted

# The statistics of Settlers II (GamePlayer.cpp:1571-1660, Game.cpp:91-94).
# Every thirty seconds the first chart takes down one entry and keeps the
# last thirty. Each longer chart takes every fourth entry of the one before,
# which makes 15 minutes, 1 hour, 4 hours and 16 hours.
const Calendar=preload("calendar.gd")
const Book=preload("catalog.gd")
const Reports=preload("reports.gd")
const STEP:=int(30*Calendar.HZ/Calendar.REAL_SECONDS)
const SPANS:=["15 min","1 h","4 h","16 h"]
const KEPT:=30
enum { LAND, BUILDINGS, PEOPLE, GOODS, MIGHT, COINS, WORK, BEATEN }
const NAMES:=["Size of the country","Buildings","Inhabitants","Goods","Military strength","Coins minted","Productivity","Enemies beaten"]
# iwMerchandiseStatistics.cpp: one chart for each of these goods. The finer
# foods, armour and bows of this island count with their kind.
const MADE:=[
	["Logs","log",["log"]],["Planks","board",["board"]],["Stone","stone",["stone"]],
	["Food","bread",["fish","bread","meat","cheese","fruit","honey","meal"]],["Water","water",["water"]],
	["Beer","ale",["ale"]],["Coal","coal",["coal"]],["Iron ore","ore",["ore"]],["Gold ore","gold",["gold"]],
	["Iron","iron",["iron"]],["Coins","coin",["coin"]],["Tools","kit/hammer",[]],
	["Arms","sword",["sword","buckler","mail","helm","longbow"]],["Boats","boat",["boat"]]
]
const TOOLS:=11

static func step(span:int) -> int:
	return STEP*int(pow(4,span))

static func count(s:Dictionary,key:String) -> void:
	if not s.has("annals"):s.annals={"charts":[[],[],[],[]]}
	s.annals[key]=s.annals.get(key,0)+1

# A soldier counts one point more with every rank.
static func might(s:Dictionary) -> int:
	var total:=0
	for g in s.guards:
		if not g.has("dead"):total+=g.rank+1
	return total

static func productivity(s:Dictionary) -> int:
	var total:=0
	var shops:=0
	for b in s.sites.values():
		if not b.ready or b.closing or b.kind not in Book.RECIPES:continue
		shops+=1
		total+=maxi(0,Reports.summary(b).percent)
	return total/shops if shops else 0

# What the town is worth right now, followed by all it ever made.
static func entry(town) -> PackedInt32Array:
	var s:Dictionary=town.s
	var tally:Dictionary=s.get("annals",{})
	var stock:Dictionary=town.total_stock()
	var row:=PackedInt32Array()
	row.append(town.territory.size())
	row.append(s.sites.values().filter(func(b):return b.ready and not b.closing).size())
	row.append(town.population())
	row.append(stock.values().reduce(func(sum,n):return sum+n,0))
	row.append(might(s))
	row.append(s.made.get("coin",0))
	row.append(productivity(s))
	row.append(tally.get("beaten",0))
	for i in MADE.size():
		var made:int=tally.get("tools",0) if i==TOOLS else 0
		for good in MADE[i][2]:made+=s.made.get(good,0)
		row.append(made)
	return row

# The first entry is the town on the first morning.
static func advance(town) -> void:
	var s:Dictionary=town.s
	if s.tick!=1 and s.tick%STEP:return
	if not s.has("annals"):s.annals={"charts":[[],[],[],[]]}
	var row:=entry(town)
	for span in SPANS.size():
		if s.tick!=1 and s.tick%step(span):return
		var chart:Array=s.annals.charts[span]
		chart.append(row)
		if chart.size()>KEPT+1:chart.pop_front()

# → [[ticks ago, entry], …], oldest first, with today's figures at the end.
static func line(town,span:int) -> Array:
	var s:Dictionary=town.s
	var rows:Array=s.get("annals",{}).get("charts",[[],[],[],[]])[span]
	var since:int=s.tick%step(span)
	var points:=[]
	for i in rows.size():
		var ago:int=mini(s.tick,since+(rows.size()-1-i)*step(span))
		if ago<=KEPT*step(span):points.append([ago,rows[i]])
	points.append([0,entry(town)])
	return points

static func valid(s:Dictionary) -> bool:
	if not s.has("annals"):return true
	if not s.annals is Dictionary or not s.annals.get("charts") is Array or s.annals.charts.size()!=SPANS.size():return false
	for key in ["beaten","tools"]:
		if s.annals.has(key) and (not s.annals[key] is int or s.annals[key]<=0):return false
	for chart in s.annals.charts:
		if not chart is Array or chart.size()>KEPT+1:return false
		for row in chart:
			if not row is PackedInt32Array or row.size()!=NAMES.size()+MADE.size():return false
			for value in row:
				if value<0:return false
	return true
