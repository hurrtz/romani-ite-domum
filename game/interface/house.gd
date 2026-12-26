extends "page.gd"

# One window for every building, as in Settlers II: its picture and how
# busy it is, the goods it holds, and the few orders it takes.

const Facts=preload("facts.gd")
const Houses=preload("../core/warehouses.gd")
const Ports=preload("../core/harbours.gd")
const Ships=preload("../core/ships.gd")
const Mettle=preload("../core/mettle.gd")
const Ruin=preload("../art/ruins.png")
const WIDTH:=288.
const STOCK:=8
# The places in one line of a shelf.
const WIDE:=12
const PLACE:=Vector2(50,47)
const RULES:=[[Houses.COLLECT,"plus","Collect here"],[Houses.SEND,"up","Send away"],[Houses.STOP,"cross","Refuse"]]
var tab:="goods"
var rule:=0

func building() -> Dictionary:
	return sim.s.sites.get(cell,{})

func title() -> String:
	return Book.NAMES[building().kind]

func gone() -> bool:
	return not sim.s.sites.has(cell)

func hub() -> bool:
	return G.hub(sim.s,cell) and not building().get("ruined",false)

# The window is a stack of rows. Each knows its height and draws itself.
func rows(on) -> Array:
	var b:=building()
	var list:=[]
	if hub():
		list.append([32.,tabs])
		if tab=="ships":list.append([quay_height(),quay])
		else:list.append([ceili(shelf_keys().size()/float(STOCK))*PLACE.y+2.,store])
		list.append([48.,rules])
		return list
	list.append([134.,picture])
	var words:=Facts.status(sim,cell)
	if words:list.append([on.height_of(words,WIDTH,16)+6.,func(o,y):o.lines(words,at(0,0).x,at(0,y+16).y,WIDTH,16,o.INK if Facts.well(sim,cell) else o.WARN,0.,o.C)])
	var past:=Facts.heritage(sim,cell)
	if past:list.append([on.height_of(past,WIDTH,15)+4.,func(o,y):o.lines(past,at(0,0).x,at(0,y+15).y,WIDTH,15,o.DIM,0.,o.C)])
	var slow:=Facts.hardship(sim,cell)
	if slow:list.append([22.,func(o,y):o.centered(slow,area(0,y,WIDTH,20),16,o.WARN,o.normal)])
	if Facts.built(sim,b)>=0.:list.append([18.,func(o,y):o.gauge(area(24,y+2,WIDTH-48,10),Facts.built(sim,b),o.GOOD)])
	for line in shelves(Facts.shelf(sim,cell)):
		list.append([ceili(line[0][2]/float(WIDE))*24.+2.,func(o,y):shelf(o,y,line)])
	if b.ready and not b.closing and not b.has("captor"):
		if b.kind in Book.GARRISONS:
			list.append([soldiers_height(),soldiers])
			var ground:=Mettle.post(sim.s,cell,sim.s.culture)
			if ground:list.append([22.,func(o,y):o.centered(ground,area(0,y,WIDTH,20),15,o.WARN if Mettle.weak(sim.s,cell,sim.s.culture) else o.GOOD,o.normal)])
		match b.kind:
			"barracks":list.append([38.,training])
			"inn":list.append([38.,dishes])
			"stall":list.append([38.,sale])
			"factor":list.append([Book.COMMISSIONS.size()*27.+4.,merchants])
			"market":list.append([28.,func(o,y):deal(o,y,sim.contract())])
			"wharf":list.append([28.,func(o,y):deal(o,y,sim.order())])
			"yard":list.append([38.,slip])
			"academy":list.append([38.,func(o,y):o.button(area(74,y+2,140,30),"Research","open/research")])
	list.append([48.,tokens])
	return list

func size(on) -> Vector2:
	var height:=0.
	for row in rows(on):height+=row[0]
	return Vector2(STOCK*PLACE.x if hub() else WIDTH,height)

func draw(on) -> void:
	var y:=0.
	for row in rows(on):
		row[1].call(on,y)
		y+=row[0]

func picture(on,y:float) -> void:
	var b:=building()
	on.field(area(0,y,WIDTH,128))
	if b.get("ruined",false):on.draw_texture_rect(Ruin,area(90,y+26,109,77),false)
	else:on.portrait(b.kind,b.get("origin",sim.s.culture),at(WIDTH*.5,y+64),Color.WHITE if b.ready else Color(1,1,1,.55))
	var rate:=Facts.rate(sim,b)
	if rate>=0:
		on.write("%d %%"%rate,at(9,0).x,at(0,y+21).y,17,on.INK,on.heavy)
		on.register(area(4,y+4,54,24),"block","Working time in the last minute")
	if b.ready and b.kind in Book.RECIPES and Book.RECIPES[b.kind].has("out"):
		on.good(Book.RECIPES[b.kind].out,at(WIDTH-26,y+25),true)
		on.register(area(WIDTH-46,y+5,40,40),"block",Book.GOODS[Book.RECIPES[b.kind].out])

