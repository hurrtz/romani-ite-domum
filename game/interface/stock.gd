extends "page.gd"

# Everything in the stores of the country (RttR iwInventory).
const House:=preload("house.gd")
const Houses:=House.Houses
static var tab:="goods"

func title() -> String:
	return "Inventory"

func keys() -> Array:
	return House.trades() if tab=="people" else House.all_goods()

func size(_on) -> Vector2:
	return Vector2(House.STOCK*House.PLACE.x,34+ceili(keys().size()/float(House.STOCK))*House.PLACE.y)

func draw(on) -> void:
	on.button(area(0,0,86,26),"Goods",".tab/goods",tab=="goods")
	on.button(area(92,0,86,26),"People",".tab/people",tab=="people")
	var count:={}
	if tab=="people":
		for hub in G.hubs(sim.s):
			var here:Dictionary=Houses.tally(sim.s,hub)
			for who in here:count[who]=count.get(who,0)+here[who]
	else:count=sim.total_stock()
	var list:=keys()
	for i in list.size():
		var spot:=area(i%House.STOCK*House.PLACE.x,34+floori(i/float(House.STOCK))*House.PLACE.y,House.PLACE.x-2,House.PLACE.y-2)
		on.register(spot,"block",Houses.title(list[i]))
		House.place_at(on,spot,list[i],count.get(list[i],0),false)

func act(words:Array) -> void:
	if words[0]==".tab":tab=words[1]
