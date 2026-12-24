extends RefCounted

const G = preload("../core/grid.gd")
const Terrain = preload("../core/terrain.gd")
const PIXELS := Vector2(464,272)
# World pixels across the chart. An edge is 64 pixels on the ground,
# so the standard coast of 17.76 edges spans about 2,270 pixels.
const WIDTH := 2448.0
const DETAIL:=.61
const CENTER := Vector2(0,-80)
const SHADE := Color("244338")
const SHOAL := [Color("135166"),Color("15586e"),Color("186278"),Color("1c7081"),Color("237f8a"),Color("299090"),Color("3aa7a2"),Color("65b9a2"),Color("91d3b9")]
const MEADOW := [Color("577c45"),Color("668a4b"),Color("75984e"),Color("86a453"),Color("98ae56"),Color("a7b759"),Color("b8bf65"),Color("c4c870")]
const TREES := [[Color("195047"),Color("356c42"),Color("8ea849")],[Color("16473d"),Color("20644c"),Color("539050")],[Color("30543c"),Color("568040"),Color("aabd58")]]
# Offshore, surf, beach, dark and light grass, tree shadow, leaf, tree light.
const REGIONS := [
	[],
	["16344b","79bbb8","c3baa0","315759","96ad6d","192f37","1e514b","69a183"],
	["15405c","80c8bc","f1bb66","925735","efcb5d","4d3925","637834","adb33e"],
	["103e49","72b18c","b1b967","386b48","acd367","193d32","326338","8cac42"],
	["1f385b","69c7bd","ddca9e","42604d","bbab6e","203238","38605b","87a572"]
]
# Bare rock from the shadow to the light, as the landscapes have it.
const CRAGS := [
	["2b2f45","4b5064","6a6f7a","9b9890","d3cdbd"],
	["26304a","44566a","5d6c7a","8f9ca3","cddad7"],
	["4c1e24","7d3a28","b0542d","d98a4b","f5c06e"],
	["2b2f45","4b5064","6a6f7a","9b9890","d3cdbd"],
	["322a35","574b4d","7c6a62","ab9781","e3cda9"]
]
# Desert, swamp, lava and snow.
const BARE := {Terrain.DESERT:"d9b873",Terrain.SWAMP:"47705e",Terrain.LAVA:"c8432a",Terrain.SNOW:"eef2f4"}
const ROCKS := [Color("554950"),Color("8e7c68"),Color("e5c992"),Color("fff1bf")]
var texture: ImageTexture
var current_focus:=Vector2.INF
var current_seed := -1
var current_size := -1
var current_region := -1
var terrain: Image
var painted
var features := 0

static func scale_for(box: Rect2, extent:=1.) -> float:
	return box.size.x/(WIDTH*extent)

static func focus_scale(size:int,region:int,focus:Vector2) -> float:
	return DETAIL if focus.is_finite() else G.Options.extent(size,region!=0)

static func origin(extent:float,focus:Vector2) -> Vector2:
	return focus if focus.is_finite() else CENTER*extent

static func point(box: Rect2, world: Vector2, extent:=1.,focus:=Vector2.INF) -> Vector2:
	return box.get_center()+(world-origin(extent,focus))*scale_for(box,extent)

static func pos(box: Rect2, cell: int, extent:=1.,focus:=Vector2.INF) -> Vector2:
	return point(box,G.pos(cell),extent,focus)

static func world_at(box: Rect2,p: Vector2, extent:=1.,focus:=Vector2.INF) -> Vector2:
	return origin(extent,focus)+(p-box.get_center())/scale_for(box,extent)

# Only lines crossing the rim need clipping. A street can leave the chart
# and enter again, so keep the visible stretches separate.
static func visible(box:Rect2,line:PackedVector2Array) -> Array:
	var whole:=true
	var spans:=false
	for p in line:
		if box.has_point(p):spans=true
		else:whole=false
	if whole:return [line]
	if not spans:
		var low:=line[0]
		var high:=line[0]
		for p in line:
			low=low.min(p)
			high=high.max(p)
		if not box.intersects(Rect2(low,high-low),true):return []
	return Geometry2D.intersect_polyline_with_polygon(line,PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]))

static func steps(start: Color, end: Color, count: int) -> Array:
	var result:=[]
	for i in count:
		result.append(start.lerp(end,i/float(count-1)))
	return result

