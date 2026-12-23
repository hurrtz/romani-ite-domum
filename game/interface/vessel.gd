extends "page.gd"

# A ship: what it carries and where it is bound. With an expedition on
# board it takes its orders here (RttR iwShip).
const Ships:=preload("../core/ships.gd")
const Ports:=preload("../core/harbours.gd")
const Atlas:=preload("../core/landmarks.gd")
const SLOTS:=[Vector2(0,-44),Vector2(76,-24),Vector2(76,24),Vector2(0,44),Vector2(-76,24),Vector2(-76,-24)]

func ship() -> Dictionary:
	return Ships.find(sim.s,cell)

func gone() -> bool:
	return ship().is_empty()

func title() -> String:
	return Ships.title(sim.s,ship())

func waits() -> bool:
	return ship().phase=="ready" and may_order()

func load_of() -> Array:
	var cargo:Dictionary=ship().cargo
	var items:=[]
	for good in cargo.goods:items.append([good,cargo.goods[good],Book.name_of(good)])
	if cargo.people:items.append(["kit/hammer",cargo.people.size(),"Builders" if ship().task=="colony" else "People"])
	if cargo.guards:items.append(["buckler",cargo.guards.size(),"Soldiers"])
	return items

func size(_on) -> Vector2:
	return Vector2(288,30+maxi(1,ceili(load_of().size()/6.))*47+(188 if waits() else 0)+(48 if game.watching==false else 48))

func place(n:int) -> String:
	return "a harbour point" if not sim.s.sites.has(n) else Atlas.title(Atlas.origin(sim.s,n))

func draw(on) -> void:
	var words:=Ships.status(sim.s,ship())
	if ship().goal>=0:words+=" to "+place(ship().goal)
	on.centered(words,area(0,0,288,22),16,on.INK,on.normal)
	var items:=load_of()
	if not items:on.centered("Nothing on board",area(0,30,288,42),15,on.DIM,on.normal)
	for i in items.size():
		var spot:=area(i%6*48.,30+floori(i/6.)*47.,46,45)
		on.field(spot)
		on.good(items[i][0],Vector2(spot.get_center().x,spot.position.y+17),on.grain<1.5)
		on.write(str(items[i][1]),spot.position.x,spot.end.y-4,14,on.INK,on.heavy,on.C,46)
		on.register(spot,"block",items[i][2])
	var y:=30+maxi(1,ceili(items.size()/6.))*47.+4
	if waits():
		course(on,at(144,y+68))
		var here:=Ships.standing(sim,ship())
		var free:bool=here!=ship().home and Ports.plot(sim,here)>=0
		on.button(area(0,y+146,140,32),"Settle here","colony/%d"%cell,true,"Build a harbour with what is on board",free)
		on.button(area(148,y+146,140,32),"Unload" if here==ship().home else "Sail home","homeward/%d"%cell)
		y+=184
	on.token(at(124,y+2),"hand","seek/%d"%cell,"Go there")

# The arrows point the way the ship leaves on the screen.
func course(on,middle:Vector2) -> void:
	var ways:=Ships.ways(sim,ship(),Lens.turn)
	for i in SLOTS.size():
		var spot:=Rect2((middle+SLOTS[i]-Vector2(34,20)).round(),Vector2(68,40))
		var open:bool=ways.has(i)
		var hot:bool=on.register(spot,"course/%d/%d"%[cell,ways[i]] if open else "block","Sail %s"%Ships.WAYS[i] if open else "")
		on.raised(spot,false,hot)
		var dir:=Vector2.UP.rotated(i*PI/3.)
		var p:=spot.get_center()
		var side:=dir.orthogonal()
		var tint:Color=on.INK if open else Color(on.LOW,.6)
		on.draw_line(p-dir*11,p+dir*3,tint,4.)
		on.draw_colored_polygon(PackedVector2Array([p+dir*13,p+side*8+dir,p-side*8+dir]),tint)
