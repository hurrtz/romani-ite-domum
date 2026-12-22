extends RefCounted

const Trace = preload("../core/supply_trace.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")
const Carrier = preload("carrier.gd")
const Shipment = preload("shipment.gd")
const Atlas = Carrier.Relay.Atlas
const MAX_STEPS := 6
var rows := []
var index := 0
var first := 0

func open(game) -> void:
	rows=Trace.orders(game.shown(),game.selected)
	if rows.is_empty():
		game.tell("Select a building that is waiting for supplies")
		return
	var preferred := 0
	for i in rows.size():
		if rows[i].short and rows[i].steps.back().state not in ["busy","free","working","pickup","moving","inbound"]:
			preferred=i
			break
	select(preferred)
	game.modal="inquiry"

func select(i: int) -> void:
	index=i
	first=maxi(0,rows[i].steps.size()-MAX_STEPS)

static func advice(town, step: Dictionary) -> Array:
	var site: String=Atlas.title(step.kind)
	var good: String=Book.GOODS[step.good].to_lower()
	var visit := "inspect/%d"%step.cell
	var label := "Visit "+site
	match step.state:
		"plan":
			return ["No local source","Build a workshop to make "+good+" here, or buy supplies in the ledger.","Plan "+site,"choose/"+step.kind]
		"free","busy":
			var message := "%s has stock available. The next order depends on priority and competing requests."%site
			if step.state=="busy":
				message="Every delivery slot is taken. Give the waiting site priority, or add homes for more deliveries."
			return ["%d free for pickup"%step.units,message,label,visit]
		"inbound":
			return ["Returning to the Hall","A load of "+good+" is bound for the Hall. It can supply another order once it arrives.","Follow the load","parcel/%d"%step.parcel]
		"moving","pickup":
			var order: Dictionary=town.s.freight[step.parcel]
			var stop:=Shipment.delay(town,step.parcel)
			if stop:
				return [stop.title,stop.detail+". Follow the load to inspect the flag serving this delivery.","Follow the load","parcel/%d"%step.parcel]
			var text:="The goods are waiting at a flag." if order.aboard else "The supplier has set this load aside."
			if order.runner>=0:
				text="A carrier has the goods." if town.s.carriers[order.runner].loaded else "A crew is on the way to collect the goods."
			return ["Delivery assigned",text+" Follow it to "+Book.NAMES[town.s.sites[step.to].kind]+".","Follow the load","parcel/%d"%step.parcel]
		"paused":return ["Work is paused","Resume work at "+site+" to continue filling this order.",label,visit]
		"road":return ["Road missing","Connect "+site+" to the Hall. Carriers need a continuous road.",label,visit]
		"assembly":return ["Site under construction","This supplier has its materials. The building crew must finish before production starts.",label,visit]
		"crew":return ["Waiting for staff","Open the crew list to check who is travelling and which tools the job needs.",label,visit]
		"wildlife":return ["Waiting for game","The hunter needs a deer or hare within nineteen points. Animals come out of the woods; roads frighten them away.",label,visit]
		"granite":return ["No granite left","No outcrop is in reach. Build stonecutters near another outcrop or import stone through the Hall.","Plan stonecutters","choose/quarry"]
		"fish":return ["No fish left","The water within seven points of the hut is fished out. Build a hut on another shore or import fish through the Hall.","Plan fishing hut","choose/pier"]
		"trees":return ["Waiting for timber","No mature tree is free. Newly planted saplings take 42 seconds to grow.",label,visit]
		"forester":
			if step.hut<0:
				return ["No one is replanting","A forester plants on free meadow within six points of the hut.","Plan a forester’s hut","choose/forester"]
			return ["No one is replanting","Check the hut serving the grove. The forester needs a finished, connected workplace and permission to work.","Visit forester","inspect/%d"%step.hut]
		"full":
			return ["Flag is full","A worker is waiting with "+Book.GOODS[step.rack].to_lower()+" because the flag has no room. Work resumes when a carrier takes a load away. Check the road for delays.","Check deliveries","stock/"+step.rack]
		"loop":return ["A supplier needs its own product","Check existing stock or import the missing good to finish the workshop.","Check stock","stock/"+step.good]
	var b: Dictionary=town.s.sites[step.cell]
	if b.kind in ["lodge","hunter"]:
		return ["At work",site+"   ·   "+town.status(step.cell)+". The next load can leave after the worker returns.",label,visit]
	var delay:=ceili((town.work_seconds(b)-b.progress)/town.rate(b.kind))
	return ["Production underway","%s needs about %d s to finish the next batch at the current pace. Carriers can collect it once it is ready."%[site,delay],label,visit]

