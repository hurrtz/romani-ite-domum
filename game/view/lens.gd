extends RefCounted

# Romani ite domum displays one island at a time. This is the active camera
# for its CanvasItems and stereo mix. No simulation code reads this state.
const G=preload("../core/grid.gd")
const Relief=preload("../core/relief.gd")
static var turn:=0

static func side(step:int) -> int:
	return G.side(step,turn)

static func pos(cell:int) -> Vector2:
	return G.pos(cell,turn)

static func project(p:Vector2) -> Vector2:
	return G.project(p,turn)

static func unproject(p:Vector2) -> Vector2:
	return G.unproject(p,turn)

static func pick(p:Vector2) -> int:
	return G.pick(p,turn)

static func nearest(s:Dictionary,screen:Vector2) -> int:
	if not s.has("rise"):return pick(screen)
	return G.pick(screen,turn,s.rise,Relief.SUMMIT)

static func point(line:Array,u:float) -> Vector2:
	return G.point(line,u,turn)

static func from_map(flat:Vector2) -> Vector2:
	return G.reorient(flat,turn)

static func to_map(flat:Vector2) -> Vector2:
	return G.reorient(flat,-turn)

static func lift(s:Dictionary,flat:Vector2) -> Vector2:
	return Relief.lift(s,flat,turn)

static func ground(s:Dictionary,cell:int) -> Vector2:
	return Relief.pos(s,cell,turn)

static func flatten(s:Dictionary,point:Vector2) -> Vector2:
	return Relief.flatten(s,point,turn)
