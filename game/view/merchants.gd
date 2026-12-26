extends RefCounted

const Lens=preload("lens.gd")

const Craft=preload("craft.gd")
const Pen=Craft.Pen
const Pack=preload("pack.gd")
const MULE:=Vector2(51,-2)
const MULE_BOUNDS:=Rect2(MULE-Vector2(22,31),Vector2(44,39))
const SLOTS:=[Vector2(-28,-32),Vector2(-10,-32),Vector2(8,-32),Vector2(-19,-16),Vector2(-1,-16)]

# Each unit in the order owns a place, even before delivery. A later
# arrival can never push the stock already on the shelf to one side.
static func lots(town,b:Dictionary) -> Array:
	var cargo:Dictionary=town.contract().cargo
	var items:=[]
	var cursor:=0
	for good in cargo:
		if good=="mule":continue
		for i in mini(cargo[good],b.stock.get(good,0)):
			items.append([good,SLOTS[cursor+i]])
		cursor+=cargo[good]
	return items

static func tethered(town,b:Dictionary) -> bool:
	return b.stock.get("mule",0)>0 and town.contract().cargo.has("mule")

static func hitch(on,base:Vector2,b:Dictionary) -> void:
	if not tethered(on.model,b):return
	var n:=Pen.style(on.model.s,b)
	var flip:=Craft.axis("market",n,Lens.side(b.facing)).x<0
	if flip:Pen.reflect(on,base)
	var corner:=base+Craft.pivot("market",n)
	var feet:=corner+MULE
	var gait:=Pack.rest(on.model.s.tick+on.fraction)
	var ring:=Pack.anchor(feet,{"scale":.68},Pack.KNOT.RING[24+gait],on)
	Pen.mover(on,Pen.MULES,1,gait,feet,.68)
	Pack.cord(on,corner+Vector2(38,-13),ring)
	if flip:Pen.Frames.transform(on,Vector2.ZERO)

# The seller lays out the actual return goods as the order clears.
static func counted(town,ratio:float) -> int:
	return floori(town.contract().bring.values().front()*smoothstep(.706,.922,ratio))

static func payment(on,corner:Vector2,number:int) -> void:
	var good:String=on.model.contract().bring.keys().front()
	for i in number:
		Pen.parcel(on,good,corner+Vector2(-5+i%3*16,-10-floori(i/3.)*14))

static func shelves(on,base:Vector2,b:Dictionary,ratio:float) -> void:
	# The stock is bundled behind the closed blind. Once the seller
	# reopens it the counter stays clear until the next delivery.
	var n:=Pen.style(on.model.s,b)
	var flip:=Craft.axis("market",n,Lens.side(b.facing)).x<0
	var corner:=base+Craft.pivot("market",n)
	var edge:float=corner.y+Craft.YARDS.market.BLIND[Craft.source("market",0,ratio)]
	if flip:Pen.reflect(on,base)
	if ratio<.77:
		for pair in lots(on.model,b):
			Pen.parcel(on,pair[0],corner+pair[1],edge)
	if ratio>.706:payment(on,corner,counted(on.model,ratio))
	if flip:Pen.Frames.transform(on,Vector2.ZERO)
