extends RefCounted

const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")
const G = preload("../core/grid.gd")
const CARD := Vector2(166,96)
const GAP := Vector2(209,107)

# A recipe is shown once per branch. For example, the kiln and sawmill
# each take logs. Both cards refer to the same island stock report.
var focus := ""
var nodes := []
var sources := {}
var rows := 0
var depth := 0
var related := []
var consumers := []
var folded := false
var parents: Array[String] = []
var previous: String:
	get: return parents.back() if parents else ""
var downstream := []
var uses := ""
var reports := {}
var gap := GAP
var pitch := 91.0

func trace(town, good: String) -> void:
	if folded and good!=focus and nodes.any(func(node):return node.good==good):
		parents.append(sources[focus])
		display(town,good,sources[good])

func open(town, good: String, preferred := "", within_map := false) -> void:
	# Return one workshop at a time. Switching producers for this same
	# ingredient also keeps the path, while a fresh map starts at its root.
	if within_map and previous and preferred==previous and Book.RECIPES[previous].out==good:
		parents.pop_back()
	elif not within_map or good!=focus:
		parents.clear()
	display(town,good,preferred)

func display(town, good: String, preferred: String) -> void:
	focus = good
	nodes.clear()
	sources.clear()
	related.clear()
	consumers.clear()
	folded = false
	downstream.clear()
	reports.clear()
	rows = 0
	depth = 0
	for kind in Book.RECIPES:
		var recipe: Dictionary = Book.RECIPES[kind]
		if recipe.needs.has(focus):
			consumers.append(kind)
			if not sources.has(recipe.out):
				sources[recipe.out] = kind
				related.append(recipe.out)
	reports[good] = town.stock_report(good,preferred)
	place(town,good,0)
	# If the complete tree is wider or taller than the viewport, give
	# each input its own full map. Preserve the chosen supplier on return.
	if depth>6 or rows>6:
		folded = true
		nodes.clear()
		depth = 0
		rows = 0
		place(town,good,0)
	uses = destinations(good)
	if depth == 0:
		for product in related:
			var kind: String = sources[product]
			downstream.append([kind,Book.RECIPES[kind].needs[good],product])
		if downstream.is_empty():
			for kind in Book.COST:
				if Book.COST[kind].has(focus):
					downstream.append([kind,Book.COST[kind][focus],""])
				if downstream.size()==4:
					break

func place(town, good: String, level: int) -> Dictionary:
	assert(level < Book.GOODS.size(),"Circular production chain")
	if not reports.has(good):
		reports[good] = town.stock_report(good)
	var kind: String = reports[good].producer
	sources[good] = kind
	var recipe: Dictionary = Book.RECIPES[kind]
	var entry := {"good":good,"kind":kind,"level":level,"children":[],"row":float(rows)}
	depth = maxi(depth,level)
	if recipe.needs.is_empty() or (folded and level==1):
		rows += 1
	else:
		for part in recipe.needs:
			entry.children.append(place(town,part,level+1))
		entry.row = (entry.children.front().row+entry.children.back().row)*.5
	nodes.append(entry)
	return entry

func destinations(good: String) -> String:
	var list := PackedStringArray()
	for kind in consumers:
		list.append(Book.NAMES[kind])
	for cost in Book.COST.values():
		if cost.has(good):
			list.append("construction")
			break
	if good in Book.SUPPER: list.append("households")
	if good in Book.RECRUIT or good in Book.WEAPONS: list.append("recruitment")
	if good in Book.FEAST: list.append("feasts")
	if good in Book.BANQUET: list.append("banquets at the inn")
	if preload("../core/fair.gd").EVENTS.any(func(e): return e.cost.has(good)): list.append("fair pavilion")
	if good=="woodkit":list.append("Hall tool orders")
	if good == "mule": list.append("busy roads")
	if good == "harness": list.append("mule teams (+15% speed)")
	if good == "coin": list.append("paid practice")
	if good == "ration": list.append("expeditions")
	if good in ["ration","meal","cider"]: list.append("friendly games")
	if preload("../core/exchange.gd").uses(good): list.append("caravans")
	if Book.COMMISSIONS.any(func(o): return o.cargo.has(good)): list.append("trading house")
	if Book.CONTRACTS.any(func(o): return o.cargo.has(good)): list.append("market")
	if Book.ORDERS.any(func(o): return o.cargo.has(good)): list.append("ship orders")
	if Book.STAGES.any(func(o): return o.needs.has(good)): list.append("shipyard")
	if preload("../core/landmarks.gd").GIFTS.any(func(o): return o.has(good)): list.append("gifts")
	return ("Used by   ·   "+", ".join(list)) if list else "Finished goods   ·   Carriers take surplus to the Hall"