func draw(on) -> void:
	var cell: int=on.game.selected
	var town=on.sim
	var b: Dictionary=town.s.sites[cell]
	var row: Dictionary=rows[index]
	var steps: Array=row.steps
	var count:=mini(MAX_STEPS,steps.size())
	var size:=Vector2(maxf(980,66+184*(count+1)),622)
	var box:=Rect2((on.size-size)*.5,size)
	var x:=box.position.x
	var y:=box.position.y
	on.window(box,"Trace supplies   ·   "+Book.NAMES[b.kind])
	var used: int=town.s.freight.size()
	var limit: int=town.manifest_limit()
	on.write("%d goods on the move"%used,box.end.x-316,y+40,16,on.GOLD if used>=limit else on.MINT,on.heavy,on.R,234)
	var width := (size.x-45)/rows.size()
	for i in rows.size():
		var r: Dictionary=rows[i]
		var area:=Rect2(x+25+i*width,y+80,width-5,78)
		var hot: bool=on.register(area,"input/"+str(i),"Trace the current order for "+Book.GOODS[r.good].to_lower())
		on.plate(area,on.GOLD if i==index else (on.BRASS if hot else on.LINE))
		on.plate(area.grow(-1),on.JADE if i==index or hot else on.OCEAN)
		var start:=area.position.x+maxf(0,(area.size.x-232)*.5)
		Pen.icon(on,r.good,Vector2(start+29,y+108),32)
		on.write(Book.quantity(r.good,r.need).capitalize(),start+54,y+114,18,on.IVORY,on.heavy)
		on.write("%d here    %d due    %d short"%[r.here,r.due,r.short],start+19,y+143,15,on.GOLD if r.short else on.MINT,on.heavy)
	var title:="Suppliers for this order" if steps.size()>1 else "Source for this order"
	if steps.size()>MAX_STEPS:
		title+="   ·   %d–%d of %d"%[first+1,first+count,steps.size()]
		on.button(Rect2(box.end.x-210,y+169,180,32),"Earlier suppliers" if first else "Later suppliers","moresteps",false,"","",14)
	on.write(title,x+27,y+191,17,on.GOLD,on.heavy)
	var lane:=Rect2(x+25,y+211,size.x-50,188)
	on.plate(lane,on.INK)
	if count==1:
		var step: Dictionary=steps[0]
		if step.cell==step.to:
			source(on,Rect2(lane.get_center()-Vector2(83,85),Vector2(166,170)),step)
		else:
			direct(on,lane,step)
	else:
		var spacing:=minf(261,(lane.size.x-12)/(count+1))
		for j in count+1:
			var px:=lane.get_center().x+spacing*(j-count*.5)
			var rect:=Rect2(px-83,y+220,166,170)
			if j>0:
				on.centered("›",Rect2(rect.position.x-(spacing-166),y+266,spacing-166,66),24,on.GOLD)
			if j==count:
				destination(on,rect,steps[first].to)
			else:
				source(on,rect,steps[first+count-j-1])
	var advice_row:=advice(town,steps.back())
	var action: String=advice_row[3]
	var actionable: bool=not (on.game.watching and action.begins_with("choose/"))
	on.write(advice_row[0],x+28,y+437,20,on.IVORY,on.display)
	on.lines(advice_row[1],x+28,y+464,645,16,on.FAINT,22)
	if actionable:
		on.button(Rect2(box.end.x-275,y+441,247,46),advice_row[2],action,true,"","",16)
	on.draw_line(Vector2(x+25,y+519),Vector2(box.end.x-26,y+519),on.LINE)
	on.button(Rect2(x+25,y+542,188,47),"Island supply","stock/"+row.good,false,"All stock and requests",row.good)
	on.button(Rect2(x+222,y+542,199,47),"Production map","chain/"+row.good,false,"Ingredients and uses","chart")
	if row.parcel>=0 and action!="parcel/%d"%row.parcel:
		on.button(Rect2(x+430,y+542,253,47),"Follow assigned load","parcel/%d"%row.parcel,false,"Follow a delivery for this site","road")
	on.button(Rect2(box.end.x-221,y+542,195,47),"Back to site","close")

static func destination(on, rect: Rect2, cell: int) -> void:
	source(on,rect,{"cell":cell,"kind":on.sim.s.sites[cell].kind,"good":""})

