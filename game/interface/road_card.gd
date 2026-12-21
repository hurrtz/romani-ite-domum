extends RefCounted

const Fleet=preload("../view/fleet.gd")
const Lens=preload("../view/lens.gd")

const Store=preload("../core/flag_store.gd")
const Book=preload("../core/catalog.gd")
const G=preload("../core/grid.gd")
const Pen=preload("../view/brush.gd")
const Posts=preload("../core/posts.gd")
const Trains=preload("../core/pack_trains.gd")
const Works=preload("../core/roadworks.gd")

static func draw(on, cell: int) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var x: float=on.size.x-376
	var y:=215.0 if on.game.sim.rival else 102.0
	var stone: bool=G.stone(s.paving,cell)
	var flagged: bool=s.markers.has(cell)
	var busy: bool=not sim.closing.is_empty() and sim.closing.cells.has(cell)
	var title: String=sim.sections.flags[cell]+" flag" if flagged else ("Stone road" if stone else ("Dirt road" if Trains.capacity(s,s.carriers[Posts.at(sim,cell)]) else "Footpath"))
	if sim.Sea.channel(s,cell):title="Boat road"
	var box:=Rect2(x,y,358,553)
	on.window(box,title)
	var passing:=0
	for q in s.freight.values():
		if q.path.find(cell,q.cursor)>=0:
			passing+=1
	x+=22
	if flagged and not busy and not on.game.read_only():
		var boat:bool=sim.Sea.can_launch(sim,cell)
		on.button(Rect2(x,y+62,154 if boat else 314,42),"Build road" if boat else "Build road   ·   R","extend",true,"Choose a route from this flag","road",16 if boat else 18)
		if boat:
			on.button(Rect2(x+161,y+62,153,42),"","ferry",false,"Row freight between two shore flags")
			Pen.Frames.draw(on,Fleet.FLEETS[s.culture],0,Vector2(x+187,y+90),.6)
			on.centered("Boat road",Rect2(x+208,y+62,100,42),16,on.IVORY)
		y+=42
	on.write(on.road_use(cell)+" traffic",x,y+90,16,on.IVORY,on.heavy)
	if flagged:
		slots(on,cell,x,y)
	else:
		var lane:Dictionary=s.carriers[Posts.at(sim,cell)]
		var usage:String=sim.Relay.Use.label(lane)
		if lane.has("boat"):usage="Afloat" if lane.job>=0 else "Waiting"
		on.write("%s  ·  %s"%["1 load" if passing==1 else "%d loads"%passing,usage],x+138,y+90,14,on.FAINT,on.normal,on.R,174)
	var pressure:=clampf(s.traffic.get(cell,0.0)/8.0,0.0,1.0)
	on.progress_bar(Rect2(x,y+103,314,6),pressure,on.MINT.lerp(on.ORANGE,pressure))
	var base: float=box.end.y-111
	if flagged:
		streets(on,cell,x,y+47)
	else:
		var lane: Dictionary=s.carriers[Posts.at(sim,cell)]
		on.write("%d links  ·  %s"%[lane.line.size()-1,"1 trip" if lane.runs==1 else "%d trips"%lane.runs],x,y+134,15,on.FAINT)
		roster(on,lane,x,y+8)
		if lane.job>=0 and not busy:
			var loads:=Store.manifest(lane)
			var width:=320./loads.size()
			for i in loads.size():
				var good:String=s.freight[loads[i]].good
				on.button(Rect2(x+width*i,base-40,width-6,37),"Follow delivery" if loads.size()==1 else ("Load %d"%(i+1) if loads.size()<=3 else str(i+1)),"parcel/"+str(loads[i]),false,on.journey(lane),good if loads.size()<=3 else "",15)
	if on.game.watching:
		on.button(Rect2(x,base+43,314,45),"Return to my island","visit",true)
		return
	if busy:
		on.lines("Crews will walk home when this saved order clears.",x,base+29,312,17,on.GOLD,22)
		return
	on.button(Rect2(x,base+50,153,39),"Traffic","traffic",false,"Busy paths widen at 80% use over five minutes, then pave over twenty.","chart",15)
	if not flagged:
		var why:String=sim.Streets.flag_issue(sim,cell)
		if why:on.centered(why,Rect2(x,base+4,314,39),15,on.FAINT)
		else:on.button(Rect2(x,base+4,314,39),"Add flag","flag",true,"Split this road in two. Each load changes hands at the flag")
	if flagged:
		var trip:Dictionary=s.get("patrols",{}).get(cell,{})
		if trip:
			var activity:String=sim.Patrol.status(trip)
			on.centered(activity,Rect2(x,base+4,208,37),13,on.FAINT)
			on.button(Rect2(x+213,base+4,101,37),"Recall","recallfield")
		else:
			on.button(Rect2(x,base+4,153,37),"Geologist","trail/survey",false,"Test up to four nearby plots for iron or copper","ore",15)
			on.button(Rect2(x+161,base+4,153,37),"Scout","trail/scout",false,"Choose a destination beyond the fog","chart",15)
		on.button(Rect2(x+161,base+50,153,39),"Destroy flag…","cut",false,"Preview the affected roads","remove",15)
	else:
		on.button(Rect2(x+161,base+50,153,39),"Clear road…","cut",false,"Preview this stretch","remove",15)

