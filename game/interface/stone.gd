extends Control

# What the whole interface is drawn with: a travertine frame with a Greek
# key, a name plate, sunken fields in sand, and two typefaces.

const Pen=preload("../view/brush.gd")
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Marks=preload("../art/marks.gd")
const FRAME=preload("../art/stone.png")
const PLATE=preload("../art/plate.png")
const SAND=preload("../art/sand.png")
const LARGE=preload("../art/marks.png")
const LITTLE=preload("../art/marks_small.png")
const Thumbs=preload("../art/thumbs.gd")
const THUMBS:=[preload("../art/thumbs.png"),preload("../art/thumbs_saffron.png"),preload("../art/thumbs_fjord.png"),
	preload("../art/thumbs_jade.png"),preload("../art/thumbs_celt.png")]
const TINY:=[preload("../art/thumbs_small.png"),preload("../art/thumbs_saffron_small.png"),preload("../art/thumbs_fjord_small.png"),
	preload("../art/thumbs_jade_small.png"),preload("../art/thumbs_celt_small.png")]
const CARVED=preload("fonts/Cinzel.ttf")
const PLAIN=preload("fonts/AlegreyaSans-Medium.ttf")
const BOLD=preload("fonts/AlegreyaSans-Bold.ttf")
const INK:=Color("3a2415")
const DIM:=Color("7b5a3c")
const CELL:=Color("c6a57b")
const LOW:=Color("98754f")
const HIGH:=Color("f0dcb8")
const RED:=Color("96301f")
const WARN:=Color("a3261a")
const GOOD:=Color("4c6b23")
const CREAM:=Color("fbeed2")
const SHADE:=Color("1a0f0866")
const RIM:=float(Marks.RIM)
const STEP:=float(Marks.STEP)
const L:=HORIZONTAL_ALIGNMENT_LEFT
const C:=HORIZONTAL_ALIGNMENT_CENTER
const R:=HORIZONTAL_ALIGNMENT_RIGHT

var normal:=FontVariation.new()
var heavy:=FontVariation.new()
var display:=FontVariation.new()
var pointer:=Vector2(-1,-1)
# Whole screen pixels for each pixel of the drawings, and with them the
# letters, which are cut for that size.
var grain:=1.
# What can be clicked: its area, the command, the hint and its window.
var hits:=[]
var owner_key:=""

func _init() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	normal.base_font=PLAIN
	heavy.base_font=BOLD
	# Figures stand on one line and take the same width, for columns.
	for font in [normal,heavy]:font.opentype_features={"lnum":1,"tnum":1}
	display.base_font=CARVED
	display.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700}

func length_of(words:String,pt:=16,font:Font=null) -> float:
	return (font if font else normal).get_string_size(words,L,-1,pt).x

func write(words:String,x:float,y:float,pt:=16,tint:=INK,font:Font=null,align:=L,width:=-1.) -> void:
	draw_string(font if font else normal,Vector2(x,y).round(),words,align,width,pt,tint,TextServer.JUSTIFICATION_NONE,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,grain)

func middle(box:Rect2,pt:int,font:Font) -> float:
	return box.get_center().y+(font.get_ascent(pt)-font.get_descent(pt))*.5

func centered(words:String,box:Rect2,pt:=16,tint:=INK,font:Font=null) -> void:
	var face:Font=font if font else heavy
	var size:=pt
	while size>11 and length_of(words,size,face)>box.size.x:size-=1
	write(words,box.position.x,middle(box,size,face),size,tint,face,C,box.size.x)

static func folded(font:Font,words:String,width:float,pt:int) -> PackedStringArray:
	var rows:=PackedStringArray()
	for part in words.split("\n"):
		var line:=""
		for word in part.split(" "):
			var next:=line+" "+word if line else word
			if line and font.get_string_size(next,L,-1,pt).x>width:
				rows.append(line)
				line=word
			else:line=next
		rows.append(line)
	return rows

# Text over several lines. Returns the y of the line that would follow.
func lines(words:String,x:float,y:float,width:float,pt:=16,tint:=INK,spacing:=0.,align:=L) -> float:
	var step:=spacing if spacing else pt+4.
	for row in folded(normal,words,width,pt):
		write(row,x,y,pt,tint,normal,align,width if align!=L else -1.)
		y+=step
	return y

func height_of(words:String,width:float,pt:=16,spacing:=0.) -> float:
	return folded(normal,words,width,pt).size()*(spacing if spacing else pt+4.)