# A parcel at a flag stays there until someone takes it. An empty
# walk to collect it contributes no distance to the shipment.
static func progress(s: Dictionary, order: Dictionary) -> float:
	var along: float=order.cursor
	if order.runner>=0:
		var p: Dictionary=s.carriers[order.runner]
		if p.loaded:
			var node: int=Shipment.Store.track(p).find(order.path[order.cursor])
			along+=absf(p.position-node)
	return along/(order.path.size()-1)

static func direct(on, lane: Rect2, step: Dictionary) -> void:
	var x:=lane.position.x
	var cy:=lane.get_center().y
	var start:=x+241
	var stop:=lane.end.x-241
	var left:=Rect2(x+17,cy-85,166,170)
	var right:=Rect2(lane.end.x-183,cy-85,166,170)
	var center:=lane.get_center()
	var status:="No delivery assigned"
	var subtitle:="Next request"
	if step.has("parcel"):
		var s: Dictionary=on.sim.s
		var load: Dictionary=s.freight[step.parcel]
		var end: int=load.path.size()-1
		var ratio:=progress(s,load)
		var at:=lerpf(start,stop,ratio)
		on.draw_line(Vector2(start,cy+22),Vector2(stop,cy+22),on.LINE,3)
		on.draw_line(Vector2(start,cy+22),Vector2(at,cy+22),on.MINT,3)
		for i in load.path.size():
			var x0:=lerpf(start,stop,i/float(end))
			if i==0 or i==end or on.sim.sections.flags.has(load.path[i]):
				on.draw_circle(Vector2(x0,cy+22),5,on.GOLD if i<=load.cursor else on.FAINT)
		var badge:=Vector2(at,cy+17)
		if load.runner>=0:
			var person: Dictionary=s.carriers[load.runner]
			Carrier.portrait(on,person,badge,Carrier.Relay.hands(s,person))
			status=Carrier.label(on,person)+"   ·   "+Carrier.status(s,person)
		else:
			Pen.mover(on,Pen.FLAGS,s.culture,2,badge,1.4)
			Pen.icon(on,load.good,badge+Vector2(-12,-11),24)
			status="At a flag" if load.aboard else "Waiting for collection"
		subtitle="%d%% of route covered"%floori(100.0*ratio)
		source(on,left,{"kind":Atlas.origin(s,load.from),"cell":load.from,"good":load.good})
		destination(on,right,load.to)
	else:
		source(on,left,step)
		destination(on,right,step.to)
		on.draw_dashed_line(Vector2(start,cy),Vector2(stop,cy),on.LINE,2,7)
		on.plate(Rect2(center-Vector2(33,28),Vector2(66,56)),on.INK)
		Pen.icon(on,step.good,center,47)
		var here: int=on.sim.input_count(step.to,step.good)
		var need: int=on.sim.needs(on.sim.s.sites[step.to])[step.good]
		subtitle=Book.quantity(step.good,maxi(0,need-here-on.sim.incoming(step.to,step.good)))+" still to find"
	on.centered(status,Rect2(start,cy-83,stop-start,32),17,on.MINT if step.has("parcel") else on.FAINT)
	on.centered(subtitle,Rect2(start,cy+41,stop-start,34),16,on.GOLD)
	on.centered("›",Rect2(stop+7,cy-12,44,40),25,on.GOLD)

static func source(on, rect: Rect2, step: Dictionary) -> void:
	var label: String=Atlas.title(step.kind)
	var village:=Atlas.ally(step.kind)
	var cmd:="inspect/%d"%step.cell
	var plan: bool=step.cell<0
	if plan:
		cmd="block" if on.game.watching else "choose/"+step.kind
	elif village:cmd="landmark/%d"%step.cell
	var hot:=false
	if cmd!="block":
		hot=on.register(rect,cmd,("Plan " if plan else "Visit ")+label)
	on.plate(rect,on.JADE if hot else on.OCEAN)
	var p:=rect.position
	if step.good:
		Pen.icon(on,step.good,p+Vector2(24,22),26)
		var good: String=Book.GOODS[step.good]
		on.write(good,p.x+44,p.y+28,15,on.GOLD,on.heavy)
	else:
		on.centered("Delivery to",Rect2(p+Vector2(0,7),Vector2(166,30)),16,on.MINT)
	Pen.miniature(on,"outpost" if village else step.kind,int(step.kind.trim_prefix("ally/"))-Atlas.CULTURE if village else on.sim.s.culture,Rect2(p+Vector2(9,43),Vector2(148,95)),1.19)
	on.centered(label,Rect2(p+Vector2(0,137),Vector2(rect.size.x,28)),15,on.ORANGE if plan else on.IVORY)
