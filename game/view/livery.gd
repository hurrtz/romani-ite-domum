extends RefCounted

# The colours of the towns in a battle for the land. Two of them may belong
# to the same people, and two peoples have flags much alike, so each town ties
# a streamer of its own colour to every flagstaff and border stone.
const Pen=preload("brush.gd")
const Frontier=preload("../core/frontier.gd")
const INK:=Color("2e1c2b")
const CELL:=Vector2i(32,20)
const FRAMES:=8
const LONG:=25
# Two pixels of the ribbon to one of the ground.
const UNIT:=.5
# Where it is tied to a flagstaff: under the cloth.
const TIED:=Vector2(1,-13)
static var _sheet:ImageTexture

# Seat 0 is the player.
static func colour(seat:int) -> Color:
	return Color(Frontier.COLOURS[posmod(seat,Frontier.COLOURS.size())])

# Whether this town shares its land with others, now or until a while ago.
static func worn(s:Dictionary) -> bool:
	return s.has("foes") or s.has("seat")

static func seat(s:Dictionary) -> int:
	return s.get("seat",0)

# A swallow-tailed ribbon in eight pictures of one wave, as the flags have.
static func sheet() -> ImageTexture:
	if _sheet:return _sheet
	var count:=Frontier.COLOURS.size()
	var art:=Image.create(CELL.x*FRAMES,CELL.y*count,false,Image.FORMAT_RGBA8)
	for row in count:
		var plain:=colour(row)
		var tones:=[plain.darkened(.34),plain,plain.lightened(.34)]
		for f in FRAMES:
			var cloth:={}
			for x in LONG:
				var u:=float(x)/LONG
				var phase:=TAU*(x/18.-f/float(FRAMES))
				var middle:=10.+2.2*u*sin(phase)+1.2*u
				var half:=4.2-.9*u
				var tail:=maxf(0.,(u-.72)/.28)*half
				for y in range(roundi(middle-half),roundi(middle+half)):
					if absf(y+.5-middle)<tail:continue
					var slope:=cos(phase)*minf(1.,u*3.)
					cloth[Vector2i(x,y)]=tones[0 if slope<-.45 else 2 if slope>.5 else 1]
			for p in cloth:
				for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var at:Vector2i=p+d+Vector2i(2,0)
					if not cloth.has(p+d):art.set_pixelv(at+Vector2i(f*CELL.x,row*CELL.y),INK)
			for p in cloth:art.set_pixelv(p+Vector2i(2+f*CELL.x,row*CELL.y),cloth[p])
	_sheet=ImageTexture.create_from_image(art)
	return _sheet

static func ribbon(on:CanvasItem,seat:int,frame:int,at:Vector2,scale:=1.) -> void:
	var box:=Rect2((at-Vector2(2,10)*UNIT*scale).round(),Vector2(CELL)*UNIT*scale)
	on.draw_texture_rect_region(sheet(),box,Rect2(Vector2(posmod(frame,FRAMES)*CELL.x,seat*CELL.y),Vector2(CELL)))

# On a flag whose pole stands at `foot`, moving with its cloth.
static func on_flag(on:CanvasItem,seat:int,frame:int,foot:Vector2,scale:=1.) -> void:
	ribbon(on,seat,frame,foot+TIED*scale,scale)

# A thin staff in the cap of a border stone.
const CAP:=-16.
const STAFF:=9.
static func on_stone(on:CanvasItem,seat:int,frame:int,foot:Vector2) -> void:
	var top:=(foot+Vector2(1,CAP-STAFF)).round()
	on.draw_rect(Rect2(top-Vector2(1,0),Vector2(2,STAFF+1.)),INK)
	on.draw_rect(Rect2(top-Vector2(.5,-1.),Vector2(1,STAFF)),Color("b98455"))
	on.draw_rect(Rect2(top-Vector2(1,1.5),Vector2(2,2)),Color("f1c45a"))
	ribbon(on,seat,frame,top+Vector2(1,3.5))
