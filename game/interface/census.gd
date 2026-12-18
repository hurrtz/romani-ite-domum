extends RefCounted

const Citizen=preload("citizen.gd")
const Outfit=Citizen.Outfit
const Residents=Citizen.Residents
const Trades=Citizen.Trades
const Book=Citizen.Book
const Pen=Citizen.Pen
const G=Citizen.G
const PAGE:=10
const DRAWER:=42
const CHEST_LABELS:=["Village tools","Fair tools"]
const GROUPS:=["Everyone","At home","Transport","Work","Guard"]
var house:=-1
var tab:=0
var page:=0
var pages:=1
var kit:=""
var message:=""

func open(game, command: String, arg: String) -> void:
	var s: Dictionary=game.shown().s
	if command=="equipment":
		kit=arg if arg in Trades.LABELS else "spade"
		if game.modal!="census": house=-1
	else:
		kit=""
		house=int(arg) if arg and s.sites.get(int(arg),{}).has("family") else -1
	tab=0
	page=0
	message=""
	game.modal="census"

func act(game, command: String, arg: String) -> void:
	if game.modal!="census": return
	message=""
	match command:
		"people":
			kit=""
			tab=clampi(int(arg),0,GROUPS.size()-1)
			page=0
		"roll":
			if kit:
				var names:=Trades.LABELS.keys()
				var next:=posmod(drawer()+int(arg),ceili(float(names.size())/DRAWER))
				if next!=drawer():kit=names[next*DRAWER]
			else:
				page=posmod(page+int(arg),maxi(1,pages))
		"drawer":
			var slot:=int(arg)*DRAWER
			if kit and slot>=0 and slot<Trades.LABELS.size() and drawer()!=int(arg):
				kit=Trades.LABELS.keys()[slot]
		"kit":
			if arg in Trades.LABELS: kit=arg
		"fit":
			if game.watching or not kit: return
			var why:=Residents.fit(game.sim,kit)
			message=why if why else Trades.LABELS[kit]+" ready at the Hall"
			if not why: game.sound.cue("bell")
		"orderkit":
			if game.watching or not kit:return
			Residents.toggle(game.sim,kit)
			message="Order placed" if kit in game.sim.s.get("tool_orders",[]) else "Order cancelled"
		"crate":
			if game.watching: return
			var why: String=game.sim.buy("tools")
			message=why if why else "One tool crate arrived"

static func group(p: Dictionary) -> int:
	if p.phase=="idle": return 1
	if p.duty=="flag": return 2
	if p.duty=="watch": return 4
	return 3

func draw(on) -> void:
	var box:=Rect2((on.size-Vector2(976,752))*.5,Vector2(976,752))
	var x:=box.position.x
	var y:=box.position.y
	var s: Dictionary=on.sim.s
	var label: String="Hall tool chest" if kit else ("Residents" if house<0 else Book.NAMES[s.sites[house].kind])
	on.window(box,label)
	on.button(Rect2(x+494,y+14,203,36),"Island census" if house<0 else "Household","people/0",not kit,"See the residents","person",15)
	on.button(Rect2(x+705,y+14,201,36),"Equipment","equipment/"+kit,kit!="","Tool stock and fitting","tools",15)
	if kit: chest(on,x+26,y)
	else: register(on,x+26,y)

