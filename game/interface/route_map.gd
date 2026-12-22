extends RefCounted

const Story = preload("../core/lanterns.gd")
const Paper = preload("../art/soundings.png")
const Gifts = preload("../art/keepsakes.png")
const Pen = preload("../view/brush.gd")
const Cartography = preload("cartography.gd")
const G = Story.G
# Local coordinates on the 2× chart, from the lighthouse down to Bell Haven.
const PORTS := [Vector2(144,102),Vector2(391,176),Vector2(143,280),Vector2(418,370),Vector2(167,468)]
const COLOURS := [
	[Color("679449"),Color("c7cd64")], [Color("377067"),Color("c0da9a")],
	[Color("9b6433"),Color("efc36c")], [Color("37804c"),Color("b8c94d")],
	[Color("51894a"),Color("c9c756")]
]
var islands := []

static func gift(on: CanvasItem, index: int, centre: Vector2, width: float, tint := Color.WHITE) -> void:
	var box := Rect2((centre-Vector2.ONE*width*.5).round(),Vector2.ONE*width)
	on.draw_texture_rect_region(Gifts,box,Rect2(index*96,0,96,96),tint)

# Keep the shape of the inlet and the cardinal directions of each island.
# An independent drawing at chart resolution avoids shrinking thousands of
# individual trees to specks or replicating five full world previews.
static func draw_island(index: int) -> ImageTexture:
	var c: Dictionary = Story.PORTS[index]
	var image := Image.create(128,74,false,Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = c.seed
	var field: Array = COLOURS[index]
	var shape:=G.Shores.profile(c.seed,c.settings)
	var size:int=c.settings["size"]
	var spread:=G.Options.extent(size,c.settings.has("landscape"))
	for y in 74:
		for x in 128:
			var p := G.unproject(((Vector2(x,y)-Vector2(64,37))*28 + Cartography.CENTER)*spread)
			var elevation := G.elevation(p,c.seed,size,shape)
			var noise := random.randf()-.5
			var h := elevation+noise*.21
			var fill: Color
			if h < -3.2:
				continue
			elif h<-.92:
				fill = Cartography.SHOAL[clampi(int(8+h*1.6),2,7)]
				fill.a = (h+3.2)*.4
				if h < -2.35 and h > -2.65 and noise>.06:
					fill = Color("5eaaa7")
			elif h<-.34:
				fill = Color("68c6ac")
			elif h<.15:
				fill = Color("f5f1c0")
			elif h<.7:
				fill = Color("ffcd77")
			elif h<1.22:
				fill = Color("ae7d41")
			else:
				var light := .55+.17*sin(x*.32-y*.37)+.15*cos(x*.23+y*.43)+noise*.48
				fill = field[0].lerp(field[1],clampf(light,0,1))
			image.set_pixel(x,y,fill)
			if h>2.0 and abs(x-64)>15 and random.randf()<.039:
				var tree: Array = Cartography.TREES[random.randi()%3]
				var height := random.randi_range(3,5)
				var root := Vector2i(x,y)
				image.set_pixelv(root,Cartography.SHADE)
				for k in range(1,height):
					var span := floori((height-k)*.49)
					for dx in range(-span,span+1):
						image.set_pixelv(root+Vector2i(dx,-k),tree[2 if dx==-span else (0 if dx>0 else 1)])
	return ImageTexture.create_from_image(image)

static func way(a: Vector2, b: Vector2, t: float) -> Vector2:
	var turn := -29.0 if b.x>a.x else 32.0
	return (a.lerp(b,t)+Vector2(0,turn*sin(PI*t))).round()

func draw(on, origin: Vector2, port: int, culture: int) -> void:
	var game = on.game
	var journal = game.journal
	var clock: float = game.campaign.clock
	on.draw_texture_rect(Paper,Rect2(origin,Vector2(584,604)),false)
	while islands.size()<PORTS.size():
		islands.append(draw_island(islands.size()))
	for i in range(1,PORTS.size()):
		var active: bool = i<=journal.unlocked
		var a: Vector2 = PORTS[i-1]
		var b: Vector2 = PORTS[i]
		var n := roundi(a.distance_to(b)/11.0)
		for j in range(1,n):
			var t := float(j)/n
			var p := origin+way(a,b,t)
			var running: bool = active and i==port and absf(fmod(clock*.35,1)-t)<.052
			on.draw_rect(Rect2(p-Vector2(3,2),Vector2(6,6)),on.INK)
			on.draw_rect(Rect2(p-Vector2.ONE*2,Vector2(4,4)),on.IVORY if running else on.GOLD if active else Color("779c97"))
	for i in PORTS.size():
		var p: Vector2 = origin+PORTS[i]
		var c: Dictionary = Story.PORTS[i]
		var chosen := port==i
		var open: bool = i<=journal.unlocked
		var won: bool = journal.best(i)>0
		var region := Rect2(p-Vector2(113,64),Vector2(226,148))
		var caption: String = on.sim.island_name(c.seed)
		if won:
			caption += "   ·   "+c.keepsake
		elif not open:
			caption += "   ·   Finish Chapter "+Story.ROMAN[i-1]+" to unlock"
		var hot: bool = on.register(region,"port/%d"%i,caption)
		var tint := Color.WHITE if open or chosen or hot else Color("acbfc8")
		on.draw_texture_rect(islands[i],Rect2(p-Vector2(128,74),Vector2(256,148)),false,tint)
		var key := Story.culture(i,culture)
		Pen.miniature(on,c.sign,key,Rect2(p-Vector2(45,76),Vector2(90,91)))
		if won:
			gift(on,i,p+Vector2(55,-24),60)
		elif not open:
			var lock := p+Vector2(52,-29)
			on.draw_arc(lock,9,PI,TAU,20,on.INK,7,true)
			on.draw_arc(lock,9,PI,TAU,20,on.BRASS,3,true)
			on.plate(Rect2(lock-Vector2(16,3),Vector2(32,27)),on.INK,4)
			on.plate(Rect2(lock-Vector2(14,1),Vector2(28,23)),on.FAINT,3)
			on.draw_circle(lock+Vector2(0,9),3,on.INK)
			on.draw_line(lock+Vector2(0,8),lock+Vector2(0,16),on.INK,3)
		var tag := Rect2(p+Vector2(-106,40),Vector2(212,39))
		on.plate(tag,on.GOLD if chosen or hot else on.BRASS if open else on.LINE)
		on.plate(tag.grow(-2),Color("884525") if chosen else on.JADE if hot else on.DEEP)
		on.centered(Story.ROMAN[i]+"   "+c.title,tag,17,on.IVORY if open or chosen or hot else on.FAINT,on.display)
		if chosen:
			var dy := 3.0*roundf(sin(clock*3))
			var v := p+Vector2(-61,-27+dy)
			on.draw_colored_polygon(PackedVector2Array([v+Vector2(-12,-12),v+Vector2(12,-12),v+Vector2(0,6)]),on.INK)
			on.draw_colored_polygon(PackedVector2Array([v+Vector2(-9,-10),v+Vector2(9,-10),v+Vector2(0,3)]),on.GOLD)