static func slots(on, cell: int, x: float, y: float) -> void:
	var s: Dictionary=on.sim.s
	var store:=Store.new(s)
	var held: Array=store.waiting.get(cell,[])
	var inbound: Array=store.arriving.get(cell,[])
	var count:="%d / %d here  ·  %d due"%[held.size(),Store.CAPACITY,inbound.size()]
	on.write(count,x+132,y+90,15,on.ORANGE if held.size()==Store.CAPACITY else on.IVORY,on.heavy,on.R,182)
	var ids:={}
	for key in held:
		ids[s.freight[key].slot]=key
	# Reservations appear in the remaining spaces. Only a physical
	# delivery claims a particular spot until its next pickup.
	var due:=0
	for i in Store.CAPACITY:
		if due==inbound.size(): break
		if not ids.has(i):
			ids[i]=inbound[due]
			due+=1
	for i in Store.CAPACITY:
		var frame:=Rect2(x+40*i,y+121,34,35)
		if not ids.has(i):
			on.plate(frame,on.INK,4)
			on.draw_circle(frame.get_center(),1.6,on.LINE)
			continue
		var q: Dictionary=s.freight[ids[i]]
		var here:=q.has("slot")
		var label: String=Book.name_of(q.good)+"  ·  "+("At flag" if here else "On the way")
		var hot: bool=on.register(frame,"parcel/"+str(ids[i]),label+"  ·  Follow to "+Book.NAMES[s.sites[q.to].kind])
		on.plate(frame,on.GOLD if hot else (on.LINE if here else on.MINT),4)
		on.plate(frame.grow(-1),on.JADE if hot else on.INK,3)
		Pen.icon(on,q.good,frame.get_center(),28)
		if not here:
			on.plate(frame.grow(-1),Color("0d202689"),3)
			on.draw_line(frame.position+Vector2(7,32),frame.end-Vector2(7,3),on.MINT,2)

const COMPASS:=["East","South-east","South","South-west","West","North-west","North","North-east"]

# Name a road by the way it leaves the flag on the screen.
static func heading(from: int, to: int) -> String:
	var v:=Lens.pos(to)-Lens.pos(from)
	return COMPASS[posmod(roundi(v.angle()/(PI/4.)),8)]

static func choice(n:int) -> String:
	if n<0:return "Assign spare donkeys as traffic improves the road"
	return "Carrier only" if not n else "Use at most %d %s"%[n,"mule" if n==1 else "mules"]

# Adjacent flags have no plot between them. The same limits can
# be set here or on the stretch itself.
static func limit_button(on,lane:Dictionary,n:int,rect:Rect2,at_flag:bool) -> void:
	var size:=13 if at_flag else 16
	var label:="Auto" if n<0 else str(n)
	var locked:=n>Trains.capacity(on.sim.s,lane)
	if on.game.watching or locked:
		on.centered("–" if locked else label,rect,size,on.GOLD if lane.quota==n else on.FAINT)
		return
	var route:="/"+str(lane.id) if at_flag else ""
	on.button(rect,label,"mulelimit/"+str(n)+route,lane.quota==n,choice(n),"",size)

