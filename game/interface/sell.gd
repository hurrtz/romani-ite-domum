extends "page.gd"

# What the exchange sells, and how much of it stays in store.
const House:=preload("house.gd")
var good:=""
var keep:=16

func begin(words:Array) -> void:
	super(words)
	if gone():return
	good=sim.s.sites[cell].sale.good
	keep=sim.s.sites[cell].sale.keep

func gone() -> bool:
	return sim.s.sites.get(cell,{}).get("kind")!="stall"

func title() -> String:
	return "Exchange"

func size(_on) -> Vector2:
	return Vector2(House.STOCK*House.PLACE.x,ceili(House.all_goods().size()/float(House.STOCK))*House.PLACE.y+82)

func draw(on) -> void:
	var list:=House.all_goods()
	for i in list.size():
		var spot:=area(i%House.STOCK*House.PLACE.x,floori(i/float(House.STOCK))*House.PLACE.y,House.PLACE.x-2,House.PLACE.y-2)
		var hot:bool=on.register(spot,".good/"+list[i],"%s for %s"%[Book.quantity(list[i],sim.Surplus.LOT),Book.label(sim.Surplus.brings(sim.s,list[i]))])
		House.place_at(on,spot,list[i],sim.reserve(list[i]),hot)
		if good==list[i]:on.draw_rect(spot.grow(-1),on.RED,false,2.)
	var y:=box.size.y-76
	on.write("Always keep",at(2,0).x,at(0,y+20).y,16,on.INK,on.heavy)
	for i in sim.Surplus.RESERVES.size():
		var n:int=sim.Surplus.RESERVES[i]
		on.button(area(110+i*50,y,46,30),str(n),".keep/%d"%n,keep==n)
	on.button(area(0,y+44,196,30),"Sell" if good!=sim.s.sites[cell].sale.good or not good else "Keep selling",".sell",true,"",good!="")
	on.button(area(204,y+44,196,30),"Stop selling",".stop",false,"",sim.s.sites[cell].sale.good!="")

func act(words:Array) -> void:
	match words[0]:
		".good":good=words[1]
		".keep":keep=int(words[1])
		".sell":
			game.act("sell/%d/%s/%d"%[cell,good,keep])
			close()
		".stop":
			game.act("unsell/%d"%cell)
			close()
