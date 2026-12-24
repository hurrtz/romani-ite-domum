extends Node2D

const Ferries=preload("ferries.gd")
const Lens=preload("lens.gd")
const Doors=preload("doors.gd")

const STONES = preload("../art/boundary.png")
const Surface=preload("surface.gd")
const Livery=preload("livery.gd")
const Memory=preload("memory.gd")
const G=Surface.G
const LINK:=1
const FIRST:=2
const LAST:=4
const KERB:=8
const DOOR_A:=16
const DOOR_B:=32
const PLOT:=64
const PAVED:=128
var model
var drawn_revision := -1
var relief:=-1
var network:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_RGBA8)
var links:ImageTexture
var steps:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_RGF)
var sills:ImageTexture
var bearing:=-1
# The other towns as the player knows them (memory.gd), if there are any.
var memory
var recalled:=-1
# Every side of a border in sight or remembered, in flat coordinates: its
# ends "a" and "b", the foot of the stone "at", whether there is a "stone",
# whether the side is "even", and the "culture" and "seat" of the town.
var stones:=[]

# Around a flag there is a trodden or paved place for its goods.
static func plot(s:Dictionary,cell:int) -> Color:
	var flag:=PLOT|(PAVED if G.stone(s.paving,cell) else 0)
	var place:=PLOT if s.markers.has(cell) else 0
	return Color(flag/255.,place/255.,0,0)

static func code(s:Dictionary,key:int,halves:={}) -> int:
	var bits:=LINK
	if s.paving.has(key):bits|=FIRST|LAST
	elif halves.has(key):bits|=FIRST if halves[key]==floori(key/float(G.COUNT)) else LAST
	if s.fortified.has(key):bits|=KERB
	if s.sites.has(floori(key/float(G.COUNT))):bits|=DOOR_A
	if s.sites.has(key%G.COUNT):bits|=DOOR_B
	return bits

# One byte per increasing edge at its lower numbered end. The texture
# describes actual connections, never joins two passing streets. Stone
# belongs to a link, so a dirt road meeting a stone street at its flag
# stays dirt right up to the paved flag. The roads of the other towns are
# those the player knows of.
func paint(town,known=null) -> void:
	var s:Dictionary=town.s
	network.fill(Color(0,0,0,0))
	for cell in s.roads:
		if s.land.has(cell):trample(cell,plot(s,cell))
	if known:
		for cell in known.ground:trample(cell,known.ground[cell])
	var halves:Dictionary=town.Patrol.halves(s)
	for key in town.sections.walking:connect_plots(key,code(s,key,halves))
	if known:
		for key in known.links:connect_plots(key,known.links[key])

func trample(cell:int,bytes:Color) -> void:
	network.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),bytes)

func connect_plots(key:int,bits:int) -> void:
	var a:=floori(key/float(G.COUNT))
	var axis:=G.FORWARD.find(key%G.COUNT-a)
	if axis<0:return
	var at:=Vector2i(a%G.SIDE,floori(a/float(G.SIDE)))
	var texel:=network.get_pixelv(at)
	texel[axis]+=bits/255.
	network.set_pixelv(at,texel)

# A door is seldom in the middle of its wall, and a wall is another one
# after the map is turned. People walk straight from the flag to the
# doorstep, so the road has to go there too.
func thresholds(s:Dictionary,known=null) -> void:
	steps.fill(Color(0,0,0))
	for cell in s.sites:threshold(s,cell)
	if known:
		for cell in known.sites:threshold({"culture":known.sites[cell].culture,"sites":known.sites},cell)

func threshold(s:Dictionary,cell:int) -> void:
	var way:=Lens.to_map(Doors.entry(s,cell))/64.
	var y:=way.y*2./.8660254
	steps.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),Color(way.x+.5*y,y,0))

func refresh(town,land:ShaderMaterial,version:int,known=null) -> void:
	memory=known
	var latest:int=known.version if known else -1
	if model!=town or drawn_revision!=town.revision or bearing!=Lens.turn or recalled!=latest:
		recalled=latest
		bearing=Lens.turn
		thresholds(town.s,known)
		if sills:sills.update(steps)
		else:
			sills=ImageTexture.create_from_image(steps)
			land.set_shader_parameter("sills",sills)
		model=town
		drawn_revision=town.revision
		paint(town,known)
		survey()
		if not links:
			links=ImageTexture.create_from_image(network)
			land.set_shader_parameter("streets",links)
		else:links.update(network)
		queue_redraw()
	if version!=relief:
		relief=version
		queue_redraw()

# A stone stands in the middle of each side where the land of a town ends.
# Where two towns meet, each draws its line just inside its own land and
# their stones take turns, so that a common border is as light as any other.
# The sides of a straight border are odd and even in turn, and what is odd
# from here is even from over there.
const APART:=7.
const LINE_APART:=2.5
func survey() -> void:
	stones.clear()
	var s:Dictionary=model.s
	var name:={"culture":s.culture,"seat":Livery.seat(s)}
	var sides:={}
	for edge in Memory.border(model):sides[edge]=name
	if memory:sides.merge(memory.stones)
	var shape:=G.Shores.profile(s.seed,s.options)
	for edge:Vector2i in sides:
		var origin:=Lens.pos(edge.x)
		var a:=origin+G.corner(edge.y-1,Lens.turn)
		var b:=origin+G.corner(edge.y,Lens.turn)
		var foot:=a.lerp(b,.5)
		# No stone stands in the sea.
		if G.elevation(Lens.unproject(foot),s.seed,G.Options.chart(s),shape)<.08:continue
		var common:=sides.has(Vector2i(edge.x+G.FAN[edge.y],(edge.y+3)%6))
		if common:
			var inward:=foot.direction_to(origin)
			foot+=inward*APART
			a+=inward*LINE_APART
			b+=inward*LINE_APART
		stones.append({"at":foot,"a":a,"b":b,"culture":sides[edge].culture,"seat":sides[edge].seat,
			"even":edge.y%2==0,"stone":not common or edge.y%2==0})

func _draw() -> void:
	if not model:return
	for index in model.sections.ferries:Ferries.channel(self,model,model.sections.lines[index])
	if memory:
		for line in memory.ferries.values():Ferries.channel(self,model,line)
	var several:=Livery.worn(model.s)
	for stone in stones:
		var peg:=Lens.lift(model.s,stone.at)
		var ink:=Color(Livery.colour(stone.seat),.8) if several else Color("d4d1839e")
		Surface.dashes(self,Surface.segment(model.s,stone.a,stone.b),ink,1.4,6)
		if not stone.stone:continue
		draw_texture_rect_region(STONES,Rect2(peg-Vector2(10,19),Vector2(24,24)),Rect2(48*stone.culture,0,48,48))
