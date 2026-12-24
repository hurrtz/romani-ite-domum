extends RefCounted

const Lens=preload("lens.gd")

const G=preload("../core/grid.gd")
const Pen=preload("brush.gd")
const Workshop=preload("workshop.gd")
const Forestry=preload("forestry.gd")
static var footprints:={}

# Use all poses in a batch. A neighbour stays equally translucent as a
# hammer swings up or a worker goes to the other end of the bench.
static func work_area(kind: String, culture: int, side:=0) -> Rect2:
	if kind not in Workshop.Craft.YARDS:
		return Rect2(-47,-22,94,58)
	var key:=Pen.key(culture,kind)
	if not footprints.has(key):
		var sheet=Workshop.Craft.YARDS[kind]
		var first: int=culture*sheet.PER_BANK
		var bounds:=Pen.Frames.bounds(sheet,first)
		for index in range(first+1,first+sheet.PER_BANK):
			bounds=bounds.merge(Pen.Frames.bounds(sheet,index))
		if kind=="barracks":
			for index in range(first,first+sheet.PER_BANK):
				bounds=bounds.merge(Pen.Frames.bounds(Workshop.Craft.ARCHERY,index))
		# As small as the yard is drawn, about the place where it holds still.
		var made:=Rect2(Workshop.Craft.pivot(kind,culture)+(bounds.position-sheet.PIVOT)/sheet.DENSITY,bounds.size/sheet.DENSITY)
		var still:=Workshop.Craft.hold(kind,culture)
		footprints[key]=Rect2(still+(made.position-still)*Pen.Frames.SMALL,made.size*Pen.Frames.SMALL)
	if kind=="market":
			var hitch:Rect2=Workshop.Merchants.MULE_BOUNDS
			hitch.position+=Workshop.Craft.pivot(kind,culture)
			footprints[key]=footprints[key].merge(hitch)
	var area:Rect2=footprints[key]
	area.position.x+=Workshop.Craft.pivot(kind,culture,side).x-Workshop.Craft.pivot(kind,culture).x
	if Workshop.Craft.axis(kind,culture,side).x<0:area.position.x=-area.end.x
	return area

static func apron(s: Dictionary, cell: int) -> Rect2:
	var b: Dictionary=s.sites.get(cell,{})
	if not b:return Rect2()
	if b.ready and not Workshop.illustrated(b.kind):return Rect2()
	var area:=work_area(b.kind,Pen.style(s,b),Lens.side(b.facing)) if b.ready else Rect2(-43,-47,86,80)
	area.position+=Lens.pos(cell)
	return area

static func hides(s: Dictionary, obj: Array, area: Rect2, depth: float) -> bool:
	if obj[1] not in ["tree","house","plan","prop"]:return false
	var place: Vector2=obj[2]
	if place.y<=depth or place.y>depth+206 or place.x<area.position.x-104 or place.x>area.end.x+104:
		return false
	match obj[1]:
		"tree":return Forestry.screens(s,obj,area,depth)
		"house","plan":
			var b: Dictionary=s.sites[obj[3]]
			var bounds:=Pen.silhouette(b.kind,Pen.style(s,b),Lens.side(b.facing))
			bounds.position+=place
			return area.intersects(bounds.grow(-5))
		"prop":
			return obj[3] in Pen.OUTCROPS and area.intersects(Rect2(place-Vector2(29,35),Vector2(58,41)))
	return false
