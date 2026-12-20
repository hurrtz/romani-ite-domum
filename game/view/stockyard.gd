extends RefCounted

const Pen = preload("brush.gd")
const Assembly = preload("../core/assembly.gd")
const Supply = preload("../art/materials_atlas.gd")
const Layout = preload("../art/scaffold_layout.gd")

static func space(good: String, n: int, count: int) -> Vector2:
	match good:
		"stone":
			var columns := mini(count,3)
			var h := floori(float(n)/columns)
			return Vector2((n%columns-(columns-1)*.5)*9+(h%2),-(n%columns)*2.5-h*4)
		"board":
			return Vector2(n%2,-n*2.9)
		"log":
			return Vector2(2*(n%2),-n*5.2)
		"furniture","glass":
			return Vector2((n-(count-1)*.5)*10,n*2)
	return Vector2(n%2,-n*4.5)

static func stack(on, origin: Vector2, good: String, count: int, scale: float) -> void:
	var index := Assembly.ORDER.find(good)
	if index>=7:index+=1 # Retired material still has a slot in the atlas.
	for n in count:
		var step := n
		if good=="stone":
			var span := mini(count,3)
			var row := n-n%span
			step = row+mini(count-row,span)-1-n%span
		Pen.Frames.draw(on,Supply,index,origin+space(good,step,count)*scale,scale)

static func racks(on, p: Vector2, data: Dictionary) -> void:
	var w: int = Layout.WIDTHS[data.row]
	var order: Dictionary = Assembly.Book.COST[data.kind]
	var i := 0
	for good in Assembly.ORDER:
		if not order.has(good):
			continue
		var amount: int = data.stores.stock.get(good,0)
		var side := 1 if i%2==0 else -1
		var foot := p+Vector2(side*(w+10 if i<2 else w-13),23 if i<2 else 31)
		i+=1
		if not amount:
			continue
		on.draw_line(foot-Vector2(12,1),foot+Vector2(13,0),Color("261b326e"),5)
		stack(on,foot,good,amount,.8)

static func positions(data: Dictionary) -> Dictionary:
	var row: int = data.row
	var phase: float = data.stores.time
	var height: float = Layout.LEVELS[row]
	var hook := Vector2(Layout.WIDTHS[row]-28,-height-29)
	var top := Layout.HEEL-height
	var distance: float = data.stores.raised*(6-top)
	var imbalance := sin((phase-Assembly.RISE)*TAU*1.6)*sin(phase*PI)*2.5
	var guide := smoothstep(.38,Assembly.TOP,phase)-smoothstep(Assembly.LOWER,.80,phase)
	var rest := Vector2(hook.x,6)
	var tray := rest+Vector2(lerpf(imbalance,7.5,guide),-distance)
	var spins := distance/(TAU*5.0)
	var cargo := tray-Vector2(0,5)
	var tilt := smoothstep(Assembly.UNLOAD,Assembly.LOWER,phase)
	cargo += Vector2(8*tilt,-sin(tilt*PI)*3)
	var reach := -1
	if phase>=.37 and phase<.81:
		if phase<Assembly.UNLOAD:
			reach = roundi(13*(phase-.37)/(Assembly.UNLOAD-.37))
		elif phase<Assembly.LOWER:
			reach = 13+roundi(11*(phase-Assembly.UNLOAD)/(Assembly.LOWER-Assembly.UNLOAD))
		else:
			reach = 24+roundi(7*(phase-Assembly.LOWER)/(.81-Assembly.LOWER))
	return {"hook":hook,"tray":tray,"load":cargo,"turn":posmod(roundi(16*spins),16),"reach":reach}

static func cable(on, a: Vector2, b: Vector2) -> void:
	on.draw_line(a,b,Color("3c2631"),1.8)
	on.draw_line(a-Vector2(.33,0),b-Vector2(.33,0),Color("ffe6a5"),.74)
	var count := floori(a.distance_to(b)/4.0)
	for i in count:
		var point := a.lerp(b,(i+.38)/count)
		on.draw_rect(Rect2(point,Vector2(.75,.7)),Color("b66b3d"))

static func load_tray(on, p: Vector2, data: Dictionary) -> void:
	var goods: Dictionary = data.stores.cargo
	if not goods.is_empty():
		var scale := .54 if goods.good in ["furniture","glass"] else .78
		stack(on,p+data.rig.load,goods.good,goods.count,scale)
