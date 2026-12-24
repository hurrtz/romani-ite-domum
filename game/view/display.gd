extends RefCounted

# The pieces from the treasury on the island: each stands on a low pedestal
# along the long wall of the founding Hall, away from its door, on ground
# that belongs to the building (core/artifacts.gd).
const Lens=preload("lens.gd")
const Pen=preload("brush.gd")
const Artifacts=preload("../core/artifacts.gd")
const G=Artifacts.G
const STONE=preload("../art/pedestal.png")
# Two picture pixels to a world unit. The foot is the middle of the lowest
# step, the plate the middle of its top.
const SPAN:=24.
const FOOT:=Vector2(12,17.5)
const PLATE:=12.
const WIDTH:=25.
# Shares of the picture's width from the door's side to the far corner.
const ROW:=[.58,.71,.84]
# Those that burn, and how brightly.
const LIGHTS:={Artifacts.LANTERN:.5,Artifacts.GLASS:.42}
# Where each picture stands on the plate, in the pixels of its cell of 50.
# The spoon's square lies flat, so that is its middle.
const FEET:=[Vector2(25,47),Vector2(24,45),Vector2(24,37),Vector2(23,47),Vector2(10,42),
	Vector2(23,46),Vector2(15,43),Vector2(23,41),Vector2(24,28),Vector2(10,46)]
static var rows:={}

# Three places for a people's Hall seen from one side, measured from its
# plot: a step before the lowest stones of the wall.
static func places(culture:int,side:int) -> Array:
	var key:=Vector2i(culture,side)
	if rows.has(key):return rows[key]
	var body:=Pen.silhouette("hall",culture,side)
	# The door is on the right in two of the four views (core/approach.gd).
	var left:=absi(side)!=1
	var list:=[]
	for share in ROW:
		var x:=roundf(body.position.x+body.size.x*(share if left else 1.-share))
		var foot:=-INF
		for dx in range(-9,10,3):
			var y:=body.end.y
			while y>body.position.y and not Pen.hall_at(culture,side,Vector2(x+dx,y)):y-=1.
			foot=maxf(foot,y)
		list.append(Pen.Approach.seat(culture,"hall",side)+Vector2(x,foot+7.))
	rows[key]=list
	return list

# → [[id, foot of its pedestal], …]
static func pieces(s:Dictionary) -> Array:
	if not s.has("artifacts") or not s.sites.has(G.home(s)):return []
	var b:Dictionary=s.sites[G.home(s)]
	if b.kind!="hall" or b.get("ruined",false):return []
	var spots:=places(Pen.style(s,b),Lens.side(b.facing))
	var p:=Lens.pos(G.home(s))
	return range(s.artifacts.size()).map(func(i):return [s.artifacts[i],p+spots[i]])

static func collect(on,objects:Array) -> void:
	for piece in pieces(on.model.s):
		if on.visible_area.grow(40.).has_point(piece[1]):
			objects.append([piece[1].y,"show",piece[1],stand.bind(on,piece[0],piece[1])])

static func stand(on,id:int,p:Vector2) -> void:
	Pen.shade(on,p,1.4)
	on.draw_texture_rect(STONE,Rect2((p-FOOT).round(),Vector2.ONE*SPAN),false,Color.WHITE.lerp(Color("e6eefa"),on.frost*.6))
	Pen.artifact(on,id,p-Vector2(0,PLATE)-FEET[id]*.5+Vector2.ONE*WIDTH*.5,WIDTH)

# Where the lanterns shine at night. → [[place, power], …]
static func lights(s:Dictionary) -> Array:
	return pieces(s).filter(func(piece):return LIGHTS.has(piece[0])).map(func(piece):return [piece[1]-Vector2(0,PLATE+WIDTH*.4),LIGHTS[piece[0]]])
