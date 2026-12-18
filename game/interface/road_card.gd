extends RefCounted

const Store=preload("../core/flag_store.gd")
const Book=preload("../core/catalog.gd")
const G=preload("../core/grid.gd")
const Pen=preload("../view/brush.gd")
const Posts=preload("../core/posts.gd")
const Works=preload("../core/roadworks.gd")

static func draw(on, cell: int) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var x: float=on.size.x-376
	var y:=215.0 if on.game.sim.rival else 102.0
	var stone: bool=s.paving.has(cell)
	var flagged: bool=s.posts.has(cell)
	var busy: bool=not sim.closing.is_empty() and sim.closing.cells.has(cell)
	var title: String=sim.sections.flags[cell]+" flag" if flagged else ("Stone road" if stone else "Dirt road")
	var box:=Rect2(x,y,358,553 if flagged else 343)
	on.window(box,title)
	var passing:=0
	var animals:=0
	for q in s.freight.values():
		if q.path.find(cell,q.cursor)>=0:
			passing+=1
	for p in s.carriers:
		if p.has("pack") and cell in p.line: animals+=1
	x+=22
	on.write(on.road_use(cell)+" traffic",x,y+90,16,on.IVORY,on.heavy)
	if flagged:
		slots(on,cell,x,y)
	else:
		on.write("%d loads"%passing,x+138,y+90,15,on.FAINT,on.normal,on.R,174)
	var pressure:=clampf(s.traffic.get(cell,0.0)/8.0,0.0,1.0)
	on.progress_bar(Rect2(x,y+103,314,6),pressure,on.MINT.lerp(on.ORANGE,pressure))
	if flagged:
		roster(on,cell,x,y+47)
	else:
		var next: int=sim.Streets.neighbours(s,cell).front()
		var index: int=sim.sections.owner[G.edge(cell,next)]
		var lane: Dictionary=s.carriers[index]
		on.write("%d links  ·  %d trips  ·  %d mules"%[lane.line.size()-1,lane.runs,animals],x,y+139,16,on.GOLD,on.heavy)
		on.lines("A flag here splits the road in two. Each load will change hands at this stop.",x,y+167,304,15,on.FAINT,19)
		if lane.job>=0:
			on.button(Rect2(x,y+213,314,35),"Follow this delivery","parcel/"+str(lane.job),false,on.journey(lane),"person")
	var base: float=box.end.y-111
	if on.game.watching:
		on.button(Rect2(x,base+43,314,45),"Return to my island","visit",true)
		return
	if busy:
		on.lines("Closing after the last load. Released crews will walk home.",x,base+29,312,17,on.GOLD,22)
		return
	if not flagged:
		on.button(Rect2(x,base+4,153,39),"Add flag","flag",true,"Add a handoff without removing road")
	elif stone:
		on.button(Rect2(x,base+4,153,39),"Traffic","traffic",on.game.traffic,"Show traffic across town","chart")
	else:
		on.button(Rect2(x,base+4,153,39),"Pave  ·  %d shells"%sim.PAVING_COST,"pave",false,"Pave this plot","stone",15)
	on.button(Rect2(x+161,base+4,153,39),"Extend road","extend",false,"Start a path here","road",15)
	if flagged:
		var trip:Dictionary=s.get("patrols",{}).get(cell,{})
		if trip:
			var activity:String=sim.Patrol.status(trip)
			if trip.person>=0:
				on.button(Rect2(x,base-40,208,37),activity,"resident/"+str(trip.person),false,"Follow "+sim.Patrol.ROLES[trip.job].to_lower(),"",14)
			else:on.centered(activity,Rect2(x,base-40,208,37),13,on.FAINT)
			on.button(Rect2(x+213,base-40,101,37),"Recall","recallfield")
		else:
			on.button(Rect2(x,base-40,153,37),"Geologist","trail/survey",false,"Test a mountain plot for iron or copper","ore",15)
			on.button(Rect2(x+161,base-40,153,37),"Scout","trail/scout",false,"Choose a destination beyond the fog","chart",15)
		on.button(Rect2(x,base+50,314,39),"Destroy flag…","cut",false,"Preview the affected roads","remove")
	else:
		on.button(Rect2(x,base+50,153,39),"Traffic" if stone else "Pave  ·  %d shells"%sim.PAVING_COST,"traffic" if stone else "pave",false,"Show traffic" if stone else "Pave this plot","chart" if stone else "stone",15)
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
		var label: String=Book.GOODS[q.good]+"  ·  "+("At flag" if here else "On the way")
		var hot: bool=on.register(frame,"parcel/"+str(ids[i]),label+"  ·  Follow to "+Book.NAMES[s.sites[q.to].kind])
		on.plate(frame,on.GOLD if hot else (on.LINE if here else on.MINT),4)
		on.plate(frame.grow(-1),on.JADE if hot else on.INK,3)
		Pen.icon(on,q.good,frame.get_center(),28)
		if not here:
			on.plate(frame.grow(-1),Color("0d202689"),3)
			on.draw_line(frame.position+Vector2(7,32),frame.end-Vector2(7,3),on.MINT,2)

