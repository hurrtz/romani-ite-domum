extends Node2D

const SKY = preload("../art/horizon.png")
const CLIFF = preload("../art/headland.png")
const BLUFF = preload("../art/bluff.png")
const PAIR = preload("../art/travellers.png")
const TIDE = preload("tide.gdshader")
const Fleet = preload("fleet.gd")
const REGION := Rect2(1,1,1120,528)
const FRAME := Vector2(208,144)
var surface := ShaderMaterial.new()
var clock := 0.0

func _ready() -> void:
	var water := Sprite2D.new()
	water.centered = false
	water.texture = SKY
	water.region_enabled = true
	water.region_rect = REGION
	surface.shader = TIDE
	water.material = surface
	water.show_behind_parent = true
	add_child(water)

func render(view: Vector2, seconds: float) -> void:
	clock = seconds
	surface.set_shader_parameter("seconds",seconds)
	scale = Vector2.ONE*maxf(2.0,maxf(view.x/REGION.size.x,view.y/REGION.size.y))
	position = ((view-REGION.size*scale)*.5).floor()
	queue_redraw()

func sail(at: Vector2, size: float, culture: int, type: int, side: int, phase: float) -> void:
	var source := Rect2(Vector2(int(phase*6)%8,type*2)*Fleet.FRAME,Fleet.FRAME)
	var boat: Texture2D = Fleet.FLEETS[culture]
	var tide := Vector2(sin(phase*.54)*1.8,sin(phase*1.53)*1.4)*size
	var p := (at+tide).round()
	draw_set_transform(p,0,Vector2(side,1)*size)
	Fleet.reflection(self,boat,source,phase,.91)
	for i in 12:
		var u := fposmod((i*15.0+clock*5),86)-43.0
		draw_line(Vector2(u,-.24*u+4),Vector2(u+5,-.24*u+4),Color("ffbb736a"))
	draw_set_transform(p,sin(phase*1.57)*.022,Vector2(side,1)*size)
	draw_texture_rect_region(boat,Rect2(-Fleet.PIVOT,Fleet.FRAME),source,Color("ffdfc7"))
	draw_set_transform(Vector2.ZERO)

func mill(at: Vector2, radius: float, turn: float) -> void:
	# Pixel steps stay crisp even at the small scale of the distant roofs.
	for i in 4:
		var axis := Vector2.from_angle(turn+i*PI*.5)
		var chord := axis.orthogonal()
		for j in int(radius):
			var k := at+axis*j
			draw_rect(Rect2(k.round(),Vector2.ONE*1.5),Color("281931"))
			if j>=4 and j<radius-1:
				var count := 3 if radius>18 else 2
				for shift in count:
					var v := k+chord*(1.9+shift)
					draw_rect(Rect2(v.round(),Vector2.ONE),Color("f7ad5d") if j%4 else Color("913b3e"))
	draw_circle(at,2.6,Color("331731"))
	draw_circle(at-Vector2(.6,.5),1.6,Color("eb8438"))

func gull(at: Vector2, phase: float, span: int) -> void:
	var flap := sin(phase*6.1)*.6+.54
	var fold := maxf(-.66,flap-.83)
	var tone := Color("473354")
	for side in [-1,1]:
		var elbow := (at+Vector2(side*span*.54,-flap*span*.55)).round()
		var end := (at+Vector2(side*span,-fold*span)).round()
		draw_line(at.round(),elbow,tone,1.6)
		draw_line(elbow,end,tone,1.1)
		draw_line(elbow-Vector2.DOWN,end-Vector2.DOWN,Color("ffd6a2"),1.0)

func lantern() -> void:
	var p := Vector2(770,109)
	var strength := .5+.5*cos(clock*1.34)
	for i in 5:
		draw_circle(p,12+i*4,Color(1.0,.67,.22,.022+strength*.029))
	draw_circle(p+Vector2(7*sin(clock*1.34),0),6,Color(1.0,.96,.58,.21+.58*strength))
	for x in 35:
		var y := 58+roundf(sin(clock*4-x*.23)*2+x*.08)
		var h := 12-maxi(x-21,0)*.62
		draw_rect(Rect2(771+x,y,1,roundf(h)),Color("d73d21") if x%17<12 else Color("af2826"))
		draw_rect(Rect2(771+x,y,1,1),Color("ffbb43"))
		if x<12:
			draw_rect(Rect2(771+x,y+10,1,1),Color("fc9143"))

func _draw() -> void:
	draw_texture_rect_region(CLIFF,Rect2(Vector2.ZERO,REGION.size),REGION)
	mill(Vector2(463,211),18,.54+clock*.46)
	mill(Vector2(859,204),22,1.15+clock*.39)
	lantern()
	for i in 5:
		var t := clock+i*1.97
		var point := Vector2(fposmod(626+clock*17+i*17,1150)-16,133+sin(t*.72)*5+sin(clock*.2)*22+i%3*9)
		gull(point,t,5+i%3)
	sail(Vector2(638,264),.26,3,Fleet.Stage.TRADER,-1,clock+2)
	sail(Vector2(826,348),.55,2,Fleet.Stage.MOORED,-1,clock+3.1)
	sail(Vector2(562+19*sin(clock*.095),337-cos(clock*.29)*2),.86,0,Fleet.Stage.TRADER,1,clock)
	draw_texture_rect_region(BLUFF,Rect2(Vector2.ZERO,REGION.size),REGION)
	var f := int(clock*6)%16
	var source := Rect2(Vector2(f%8,floorf(f/8.0))*FRAME,FRAME)
	draw_texture_rect_region(PAIR,Rect2(Vector2(626,314),FRAME),source)