func slab(source:Rect2,at:Vector2) -> void:
	draw_texture_rect_region(FRAME,Rect2(at,source.size),Rect2(source.position+Vector2.ONE,source.size))

# A frame grows by whole turns of the key, so the pattern always closes.
static func outer(content:Vector2) -> Vector2:
	return Vector2(ceilf(content.x/STEP),ceilf(content.y/STEP))*STEP+Vector2(2,2)*RIM

func frame(box:Rect2) -> void:
	var a:=box.position
	var far:=box.end-Vector2(RIM,RIM)
	var turn:=RIM+2*STEP
	draw_rect(Rect2(a+Vector2(5,6),box.size),SHADE)
	draw_texture_rect(SAND,box.grow(-RIM+1),true)
	for i in roundi((box.size.x-2*RIM)/STEP):
		var x:=a.x+RIM+i*STEP
		slab(Rect2(RIM+STEP*(i%2),0,STEP,RIM),Vector2(x,a.y))
		slab(Rect2(RIM+STEP*(i%2),turn,STEP,RIM),Vector2(x,far.y))
	for i in roundi((box.size.y-2*RIM)/STEP):
		var y:=a.y+RIM+i*STEP
		slab(Rect2(0,RIM+STEP*(i%2),RIM,STEP),Vector2(a.x,y))
		slab(Rect2(turn,RIM+STEP*(i%2),RIM,STEP),Vector2(far.x,y))
	var corner:=Vector2(RIM,RIM)
	slab(Rect2(Vector2.ZERO,corner),a)
	slab(Rect2(Vector2(turn,0),corner),Vector2(far.x,a.y))
	slab(Rect2(Vector2(0,turn),corner),Vector2(a.x,far.y))
	slab(Rect2(Vector2(turn,turn),corner),far)
	# The frame stands proud of the sand it holds.
	var inner:=box.grow(-RIM)
	for i in 3:draw_rect(Rect2(inner.position+Vector2(0,i),Vector2(inner.size.x,1)),Color("3a24152e") if i else Color("3a241552"))

# The name of a window on a tablet with two handles.
func nameplate(words:String,middle_x:float,top:float,pt:=15) -> Rect2:
	var handle:=float(Marks.HANDLE)
	var height:=float(PLATE.get_height())
	var length:=ceilf(length_of(words,pt,display)*.5)*2+20.
	var x:=roundf(middle_x-length*.5)
	var column:=1+handle+4
	draw_texture_rect_region(PLATE,Rect2(x-handle-1,top,column,height),Rect2(0,0,column,height))
	draw_texture_rect_region(PLATE,Rect2(x-handle-1+column,top,length-8,height),Rect2(column,0,1,height))
	draw_texture_rect_region(PLATE,Rect2(x+length-4,top,column,height),Rect2(PLATE.get_width()-column,0,column,height))
	var field:=Rect2(x,top+1,length,height-2)
	write(words,x,middle(field,pt,display),pt,INK,display,C,length)
	return Rect2(x-handle,top,length+2*handle,height)

# A field sunk into the sand. A chosen one is painted red.
func field(box:Rect2,chosen:=false,hot:=false) -> void:
	var a:=box.position.round()
	var size:=box.size.round()
	draw_rect(Rect2(a,size),RED if chosen else (CELL.lightened(.22) if hot else CELL))
	draw_rect(Rect2(a,Vector2(size.x,1)),Color("5c1a10") if chosen else LOW)
	draw_rect(Rect2(a,Vector2(1,size.y)),Color("5c1a10") if chosen else LOW)
	draw_rect(Rect2(a+Vector2(1,size.y-1),Vector2(size.x-1,1)),HIGH)
	draw_rect(Rect2(a+Vector2(size.x-1,1),Vector2(1,size.y-1)),HIGH)

func register(box:Rect2,command:String,hint:="") -> bool:
	hits.append([box,command,hint,owner_key])
	return box.has_point(pointer) and hits_at(pointer)==hits.size()-1

func hits_at(point:Vector2) -> int:
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(point):return i
	return -1

func hit(point:Vector2) -> String:
	var i:=hits_at(point)
	return hits[i][1] if i>=0 else ""

static func region(name:String,tile:int) -> Rect2:
	var i:=Marks.KEYS.find(name)
	assert(i>=0,"No picture "+name)
	return Rect2(Vector2(i%Marks.ROW,floori(float(i)/Marks.ROW))*tile,Vector2(tile,tile))

