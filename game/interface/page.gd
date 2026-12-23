extends RefCounted

# What stands inside a window. The window belongs to the manager
# (hud.gd); a page knows its subject, its size and how to draw itself.
# A command that starts with a full stop comes back to act().

const Lens=preload("../view/lens.gd")
const Pen=preload("../view/brush.gd")
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Trades=preload("../core/trades.gd")
const Watch=preload("../core/garrison.gd")

var game
var key:=""
# The place on the island the window is about, or -1.
var cell:=-1
# Where the contents were last drawn.
var box:=Rect2()
var sim:
	get:return game.shown()

func begin(words:Array) -> void:
	if words.size()>1 and words[1].is_valid_int():cell=int(words[1])

func title() -> String:
	return ""

func size(_on) -> Vector2:
	return Vector2(224,128)

func draw(_on) -> void:
	pass

# The subject has left the island, so its window goes too.
func gone() -> bool:
	return false

# The clock stands still while such a window is open.
func halts() -> bool:
	return false

func act(_words:Array) -> void:
	pass

func wheel(_step:int) -> void:
	pass

func close() -> void:
	game.hud.close(key)

# Orders are given on one's own island and while it is not lost.
func may_order() -> bool:
	return not game.read_only()

func at(x:float,y:float) -> Vector2:
	return box.position+Vector2(x,y)

func area(x:float,y:float,w:float,h:float) -> Rect2:
	return Rect2(box.position+Vector2(x,y),Vector2(w,h))
