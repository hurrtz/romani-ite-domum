extends SceneTree

# A rival left in peace builds up from the first woodcutter to the drill
# hall and trains soldiers, with nothing but its own goods.
const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const Planner=preload("planner.gd")
const Steward=preload("steward.gd")
const G=Town.G
const TICKS:=9000

func _init() -> void:
	var town:=Town.new()
	town.begin_free(144,"battle",0,Town.Options.STANDARD,[{"level":2,"culture":2}])
	wants(town.rivals[0])
	var made:={}
	var worst:=0
	for i in TICKS:
		town.rivals[0].s.regroup=TICKS*2
		var since:=Time.get_ticks_usec()
		town.advance()
		worst=maxi(worst,Time.get_ticks_usec()-since)
		if i%1500==1499:town=copy(town)
		if i%50:continue
		for b in town.rivals[0].s.sites.values():
			if b.ready:made[b.kind]=maxi(made.get(b.kind,0),b.get("output",0))
	print("made ",made," slowest step ",worst/1000," ms")
	for kind in ["lodge","saw","farm","oven","hunter","mine","foundry","armourer","swordsmith","shieldmaker","cordwainer","brew","barracks"]:
		assert(made.get(kind,0)>0,"Nothing from the %s"%kind)
	assert(Town.Garrison.living(town.rivals[0].s).size()>46)
	for order in [streets,rest,seams]:
		order.call(town.rivals[0])
		town=copy(town)
	game(town)
	print("PASS a rival's houses in order, goods up to the soldier, flags, idle wells, empty mines and shared game")
	quit()

func copy(town):
	var record:Dictionary=Disk.new().prepare({"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0})
	assert(record,"Cannot save at %d"%town.s.tick)
	var data:Dictionary=bytes_to_var(var_to_bytes(record))
	assert(Disk.Battle.unpack(data.state) and Disk.new().valid(data),"Invalid battle at %d"%town.s.tick)
	var restored:=Town.new()
	restored.restore(data.state)
	return restored

# Wood first while planks are short, and something of everything before a
# second one.
func wants(rival) -> void:
	assert(rival.reserve("board")>=Planner.STOCK)
	var hall:Dictionary=rival.s.sites[rival.s.home]
	var boards:int=hall.stock.board
	hall.stock.board=3
	assert(Planner.lacking(rival,0)[0] in Planner.WOOD)
	hall.stock.board=boards
	var have:=Planner.tally(rival.s)
	assert(Planner.wanted(have,4,60,0).saw>Planner.wanted(have,4,0,0).saw and Planner.wanted(have,4,60,0).lodge==0)
	assert(Planner.wanted(have,4,0,Planner.KITS*2).barracks==2 and Planner.wanted(have,4,0,0).barracks==0)

func streets(rival) -> void:
	Steward.plant(rival)
	for index in rival.sections.lines.size():
		var line:Array=rival.sections.lines[index]
		if rival.sections.ferries.has(index):continue
		assert(range(2,line.size()-2).all(func(i):return rival.flag_issue(line[i])!=""),"A long stretch has room for a flag")

func rest(rival) -> void:
	var wells:Array=rival.s.sites.values().filter(func(b):return b.kind=="well" and b.ready)
	var hall:Dictionary=rival.s.sites[rival.s.home]
	hall.stock.water+=Steward.PLENTY-rival.reserve("water")
	Steward.ration(rival)
	assert(wells and wells.all(func(b):return b.paused))
	# What is already promised to somebody stays in store.
	hall.stock.water+=Steward.ENOUGH-rival.reserve("water")
	Steward.ration(rival)
	assert(wells.all(func(b):return not b.paused))

func seams(rival) -> void:
	var s:Dictionary=rival.s
	var pits:Array=s.sites.keys().filter(func(n):return s.sites[n].kind=="mine" and s.sites[n].ready and not s.sites[n].closing)
	assert(pits)
	for n in s.deposits.size():
		if Town.Geology.ore(s,n)=="mine":s.deposits[n]=0
	for i in 20:
		if not Steward.clear(rival):break
	assert(pits.all(func(n):return not s.sites.has(n) or s.sites[n].closing))
	# One that is still being built counts, and stays.
	assert(Planner.tally(s).mine==s.sites.values().filter(func(b):return b.kind=="mine" and not b.ready and not b.closing).size())

# The animals belong to everybody: one that is gone stays in its place until
# the end of the tick, so that no hunter follows another one.
func game(town) -> void:
	var s:Dictionary=town.s
	assert(is_same(s.wildlife,town.rivals[0].s.wildlife) and s.wildlife.size()>2)
	var second:Dictionary=s.wildlife[1]
	Town.Wildlife.remove(town.rivals[0].s,0)
	assert(is_same(s.wildlife[1],second) and not Town.Woodland.Wildlife.standing({"wildlife":[],"tick":0},0))
	copy(town)
	Town.Wildlife.sweep(s)
	assert(is_same(s.wildlife[0],second))