static func streets(on, cell: int, x: float, y: float) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var roads:=[]
	for index in sim.sections.ends.get(cell,[]):
		if Posts.road(s,s.carriers[index]):roads.append(s.carriers[index])
	on.write("Roads from this flag",x,y+139,18,on.GOLD,on.heavy)
	on.write("Donkey limit",x+214,y+139,14,on.FAINT,on.normal,on.R,100)
	if roads.is_empty():
		on.lines("Build a road to another flag to bring carriers here. Choose turns along the way.",x,y+170,311,15,on.FAINT,20)
		return
	var step:=minf(38.,190./roads.size())
	for i in roads.size():
		var lane: Dictionary=roads[i]
		var row:=Rect2(x,y+151+step*i,314,step-3)
		on.plate(row,on.INK)
		var away: int=lane.line[1] if lane.line.front()==cell else lane.line[-2]
		var plots: int=lane.line.size()-1
		var label:=heading(cell,away)
		var detail:="next flag" if plots==1 else "%d plots"%plots
		if lane.crew.size():detail+="  ·  %d here"%lane.crew.size()
		var name_rect:=Rect2(row.position,Vector2(142,row.size.y))
		if plots>1 and on.register(name_rect,"inspect/"+str(Posts.station(lane)),"Open this road"):
			on.plate(name_rect,on.JADE)
		var two:=row.size.y>=30
		on.write(label,x+8,row.position.y+(15 if two else row.size.y*.5+5),14,on.IVORY,on.heavy,on.L,134)
		if two:on.write(detail,x+8,row.position.y+row.size.y-6,12,on.FAINT,on.normal,on.L,134)
		if lane.has("boat"):
			on.centered("Boat road",Rect2(x+144,row.position.y,163,row.size.y),14,on.MINT)
			continue
		for n in range(-1,4):
			var rect:=Rect2(x+144+(0 if n<0 else 46+n*31),row.position.y+2,44 if n<0 else 29,row.size.y-4)
			limit_button(on,lane,n,rect,true)
	if roads.size()>=4:return
	var tip:="Each road calls one carrier. Traffic widens the path for one donkey, then paves it for three."
	if not sim.linked.has(cell):
		tip="Reconnect this flag to the Hall."
	elif Store.new(s).waiting.get(cell,[]).size()==Store.CAPACITY:
		tip="Full. Waiting for the next pickup."
	on.lines(tip,x,y+151+step*roads.size()+16,311,13,on.FAINT,18)

static func roster(on, lane: Dictionary, x: float, y: float) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var cap:=Trains.capacity(s,lane)
	var count:=Trains.assigned(lane).size()
	if lane.has("boat"):
		on.write("Freight crossing",x,y+158,18,on.GOLD,on.heavy)
		on.write("One rower  ·  One parcel per trip",x,y+188,15,on.FAINT)
	else:
		on.write("Donkey limit",x,y+158,18,on.GOLD,on.heavy)
		on.write("%d of %d assigned"%[count,cap],x+115,y+158,14,on.FAINT,on.normal,on.R,195)
		for n in range(-1,4):
			var rect:=Rect2(x+(0 if n<0 else 85+n*58),y+170,78 if n<0 else 55,35)
			limit_button(on,lane,n,rect,false)
	var row:=Rect2(x,y+220,314,40)
	on.plate(row,on.INK)
	if lane.crew:
		var id:int=lane.crew[0]
		var member:Dictionary=s.people[id]
		var state:String={"out":"Walking here","post":"Returning","ready":"Ready","carry":"On the road"}.get(member.phase,"")
		if member.phase=="carry":state="With donkeys" if lane.mule else ("Carrying" if lane.loaded else "Collecting")
		if lane.has("boat") and member.phase in ["carry","post"]:state="Rowing"
		Pen.person(on,s.culture,Pen.PORTERS[id%Pen.PORTERS.size()],1,0,0,Vector2(x+22,row.end.y-3),.82)
		on.write(sim.Residents.name_of(s,id),x+44,row.position.y+26,15,on.IVORY,on.heavy,on.L,155)
		on.write(state,x+201,row.position.y+26,14,on.MINT,on.normal,on.R,103)
	else:
		on.write("Awaiting Hall carrier" if sim.linked.has(lane.line.front()) else "No route to a Hall",x+12,row.position.y+26,15,on.FAINT)
	var tip:="More traffic widens this path for a donkey. Each road has its own Hall carrier."
	if cap==1:tip="One donkey can take two goods. Heavy traffic paves the entire stretch for two more donkeys."
	elif cap==3:tip="Each donkey can carry two goods to the same stop. Spare donkeys walk back to the Hall."
	if not sim.linked.has(lane.line.front()):tip="Reconnect this road to the Hall."
	if lane.has("boat"):tip="Each shore hands goods to a carrier. Connect both shores by land to a Hall for workers."
	on.lines(tip,x,y+287,311,15,on.FAINT,21)