# Goods with few places share a line.
static func shelves(goods:Array) -> Array:
	var lines:=[]
	var room:=0.
	for row in goods:
		var span:=mini(row[2],WIDE)*23.
		if span>room:
			lines.append([])
			room=WIDTH
		lines.back().append(row)
		room-=span+10.
	return lines

func shelf(on,y:float,line:Array) -> void:
	var span:=(line.size()-1)*10.
	for row in line:span+=mini(row[2],WIDE)*23.
	var x:=roundf((WIDTH-span)*.5)
	for row in line:
		var places:int=row[2]
		var wide:=mini(places,WIDE)*23.
		for i in places:on.good(row[0],at(x+i%WIDE*23+11,y+12+floori(i/float(WIDE))*24),false,i<row[1])
		on.register(area(x,y,wide,ceili(places/float(WIDE))*24),"block","%s  %d / %d"%[Book.GOODS[row[0]],row[1],places])
		x+=wide+10.

# The figures stand in the order of their rank, with one stud for each.
func soldiers_height() -> float:
	return ceili(sim.Research.quarters(sim.s,building().kind)/6.)*50.+34.

func soldiers(on,y:float) -> void:
	var b:=building()
	var room:int=sim.Research.quarters(sim.s,b.kind)
	var here:=Watch.roster(sim.s,cell)
	here.sort_custom(func(a,c):return a.rank>c.rank)
	var line:=mini(room,6)
	var x:=roundf((WIDTH-line*46.)*.5)
	for i in room:
		var spot:=area(x+i%6*46.,y+floori(i/6.)*50.,42,46)
		on.field(spot)
		if i>=here.size():continue
		var g:Dictionary=here[i]
		on.Pen.person(on,g.get("origin",sim.s.culture),on.Pen.WATCH[Watch.identity(sim.s,g)%on.Pen.WATCH.size()],0,on.Pen.Pose.IDLE,0,spot.position+Vector2(21,36),1.)
		for n in g.rank:on.draw_rect(Rect2(spot.position+Vector2(21-g.rank*3.5+n*7,39),Vector2(5,4)),on.RED)
		on.register(spot,"block",Watch.title(sim.s,g))
	var low:=y+ceili(room/6.)*50.
	var most:int=Watch.COINS[b.kind]
	x=roundf((WIDTH-most*24.)*.5)
	for i in most:on.good("coin",at(x+i*24.+12,low+13),false,i<sim.available(cell,"coin"))
	on.register(area(x,low,most*24.,26),"block","Coins")

func training(on,y:float) -> void:
	var b:=building()
	var arm:String=b.get("next_weapon",b.get("weapon","sword"))
	var i:=0
	for weapon in Book.WEAPONS:
		on.button(area(i*148,y+2,140,30),Book.WEAPONS[weapon],"weapon/%d/%s"%[cell,weapon] if may_order() else "block",arm==weapon)
		i+=1

func dishes(on,y:float) -> void:
	for i in Book.SERVICE.size():
		var dish:Dictionary=Book.SERVICE[i]
		on.button(area(i*148,y+2,140,30),dish.name,"service/%d/%d"%[cell,i] if may_order() else "block",sim.menu(building())==dish,"%s\nWorkshops run %d%% faster for %d s"%[Book.label(dish.cargo),dish.boost,sim.feast(dish)])

func sale(on,y:float) -> void:
	var item:String=building().sale.good
	if item:
		var back:Dictionary=sim.Surplus.brings(sim.s,item)
		exchange(on,at(6,y+17),{item:sim.Surplus.LOT},back)
	on.button(area(148 if item else 74,y+2,140,30),"Change" if item else "Choose goods","open/sell/%d"%cell if may_order() else "block")

# Goods for goods, with an arrow between them.
func exchange(on,p:Vector2,give:Dictionary,take:Dictionary) -> float:
	var x:=p.x
	for side in [give,take]:
		if side==take:
			on.sign_at("right",Vector2(x+9,p.y),on.INK)
			x+=20
		for good in side:
			on.write(str(side[good]),x,p.y+6,16,on.INK,on.heavy)
			on.good(good,Vector2(x+21,p.y))
			x+=36
	return x

func deal(on,y:float,terms:Dictionary) -> void:
	exchange(on,at(roundf((WIDTH-36.*(terms.cargo.size()+terms.bring.size())-20)*.5),y+12),terms.cargo,terms.bring)

