extends RefCounted

const Lens=preload("lens.gd")

const Relief=preload("../core/relief.gd")
const G=Relief.G

# A segment only changes slope at an x, y or x−y grid line in the
# triangulation. This keeps road surveys and paths tight to a terrace.
static func segment(s:Dictionary,a:Vector2,b:Vector2) -> PackedVector2Array:
	var p:=Lens.unproject(a)*Relief.SUBDIVISIONS
	var q:=Lens.unproject(b)*Relief.SUBDIVISIONS
	var u:=Vector3(p.x,p.y,p.x-p.y)
	var v:=Vector3(q.x,q.y,q.x-q.y)
	var splits:=[0.,1.]
	for axis in 3:
		for i in range(floori(minf(u[axis],v[axis]))+1,ceili(maxf(u[axis],v[axis]))):
			splits.append(inverse_lerp(u[axis],v[axis],i))
	splits.sort()
	var points:=PackedVector2Array()
	var last:=-1.
	for t in splits:
		if t-last>.0001:
			points.append(Lens.lift(s,a.lerp(b,t)))
			last=t
	return points

static func route(s:Dictionary,path:PackedVector2Array) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for i in range(1,path.size()):
		var part:=segment(s,path[i-1],path[i])
		if i>1:part.remove_at(0)
		points.append_array(part)
	return points

static func dashes(on:CanvasItem,path:PackedVector2Array,ink:Color,width:float,dash:float) -> void:
	var position:=0.
	for i in range(1,path.size()):
		var a:=path[i-1]
		var b:=path[i]
		var length:=a.distance_to(b)
		var heading:=a.direction_to(b)
		var cursor:=-fposmod(position,2*dash)
		while cursor<length:
			if cursor+dash>0.:
				on.draw_line(a+heading*maxf(0.,cursor),a+heading*minf(length,cursor+dash),ink,width)
			cursor+=2*dash
		position+=length

static func line(on:CanvasItem,s:Dictionary,from:int,to:int,color:Color,width:float,dash:float,outline:=Color.TRANSPARENT,thickness:=0.) -> void:
	var points:=segment(s,Lens.pos(from),Lens.pos(to))
	if thickness>0.:on.draw_polyline(points,outline,thickness,true)
	dashes(on,points,color,width,dash)