static func confirm(on) -> void:
	var cell: int=on.game.selected
	var sim=on.sim
	var preview:=Works.plan(sim,{cell:true})
	var raised: bool=sim.s.markers.has(cell)
	var names:PackedStringArray=[]
	for site in Works.doors(sim.s,cell):
		names.append(Book.NAMES[sim.s.sites[site].kind])
	var extra:=0 if names.is_empty() else 92
	var rect:=Rect2(on.size.x-400,148,382,378+extra)
	var x: float=rect.position.x+22
	var y: float=rect.position.y
	on.window(rect,"Destroy flag?" if raised else "Clear this road?")
	on.write("Shown in red",x,y+92,17,on.ORANGE,on.heavy)
	if names:
		on.lines("Destroy " + ", ".join(names) + " and clear each road to the next flag. Other flags and Harbour Halls stay.",x,y+121,330,16,on.IVORY,21)
		y+=42
	else:
		on.lines("Clear the attached roads as far as the next flags. Keep the other flags and all buildings." if raised else "Remove this stretch between the two flags. Both flags stay in place.",x,y+121,330,16,on.IVORY,21)
	var paused: int=preview.disconnected.size()
	var count: int=Works.pending(sim,preview)
	var n:int=0
	for index in preview.lines:
		if Posts.road(sim.s,sim.s.carriers[index]):n+=1
	var roads: String="1 stretch" if n==1 else "%d stretches"%n
	var trips: String="1 trip affected" if count==1 else "%d trips affected"%count
	on.write(roads+"  ·  "+trips,x,y+193,16,on.GOLD,on.heavy)
	var effect: String="All connected buildings keep access"
	if paused: effect="One building loses access to the Hall" if paused==1 else "%d buildings lose access to the Hall"%paused
	if names:effect="Buildings to destroy  ·  %d"%names.size()
	on.write(effect,x,y+220,16,on.ORANGE if paused or names else on.MINT,on.heavy)
	on.lines("The road disappears immediately. Crews and donkeys return to the nearest Hall with their loads.",x,y+252,329,15,on.FAINT,20)
	if names:
		on.button(Rect2(x,y+312,336,39),"Remove flag but keep buildings","cutonly",false,"Keep their doors for reconnection")
		y+=50
	on.button(Rect2(x,y+312,112,42),"Cancel","dismiss")
	var label:="Destroy flag" if raised else "Clear this road"
	if names:label="Destroy & clear"
	on.button(Rect2(x+122,y+312,214,42),label,"cutnow",true,"Remove the marked roads","remove",15)

static func endpoint(on) -> void:
	var game=on.game
	var path:Array=game.road_draft
	var stop:int=path.back()
	var joins:bool=on.sim.s.roads.has(stop)
	var head:Vector2=game.screen(Lens.pos(stop))
	var x:=clampf(head.x-262.,18.,on.size.x-542.)
	# Show the flag and as much of the approach as possible.
	var prev:Vector2=game.screen(Lens.pos(path[-2]))
	var below:bool=head.y<272. or (head.y<on.size.y-260. and head.y>=prev.y)
	var y:=clampf(head.y+38. if below else head.y-261.,16.,on.size.y-215.)
	var p:=Vector2(x,y)
	var why:String=game.end_issue()
	if game.boat_road and not on.sim.s.land.has(stop):why="Turn here or undo a link. Finish on shore."
	on.window(Rect2(p,Vector2(524,199)),"Continue the road" if why else ("Place a junction flag?" if joins else "Place the end flag?"))
	var detail:="Connect and split the existing road." if joins else "Finish this road or add another turn."
	if game.boat_road:detail="Land here and open the crossing."
	on.write(why if why else "%d %s   ·   %s"%[path.size()-1,"section" if path.size()==2 else "sections",detail],x+24,y+97,16,on.IVORY)
	on.button(Rect2(x+22,y+121,104,53),"Undo","undoroad",false,"Remove one section  ·  Backspace")
	if not joins and not (game.boat_road and on.sim.s.land.has(stop)):on.button(Rect2(x+136,y+121,157,53),"Continue","continuepath",false,"Choose another turn   ·   R")
	if not why:on.button(Rect2(x+303,y+121,199,53),"Place flag","endroad",true,"Finish the road   ·   F or Enter","pennant")
