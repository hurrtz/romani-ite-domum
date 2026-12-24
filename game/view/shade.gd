extends CanvasGroup

# The shadows on the ground, between the roads and all that stands there.
# They follow the sun of the same clock as the light in weather.gd.
const G:=preload("../core/grid.gd")
const Calendar:=preload("../core/calendar.gd")
const Lens:=preload("lens.gd")
const Frames:=preload("frames.gd")
const Bodies:=preload("../art/bodies.gd")
const STRIDE:=preload("../art/sockets.gd").STRIDE

# The sun rises before the first bell and is down when it is dark.
const RISE:=.86
const SET:=.62
const DAYLIGHT:=1.+SET-RISE
# A warm southern sky: never straight overhead, lower in winter.
const SOUTH:=.8
# In spells of the calendar, eight to a year.
const MIDWINTER:=7.
# A shadow grows no longer than this many times the height.
const LONGEST:=1.75
const TONE:=Color(.05,.075,.16,.46)
# The picture foreshortens a height by the cosine of its 30 degree view.
const UPRIGHT:=.866

var reach:=Vector2.ZERO
var across:=Vector2.RIGHT
var strength:=0.
var bodies:=Node2D.new()
var figures:=Node2D.new()
static var _meshes:={}

func _init() -> void:
	fit_margin=0.
	clear_margin=0.
	material=ShaderMaterial.new()
	material.shader=preload("shade.gdshader")
	bodies.material=ShaderMaterial.new()
	bodies.material.shader=preload("shade_body.gdshader")
	figures.material=ShaderMaterial.new()
	figures.material.shader=preload("shade_figure.gdshader")
	add_child(bodies)
	add_child(figures)

# Where the tip of a pole one unit high throws its shadow, east and north
# on the ground. At the equinox that tip runs along a straight line from
# west to east; it lies farther north in winter.
static func tip(seconds:float,year:=Calendar.ALIKE) -> Vector2:
	var noon:=SOUTH+.3*cos(TAU*(Calendar.turn(year,seconds)-MIDWINTER)/Calendar.SPELLS)
	var hour:=height(seconds)
	if hour.y<=0.:return Vector2.ZERO
	var v:=Vector2(-hour.x/hour.y*1.2,noon)
	return v/pow(1.+pow(v.length()/LONGEST,4.),.25)

# The sun on its arc: from 1 in the east to -1 in the west, and its height.
static func height(seconds:float) -> Vector2:
	var u:=fposmod(seconds/Calendar.DAY-RISE,1.)/DAYLIGHT
	return Vector2(cos(PI*u),sin(PI*u)) if u<1. else Vector2(0,-1)

func refresh(seconds:float,night:float,rain:float,area:Rect2,year:=Calendar.ALIKE) -> void:
	var hour:=height(seconds)
	strength=smoothstep(.0,.3,hour.y)*(1.-night)*(1.-.8*rain)
	visible=strength>.02
	RenderingServer.canvas_item_clear(bodies.get_canvas_item())
	RenderingServer.canvas_item_clear(figures.get_canvas_item())
	if not visible:return
	var v:=tip(seconds,year)
	var way:=G.spin(Vector2(v.x,-v.y),Lens.turn)
	reach=Vector2(way.x,way.y*G.SQUASH)/UPRIGHT
	# A figure turns its full width to the sun.
	var side:=G.spin(Vector2(v.y,v.x).normalized(),Lens.turn)
	across=Vector2(side.x,side.y*G.SQUASH)
	bodies.material.set_shader_parameter("reach",reach)
	material.set_shader_parameter("tone",Color(TONE,TONE.a*strength))
	for item in [bodies,figures]:
		RenderingServer.canvas_item_set_custom_rect(item.get_canvas_item(),true,area)

# The body of one building, up to a height while it is being built.
func building(face:int,id:int,flip:bool,at:Vector2,limit:=INF) -> void:
	if not visible:return
	var mesh:=body(face*STRIDE+id,flip,limit)
	if mesh:RenderingServer.canvas_item_add_mesh(bodies.get_canvas_item(),mesh.get_rid(),Transform2D(0.,at))

# A standing picture, laid down about its foot.
func figure(texture:Texture2D,box:Rect2,source:Rect2,foot:Vector2,plane:Transform2D) -> void:
	if not visible:return
	var base:=plane*foot
	plane.origin-=base
	var item:=figures.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(item,Transform2D(across,-reach,base)*plane)
	RenderingServer.canvas_item_add_texture_rect_region(item,box,texture.get_rid(),source)

# Something that lies on the ground: its own outline, moved away from the
# sun by the little height it has.
func low(texture:Texture2D,box:Rect2,source:Rect2,height:float,plane:Transform2D) -> void:
	if not visible:return
	var item:=figures.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(item,Transform2D(0.,reach*height)*plane)
	RenderingServer.canvas_item_add_texture_rect_region(item,box,texture.get_rid(),source)

static func body(index:int,flip:bool,limit:float) -> ArrayMesh:
	var level:=-1 if limit==INF else ceili(limit/8.)
	var key:=Vector3i(index,int(flip),level)
	if not _meshes.has(key):_meshes[key]=solid(index,flip,INF if level<0 else level*8.)
	return _meshes[key]

# Join neighbouring columns: a wall in front and behind, two roof slopes
# and the ground. The outline of all of them together is the shadow.
static func solid(index:int,flip:bool,limit:float) -> ArrayMesh:
	var data:=Marshalls.base64_to_raw(Bodies.BODIES[index])
	if data.is_empty():return null
	var rings:=[]
	for i in (data.size()-1)/3:
		var x:float=(data[0]-128+i+.5)*Bodies.STEP
		if flip:x=-x
		var front:float=data[1+3*i]-128.
		var back:float=data[2+3*i]-128.
		var ridge:=minf(data[3+3*i],limit)
		var eaves:=minf(.62*data[3+3*i],limit)
		rings.append([Vector3(x,front,0),Vector3(x,front,eaves),Vector3(x,(front+back)*.5,ridge),
			Vector3(x,back,eaves),Vector3(x,back,0)])
	var points:=PackedVector2Array()
	var heights:=PackedVector2Array()
	var add:=func(corners:Array) -> void:
		for v in corners:
			points.append(Vector2(v.x,v.y))
			heights.append(Vector2(v.z,0))
	for n in rings.size():
		var a:Array=rings[n]
		for i in range(1,4):add.call([a[0],a[i],a[i+1]])
		if n==0:continue
		var b:Array=rings[n-1]
		for i in 5:
			var j:=(i+1)%5
			add.call([a[i],b[i],b[j],a[i],b[j],a[j]])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=heights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
