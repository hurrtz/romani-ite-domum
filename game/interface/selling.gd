extends RefCounted

const Trade=preload("trading.gd")
const Book=Trade.Book
const Sale=Trade.Surplus
const G=Trade.G
const Pen=Trade.Pen

var good:=""
var keep:=16

static func destination(town, item: String) -> int:
	var first:=-1
	var free:=-1
	for cell in town.s.sites:
		var b: Dictionary=town.s.sites[cell]
		if b.kind!="stall" or b.closing:continue
		if first<0:first=cell
		if not b.ready:continue
		if b.sale.good==item:return cell
		if not b.sale.good and free<0:free=cell
	return free if free>=0 else first

static func outlet(town, item: String) -> Array:
	var cell:=destination(town,item)
	if cell<0:return ["Build an exchange","choose/stall"]
	var b: Dictionary=town.s.sites[cell]
	if not b.ready or b.sale.good:
		return ["Visit exchange","inspect/"+str(cell)]
	return ["Sell surplus "+Book.GOODS[item].to_lower(),"selling/"+item]

func handle(game, action: String, arg: String) -> void:
	var sim=game.sim
	if action=="selling" and arg in Book.GOODS:
		var stall:=destination(sim,arg)
		if stall<0:return
		game.act("inspect/"+str(stall))
	var b:Dictionary=sim.s.sites.get(game.selected,{})
	if b.get("kind")!="stall" or b.closing or not b.ready:return
	if action=="selling":
		good=arg if arg in Book.GOODS and not b.sale.good else b.sale.good
		keep=b.sale.keep
		game.modal="selling"
	elif game.modal=="selling":
		match action:
			"sellgood":
				if arg in Book.GOODS: good=arg
			"sellkeep":
				if int(arg) in Sale.RESERVES:keep=int(arg)
			"sellstart","sellstop":
				if action=="sellstart" and not good:return
				var stop:=action=="sellstop"
				var reason:=Sale.list_goods(sim,game.selected,"" if stop else good,b.sale.keep if stop else keep)
				game.modal=""
				if reason:game.tell(reason)

static func details(on, b: Dictionary, p: Vector2) -> void:
	var item: String=b.sale.good
	if not item:
		on.lines("Choose one good to sell in pairs. Set how many to keep in store. Orders for the village always come first.",p.x+3,p.y+30,310,16,on.FAINT,24)
		return
	var free: int=on.sim.reserve(item,on.game.selected)
	var y:=p.y+(87 if b.sale.pair else 31)
	on.write("Sell "+Trade.deal(item),p.x+3,y,17,on.GOLD,on.heavy)
	on.write("Keep %d   ·   %d free in store"%[b.sale.keep,free],p.x+3,y+26,16,on.IVORY)
	if not b.sale.pair:
		on.button(Rect2(p+Vector2(0,89),Vector2(326,41)),"Island supply","stock/"+item,false,"See all "+Book.GOODS[item].to_lower()+" and pending orders",item,15)
	else:
		on.write("A sale takes %d s after both arrive."%Sale.SECONDS,p.x+3,y+53,15,on.FAINT)

func draw(on) -> void:
	var sim=on.sim
	var current:Dictionary=sim.s.sites[on.game.selected].sale
	var box:=Rect2(on.size/2-Vector2(631,393),Vector2(1262,786))
	var x:=box.position.x
	var y:=box.position.y
	on.window(box,"Exchange   ·   Sell surplus goods")
	on.write("Choose one good. Counts show free stock in the Halls and storehouses after village orders.",x+28,y+98,17,on.IVORY)
	on.write("Selling   ·   "+Book.GOODS.get(current.good,"Nothing"),x+891,y+98,16,on.GOLD,on.heavy,on.R,333)
	Trade.shelves(on,x,y+121,good)
	on.draw_line(Vector2(x+26,y+590),Vector2(box.end.x-26,y+590),on.LINE)
	on.write("Keep in store",x+28,y+636,18,on.IVORY,on.heavy)
	for i in Sale.RESERVES.size():
		var count:int=Sale.RESERVES[i]
		var tip:="Start a sale with at least %d free in store"%(count+Sale.LOT)
		on.button(Rect2(x+200+i*68,y+608,60,42),str(count),"sellkeep/"+str(count),keep==count,tip)
	var changing:bool=current.good!="" and (current.good!=good or current.keep!=keep)
	if good:
		var free:int=sim.reserve(good,on.game.selected)
		var enough:=free>=keep+Sale.LOT
		var text:="Ready for collection" if enough else "Waiting for %d free"%(keep+Sale.LOT)
		if not changing and current.pair:
			text="Sale in progress"
		Pen.icon(on,good,Vector2(x+622,y+632),36)
		on.write("Sell "+Trade.deal(good),x+656,y+636,18,on.GOLD,on.heavy)
		on.write(text,x+955,y+636,16,on.MINT if enough else on.FAINT,on.heavy,on.R,269)
	var message:="The shop sells two at a time as long as it can leave your reserve in store. Other buildings can still use those supplies."
	if current.pair and changing:
		message="Changing the terms cancels this sale. The carriers will take both parcels back to a store."
	on.lines(message,x+28,y+698,615,16,on.GOLD if current.pair and changing else on.FAINT,22)
	if current.good:
		on.button(Rect2(x+677,y+682,183,50),"Stop selling","sellstop",false,"Return unsold goods and end the listing")
	on.button(Rect2(x+872,y+682,132,50),"Cancel","close")
	if good:
		on.button(Rect2(x+1016,y+682,221,50),"Apply changes" if changing else "Keep terms" if current.good else "Start selling","sellstart",true,"Confirm repeated sales above the reserve","barter",17)
