extends RefCounted

const Lens = preload("lens.gd")

# Every now and then a gust crosses the island and the trees lean with
# it, one after the other. Between gusts they stand still. The wind
# follows the town's clock: it rests while the game is paused, and a
# reloaded town shows the same gust.
const EVERY := 26.
const LASTS := 5.5
const SPEED := 260.
# On the map, so that it turns with the view like the shadows.
const TOWARDS := Vector2(.91,.41)
# Sideways pixels per pixel of height at the strongest moment.
const LEAN := .055
const ROCKING := 1.7
# Three gusts in four are strong enough to notice.
const CALM := 64

# Baobabs hardly move, willows and palms give way most.
const GIVE := {11:.45, 10:1.3, 13:1.3, 5:1.15, 6:.8, 4:.8, 3:.8}

static func strength(island:int, gust:int) -> float:
	var n:=hash(Vector2i(island,gust))&255
	return 0. if n<CALM else lerpf(.55,1.,(n-CALM)/191.)

# How hard it blows at p in the view, 0 between two gusts.
static func force(island:int, p:Vector2, seconds:float) -> float:
	var clock:=seconds-Lens.to_map(p).dot(TOWARDS)/SPEED
	var gust:=floori(clock/EVERY)
	var age:=clock-gust*EVERY
	if age>=LASTS:return 0.
	var swell:=sin(PI*age/LASTS)
	return strength(island,gust)*swell*swell

# The same way on the screen: right of the first view, left of the third.
static func heading() -> Vector2:
	return Lens.from_map(TOWARDS)

# How far a tree rooted at p leans now, as a shear.
static func lean(island:int, p:Vector2, seconds:float, tree:int, species:int) -> float:
	var push:=force(island,p,seconds)
	if not push:return 0.
	var way:=heading().x/TOWARDS.x
	var age:=fposmod(seconds-Lens.to_map(p).dot(TOWARDS)/SPEED,EVERY)
	var phase:=(hash(tree)&63)*TAU/256.
	return way*LEAN*push*GIVE.get(species,1.)*(.6+.4*sin(age*TAU/ROCKING+phase))

# Hand the gusts around this moment to a shader that includes
# wind.gdshaderinc. The first is the one before the last.
static func tell(material:ShaderMaterial, island:int, seconds:float) -> void:
	var first:=floori(seconds/EVERY)-1
	material.set_shader_parameter("forces",Vector4(strength(island,first),strength(island,first+1),
		strength(island,first+2),strength(island,first+3)))
	material.set_shader_parameter("since",seconds-first*EVERY)
	material.set_shader_parameter("pace",Vector3(EVERY,LASTS,SPEED))
	material.set_shader_parameter("towards",TOWARDS)
