extends RefCounted

const Pen=preload("brush.gd")
const Sheet=preload("../art/equipment.gd")
const TOOLS=preload("../art/instruments.png")
const LONG:=["spade","rake","crook","rod","pick","saw","bow","hoe","paddle","ladle","pipes","sickle","billhook","beater","fork","dyestick","mattock"]

static func icon(on: CanvasItem, key: String, point: Vector2, width:=32., left:=false) -> void:
	var index:=Sheet.KEYS.find(key)
	if index<0: return
	var span:=Vector2.ONE*width
	var source:=Vector2(index%Sheet.ROW,floori(float(index)/Sheet.ROW))*Sheet.TILE
	var size:=Vector2.ONE*Sheet.TILE
	var target:=Rect2((point-span*.5).round(),span)
	if left: target.size.x=-target.size.x
	on.draw_texture_rect_region(TOOLS,target,Rect2(source,size))

# Put the tool through the actual palm, then repaint the glove over it.
# Long handles project over a shoulder while the shorter pieces ride at
# the waist. The empty trip to the Hall never carries the future tool.
static func carry(on, culture: int, role: int, direction: int, frame: int, kit: String, point: Vector2) -> void:
	var left:=bool(direction&1)
	Pen.Frames.small(on,point.round())
	var palm: Vector2=(Pen.Hands.LADEN_REAR if direction&2 else Pen.Hands.LADEN)[frame]*Vector2(-1 if left else 1,1)
	var reach:=Vector2(-2 if left else 2,-2)
	var size:=17.
	if kit in LONG:
		size=26.
		reach=Vector2(-3 if left else 3,-4)
	elif kit in ["shield","basket","bellows","pail","mould","type","lute","ingot"]:
		size=20.
	icon(on,kit,point+palm+reach,size,left)
	if direction&2 and kit not in LONG:
		# Seen from behind the hands are ahead of the body, which covers what they hold.
		Pen.person(on,culture,role,direction,Pen.Pose.LADEN,frame,point)
		Pen.Frames.full(on)
		return
	var patch:=Rect2(palm-Vector2(1,2),Vector2(3,4))
	Pen.Frames.patch(on,Pen.PEOPLE[culture],Pen.body(role,direction,Pen.Pose.LADEN,frame),point,patch)
	Pen.Frames.full(on)