func card(node: Dictionary, center: Vector2) -> Rect2:
	var offset := Vector2(depth*.5-node.level,node.row-(rows-1)*.5)
	if folded:
		center.x += 91
	if not downstream.is_empty():
		center.x -= 213
	return Rect2((center + gap*offset - CARD*.5).round(),CARD)

func draw(on) -> void:
	# Fit up to eight consumers or seven generations on the original
	# 1440 × 900 canvas. The text and the mouse targets keep their size.
	gap.x = minf(GAP.x,floorf((on.size.x-CARD.x-86)/maxi(1,depth)))
	pitch = minf(91,floorf((on.size.y-262)/maxi(1,downstream.size())))
	var margin := 258 if reports[focus].producers.size()>1 else 68
	var width := maxf(892,on.length_of(uses,15,on.heavy)+margin)
	var step:=minf(136.,floorf((on.size.x-394.)/maxi(1,related.size())))
	if downstream.is_empty():
		width = maxf(width,366+related.size()*step)
	var size := Vector2(maxf(width,depth*gap.x+CARD.x+58),maxf(458,maxf(rows*gap.y,downstream.size()*pitch)+238))
	var box := Rect2((on.size-size)*.5,size)
	var x := box.position.x
	var y := box.position.y
	var center := box.get_center()+Vector2(0,27)
	on.window(box,"Production map   ·   "+Book.GOODS[focus])
	on.button(Rect2(box.end.x-297,y+15,223,36),"Supply and demand","stock/"+focus,false,"Inspect this good","chart",15)
	var intro := "Read left to right. Each arrow shows what the next workshop uses for one batch."
	if folded:
		intro = "Trace each input. Arrows show how much one batch needs."
	if not downstream.is_empty():
		intro = "Select a workshop to see all the ingredients it uses in one batch." if related else "Each arrow shows the construction cost in stone for one of these buildings."
	on.write(intro,x+28,y+95,16,on.IVORY)
	on.write(uses,x+28,y+125,15,on.GOLD,on.heavy)
	var ways: Array = reports[focus].producers
	if ways.size()>1:
		var other: String = ways[(ways.find(sources[focus])+1)%ways.size()]
		on.button(Rect2(box.end.x-218,y+78,196,42),"See "+Book.NAMES[other],"chain/"+focus+"/"+other,false,"Show another source for this good","",15)
	var canvas := Rect2(x+20,y+144,size.x-40,size.y-234)
	on.plate(canvas,on.INK)
	for node in nodes:
		var a := card(node,center)
		for child in node.children:
			var b := card(child,center)
			var n: int = Book.RECIPES[node.kind].needs[child.good]
			link(on,Vector2(b.end.x,b.get_center().y),Vector2(a.position.x,a.get_center().y),n)
	if not downstream.is_empty():
		distribute(on,card(nodes.back(),center),center)
	for node in nodes:
		illustrate(on,card(node,center),node)
	var top := box.end.y-69
	var links := not related.is_empty() and downstream.is_empty()
	on.write("Feeds" if links else "Select a good for stock. Use + to plan a missing workshop." if not on.game.watching else "Select a good to see what the other town has in stock.",x+28,top+27,15,on.FAINT,on.heavy)
	for i in (related.size() if links else 0):
		var product: String = related[i]
		var item := Rect2(x+144+i*step,top,step-6,43)
		var label:String=Book.GOODS[product] if on.length_of(Book.GOODS[product],14,on.heavy)<step-48 else ""
		on.button(item,label,"chain/"+product,false,"Show the chain for "+Book.GOODS[product],product,14)
	var corner := Rect2(box.end.x-205,top,178,43)
	if previous:
		on.button(corner,"‹  "+Book.NAMES[previous],"chain/"+Book.RECIPES[previous].out+"/"+previous,true,"Return to the previous recipe","",15)
	else:
		on.button(corner,"Island ledger","ledger",false,"All resources","book",15)

