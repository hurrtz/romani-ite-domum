extends Node2D

const Ferries=preload("ferries.gd")
const Lens=preload("lens.gd")

const STONES = preload("../art/boundary.png")
const Surface=preload("surface.gd")
const G=Surface.G
const STEPS:=[1,G.SIDE,G.SIDE+1,G.SIDE-1]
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

# One byte per increasing edge at its lower numbered end. The texture
# describes actual connections, never joins two passing streets. Keep
# lone ends and the last half-course of a road upgraded at just one flag.
func paint(town) -> void:
	var s:Dictionary=town.s
	network.fill(Color(0,0,0,0))
	for cell in s.roads:
		if not s.land.has(cell):continue
		var flag:=PLOT|(PAVED if s.paving.has(cell) else 0)
		network.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),Color(flag/255.,0,0,0))
	for key in town.sections.walking:
		var a:=floori(key/float(G.COUNT))
		var b:int=key%G.COUNT
		var axis:=STEPS.find(b-a)
		if axis<0:continue
		var code:=LINK
		if s.paving.has(a):code|=FIRST
		if s.paving.has(b):code|=LAST
		if s.fortified.has(key):code|=KERB
		if s.sites.has(a):code|=DOOR_A
		if s.sites.has(b):code|=DOOR_B
		var at:=Vector2i(a%G.SIDE,floori(a/float(G.SIDE)))
		var texel:=network.get_pixelv(at)
		texel[axis]+=code/255.
		network.set_pixelv(at,texel)

func refresh(town,land:ShaderMaterial,version:int) -> void:
	if model!=town or drawn_revision!=town.revision:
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
	var corners := [Vector2(0,-32),Vector2(64,0),Vector2(0,32),Vector2(-64,0)]
	var stone:=Rect2(48*model.s.culture,0,48,48)
	for n in model.territory:
		var origin := Lens.pos(n)
		for i in 4:
			var side: int = [-G.SIDE,1,G.SIDE,-1][(i-Lens.turn)&3]
			if model.territory.has(n+side) or not model.s.land.has(n+side):
				continue
			var a: Vector2 = origin+corners[i]
			var b: Vector2 = origin+corners[(i+1)%4]
			var peg:=Lens.lift(model.s,a.lerp(b,0.5))
			Surface.dashes(self,Surface.segment(model.s,a,b),Color("d4d1839e"),1.4,6)
			draw_texture_rect_region(STONES,Rect2(peg-Vector2(10,19),Vector2(24,24)),stone)
