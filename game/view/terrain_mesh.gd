extends MeshInstance2D

const G=preload("../core/grid.gd")
const Relief=preload("../core/relief.gd")
const SUB:=Relief.SUBDIVISIONS
var water:=0
var samples:Image
var heights:ImageTexture
var state:Dictionary
var last_soil:={}
var last_levelled:={}
var signature:=-1
var version:=0
var tree_line:=28.
var kinds:Image
var kinds_map:ImageTexture

# A shared vertex at every third of a plot. Extend the outer, sea-level
# ring past the largest window instead of subdividing the deep ocean.
func grid(radius:int) -> void:
	water=radius*SUB+1
	var dim:=2*water+1
	var points:=PackedVector2Array()
	var coords:=PackedVector2Array()
	var faces:=PackedInt32Array()
	points.resize(dim*dim)
	coords.resize(points.size())
	faces.resize(6*(dim-1)*(dim-1))
	var key:=0
	for j in dim:
		var y:=j-water
		if absi(y)==water:y=signi(y)*SUB*230
		for i in dim:
			var x:=i-water
			if absi(x)==water:x=signi(x)*SUB*230
			var a:=i+j*dim
			points[a]=G.project(Vector2(x,y)/SUB)
			coords[a]=(Vector2(i,j)+Vector2(.5,.5))/dim
			if i==dim-1 or j==dim-1:continue
			faces[key]=a
			faces[key+1]=a+1
			faces[key+2]=a+1+dim
			faces[key+3]=a
			faces[key+4]=a+1+dim
			faces[key+5]=a+dim
			key+=6
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=faces
	var strata:=ArrayMesh.new()
	strata.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh=strata
	samples=Image.create(dim,dim,false,Image.FORMAT_RGBAF)
	heights=ImageTexture.create_from_image(samples)
	material.set_shader_parameter("height_map",heights)

# R contains the true height and G the share worked with a shovel.
# B holds the untouched height so excavation leaves bedrock at the rim.
func update_site(s:Dictionary,cell:int) -> void:
	var p:=Vector2i(G.offset(cell))*SUB+Vector2i.ONE*water
	var work:PackedByteArray=s.earth.get(cell,PackedByteArray())
	for k in 9:
		var level:=Relief.vertex(s,cell,k)
		var amount:=0. if work.is_empty() else work[k]/255.
		var sample_point:=p+Vector2i(k%3-1,floori(k/3.)-1)
		samples.set_pixelv(sample_point,Color(level,amount,s.rise[cell],1.))

# Terrain codes per triangle for the shader: R the right triangle of a
# lattice cell (Terrain face 2*cell), G the left one (2*cell+1).
func paint(s:Dictionary) -> void:
	if not kinds:
		kinds=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_RG8)
		kinds_map=ImageTexture.create_from_image(kinds)
		material.set_shader_parameter("ground_map",kinds_map)
	var data:PackedByteArray=s.get("terrain",PackedByteArray())
	if data.size()==2*G.COUNT:
		kinds.set_data(G.SIDE,G.SIDE,false,Image.FORMAT_RG8,data)
	else:
		kinds.fill(Color8(1,1,0))
	kinds_map.update(kinds)

func refresh(s:Dictionary) -> void:
	var stamp:=hash([s.earth,s.get("levelled",{})])
	if not is_same(state,s):
		state=s
		var radius:=mini(G.CENTER-1,ceili(17.76*G.Options.scale_of(s)/G.RISE)+2)
		if water!=radius*SUB+1:grid(radius)
		samples.fill(Color(0,0,0,0))
		var top:=0
		for cell in s.land:
			top=maxi(top,s.rise[cell])
			update_site(s,cell)
		tree_line=clampf(top*.57,18.,34.)
		material.set_shader_parameter("tree_line",tree_line)
		paint(s)
	elif stamp==signature:
		return
	else:
		for cell in s.earth:
			if s.earth[cell]!=last_soil.get(cell):update_site(s,cell)
		for cell in last_soil:
			if not s.earth.has(cell):update_site(s,cell)
		# A levelled point moves the shared samples of all six neighbours.
		for cell in s.get("levelled",{}):
			if last_levelled.get(cell)==s.levelled[cell]:continue
			for k in Relief.OFFSETS:
				if s.land.has(cell+k):update_site(s,cell+k)
	signature=stamp
	last_soil=s.earth.duplicate(true)
	last_levelled=s.get("levelled",{}).duplicate()
	heights.update(samples)
	version+=1