func distribute(on, source: Rect2, center: Vector2) -> void:
	var a := Vector2(source.end.x,source.get_center().y)
	var slots := []
	for i in downstream.size():
		var entry: Array = downstream[i]
		var y: float = center.y+pitch*(i-(downstream.size()-1)*.5)
		var b := Vector2(center.x+11,y)
		var height := minf(80,pitch-5)
		slots.append(Rect2(b-Vector2(0,height*.5),Vector2(334,height)))
		link(on,a,b,entry[1],true)
	for i in downstream.size():
		var panel: Rect2 = slots[i]
		var p := Vector2(panel.position.x,panel.get_center().y-40)
		var kind: String = downstream[i][0]
		var product: String = downstream[i][2]
		var label: String = "See all ingredients"
		var command := "chain/"+product
		var detail := ""
		if product:
			var recipe: Dictionary = Book.RECIPES[kind]
			detail = "Makes "+Book.quantity(product,recipe.units)
		else:
			var cell: int = on.sim.of_kind(kind)
			label = "Inspect this site" if cell>=0 else "Plan this building"
			command = "inspect/"+str(cell) if cell>=0 else ("block" if on.game.watching else "choose/"+kind)
			detail = "On the island" if cell>=0 else ("Unbuilt" if on.game.watching else "Choose a site")
		var hot: bool = on.register(panel,command,label if command!="block" else "")
		on.plate(panel,on.BRASS if hot else on.LINE)
		on.plate(panel.grow(-1),on.JADE if hot else on.OCEAN)
		Pen.miniature(on,kind,on.sim.s.culture,Rect2(p+Vector2(4,4),Vector2(86,72)))
		on.write(Book.NAMES[kind],p.x+95,p.y+32,17,on.IVORY,on.heavy)
		on.write(detail,p.x+95,p.y+56,15,on.MINT)
		if product:
			Pen.icon(on,product,p+Vector2(269,40),30)
		if command!="block":
			on.write("›",p.x+305,p.y+47,22,on.GOLD,on.heavy)

func link(on, a: Vector2, b: Vector2, count: int, fan := false) -> void:
	var bend := a.lerp(b,.55).x
	var points := PackedVector2Array([a,Vector2(bend,a.y),Vector2(bend,b.y),b])
	on.draw_polyline(points,on.MINT,1.8,true)
	on.draw_colored_polygon(PackedVector2Array([b-Vector2(7,4),b,b-Vector2(7,-4)]),on.MINT)
	var spot := b-Vector2(25,0) if fan else a+Vector2(16,0)
	on.draw_circle(spot,11,on.LINE)
	on.draw_circle(spot,10,on.DEEP)
	on.centered(str(count),Rect2(spot-Vector2(10,11),Vector2(20,22)),14,on.IVORY)

static func text_size(on, words: String) -> int:
	for pt in [15,14,13]:
		if on.length_of(words,pt,on.heavy)<=CARD.x-66:
			return pt
	return 12

func illustrate(on, area: Rect2, node: Dictionary) -> void:
	var p := area.position
	var kind: String = node.kind
	var good: String = node.good
	var state: Dictionary = reports[good]
	var picked := focus==good
	if folded and not picked and not Book.RECIPES[kind].needs.is_empty():
		on.button(Rect2(p+Vector2(-184,26),Vector2(166,44)),"Trace inputs  ›","trace/"+good,false,"Open this ingredient’s full production map",good,15)
	var hot: bool = on.register(area,"stock/"+good,"View "+Book.GOODS[good].to_lower()+" supplies")
	on.plate(area,on.GOLD if picked else on.LINE)
	on.plate(area.grow(-1),on.JADE if hot or picked else on.OCEAN)
	var units: int = Book.products(kind)[good]
	Pen.miniature(on,kind,on.sim.s.culture,Rect2(p+Vector2(4,4),Vector2(54,50)))
	Pen.icon(on,good,p+Vector2(45,45),21)
	var output := "1–2 Meat" if good=="meat" else Book.quantity(good,units).capitalize()
	on.write(output,p.x+63,p.y+26,text_size(on,output),on.IVORY,on.heavy)
	on.write("%d free" % state.free,p.x+63,p.y+48,14,on.MINT if state.free else on.ORANGE)
	var name: String = Book.NAMES[kind]
	var slot := Rect2(p+Vector2(5,59),CARD-Vector2(10,64))
	if not state.workshops.is_empty():
		var target: int = state.workshops.front()
		on.button(slot,name+"  ›","inspect/"+str(target),false,on.sim.status(target),"",14)
	elif on.game.watching:
		on.centered("No "+name.to_lower(),slot,14,on.FAINT)
	else:
		on.button(slot,"+  "+name,"choose/"+kind,false,"Choose a site for this workshop","",14)