static func coast(seed_value: int, size := 1, region := 0, focus:=Vector2.INF) -> Image:
	var w := int(PIXELS.x)
	var h := int(PIXELS.y)
	var image := Image.create(w,h,false,Image.FORMAT_RGB8)
	var extent:=focus_scale(size,region,focus)
	var at:=origin(extent,focus)
	var unit := WIDTH*extent/PIXELS.x
	var wave := Color("85cbb6")
	var surf := Color("dbf2c8")
	var sand := Color("e2be69")
	var rim := Color("ffdb88")
	var pieces:=G.Shores.profile(seed_value,{"size":mini(2,size),"landscape":region})
	var water_colors:=SHOAL
	var land_colors:=MEADOW
	if region:
		var tint:Array=REGIONS[region]
		water_colors=steps(Color(tint[0]),Color(tint[1]),9)
		land_colors=steps(Color(tint[3]),Color(tint[4]),8)
		wave=Color(tint[1]).lightened(.28)
		sand=Color(tint[2])
		rim=sand.lightened(.23)
	var phase := (seed_value%811)*0.27
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in h:
		var world_y := at.y + unit*(y+.5-h*.5)
		var stripe := cos(y*.47+phase)
		for x in w:
			var world_x := at.x+unit*(x+.5-w*.5)
			var height := G.elevation(G.unproject(Vector2(world_x,world_y)),seed_value,size,pieces)
			var small := rng.randf()-.5
			var noise := sin(x*.12+y*.27)+sin(x*.07-y*.11+phase)+cos(x*.043+y*.18+phase)
			var v := height+small*.12
			var color: Color
			if v<-.05:
				var water := clampi(roundi(8.13+v*1.48+stripe*.3+noise*.22+small*.25),0,8)
				color = water_colors[water]
				if v>-.68 and v<-.52 and noise>-.22:
					color = wave
				elif small>.496 and x>1:
					image.set_pixel(x-1,y,water_colors[mini(8,water+1)])
					color = water_colors[mini(8,water+1)]
			elif v<.081:
				color = surf
			elif v<.3:
				color = rim
			elif v<.49:
				color = sand
			else:
				var shade := 3.4+sin(x*.039-y*.087)*1.1 + noise*.62+small*1.25
				color = land_colors[clampi(roundi(shade),0,7)]
			image.set_pixel(x,y,color)
	return image

# Mountains and other bare ground, triangle by triangle.
static func relief(image:Image,s:Dictionary,region:int,extent:float,focus:Vector2) -> void:
	if not s.has("terrain"):return
	var box:=Rect2(Vector2.ZERO,PIXELS)
	var crag:Array=CRAGS[region].map(func(tone):return Color(tone))
	var folds:=FastNoiseLite.new()
	folds.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	folds.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	folds.fractal_octaves=2
	folds.frequency=.075
	for f in s.terrain.size():
		var kind:int=s.terrain[f]
		if kind<=Terrain.MEADOW:continue
		var tips:Array=Terrain.corners(f)
		var a:=pos(box,tips[0],extent,focus)
		var b:=pos(box,tips[1],extent,focus)
		var c:=pos(box,tips[2],extent,focus)
		# The light falls from the upper left.
		var lit:=0.
		if tips.all(func(n):return s.rise.has(n)):
			var tilt:=Vector2.ZERO
			for tip in [[a,tips[0]],[b,tips[1]],[c,tips[2]]]:tilt+=(tip[0]-(a+b+c)/3.)*s.rise[tip[1]]
			lit=clampf((tilt.x+tilt.y*1.6)*.02/extent,-1.,1.)
		var low:=a.min(b).min(c).floor().max(Vector2.ZERO)
		var high:=a.max(b).max(c).ceil().min(PIXELS-Vector2.ONE)
		for y in range(int(low.y),int(high.y)+1):
			for x in range(int(low.x),int(high.x)+1):
				if not Geometry2D.point_is_inside_triangle(Vector2(x+.5,y+.5),a,b,c):continue
				var grit:=(hash(Vector2i(x,y))&255)/255.-.5
				if kind==Terrain.MOUNTAIN:
					image.set_pixel(x,y,crag[clampi(roundi(1.9+lit*1.2+(folds.get_noise_2d(x+1.,y*2.+2.)-folds.get_noise_2d(x-1.,y*2.-2.))*2.6+grit*.8),0,4)])
				else:image.set_pixel(x,y,Color(BARE[kind]).lightened(grit*.14) if grit>0. else Color(BARE[kind]).darkened(-grit*.14))