static func roster(on, cell: int, x: float, y: float) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var post: Dictionary=s.posts[cell]
	var here: int=Posts.waiting(s,post).size()
	var animals:=0
	for p in s.mules:
		if p.site==cell and p.phase!="back": animals+=1
	on.write("Flag crew",x,y+139,18,on.GOLD,on.heavy)
	on.write("%d here  ·  %d posted  ·  %d mules"%[here,post.crew.size(),animals],x+93,y+139,14,on.FAINT,on.normal,on.R,220)
	for n in range(-1,4):
		var rect:=Rect2(x+(0 if n<0 else 85+n*58),y+151,78 if n<0 else 55,35)
		var label: String="Auto" if n<0 else str(n)
		var hint: String="Call up to three residents for waiting loads" if n<0 else ("Leave this post empty" if not n else "Keep %d on duty at this flag"%n)
		if on.game.watching:
			on.centered(label,rect,16,on.GOLD if post.quota==n else on.FAINT)
		else:
			on.button(rect,label,"quota/"+str(n),post.quota==n,hint)
	for i in 3:
		var row:=Rect2(x,y+195+38*i,314,35)
		on.plate(row,on.INK)
		if i>=post.crew.size():
			var needed: int=post.need if post.quota<0 else post.quota
			on.write("Waiting for a resident" if i<needed else "Open place",x+44,row.position.y+23,15,on.FAINT)
			continue
		var id: int=post.crew[i]
		var member: Dictionary=s.people[id]
		var state: String={"out":"Walking here","post":"Returning","ready":"At the flag","carry":"On the road"}.get(member.phase,"")
		var action:="resident/"+str(id)
		var hint: String="Follow "+sim.Residents.name_of(s,id)
		if member.phase=="carry":
			for lane in s.carriers:
				if id in lane.get("staff",[]):
					state="With mule" if lane.mule else ("Carrying" if lane.loaded else "Collecting")
					hint="Follow the crew"
					break
		if on.register(row,action,hint):
			on.plate(row,on.JADE)
		Pen.person(on,s.culture,Pen.PORTERS[id%Pen.PORTERS.size()],1,0,0,Vector2(x+22,row.end.y-3),.82)
		on.write(sim.Residents.name_of(s,id),x+44,row.position.y+23,15,on.IVORY,on.heavy,on.L,155)
		on.write(state,x+201,row.position.y+23,14,on.MINT,on.normal,on.R,103)
	var tip:="One hand for light, two for heavy, three for logs."
	var blocked: bool=post.quota>=0 and post.need>post.quota
	if not sim.linked.has(cell):
		tip="Reconnect this road to the Hall."
	elif Store.new(s).waiting.get(cell,[]).size()==Store.CAPACITY:
		tip="Full. Waiting for the next pickup."
	elif blocked:
		tip="A load needs %d. Add crew or choose Auto."%post.need
	elif post.quota==0:
		tip="No crew here. Other flags can collect."
	elif post.quota==Posts.AUTO and not post.need:
		tip="Crews go home when the flag is quiet."
	on.lines(tip,x,y+330,311,13,on.GOLD if blocked else on.FAINT,19)

static func confirm(on) -> void:
	var cell: int=on.game.selected
	var sim=on.sim
	var preview:=Works.plan(sim,{cell:true})
	var raised: bool=sim.s.posts.has(cell)
	var rect:=Rect2(on.size.x-400,148,382,378)
	var x: float=rect.position.x+22
	var y: float=rect.position.y
	on.window(rect,"Destroy flag?" if raised else "Clear this road?")
	on.write("Shown in red",x,y+92,17,on.ORANGE,on.heavy)
	on.lines("Clear the attached roads as far as the next flags. Keep the other flags and all buildings." if raised else "Remove this stretch between the two flags. Both flags stay in place.",x,y+121,330,16,on.IVORY,21)
	var paused: int=preview.disconnected.size()
	var count: int=Works.pending(sim,preview)
	var n: int=preview.lines.size()
	var roads: String="1 stretch" if n==1 else "%d stretches"%n
	var trips: String="1 trip affected" if count==1 else "%d trips affected"%count
	on.write(roads+"  ·  "+trips,x,y+193,16,on.GOLD,on.heavy)
	var effect: String="All connected buildings keep access"
	if paused: effect="One building loses access to the Hall" if paused==1 else "%d buildings lose access to the Hall"%paused
	on.write(effect,x,y+220,16,on.ORANGE if paused else on.MINT,on.heavy)
	on.lines("Goods arrive first. The road stays until the crews walk home and mules reach the Hall.",x,y+252,329,15,on.FAINT,20)
	on.button(Rect2(x,y+312,122,42),"Cancel","dismiss")
	on.button(Rect2(x+132,y+312,204,42),"Destroy flag" if raised else "Clear this road","cutnow",true,"Remove the marked roads","remove")