func register(on, x: float,y: float) -> void:
	var s: Dictionary=on.sim.s
	var ids: Array=s.sites[house].family if house>=0 else s.people.keys()
	var counts:=[ids.size(),0,0,0,0]
	var rows:=[]
	for id in ids:
		var category:=group(s.people[id])
		counts[category]+=1
		if not tab or tab==category: rows.append(id)
	for i in GROUPS.size():
		var label: String="%s  ·  %d"%[GROUPS[i],counts[i]]
		on.button(Rect2(x+186*i,y+79,180,40),label,"people/"+str(i),i==tab,"","",16)
	pages=maxi(1,ceili(float(rows.size())/PAGE))
	page=clampi(page,0,pages-1)
	for col in [["RESIDENT",11],["TRADE",239],["TOOL",443],["CURRENT TASK",498],["PLACE",712]]:
		on.write(col[0],x+col[1],y+150,13,on.FAINT,on.heavy)
	for i in PAGE:
		var n:=page*PAGE+i
		var r:=Rect2(x,y+163+47*i,924,44)
		if n>=rows.size():
			on.plate(r,Color("16272b"))
			continue
		var p: Dictionary=s.people[rows[n]]
		var at:=r.position
		var name:=Residents.name_of(s,p.id)
		var title: String=p.trade if p.trade else ("Apprentice" if p.phase in ["fetch","collect"] else "Untrained")
		var action:=Citizen.task(on.sim,p)
		var here:=Citizen.station(s,p)
		var tool: String=p.tool if p.tool else Residents.held(p)
		var hint:="Follow "+name+"  ·  "+Citizen.job(p)
		if tool: hint+="  ·  "+Trades.LABELS[tool]+(" reserved" if not p.tool else "")
		var hot: bool=on.register(r,"resident/"+str(p.id),hint)
		on.plate(r,on.JADE if hot else (on.OCEAN if i%2==0 else Color("1b3538")))
		Citizen.portrait(on,p,at+Vector2(23,39),.93)
		on.write(name,at.x+47,at.y+28,16,on.GOLD if hot else on.IVORY,on.heavy)
		on.write(title,at.x+239,at.y+28,15,on.IVORY if p.trade else on.FAINT)
		if tool: Outfit.icon(on,tool,at+Vector2(462,22),35)
		else: on.draw_line(at+Vector2(457,22),at+Vector2(467,22),on.LINE,2)
		on.write(action,at.x+498,at.y+28,15,on.MINT if p.phase=="idle" else on.IVORY)
		on.write(here,at.x+712,at.y+28,15,on.FAINT)
		on.write("›",at.x+897,at.y+30,22,on.GOLD,on.heavy)
	if rows.is_empty():
		on.centered("No residents in this group.",Rect2(x,y+358,924,40),19,on.IVORY)
	var about:="%d homes  ·  %d people  ·  %d available at home"%[s.sites.values().filter(func(b):return b.has("family")).size(),ids.size(),counts[1]]
	if house>=0: about="%d residents  ·  %d at home  ·  %d away"%[ids.size(),counts[1],ids.size()-counts[1]]
	on.write(about,x,y+666,17,on.GOLD,on.heavy)
	on.write("Select a resident to see their route, assignment and equipment.",x,y+698,15,on.FAINT)
	if house>=0: on.button(Rect2(x+512,y+661,149,42),"Whole island","census",false,"All homes")
	if pages>1:
		on.button(Rect2(x+682,y+661,51,42),"‹","roll/-1",false,"Previous page","",25)
		on.centered("%d / %d"%[page+1,pages],Rect2(x+741,y+661,122,42),17,on.IVORY)
		on.button(Rect2(x+873,y+661,51,42),"›","roll/1",false,"Next page","",25)

func drawer() -> int:
	return floori(Trades.LABELS.keys().find(kit)/float(DRAWER))