static func engrave(image: Image, land: Dictionary, stumps := {}, region := 0, extent:=1.,focus:=Vector2.INF) -> void:
	var box := Rect2(Vector2.ZERO,PIXELS)
	var colors: Array=TREES
	if region:
		var dye: Array=REGIONS[region]
		var dark:=Color(dye[5])
		var mid:=Color(dye[6])
		var light:=Color(dye[7])
		colors=[[dark,mid,light],[dark,mid.darkened(.09),light.darkened(.09)],[dark,mid.lightened(.085),light.lightened(.085)]]
	var order := land.keys()
	order.sort_custom(func(a,b): return G.pos(a).y<G.pos(b).y)
	for cell in order:
		# The gate is marked once it is found, never drawn into the paper.
		if land[cell] in ["","gate","cairn"] or stumps.has(cell):
			continue
		var root := Vector2i(pos(box,cell,extent,focus).round())
		if root.x<6 or root.y<10 or root.x>=PIXELS.x-6 or root.y>=PIXELS.y-4:
			continue
		var tree: bool = land[cell]=="tree"
		if extent>1.:
			var paint:Array=colors[G.seed_key(cell)%3] if tree else ROCKS
			image.set_pixelv(root,paint[0])
			image.set_pixelv(root+Vector2i.UP,paint[1])
			image.set_pixelv(root+Vector2i(0,-2),paint[2])
			image.set_pixelv(root+Vector2i(-1,-1),paint[1])
			image.set_pixelv(root+Vector2i(1,-1),paint[0])
			continue
		for i in range(-3,4):
			image.set_pixelv(root+Vector2i(i+1,0),SHADE)
		if tree:
			var c: Array = colors[cell%3]
			var h: int = 5+cell%3
			for y in h:
				var width := floori(y*.46)
				for x in range(-width,width+1):
					var level := 0 if y==h-1 or x>0 else (2 if x==-width and y<h-2 else 1)
					image.set_pixelv(root+Vector2i(x,y-h),c[level])
			image.set_pixelv(root+Vector2i(0,1),ROCKS[0])
		else:
			for y in 6:
				for x in range(-y,y+1):
					var level := 0 if y==5 else (3 if y<2 else (1 if x>0 else 2))
					image.set_pixelv(root+Vector2i(x,y-6),ROCKS[level])

# Draw the chart from visited diamonds. Its borders, labels and camera
# are separate overlays. Unknown ground has no texture or resource symbols.
static func veil(image:Image,s:Dictionary,extent:float,focus:Vector2) -> void:
	var box:=Rect2(Vector2.ZERO,PIXELS)
	# A diamond a little larger than the area nearest each point.
	var radius:=Vector2(.75,.6)*G.EDGE*scale_for(box,extent)
	var chart:=image.duplicate() as Image
	image.fill(Color("1d3946"))
	for cell in s.sight:
		var root:=pos(box,cell,extent,focus)
		var known:bool=s.sight[cell]>=0
		for y in range(maxi(0,ceili(root.y-radius.y)),mini(image.get_height(),floori(root.y+radius.y)+1)):
			var dx:=(1.-absf(y-root.y)/radius.y)*radius.x+.1
			var x0:=maxi(0,ceili(root.x-dx))
			var x1:=mini(image.get_width(),floori(root.x+dx)+1)
			if x1<=x0:continue
			if not known:
				image.blit_rect(chart,Rect2i(x0,y,x1-x0,1),Vector2i(x0,y))
			else:
				for x in range(x0,x1):image.set_pixel(x,y,chart.get_pixel(x,y).lerp(Color("264453"),.57))

