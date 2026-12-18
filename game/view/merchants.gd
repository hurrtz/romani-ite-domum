extends RefCounted

const Craft=preload("craft.gd")
const Pen=Craft.Pen
const Pack=preload("pack.gd")
const MULE:=Vector2(51,-2)
const MULE_BOUNDS:=Rect2(MULE-Vector2(22,31),Vector2(44,39))
const SLOTS:=[Vector2(-20,-30),Vector2(-10,-30),Vector2(1,-30),Vector2(-16,-16),Vector2(-5,-16)]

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
	var n:int=on.model.s.culture
	var flip:=Craft.axis("market",n,b.facing).x<0
	if flip:Pen.reflect(on,base)
	var corner:=base+Craft.pivot("market",n)
	var feet:=corner+MULE
	var gait:=8+floori(on.elapsed*4.)%8
	var ring:=Pack.anchor(feet,{"scale":.68},Pack.KNOT.RING[24+gait],on)
	Pen.mover(on,Pen.MULES,1,gait,feet,.68)
	Pack.cord(on,corner+Vector2(38,-13),ring)
	if flip:Pen.Frames.transform(on,Vector2.ZERO)

# Count the agreed price, including any relic bonus. Nest the shells
# on the desk in small stacks. Only the exposed fan faces the player.
static func counted(town,ratio:float) -> int:
	return floori(town.contract().pay*smoothstep(.706,.922,ratio))

static func payment(on,corner:Vector2,number:int) -> void:
	for pile in 4:
		var depth:=clampi(number-7*pile,0,7)
		if depth==0:break
		var point:=corner+Vector2(1+pile*6,-10)
		for j in depth:
			Pen.icon(on,"shell",point,7 if j==depth-1 else 6)
			point.y-=1.

static func shelves(on,base:Vector2,b:Dictionary,ratio:float) -> void:
	# The stock is bundled behind the closed blind. Once the seller
	# reopens it the counter stays clear until the next delivery.
	var n:int=on.model.s.culture
	var flip:=Craft.axis("market",n,b.facing).x<0
	var corner:=base+Craft.pivot("market",n)
	var edge:float=corner.y+Craft.YARDS.market.BLIND[Craft.source("market",0,ratio)]
	if flip:Pen.reflect(on,base)
	if ratio<.77:
		for pair in lots(on.model,b):
			Pen.icon(on,pair[0],corner+pair[1],11,edge)
	if ratio>.706:payment(on,corner,counted(on.model,ratio))
	if flip:Pen.Frames.transform(on,Vector2.ZERO)
