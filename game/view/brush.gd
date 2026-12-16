extends RefCounted

const Measurements = preload("../art/sockets.gd")
const MILL_HUB := Vector2(-6,-55)
const MULES = preload("../art/mules.png")
const FLAGS = preload("../art/flags.png")
const HOUSES = [preload("../art/houses.png"),preload("../art/houses_saffron.png"),
	preload("../art/houses_fjord.png"),preload("../art/houses_jade.png")]
const FINDS = preload("../art/finds.png")
const RELICS = preload("../art/relics.png")
const SEAL := 7
const GOODS = preload("../art/goods.png")
const PEOPLE = [preload("../art/aurelia.png"),preload("../art/saffron.png"),
	preload("../art/fjord.png"),preload("../art/jade.png")]
enum Pose { WALK, LADEN, IDLE, STRIKE, STIR, TOW, GREET }
const PORTERS := [1,0,3,2,4,5,12,13,14,15,16,17]
const WATCH := [18,11,20,19]
const NATURE = preload("../art/nature.png")
const TYPES := ["hall","lodge","saw","quarry","house","farm","mill","oven","pier","fold","loom","wharf","post","light","site","sails","yard",
	"hull","rig","skylark","well","brew","ranch","tanner","stable","kiln","mine","foundry","smith",
	"pan","mint","apiary","pantry","inn","market","barracks","fort","citadel","cache","outpost",
	"claypit","potter","saltern","dairy","cheese","orchard","press","kitchen",
	"forester","hunter","curer","cooper","saddler","joiner","fitter","glassworks",
	"sandpit","olive","oil","store","terrace","factor","picket","quartermaster"]
const ITEMS := ["log","board","stone","grain","flour","bread","fish","wool","cloth","shell","person","road","chart","home","remove","book",
	"water","ale","hide","leather","mule","coal","ore","iron","tools","gold","coin","honey","ration","shield","chest","treaty",
	"clay","pot","salt","milk","cheese","fruit","cider","meal","medal","caravan","games","scales",
	"meat","cured","furniture","barrel","harness","fittings","glass","sand","olives","oil","sapling","tracks"]
const FRAME := Vector2(128, 160)
const ICON := Vector2(40, 40)
const BASE := Vector2(64, 128)

static func house_origin(id: int) -> Vector2:
	return Vector2(id%Measurements.COLUMNS,floori(float(id)/Measurements.COLUMNS))*Vector2(160,176)

static func sprite(on: CanvasItem, tex: Texture2D, id: int, pos: Vector2, scale := 1.0, tint := Color.WHITE) -> void:
	var building := tex in HOUSES
	var frame := Vector2(160,176) if building else FRAME
	var src := Rect2(house_origin(id) if building else Vector2(id % 4, floori(id / 4.0)) * frame, frame)
	var pivot := Vector2(80,128) if building else BASE
	if id % TYPES.size() == 15 and building:
		pivot = frame * 0.5
	on.draw_texture_rect_region(tex, Rect2((pos - pivot * scale).round(), frame * scale), src, tint)

# Ordinary and winter paintings share a texture, so most of the year
# each object costs a single draw. Blend only while snow settles or melts.
static func winter(on, tex: Texture2D, id: int, pos: Vector2, scale := 1.0, tint := Color.WHITE) -> void:
	var frost: float = on.frost
	if frost < 1.0:
		sprite(on,tex,id,pos,scale,tint)
	if frost > 0.0:
		sprite(on,tex,id+(Measurements.STRIDE if tex in HOUSES else 40),pos,scale,tint*Color(1,1,1,frost))

static func key(culture: int, kind: String) -> int:
	return culture*TYPES.size()+TYPES.find(kind)

static func house(on: CanvasItem, kind: String, pos: Vector2, culture: int, scale := 1.0, tint := Color.WHITE) -> void:
	sprite(on, HOUSES[culture], TYPES.find(kind), pos, scale, tint)

static func dwelling(on, kind: String, pos: Vector2, culture: int, tint := Color.WHITE) -> void:
	winter(on,HOUSES[culture],TYPES.find(kind),pos,1.0,tint)