func paper(on: CanvasItem, box: Rect2, s:Dictionary, focus:=Vector2.INF,reveal:=false) -> void:
	var region:int=s.options.get("landscape",0)
	var size:=G.Options.chart(s)
	var replace: bool = not terrain or current_seed!=s.seed or current_size!=size or current_region!=region or current_focus!=focus or painted!=s.get("terrain")
	if replace:
		current_seed=s.seed
		current_size=size
		current_region=region
		current_focus=focus
		painted=s.get("terrain")
		terrain=coast(s.seed,size,region,focus)
		relief(terrain,s,region,focus_scale(size,region,focus),focus)
	var signature := hash([s.land,s.stumps,s.get("sight",{}),reveal])
	if replace or features!=signature:
		features=signature
		var image: Image = terrain.duplicate()
		engrave(image,s.land,s.stumps,region,focus_scale(size,region,focus),focus)
		if s.has("sight") and not reveal:veil(image,s,focus_scale(size,region,focus),focus)
		texture=ImageTexture.create_from_image(image)
	var span := Vector2(PIXELS.x,box.size.y*PIXELS.x/box.size.x)
	# Centre crop or pad a few rows explicitly, with no change in horizontal scale.
	on.draw_texture_rect_region(texture,box,Rect2((PIXELS-span)*.5,span))

var revision := -1
var source
var border_lines := PackedVector2Array()

func boundary(on: CanvasItem, box: Rect2, town, large := false,focus:=Vector2.INF) -> void:
	if source!=town or revision!=town.revision:
		source=town
		revision=town.revision
		border_lines.clear()
		for cell in town.territory:
			var p := G.pos(cell)
			for i in G.FAN.size():
				var n: int = cell+G.FAN[i]
				if not town.territory.has(n) and town.s.land.has(n):
					border_lines.append(p+G.corner(i-1))
					border_lines.append(p+G.corner(i))
	if border_lines.is_empty():
		return
	var extent:=focus_scale(G.Options.chart(town.s),town.s.options.get("landscape",0),focus)
	var factor := scale_for(box,extent)
	var strokes:=border_lines
	if focus.is_finite():
		strokes=PackedVector2Array()
		var bounds:=Rect2(world_at(box,box.position,extent,focus),box.size/factor).grow(-3./factor)
		for j in range(0,border_lines.size(),2):
			for segment in visible(bounds,border_lines.slice(j,j+2)):
				if segment.size()>=2:strokes.append_array(PackedVector2Array([segment[0],segment[-1]]))
		if strokes.is_empty():return
	on.draw_set_transform(point(box,Vector2.ZERO,extent,focus),0,Vector2.ONE*factor)
	on.draw_multiline(strokes,Color("3a492ecc"),(4.0 if large else 2.4)/factor,true)
	on.draw_multiline(strokes,Color("ffea92"),(1.7 if large else 1.0)/factor,true)
	on.draw_set_transform(Vector2.ZERO)

static func camera(on, box: Rect2, large := false,focus:=Vector2.INF) -> void:
	var extent:=focus_scale(G.Options.chart(on.sim.s),on.sim.s.options.get("landscape",0),focus)
	var view: Vector2 = on.size * scale_for(box,extent)/on.game.magnification
	if on.game.Lens.turn%2:view=Vector2(2*view.y,.5*view.x)
	var area := Rect2(point(box,on.game.Lens.to_map(on.game.center),extent,focus)-view/2,view).intersection(box)
	if area.has_area():
		on.draw_rect(area, Color("fff9ccb0"), false, 1.5)
		if large:
			for side in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
				var p: Vector2 = area.get_center()-area.size*.5*side
				for d in [Vector2.RIGHT,Vector2.DOWN]:
					on.draw_line(p,p+side*d*9,on.IVORY,2.4)

static func compass(on, p: Vector2, scale := .55) -> void:
	on.draw_set_transform(p.round(),0,Vector2.ONE*scale)
	on.draw_circle(Vector2.ZERO,24,on.SHADOW)
	on.draw_arc(Vector2.ZERO,21,0,TAU,48,on.GOLD,1.3,true)
	for i in 8:
		var v := Vector2.from_angle(PI*i*.25)
		var a := v*.9
		var b := v.orthogonal()*(5 if i%2==0 else 3)
		var end := v*(28 if i%2==0 else 19)
		on.draw_colored_polygon(PackedVector2Array([a,a-b,end]),on.GOLD)
		on.draw_colored_polygon(PackedVector2Array([a,a+b,end]),on.BRASS)
	on.draw_circle(Vector2.ZERO,5,on.INK)
	on.draw_circle(Vector2.ZERO,3,on.GOLD)
	on.draw_set_transform(Vector2.ZERO)
	on.centered("N",Rect2(p.x-14,p.y-31*scale-19,28,21),14 if scale<1.0 else 16,on.IVORY)
