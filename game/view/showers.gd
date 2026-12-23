extends MultiMeshInstance2D

# Rain and snow. Each tile of the ground has its own drops, so they stay
# with the island while the view moves over it.
const Breeze:=preload("breeze.gd")
const TILE:=512.
const DROPS:=900
const MOST:=128

var covered:=Rect2i()

# Rectangles that only carry their number; the shader puts them in place.
static func quads(count:int) -> ArrayMesh:
	var points:=PackedVector2Array()
	var corners:=PackedVector2Array()
	var faces:=PackedInt32Array()
	for i in count:
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			points.append(Vector2(i,0))
			corners.append(corner)
		for k in [0,1,2,0,2,3]:faces.append(4*i+k)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=corners
	arrays[Mesh.ARRAY_INDEX]=faces
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

static func tiles(count:int,most:int) -> MultiMesh:
	var result:=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_2D
	result.use_custom_data=true
	result.mesh=quads(count)
	result.instance_count=most
	result.visible_instance_count=0
	return result

# One instance for every tile that touches the area.
static func cover(patches:MultiMesh,area:Rect2,size:Vector2,before:Rect2i) -> Rect2i:
	var first:=Vector2i((area.position/size).floor())
	var last:=Vector2i((area.end/size).floor())
	var now:=Rect2i(first,last-first+Vector2i.ONE)
	if now==before:return before
	var n:=0
	for y in now.size.y:
		for x in now.size.x:
			if n==patches.instance_count:break
			var tile:=now.position+Vector2i(x,y)
			patches.set_instance_transform_2d(n,Transform2D(0.,Vector2(tile)*size))
			patches.set_instance_custom_data(n,Color(tile.x,tile.y,0,0))
			n+=1
	patches.visible_instance_count=n
	return now

func _init() -> void:
	multimesh=tiles(DROPS,MOST)
	material=ShaderMaterial.new()
	material.shader=preload("showers.gdshader")

# amount: how much falls, 0 to 1. thinning: fewer when seen from far away.
func refresh(town,seconds:float,area:Rect2,amount:float,cycle:Vector2,snow:bool,light:Color,bearing:Vector4,scale_now:float) -> void:
	visible=amount>.01
	if not visible:return
	covered=cover(multimesh,area.grow(60),Vector2(TILE,TILE),covered)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,area)
	Breeze.tell(material,town.s.seed,seconds)
	material.set_shader_parameter("bearing",bearing)
	material.set_shader_parameter("moment",cycle.y)
	material.set_shader_parameter("spell",int(cycle.x)%4096)
	material.set_shader_parameter("amount",amount*(1. if snow else .62)*clampf(scale_now*.6,.35,1.))
	material.set_shader_parameter("snow",snow)
	material.set_shader_parameter("light",Vector3(light.r,light.g,light.b))