func merchants(on,y:float) -> void:
	var b:=building()
	for i in Book.COMMISSIONS.size():
		var terms:Dictionary=sim.paying(Book.COMMISSIONS[i])
		var row:=area(0,y+i*27.,WIDTH,25)
		var chosen:bool=b.order==i
		var command:="merchant/%d/%d/1"%[cell,-1 if chosen else i]
		var hot:bool=on.register(row,command if may_order() else "block",terms.name)
		on.field(row,false,hot or chosen)
		if chosen:on.draw_rect(Rect2(row.position,Vector2(4,row.size.y)),on.RED)
		exchange(on,row.position+Vector2(14,13),terms.cargo,terms.bring)

func slip(on,y:float) -> void:
	var ships:bool=building().has("ships")
	on.button(area(0,y+2,140,30),"Boats","slip/%d/boats"%cell if may_order() else "block",not ships)
	on.button(area(148,y+2,140,30),"Ships","slip/%d/ships"%cell if may_order() else "block",ships)

# The orders every building takes, from left to right.
func tokens(on,y:float) -> void:
	var b:=building()
	var c:=str(cell)
	var row:=[]
	if may_order() and b.has("captor"):row.append(["attack","open/place/%d"%b.captor,"Win it back",false])
	elif may_order() and not b.closing:
		if b.ready and b.kind in Book.GARRISONS:row.append(["coin","coins/"+c,"Coins are welcome" if b.coins else "No coins, please",b.coins])
		elif b.ready:row.append(["palm","stop/"+c,"Work again" if b.paused else "Stop work",b.paused])
		if b.kind=="pier" and b.ready and not b.has("light_hull"):
			var yard:int=sim.of_kind("yard")
			if yard>=0 and sim.s.sites[yard].get("skiff_for")!=cell:row.append(["boat","skiff/"+c,"Have a light rowing boat built",false])
		if b.kind=="yard" and b.has("skiff_for"):row.append(["boat","skiff/"+c,"Give up the rowing boat",true])
	row.append(["eye","watch/"+c,"Look on from close by",game.close_up and game.watched==cell])
	row.append(["hand","go/"+c,"Go there",false])
	if may_order() and not b.closing and not b.has("captor"):row.append(["fire","open/raze/"+c,"Destroy",false])
	var x:=roundf((box.size.x-(row.size()+1)*46.+6)*.5)
	if not hub():
		var help:=area(x,y+8,40,40)
		on.button(help,"?","open/help/"+b.kind,false,"What is this for?",true,20)
		x+=46
	else:x+=23
	for entry in row:
		if entry[0]=="coin":on.good_token(at(x,y+8),"coin",entry[1],entry[2],entry[3])
		else:on.token(at(x,y+8),entry[0],entry[1],entry[2],entry[3])
		x+=46

# The Hall, storehouses and harbours: what lies and lives there.
func pages() -> Array:
	var list:=[["goods","Goods"],["people","People"]]
	if building().kind=="harbour":list.append(["ships","Harbour"])
	return list

func tabs(on,y:float) -> void:
	var list:=pages()
	for i in list.size():on.button(area(i*92,y,86,26),list[i][1],".tab/"+list[i][0],tab==list[i][0])
	if G.hubs(sim.s).size()>1:
		on.small_button(area(box.size.x-58,y,26,26),"left",".next/-1","Previous store")
		on.small_button(area(box.size.x-26,y,26,26),"right",".next/1","Next store")

static func trades() -> Array:
	var names:=Trades.KIT.keys().filter(func(trade):return trade not in [Trades.WATCH,Trades.BOW])
	names.sort()
	return [Houses.HELPER,Houses.SOLDIER]+names.map(func(trade):return Houses.JOB+trade)

static func all_goods() -> Array:
	var list:=[]
	for shelf_name in Book.SHELVES:list.append_array(Book.SHELVES[shelf_name])
	return list

func shelf_keys() -> Array:
	return trades() if tab=="people" else all_goods()

static func emblem(key:String) -> String:
	if not key.begins_with(Houses.JOB):return key
	match key:
		Houses.HELPER:return ""
		Houses.SOLDIER:return "buckler"
	return "kit/"+Trades.KIT[Houses.title(key)] if Trades.KIT[Houses.title(key)] else ""

