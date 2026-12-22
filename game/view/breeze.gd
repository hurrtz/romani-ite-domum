extends RefCounted

# Every now and then a gust crosses the island and the trees lean with
# it, one after the other. Between gusts they stand still. The wind
# follows the town's clock: it rests while the game is paused, and a
# reloaded town shows the same gust.
const EVERY := 26.
const LASTS := 5.5
const SPEED := 260.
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

# How far a tree rooted at p leans now, as a shear.
static func lean(island:int, p:Vector2, seconds:float, tree:int, species:int) -> float:
	var clock:=seconds-p.dot(TOWARDS)/SPEED
	var gust:=floori(clock/EVERY)
	var age:=clock-gust*EVERY
	if age>=LASTS:return 0.
	var force:=strength(island,gust)
	if not force:return 0.
	var swell:=sin(PI*age/LASTS)
	var phase:=(hash(tree)&63)*TAU/256.
	return LEAN*force*GIVE.get(species,1.)*swell*swell*(.6+.4*sin(age*TAU/ROCKING+phase))
