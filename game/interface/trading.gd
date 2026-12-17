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
