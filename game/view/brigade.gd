extends "../core/workplaces.gd"

const Pen = preload("brush.gd")
const PEOPLE = preload("../art/builders_atlas.gd")
const CAST := [6,1,10,4,13,7]
const TRADES := Trades.BUILD

static func facing(v: Vector2) -> int:
	return int(v.x<0)+2*int(v.y<0)

static func pose(culture: int, role: int, direction: int, frame: int, still: bool) -> int:
	return culture*PEOPLE.PER_BANK+(role*4+direction)*16+(8 if still else 0)+frame%8

static func draw(on, pos: Vector2, frame: int) -> void:
	on.draw_line(pos-Vector2(5,0),pos+Vector2(5,0),Color("35243370"),3)
	Pen.Frames.draw(on,PEOPLE,frame,pos)

static func wait_at(on, p: Vector2, data: Dictionary, role: int) -> void:
	var dest := post(data.row,role)
	var frame := 0 if data.paused else floori(on.elapsed*3.1)+role*3
	on.staff.place(CAST[role],p+dest)
	draw(on,p+dest,pose(data.culture,role,int(dest.x>0),frame,true))