# A picture at its own size of 48, or its small copy of 32.
func mark(name:String,centre:Vector2,small:=false,tint:=Color.WHITE) -> void:
	var tile:=Marks.SMALL if small else Marks.TILE
	draw_texture_rect_region(LITTLE if small else LARGE,Rect2((centre-Vector2(tile,tile)*.5).round(),Vector2(tile,tile)),region(name,tile),tint)

func button(box:Rect2,caption:String,command:String,chosen:=false,hint:="",enabled:=true,pt:=16) -> void:
	var hot:=register(box,command if enabled else "block",hint) and enabled
	raised(box,chosen and enabled,hot)
	centered(caption,box.grow_individual(-6,0,-6,0),pt,LOW if not enabled else CREAM if chosen else INK)

# A button stands out of the sand, a field is sunk into it.
func raised(box:Rect2,chosen:=false,hot:=false) -> void:
	var a:=box.position.round()
	var size:=box.size.round()
	draw_rect(Rect2(a,size),INK)
	draw_rect(Rect2(a,size).grow(-1),RED if chosen else (Color("efdcbb") if hot else Color("e3cfa9")))
	draw_rect(Rect2(a+Vector2.ONE,Vector2(size.x-2,1)),Color("c65a41") if chosen else CREAM)
	draw_rect(Rect2(a+Vector2.ONE,Vector2(1,size.y-2)),Color("c65a41") if chosen else CREAM)
	draw_rect(Rect2(a+Vector2(1,size.y-2),Vector2(size.x-2,1)),Color("5c1a10") if chosen else LOW)
	draw_rect(Rect2(a+Vector2(size.x-2,1),Vector2(1,size.y-2)),Color("5c1a10") if chosen else LOW)

# A button with a picture from the sheet of marks, 40 across.
func token(at:Vector2,name:String,command:String,hint:String,chosen:=false,enabled:=true) -> void:
	var box:=Rect2(at,Vector2(40,40))
	var hot:=register(box,command if enabled else "block",hint) and enabled
	raised(box,chosen,hot)
	mark(name,box.get_center(),true,Color.WHITE if enabled else Color(1,1,1,.32))

# The small signs that need no picture: arrows, plus, minus, a cross.
const SIGNS:={
	"left":["...#","..##",".###","####",".###","..##","...#"],
	"right":["#...","##..","###.","####","###.","##..","#..."],
	"up":["...#...","..###..",".#####.","#######"],
	"down":["#######",".#####.","..###..","...#..."],
	"plus":["..##..","..##..","######","######","..##..","..##.."],
	"minus":["######","######"],
	"cross":["##...##","###.###",".#####.","..###..",".#####.","###.###","##...##"],
	"first":["##...#","##..##","##.###","##.###","##..##","##...#"],
	"last":["#...##","##..##","###.##","###.##","##..##","#...##"],
}
func sign_at(name:String,centre:Vector2,tint:=INK,scale:=1.) -> void:
	var rows:Array=SIGNS[name]
	var corner:=(centre-Vector2(rows[0].length(),rows.size())*scale*.5).round()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x]=="#":draw_rect(Rect2(corner+Vector2(x,y)*scale,Vector2(scale,scale)),tint)

func small_button(box:Rect2,name:String,command:String,hint:="",enabled:=true) -> void:
	var hot:=register(box,command if enabled else "block",hint) and enabled
	raised(box,false,hot)
	sign_at(name,box.get_center(),INK if enabled else LOW,1. if box.size.y<22 else 2. if rows_fit(name,box) else 1.)

static func rows_fit(name:String,box:Rect2) -> bool:
	return SIGNS[name].size()*2<=box.size.y-8 and SIGNS[name][0].length()*2<=box.size.x-8

# A level in a sunken groove. With a command a click sets it anywhere.
func gauge(box:Rect2,share:float,tint:=RED,command:="",hint:="") -> void:
	if command:register(box.grow_individual(0,4,0,4),command,hint)
	field(box)
	var length:=roundf((box.size.x-2)*clampf(share,0.,1.))
	if length>0:
		draw_rect(Rect2(box.position+Vector2.ONE,Vector2(length,box.size.y-2)),tint)
		draw_rect(Rect2(box.position+Vector2.ONE,Vector2(length,1)),tint.lightened(.35))

func rule(x:float,y:float,width:float) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),width,1),LOW)
	draw_rect(Rect2(roundf(x),roundf(y)+1,width,1),HIGH)

# Goods are drawn 40 pixels wide, tools 48: at 20 and 24 units they fit the
# pixels of a fine screen, at 40 and 48 those of a plain one.
func good(kind:String,centre:Vector2,large:=false,here:=true) -> void:
	var width:=(24. if kind.begins_with("kit/") else 20.)*(2. if large else 1.)
	if here:Pen.picture(self,kind,centre,width,-INF,0.)
	# What is still missing shows as an empty place of the same shape.
	else:Pen.ghost(self,kind,centre,width)

