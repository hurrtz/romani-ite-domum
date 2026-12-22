extends RefCounted

const Pen=preload("brush.gd")
const LONG:=["spade","rake","crook","rod","pick","saw","bow","hoe","paddle","ladle","pipes","sickle","billhook","beater","fork","dyestick","mattock"]

static func icon(on: CanvasItem, key: String, point: Vector2, width:=32., left:=false) -> void:
	Pen.tool(on,key,point,width,left)

# Put the tool through the actual palm, then repaint the glove over it.
# Long handles project over a shoulder while the shorter pieces ride at
# the waist. The empty trip to the Hall never carries the future tool.
static func carry(on, culture: int, role: int, direction: int, frame: int, kit: String, point: Vector2) -> void:
	Pen.Frames.small(on,point.round())
	var palm:=Pen.palm(culture,role,direction,frame)
	var left:=palm.x<0
	var reach:=Vector2(-2 if left else 2,-2)
	var size:=17.
	if kit in LONG:
		size=26.
		reach=Vector2(-3 if left else 3,-4)
	elif kit in ["shield","basket","bellows","pail","mould","type","lute","ingot"]:
		size=20.
	icon(on,kit,point+palm+reach,size,left)
	if Pen.Face.rear(direction) and kit not in LONG:
		# Seen from behind the hands are ahead of the body, which covers what they hold.
		Pen.person(on,culture,role,direction,Pen.Pose.LADEN,frame,point)
		Pen.Frames.full(on)
		return
	var patch:=Rect2(palm-Vector2(1,2),Vector2(3,4))
	Pen.Frames.patch(on,Pen.sheet(culture,role),Pen.body(role,direction,Pen.Pose.LADEN,frame),point,patch)
	Pen.Frames.full(on)
