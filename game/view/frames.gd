extends RefCounted

# A drawing only needs the bank containing the requested pose. A new
# island releases the old textures. Visiting the rival keeps both.
static var _ready_art := {}
static var _loading := {}

# One full town needs about 2 GB of sheets and each further people another
# 1.3 GB. Above LIMIT bytes the sheets that nobody has drawn for KEEP
# milliseconds go, the longest unused first, a few in each picture.
const LIMIT := 2500*1048576
const KEEP := 20000
const AT_ONCE := 2
static var total := 0
static var clock := 0          # counts only while pictures are made
static var _used := {}         # sheet: when it was last drawn
static var _gone := {}         # sheets that had to go once
static var _last := 0
# Most of the interface is drawn once and stays on the screen as it is. A
# sheet belongs to the present picture of such an item if it was used in the
# item's latest drawing.
static var _holders := {}      # sheet: {canvas item: when it used the sheet}
static var _drawn := {}        # canvas item: when it last used any sheet
# What only just comes into view may wait for its sheet. It is read in the
# background and the picture goes on without it until then.
static var patient := false

# Draw a reflected or articulated pose in the same ground plane as
# its parent. A portrait in a menu has no terrain displacement.
static func offset(on:CanvasItem) -> Vector2:
	return on.soil_offset if "soil_offset" in on else Vector2.ZERO

# People are made at one size and shown on the ground at five eighths
# of it. A sheet with people on it says so (FOLK) and is drawn smaller
# about its pivot, with all that is on it: the pose, the tool, the bench.
# A drawing that puts more around somebody opens a plane about the foot
# point: what is drawn in it shrinks as one, and a hand keeps hold of
# what it holds. A portrait in a menu shows somebody as made.
const SMALL := preload("../core/approach.gd").FOLK_SIZE
static var _plane := Transform2D.IDENTITY
# Where a drawing made now ends up, for the shadow it throws.
static var _now := Transform2D.IDENTITY
# The layer of shadows while the ground is drawn, and which pictures cast
# one now, laid down about their foot: none, people and animals, or all.
enum Casts { NONE, FOLK, ALL }
static var shade:CanvasGroup
static var casting := Casts.NONE
static var _outer: Array[Transform2D] = []

# A place worked out without a canvas at hand is one on the ground.
static func ground(on:CanvasItem) -> bool:
	return on==null or "soil_offset" in on

# The size somebody has in a drawing made now: small on the ground, as
# made in a menu and inside a plane, which shrinks what is drawn in it by
# itself. The same goes for a hand's reach, and for an animal beside them.
static func scale(on:CanvasItem) -> float:
	return SMALL if _outer.is_empty() and ground(on) else 1.

# A parcel keeps its world dimensions even inside a scaled workshop.
static func local_width(width:float) -> float:
	return width/_plane.x.length()

static func size(on:CanvasItem,sheet) -> float:
	return scale(on) if sheet.FOLK else 1.

# Only the outermost plane changes the size: what is drawn inside one is
# already as made.
static func small(on:CanvasItem,foot:Vector2) -> void:
	_outer.append(_plane)
	if _outer.size()==1 and ground(on):
		_plane=Transform2D(0.,Vector2(SMALL,SMALL),0.,foot*(1.-SMALL))
	_now=_plane
	on.draw_set_transform_matrix(_plane.translated(offset(on)))

static func full(on:CanvasItem) -> void:
	_plane=_outer.pop_back() if _outer else Transform2D.IDENTITY
	_now=_plane
	on.draw_set_transform_matrix(_plane.translated(offset(on)))

# A new ground plane starts at full size, whatever was left open.
static func level() -> void:
	_plane=Transform2D.IDENTITY
	_now=_plane
	_outer.clear()

static func transform(on:CanvasItem,point:Vector2,angle:=0.,scale:=Vector2.ONE) -> void:
	_now=_plane*Transform2D(angle,scale,0.,point)
	if _plane==Transform2D.IDENTITY:
		on.draw_set_transform(point+offset(on),angle,scale)
	else:
		on.draw_set_transform_matrix((_plane*Transform2D(angle,scale,0.,point)).translated(offset(on)))

static func matrix(on:CanvasItem,base:Transform2D) -> void:
	_now=_plane*base
	on.draw_set_transform_matrix((_plane*base).translated(offset(on)))

static func path(sheet, index: int) -> String:
	return sheet.TEXTURES[floori(float(index)/sheet.PER_BANK)]

# A worker walking out already knows which large pose bank will be
# needed. Start that read now. A direct load still works on a mid-job save.
static func prepare(sheet, index: int) -> void:
	request(path(sheet,index))

static func request(file: String) -> void:
	if file in _ready_art:
		_used[file]=clock
		return
	if file in _loading:
		return
	# The headless texture store can lose an allocation when two
	# requests finish together. Keep the same cache and serialize reads.
	if DisplayServer.get_name()=="headless":
		keep(file,load(file))
	elif ResourceLoader.load_threaded_request(file,"Texture2D")==OK:
		_loading[file]=true

# Null while a sheet that may be waited for is still being read.
static func texture(sheet, index: int, on: CanvasItem = null) -> Texture2D:
	var file := path(sheet,index)
	var art: Texture2D = _ready_art.get(file)
	if not art:
		if (patient or file in _gone) and ground(on):
			request(file)
			if file in _loading and ResourceLoader.load_threaded_get_status(file)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return null
		if file not in _ready_art:
			keep(file,ResourceLoader.load_threaded_get(file) if _loading.erase(file) else load(file))
		art=_ready_art[file]
	_used[file]=clock
	if not ground(on):
		var id := on.get_instance_id()
		if not _holders.has(file):_holders[file]={}
		_holders[file][id]=clock
		_drawn[id]=clock
	return art

