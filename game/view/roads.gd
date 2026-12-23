extends Node2D

const Ferries=preload("ferries.gd")
const Lens=preload("lens.gd")
const Doors=preload("doors.gd")

const STONES = preload("../art/boundary.png")
const Surface=preload("surface.gd")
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

# One byte per increasing edge at its lower numbered end. The texture
# describes actual connections, never joins two passing streets. Stone
# belongs to a link, so a dirt road meeting a stone street at its flag
# stays dirt right up to the paved flag.
func paint(town) -> void:
	var s:Dictionary=town.s
	network.fill(Color(0,0,0,0))
	for cell in s.roads:
		if not s.land.has(cell):continue
		var flag:=PLOT|(PAVED if G.stone(s.paving,cell) else 0)
		# Around a flag there is a trodden or paved place for its goods.
		var place:=PLOT if s.markers.has(cell) else 0
		network.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),Color(flag/255.,place/255.,0,0))
	for key in town.sections.walking:
		var a:=floori(key/float(G.COUNT))
		var b:int=key%G.COUNT
		var axis:=G.FORWARD.find(b-a)
		if axis<0:continue
		var code:=LINK
		if s.paving.has(key):code|=FIRST|LAST
		if s.fortified.has(key):code|=KERB
		if s.sites.has(a):code|=DOOR_A
		if s.sites.has(b):code|=DOOR_B
		var at:=Vector2i(a%G.SIDE,floori(a/float(G.SIDE)))
		var texel:=network.get_pixelv(at)
		texel[axis]+=code/255.
		network.set_pixelv(at,texel)

# A door is seldom in the middle of its wall, and a wall is another one
# after the map is turned. People walk straight from the flag to the
# doorstep, so the road has to go there too.
func thresholds(s:Dictionary) -> void:
	steps.fill(Color(0,0,0))
	for cell in s.sites:
		var way:=Lens.to_map(Doors.entry(s,cell))/64.
		var y:=way.y*2./.8660254
		steps.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),Color(way.x+.5*y,y,0))

func refresh(town,land:ShaderMaterial,version:int) -> void:
	if model!=town or drawn_revision!=town.revision or bearing!=Lens.turn:
		bearing=Lens.turn
		thresholds(town.s)
		if sills:sills.update(steps)
		else:
			sills=ImageTexture.create_from_image(steps)
			land.set_shader_parameter("sills",sills)
		model=town
		drawn_revision=town.revision
		paint(town)
		if not links:
			links=ImageTexture.create_from_image(network)
			land.set_shader_parameter("streets",links)
		else:links.update(network)
		queue_redraw()
	if version!=relief:
		relief=version
		queue_redraw()

func _draw() -> void:
	if not model:return
	for index in model.sections.ferries:Ferries.channel(self,model,model.sections.lines[index])
	var stone:=Rect2(48*model.s.culture,0,48,48)
	var shape:=G.Shores.profile(model.s.seed,model.s.options)
	for n in model.territory:
		var origin := Lens.pos(n)
		for i in G.FAN.size():
			var side:int=G.FAN[i]
			if model.territory.has(n+side) or not model.s.land.has(n+side):
				continue
			var a: Vector2 = origin+G.corner(i-1,Lens.turn)
			var b: Vector2 = origin+G.corner(i,Lens.turn)
			var foot:=a.lerp(b,.5)
			# No stone stands in the sea.
			if G.elevation(Lens.unproject(foot),model.s.seed,G.Options.chart(model.s),shape)<.08:continue
			var peg:=Lens.lift(model.s,foot)
			Surface.dashes(self,Surface.segment(model.s,a,b),Color("d4d1839e"),1.4,6)
			draw_texture_rect_region(STONES,Rect2(peg-Vector2(10,19),Vector2(24,24)),stone)
