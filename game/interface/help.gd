extends "page.gd"

# What a building is for, in a few words.
var kind:=""

func begin(words:Array) -> void:
	kind=words[1]

func title() -> String:
	return Book.NAMES[kind]

func size(on) -> Vector2:
	return Vector2(288,64+on.height_of(Book.DESCRIPTIONS[kind],288,16))

func draw(on) -> void:
	on.thumb(kind,sim.s.culture,at(144,26))
	on.lines(Book.DESCRIPTIONS[kind],at(0,0).x,at(0,76).y,288,16,on.INK,0.,on.C)
