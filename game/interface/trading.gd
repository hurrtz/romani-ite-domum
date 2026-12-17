extends RefCounted

const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")

static func stores(on) -> void:
	var b: Dictionary = on.sim.s.sites[on.game.selected]
	var box := Rect2(on.size/2-Vector2(631,343),Vector2(1262,686))
	var x := box.position.x
	var y := box.position.y
	on.window(box,"Storehouse   ·   Local supplies")
	on.write("Choose one good to keep here. Numbers show total stock on the island.",x+28,y+101,17,on.IVORY)
	var current: String = Book.GOODS.get(b.stocking,"None")
	on.write("Keeping   ·   "+current,x+980,y+101,16,on.GOLD,on.heavy)
	var line := 0
	for group in Book.SHELVES:
		var goods: Array = Book.SHELVES[group]
		var top := y+126+92*line
		on.write(group,x+29,top+45,17,on.GOLD,on.heavy)
		for index in goods.size():
			var good: String = goods[index]
			var card := Rect2(x+129+123*index,top,117,82)
			var selected: bool = good==b.stocking
			var hot: bool = on.register(card,"provision/"+good,"Keep eight units of "+Book.GOODS[good].to_lower()+" at this storehouse")
			on.plate(card,on.GOLD if selected or hot else on.LINE)
			on.plate(card.grow(-1),on.JADE if selected or hot else on.OCEAN)
			Pen.icon(on,good,card.position+Vector2(36,27),36)
			var n: int = on.totals[good]
			on.centered(str(n),Rect2(card.position+Vector2(52,11),Vector2(47,32)),18,on.MINT if n else on.FAINT)
			on.centered(Book.GOODS[good],Rect2(card.position+Vector2(0,49),Vector2(117,24)),15,on.IVORY)
		line += 1
	on.draw_line(Vector2(x+22,y+594),Vector2(box.end.x-22,y+594),on.LINE)
	on.lines("Workshop orders come first unless you set high priority. Changing goods sends unused supplies back to the Hall.",x+28,y+629,777,16,on.FAINT,21)
	on.button(Rect2(x+878,y+617,214,44),"Return all to Hall","provision/",false,"Stop stocking and send unreserved loads back","chest",15)
	on.button(Rect2(x+1103,y+617,134,44),"Cancel","close")

static func orders(on) -> void:
	var sim = on.sim
	var b: Dictionary = sim.s.sites[on.game.selected]
	var box := Rect2(on.size/2-Vector2(580,363),Vector2(1160,726))
	var x := box.position.x
	var y := box.position.y
	on.window(box,"Trading house   ·   Merchant orders")
	Pen.icon(on,"shell",Vector2(box.end.x-259,y+34),28)
	on.write("%d shells" % sim.s.shells,box.end.x-235,y+41,18,on.GOLD,on.heavy)
	on.write("Choose an order. Once the goods arrive, packing takes 14 seconds. Select a good to trace its supply.",x+28,y+98,16,on.IVORY)
	for index in Book.COMMISSIONS.size():
		var order: Dictionary = sim.paying(Book.COMMISSIONS[index])
		var card := Rect2(x+25+373*(index%3),y+122+258*floori(index/3.0),364,249)
		var selected: bool = index==b.order
		var point := card.position
		on.plate(card,on.GOLD if selected else on.LINE)
		on.plate(card.grow(-2),on.OCEAN)
		on.write(order.name,point.x+16,point.y+33,20,on.IVORY,on.display)
		Pen.icon(on,"shell",point+Vector2(292,26),24)
		on.write("+%d" % order.pay,point.x+310,point.y+32,17,on.GOLD,on.heavy)
		var row := 0
		for good in order.cargo:
			var n: int = order.cargo[good]
			var total: int = on.totals[good]
			var area := Rect2(point+Vector2(14,48+36*row),Vector2(336,33))
			var hot: bool = on.register(area,"stock/"+good,"View supply. Island total includes reserved goods.")
			on.plate(area,on.JADE if hot else on.DEEP)
			Pen.icon(on,good,area.position+Vector2(19,16),25)
			on.write(Book.quantity(good,n),area.position.x+43,area.position.y+22,15,on.IVORY,on.heavy)
			on.write("%d on island  ›" % total,area.position.x+207,area.position.y+22,14,on.MINT if total>=n else on.ORANGE,on.heavy,on.R,117)
			row += 1
		var done: int = sim.s.get("commissions",{}).get(index,0)
		var activity := "In progress" if selected else ("Fulfilled %d times" % done if done else "New order")
		if done==1 and not selected:
			activity = "Fulfilled once"
		on.write(activity,point.x+17,point.y+181,15,on.GOLD if selected else on.FAINT,on.heavy)
		for repeat in 2:
			var chosen: bool = selected and b.repeat==bool(repeat)
			var button := Rect2(point+Vector2(14+172*repeat,194),Vector2(164,40))
			on.button(button,"Repeat" if repeat else "Send once","fulfil/%d/%d" % [index,repeat],chosen,"Keep filling this order" if repeat else "Stop after filling one order","",16)
	on.draw_line(Vector2(x+24,y+647),Vector2(box.end.x-24,y+647),on.LINE)
	on.write("Changing orders returns spare goods to the Hall and restarts packing.",x+27,y+693,15,on.FAINT)
	if b.order>=0:
		on.button(Rect2(x+779,y+664,177,43),"Cancel order","fulfil/-1/0")
	on.button(Rect2(x+966,y+664,168,43),"Back","close")
