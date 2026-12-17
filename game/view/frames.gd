extends RefCounted

# A drawing only needs the bank containing the requested pose. A new
# island releases the old textures. Visiting the rival keeps both.
static var _ready_art := {}
static var _loading := {}

# Draw a reflected or articulated pose in the same ground plane as
# its parent. A portrait in a menu has no terrain displacement.
static func offset(on:CanvasItem) -> Vector2:
	return on.soil_offset if "soil_offset" in on else Vector2.ZERO

static func transform(on:CanvasItem,point:Vector2,angle:=0.,scale:=Vector2.ONE) -> void:
	on.draw_set_transform(point+offset(on),angle,scale)

static func matrix(on:CanvasItem,base:Transform2D) -> void:
	on.draw_set_transform_matrix(base.translated(offset(on)))

static func path(sheet, index: int) -> String:
	return sheet.TEXTURES[floori(float(index)/sheet.PER_BANK)]

# A worker walking out already knows which large pose bank will be
# needed. Start that read now. A direct load still works on a mid-job save.
static func prepare(sheet, index: int) -> void:
	var file := path(sheet,index)
	if file in _ready_art or file in _loading:
		return
	# The headless texture store can lose an allocation when two
	# requests finish together. Keep the same cache and serialize reads.
	if DisplayServer.get_name()=="headless":
		texture(sheet,index)
		return
	if ResourceLoader.load_threaded_request(file,"Texture2D")==OK:
		_loading[file]=true

static func texture(sheet, index: int) -> Texture2D:
	var file := path(sheet,index)
	if _loading.erase(file):
		_ready_art[file] = ResourceLoader.load_threaded_get(file)
	elif file not in _ready_art:
		_ready_art[file] = load(file)
	return _ready_art[file]

static func release() -> void:
	for file in _loading:
		ResourceLoader.load_threaded_get(file)
	_loading.clear()
	_ready_art.clear()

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
	var local := bounds(sheet,index)
	var factor: float = scale/sheet.DENSITY
	var corner: Vector2 = (point-sheet.PIVOT*factor).round()
	var area := Rect2(corner+local.position*factor,local.size*factor)
	on.draw_texture_rect_region(texture(sheet,index),area,Rect2(origin(sheet,index),local.size),tint)

# Overlay the near fingers after drawing the cargo. A patch may straddle
# the transparent edge of a cropped frame. Never sample the next pose.
static func patch(on: CanvasItem, sheet, index: int, point: Vector2, rect: Rect2) -> void:
	var local := bounds(sheet,index)
	var cut := Rect2(sheet.PIVOT+rect.position*sheet.DENSITY,rect.size*sheet.DENSITY).intersection(local)
	if not cut.has_area():
		return
	var corner: Vector2 = point.round()+(cut.position-sheet.PIVOT)/sheet.DENSITY
	var src := Rect2(origin(sheet,index)+cut.position-local.position,cut.size)
	on.draw_texture_rect_region(texture(sheet,index),Rect2(corner,cut.size/sheet.DENSITY),src)