static func silhouette(kind: String, culture: int) -> Rect2:
	var visible: Rect2 = Measurements.BOUNDS[key(culture,kind)]
	if kind == "mill":
		var sails: Rect2 = Measurements.BOUNDS[key(culture,"sails")]
		sails.position += MILL_HUB
		visible = visible.merge(sails)
	return visible

static func miniature(on: CanvasItem, kind: String, culture: int, box: Rect2, limit := 1.0) -> void:
	var visible := silhouette(kind,culture)
	var factor := minf(limit,minf(box.size.x/visible.size.x,box.size.y/visible.size.y))
	var point := box.get_center()-visible.get_center()*factor
	house(on,kind,point,culture,factor)
	if kind=="mill":
		house(on,"sails",point+MILL_HUB*factor,culture,factor)

static func icon(on: CanvasItem, kind: String, point: Vector2, size := 28.0) -> void:
	var id := ITEMS.find(kind)
	var src := Rect2(Vector2(id % 4, floori(id / 4.0)) * ICON, ICON)
	var span := Vector2.ONE * roundf(size*1.17)
	on.draw_texture_rect_region(GOODS, Rect2((point - span/2).round(), span), src)

static func cache(on: CanvasItem, id: int, step: int, point: Vector2, factor := 1.0, frost := 0.0) -> void:
	var size := Vector2(128,112)
	var target := Rect2((point-Vector2(64,85)*factor).round(),size*factor)
	if frost<1.0:
		on.draw_texture_rect_region(FINDS,target,Rect2(Vector2(step,id)*size,size))
	if frost>0.0:
		on.draw_texture_rect_region(FINDS,target,Rect2(Vector2(step,id+3)*size,size),Color(Color.WHITE,frost))

static func relic(on: CanvasItem, id: int, point: Vector2, width := 72.0, tint := Color.WHITE) -> void:
	var source := Rect2(Vector2(id%4,floori(id/4.0))*72,Vector2(72,72))
	var span := Vector2.ONE*width
	on.draw_texture_rect_region(RELICS,Rect2((point-span*.5).round(),span),source,tint)

static func mover(on: CanvasItem, tex: Texture2D, row: int, frame: int, point: Vector2, scale := 1.0) -> void:
	var size := Vector2(56,48) if tex == MULES else Vector2(48,48)
	var origin := Vector2(28,40) if tex == MULES else Vector2(14,43)
	on.draw_texture_rect_region(tex,Rect2((point-origin*scale).round(),size * scale),Rect2(Vector2(frame,row)*size,size))

static func body(role: int, direction: int, pose: int, frame: int) -> Rect2:
	var bank := 32 if role>=12 else 0
	return Rect2((bank+direction*8+frame%8)*48,((role%12)*7+pose)*48,48,48)

static func person(on: CanvasItem, culture: int, role: int, direction: int, pose: int, frame: int, point: Vector2, scale := 1.0) -> void:
	var source := body(role,direction,pose,frame)
	var area := Rect2((point - Vector2(24,43)*scale).round(),Vector2(48,48)*scale)
	on.draw_texture_rect_region(PEOPLE[culture],area,source)

static func cargo(on: Node2D, good: String, p: Vector2, v: Vector2, frame: int, role: int) -> void:
	var loc := p + Vector2(signf(v.x)*7,-13 - (1 if frame in [2,6] else 0))
	if v.y < 0:
		loc += Vector2(-signf(v.x)*4,-2)
	icon(on,good,loc,14)
	# Reuse the carrier's actual glove and fingers over the near side of the load.
	var dir := (1 if v.x<0 else 0)+(2 if v.y<0 else 0)
	var palm := Vector2(-4 if v.x<0 else 4,-13 - (1 if frame in [2,6] else 0))
	var patch := Rect2(palm-Vector2(1,2),Vector2(3,4))
	var source := body(role,dir,Pose.LADEN,frame).position + Vector2(24,43)
	on.draw_texture_rect_region(PEOPLE[on.model.s.culture],Rect2(p.round()+patch.position,patch.size),Rect2(source+patch.position,patch.size))