# One place in a store: a picture, its number and the rule set for it.
static func place_at(on,spot:Rect2,key:String,count:int,hot:bool) -> void:
	on.field(spot,false,hot)
	var middle:=Vector2(spot.get_center().x,spot.position.y+17)
	var name_of_picture:=emblem(key)
	if name_of_picture:on.good(name_of_picture,middle,on.grain<1.5,count>0)
	else:on.Pen.person(on,on.sim.s.culture,on.Pen.PORTERS[0],0,on.Pen.Pose.IDLE,0,middle+Vector2(0,15),1.)
	on.write(on.amount(count),spot.position.x,spot.end.y-4,14,on.INK if count else on.DIM,on.heavy,on.C,spot.size.x)

func store(on,y:float) -> void:
	var keys:=shelf_keys()
	var crowd:Dictionary=Houses.tally(sim.s,cell) if tab=="people" else {}
	for i in keys.size():
		var key_name:String=keys[i]
		var spot:=area(i%STOCK*PLACE.x,y+floori(i/float(STOCK))*PLACE.y,PLACE.x-2,PLACE.y-2)
		var count:int=crowd.get(key_name,0) if tab=="people" else Houses.count(sim,cell,key_name)
		var hot:bool=on.register(spot,".rule/"+key_name if rule and may_order() else "block",Houses.title(key_name))
		place_at(on,spot,key_name,count,hot and rule>0)
		var state:=Houses.rule(sim.s,cell,key_name)
		var x:=spot.end.x-7
		for row in RULES:
			if state&row[0]:
				on.sign_at(row[1],Vector2(x,spot.position.y+8),on.RED if row[0]==Houses.STOP else on.GOOD)
				x-=9

func rules(on,y:float) -> void:
	var b:=building()
	var x:=0.
	if may_order():
		for row in RULES:
			var spot:=area(x,y+8,40,40)
			var hot:bool=on.register(spot,".pick/%d"%row[0],row[2])
			on.raised(spot,rule==row[0],hot)
			on.sign_at(row[1],spot.get_center(),on.CREAM if rule==row[0] else on.INK,2.)
			x+=46
		if rule:on.button(area(x+4,y+13,76,30),"All",".all",false,"Set or clear it for everything here")
	var c:=str(cell)
	var row:=[["eye","watch/"+c,"Look on from close by"],["hand","go/"+c,"Go there"]]
	if b.kind=="hall" and cell==G.HOME and game.sim.rival and not game.watching:row.push_front(["attack","open/rival","Challenge Gullhaven"])
	if may_order() and b.kind!="hall":row.append(["fire","open/raze/"+c,"Destroy"])
	x=box.size.x-row.size()*46.+6
	for entry in row:
		on.token(at(x,y+8),entry[0],entry[1],entry[2],entry[0]=="eye" and game.close_up and game.watched==cell)
		x+=46

# What a harbour can send out (RttR iwHarborBuilding).
func waiting() -> Dictionary:
	for ship in sim.s.get("ships",[]):
		if Ships.standing(sim,ship)==cell:return ship
	return {}

func quay_height() -> float:
	return 126.

func quay(on,y:float) -> void:
	var b:=building()
	var tasks:=[["colony","Expedition","A crew and what it takes to found a harbour"],["explore","Exploration","Scouts who sail along unknown coasts"]]
	for i in 2:
		var task:Array=tasks[i]
		var ready:bool=b.has(task[0])
		on.button(area(0,y+4+i*40,150,32),task[1],("standdown/" if ready else "expedition/")+c_and(task[0]) if may_order() else "block",ready,"Call it off" if ready else task[2])
		on.write(Ports.gathered(sim.s,cell,task[0]) if ready else "",at(162,0).x,at(0,y+25+i*40).y,15,on.DIM)
	var ship:=waiting()
	if ship:on.button(area(0,y+88,box.size.x,32),"Orders for "+Ships.title(sim.s,ship),"open/ship/%d"%ship.id,true)
	else:
		var n:int=sim.s.get("ships",[]).size()
		on.write("No ships yet" if not n else "1 ship" if n==1 else "%d ships"%n,at(2,0).x,at(0,y+109).y,16,on.INK)

func c_and(task:String) -> String:
	return "%d/%s"%[cell,task]

func act(words:Array) -> void:
	var why:=""
	match words[0]:
		".tab":tab=words[1]
		".pick":rule=0 if rule==int(words[1]) else int(words[1])
		".rule":why=Houses.toggle(sim,cell,"/".join(words.slice(1)),rule)
		".all":why=Houses.toggle_all(sim,cell,shelf_keys(),rule)
		".next":
			var hubs:=G.hubs(sim.s)
			var next:int=hubs[posmod(hubs.find(cell)+int(words[1]),hubs.size())]
			game.hud.swap(key,"house/%d"%next)
			var page=game.hud.page_of("house/%d"%next)
			if page:
				page.rule=rule
				page.tab=tab if tab!="ships" or page.building().kind=="harbour" else "goods"
	if why:game.tell(why)