static func keep(file: String, art: Texture2D) -> void:
	_ready_art[file]=art
	_used[file]=clock
	_gone.erase(file)
	total+=weight(art)

static func weight(art: Texture2D) -> int:
	return art.get_width()*art.get_height()*4

static func drop(file: String) -> void:
	total-=weight(_ready_art[file])
	_ready_art.erase(file)
	_used.erase(file)
	_holders.erase(file)
	_gone[file]=true

# Whether some part of the interface still shows a picture from this sheet.
static func shown(file: String) -> bool:
	for id in _holders.get(file,{}):
		var item=instance_from_id(id)
		if item and item.is_inside_tree() and _holders[file][id]==_drawn[id]:return true
	return false

# Once for each picture, before it is drawn. After a long stall the clock
# goes on where it was, so nothing in use looks forgotten.
static func tidy(now: int, limit := LIMIT) -> void:
	clock+=clampi(now-_last,1,100)
	_last=now
	if total<=limit:return
	var idle := []
	for file in _ready_art:
		if clock-_used[file]>=KEEP and not shown(file):idle.append([_used[file],file])
	idle.sort()
	for item in idle.slice(0,AT_ONCE):
		if total<=limit:break
		drop(item[1])

static func release() -> void:
	for file in _loading:
		ResourceLoader.load_threaded_get(file)
	_loading.clear()
	_ready_art.clear()
	_used.clear()
	_gone.clear()
	_holders.clear()
	_drawn.clear()
	total=0

# A trimmed pose has a location in the packed texture and a rectangle
# inside the original frame. Restore the original pivot before scaling.
static func bounds(sheet, index: int) -> Rect2:
	var n: int = sheet.FRAMES[index*2+1]
	var high: int = (sheet.FRAMES[index*2]>>12)&15
	if not high:
		return Rect2(n&255,(n>>8)&255,(n>>16)&255,(n>>24)&255)
	return Rect2((n&255)+((high&1)<<8),((n>>8)&255)+((high&2)<<7),
		((n>>16)&255)+((high&4)<<6),((n>>24)&255)+((high&8)<<5))

static func origin(sheet, index: int) -> Vector2:
	var n: int = sheet.FRAMES[index*2]
	return Vector2(n&4095,n>>16)

static func draw(on: CanvasItem, sheet, index: int, point: Vector2, scale := 1.0, tint := Color.WHITE) -> void:
	var art := texture(sheet,index,on)
	if not art:return
	var local := bounds(sheet,index)
	var factor: float = scale*size(on,sheet)/sheet.DENSITY
	var corner: Vector2 = (point-sheet.PIVOT*factor).round()
	var area := Rect2(corner+local.position*factor,local.size*factor)
	var source := Rect2(origin(sheet,index),local.size)
	on.draw_texture_rect_region(art,area,source,tint)
	if shade and (casting==Casts.ALL or casting==Casts.FOLK and sheet.FOLK):
		if "GROUNDS" in sheet:stand(on,sheet,index,area,source,corner,factor)
		else:cast(on,art,area,source,point)

# A scene holds several things, each on a spot of its own. Its columns throw
# their shadow about the spot they stand on.
static func stand(on:CanvasItem,sheet,index:int,area:Rect2,source:Rect2,corner:Vector2,factor:float) -> void:
	var runs:Array=sheet.GROUNDS[sheet.GROUND_OF[index]]
	var art:=texture(sheet,index,on)
	var left:=roundi((area.position.x-corner.x)/factor)
	for i in range(0,runs.size(),4):
		var from:int=maxi(runs[i],left)
		var till:int=mini(runs[i+1],left+int(source.size.x))
		if till<=from or runs[i+3]<0:continue
		cast(on,art,Rect2(corner.x+from*factor,area.position.y,(till-from)*factor,area.size.y),
			Rect2(source.position.x+from-left,source.position.y,till-from,source.size.y),corner+Vector2(runs[i+2],runs[i+3])*factor)

# The same picture as a shadow about the point where it stands.
static func cast(on:CanvasItem,picture:Texture2D,area:Rect2,source:Rect2,foot:Vector2) -> void:
	if shade and casting and "shade" in on:shade.figure(picture,area,source,foot,_now.translated(offset(on)))

# Overlay the near fingers after drawing the cargo. A patch may straddle
# the transparent edge of a cropped frame. Never sample the next pose.
static func patch(on: CanvasItem, sheet, index: int, point: Vector2, rect: Rect2) -> void:
	var local := bounds(sheet,index)
	var cut := Rect2(sheet.PIVOT+rect.position*sheet.DENSITY,rect.size*sheet.DENSITY).intersection(local)
	if not cut.has_area():
		return
	var factor: float = size(on,sheet)/sheet.DENSITY
	var corner: Vector2 = (point-sheet.PIVOT*factor).round()+cut.position*factor
	var src := Rect2(origin(sheet,index)+cut.position-local.position,cut.size)
	var art := texture(sheet,index,on)
	if art:on.draw_texture_rect_region(art,Rect2(corner,cut.size*factor),src)
