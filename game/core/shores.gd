extends RefCounted

# A profile describes smooth additions and inlets in grid coordinates.
# Each part stores its centre and two radii. A negative x radius cuts water.
# Use the same ordered parts for the paper chart, sea lanes and land shader.
enum Region { MEADOW, FJORDS, SAVANNA, WETLANDS, STRAIT }
const NAMES := ["Meadow","Fjords","Savanna","Wetlands","Strait"]
const DESCRIPTIONS := [
	"Flowering grassland and sheltered sandy beaches.",
	"Deep inlets through a forest of dark firs.",
	"Golden grass, red stone and spreading thorn trees.",
	"Green channels fringed by trailing willow branches.",
	"Long headlands overlooking the open sea."
]
const LIMIT := 8

static func profile(number: int, options: Dictionary) -> PackedVector4Array:
	var region:int=options.get("landscape",Region.MEADOW)
	if region==Region.MEADOW:return PackedVector4Array()
	var a:float=(number%1499)*.113
	var x:=cos(a)
	var y:=sin(a*1.77)
	var z:=sin(a*.71)
	var k:float=1. if options.has("opponents") else options["size"]-1
	var parts:=PackedVector4Array()
	match region:
		Region.FJORDS:
			# Fingers of water drive in from three directions. The wider
			# shoulders keep the two outer headlands joined to the island.
			parts.append(Vector4(-8-k*1.6,-7+x,6.6+k,5.3+k))
			parts.append(Vector4(-8-k*1.5,4+y,6.7+k,5.8+k))
			parts.append(Vector4(-15,-3+x,-9.0,1.85+z*.24))
			parts.append(Vector4(-15.8,4.1+y,-8.7,1.85-x*.25))
			parts.append(Vector4(1.7+x,-15,-2.14-y*.3,8.35+z*.32))
			parts.append(Vector4(-3.1+y,15,-1.8,7.7))
		Region.SAVANNA:
			# A broad plateau with two exposed flanks and a scalloped gulf.
			parts.append(Vector4(-4+x,-8.6-k*1.7,8.4+k,5.9+k*.7))
			parts.append(Vector4(-8-k*1.4,1+y,6.9+k,8+k))
			parts.append(Vector4(5+z,6+k,4.6+k*.7,6.1+k*.9))
			parts.append(Vector4(-4+x,14,-7.2,7.42+y*.4))
			parts.append(Vector4(-17+y,-6+x,-5.7,5.6+z))
			parts.append(Vector4(12+z,-10,-6,5.5+x))
		Region.WETLANDS:
			# Broad shelves separated by rounded, shallow tidal creeks.
			parts.append(Vector4(-5.4+x,6.4+k,6.8+k,5.3+.95*k))
			parts.append(Vector4(6+z,-6.8-k,5.1+k,5.6+k))
			parts.append(Vector4(-11.5-k,-3.3+y,4.8+k,7+k))
			parts.append(Vector4(-13,-1.4+z,-6.7,2.4+x*.4))
			parts.append(Vector4(-4.2+x,-13,-2.88,6.6+y*.5))
			parts.append(Vector4(4.2+y*.64,-12.3,-1.96,4.48+x*.25))
			parts.append(Vector4(-6+x,13,-2.2,7.4+y*.55))
			parts.append(Vector4(1.1+y,13,-2.1,6.46))
		Region.STRAIT:
			# Open water between two long capes facing the western horizon.
			parts.append(Vector4(-9-k*1.2,-6.55+y,7.3+k,4.4+x*.61))
			parts.append(Vector4(-8.1-k,6.9+x,7.42+k,4.31+z*.5))
			parts.append(Vector4(-15,y*.37,-9.0,4.55+z*.4))
			parts.append(Vector4(8+y,-9,-5.4,5.2+x))
			parts.append(Vector4(5.1+x,13,-5.6,6+y))
			parts.append(Vector4(-2+x,-16,-7.4,5.6+z))
	return parts

static func shape(p: Vector2, height: float, pieces: PackedVector4Array) -> float:
	var level:=height
	for q in pieces:
		var w:=absf(q.z)
		var d:=Vector2((p.x-q.x)/w,(p.y-q.y)/q.w).length()
		var value:float=(1.0-d)*minf(w,q.w)
		if q.z>0:
			var taper:=maxf(0,1.9-absf(value-level))
			level=maxf(level,value)+taper*taper/7.6
		else:
			var taper:=maxf(0,1.1-absf(value+level))
			level=minf(level,-value)-taper*taper/4.4
	# Let the headlands fall away on either side of the eastern entrance.
	# Avoid enclosing a slice of land on the far side of the harbour.
	var promontory:=minf(9.8-p.x,16.3-p.x*.88+p.y*.9)
	var edge:=maxf(.0,2.4-absf(promontory-level))
	return minf(level,promontory)-edge*edge/9.6