func chest(on, x: float, y: float) -> void:
	var s: Dictionary=on.sim.s
	var held:={}
	var used:={}
	for p in s.people.values():
		var reserved:=Residents.held(p)
		if reserved: held[reserved]=held.get(reserved,0)+1
		if p.tool: used[p.tool]=used.get(p.tool,0)+1
	var waiting:={}
	for b in s.sites.values():
		if b.has("lacking"): waiting[b.lacking]=waiting.get(b.lacking,0)+1
	var keys:=Trades.LABELS.keys()
	var active:=drawer()
	for n in ceili(float(keys.size())/DRAWER):
		var group:=keys.slice(n*DRAWER,(n+1)*DRAWER)
		var short:=group.filter(func(k):return waiting.has(k)).size()
		var label: String=CHEST_LABELS[n]+("  ·  %d waiting"%short if short>0 else "  ·  %d"%group.size())
		on.button(Rect2(x+n*210,y+69,202,36),label,"drawer/"+str(n),active==n,"Switch tools   ·   ←  →","",15)
	on.write("Held for pickup   ·   Out with residents for life",x+430,y+94,15,on.FAINT,on.normal,on.R,494)
	for column in 3:
		var left:=x+312*column
		for heading in [["TOOL",8],["FREE",162],["HELD",210],["OUT",260]]:
			on.write(heading[0],left+heading[1],y+129,13,on.FAINT,on.heavy)
	var tools:=keys.slice(active*DRAWER,(active+1)*DRAWER)
	var rows:=ceili(float(tools.size())/3)
	var height:=floori(448.0/rows)
	for i in tools.size():
		var key: String=tools[i]
		var at:=Vector2(x+floori(float(i)/rows)*312,y+140+(i%rows)*height)
		var box:=Rect2(at,Vector2(300,height-2))
		var title: String=Trades.LABELS[key]
		var selected: bool=kit==key
		var trades: Array=[]
		for job in Trades.KIT:
			if Trades.KIT[job]==key: trades.append(job)
		var hot: bool=on.register(box,"kit/"+key,"  ·  ".join(trades))
		var low: bool=waiting.has(key)
		var free: int=s.equipment[key]-held.get(key,0)
		on.plate(box,on.GOLD if selected else (on.JADE if hot else on.OCEAN),4)
		if selected: on.plate(box.grow(-1),Color("784323"),3)
		if height>=64:
			for kind in Book.NAMES:
				if trades.front() in Trades.workshop(kind):
					Pen.house(on,kind,at+Vector2(19,53),s.culture,.29)
					on.write(trades.front()+"   ·   "+Book.NAMES[kind],at.x+43,at.y+48,14,on.IVORY if selected else on.FAINT)
					break
		Outfit.icon(on,key,at+Vector2(19,15),28)
		on.write(title,at.x+38,at.y+20,14,on.ORANGE if low else on.IVORY,on.heavy)
		for j in 3:
			var number: int=[free,held.get(key,0),used.get(key,0)][j]
			var color: Color=on.FAINT if j else (on.MINT if free else on.ORANGE)
			on.centered(str(number) if number or not j else "–",Rect2(at+Vector2(155+48*j,0),Vector2(47,30)),15,color)
	var crates: int=on.sim.Residents.stores(on.sim,"tools")
	var roles: Array=[]
	for job in Trades.KIT:
		if Trades.KIT[job]==kit: roles.append(job)
	var detail: String=Trades.LABELS[kit]+"   ·   "+", ".join(roles)
	on.write(detail,x,y+616,16,on.GOLD,on.heavy)
	var need: int=waiting.get(kit,0)
	on.write("Waiting sites   %d"%need,x+718,y+616,15,on.ORANGE if need else on.FAINT,on.normal,on.R,206)
	var wooden:bool=kit in Trades.WOODEN
	var stock:int=on.sim.Residents.stores(on.sim,"woodkit")
	var ordered:bool=kit in s.get("tool_orders",[])
	var source:="woodkit" if wooden else "tools"
	var tip:="From the tool joinery or smithy" if wooden else "From the smithy"
	on.write("%d crates   ·   %d wooden   ·   %d shells"%[crates,stock,s.shells],x,y+650,15,on.IVORY,on.heavy)
	on.write(message if message else tip,x,y+691,14,on.MINT if message else on.FAINT)
	if on.game.watching:
		on.button(Rect2(x+675,y+652,249,50),"Return to my island","visit",true)
		return
	on.button(Rect2(x+303,y+652,139,50),"Joinery" if wooden else "Smithy","stock/"+source,false,"Trace the supply",source,15)
	on.button(Rect2(x+449,y+652,131,50),"Buy crate · %d"%Book.PRICES.tools,"crate",false,"Import one tool crate","shell",14)
	on.button(Rect2(x+587,y+652,147,50),"Cancel order" if ordered else "Order one","orderkit",ordered,"Automatically fit the next available delivery","",15)
	on.button(Rect2(x+741,y+652,183,50),"Fit "+Trades.LABELS[kit].to_lower(),"fit",crates>0 or (wooden and stock>0),"Use one available tool or crate","",15)