# A button with a good on it.
func good_token(at:Vector2,kind:String,command:String,hint:String,chosen:=false,enabled:=true) -> void:
	var box:=Rect2(at,Vector2(40,40))
	var hot:=register(box,command if enabled else "block",hint) and enabled
	raised(box,chosen,hot)
	good(kind,box.get_center(),grain<1.5)

# A building 60 by 52 around a point. On a screen with two pixels per unit
# the larger drawing fits exactly.
func thumb(kind:String,culture:int,centre:Vector2,tint:=Color.WHITE) -> void:
	var i:int=Pen.Approach.frame(kind)
	var fine:=grain>=1.5
	var tile:Vector2=Thumbs.SIZE if fine else Thumbs.SMALL
	var place:=Vector2(i%Thumbs.COLUMNS,floori(float(i)/Thumbs.COLUMNS))*tile
	draw_texture_rect_region((THUMBS if fine else TINY)[culture],Rect2((centre-Thumbs.SMALL*.5).round(),Thumbs.SMALL),Rect2(place,tile),tint)

# A building at the size it has on the island at the usual distance.
func portrait(kind:String,culture:int,centre:Vector2,tint:=Color.WHITE) -> void:
	if grain>=1.5:Pen.miniature(self,kind,culture,Rect2(centre-Vector2(75,64),Vector2(150,128)),1.)
	else:
		var i:int=Pen.Approach.frame(kind)
		var place:=Vector2(i%Thumbs.COLUMNS,floori(float(i)/Thumbs.COLUMNS))*Thumbs.SIZE
		draw_texture_rect_region(THUMBS[culture],Rect2((centre-Thumbs.SIZE*.5).round(),Thumbs.SIZE),Rect2(place,Thumbs.SIZE),tint)

func label(words:String,point:Vector2) -> void:
	if not words:return
	var rows:=words.split("\n")
	var width:=0.
	for row in rows:width=maxf(width,length_of(row,15,normal))
	var box:=Rect2(0,0,ceilf(width)+18.,rows.size()*18.+9.)
	box.position=Vector2(clampf(point.x+14,4,size.x-box.size.x-4),point.y+22 if point.y+26+box.size.y<size.y else point.y-box.size.y-6).round()
	draw_rect(box,INK)
	draw_rect(box.grow(-1),Color("5b3b22"))
	draw_rect(box.grow(-2),Color("2c1b10"))
	for i in rows.size():write(rows[i],box.position.x+9,box.position.y+18+i*18,15,CREAM)

static func amount(n:int) -> String:
	if n<10000:return str(n)
	if n<1000000:return "%dk"%floori(n/1000.)
	return "%dM"%floori(n/1000000.)

# A setting between two small buttons (RttR ctrlProgress). Each step can be
# clicked as well. The command gets the new value at its end.
func slider(box:Rect2,value:int,top:int,command:String,hint:="",enabled:=true) -> void:
	var side:=box.size.y
	small_button(Rect2(box.position,Vector2(side,side)),"minus",command+"/%d"%maxi(0,value-1),"",enabled and value>0)
	small_button(Rect2(box.end-Vector2(side,side),Vector2(side,side)),"plus",command+"/%d"%mini(top,value+1),"",enabled and value<top)
	var groove:=Rect2(box.position.x+side+4,box.position.y+3,box.size.x-2*side-8,side-6)
	gauge(groove,float(value)/top)
	for i in range(1,top):
		var x:=roundf(groove.position.x+groove.size.x*i/top)
		draw_rect(Rect2(x,groove.position.y+1,1,groove.size.y-2),Color("5c1a1066") if i<value else Color(LOW,.6))
	if not enabled:return
	for i in top:
		var step:=groove.size.x/top
		register(Rect2(groove.position.x+i*step,box.position.y,step,side),command+"/%d"%(i+1),hint)

func planned(box:Rect2) -> void:
	const PEOPLE=preload("../core/communities.gd").PLANNED
	centered("Planned",Rect2(box.position,Vector2(70,box.size.y)),14,DIM)
	var pitch:=(box.size.x-70)/PEOPLE.size()
	for i in PEOPLE.size():
		var tab:=Rect2(box.position+Vector2(72+pitch*i,0),Vector2(pitch-2,box.size.y))
		button(tab,PEOPLE[i],"",false,"Planned for a future release",false,14)
