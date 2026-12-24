extends "stone.gd"

# The screen as in Settlers II: a ledge with four buttons and windows
# that open where something was clicked. The game goes on behind them.

const PointCursor=preload("point_cursor.gd")
const Labels=preload("labels.gd")
const Front=preload("front.gd")
const PAGES:={
	"ground":preload("ground.gd"),"way":preload("way.gd"),"house":preload("house.gd"),
	"raze":preload("raze.gd"),"help":preload("help.gd"),"ship":preload("vessel.gd"),
	"place":preload("place.gd"),"attack":preload("attack.gd"),
	"map":preload("chart.gd"),"menu":preload("menu.gd"),"mail":preload("mail.gd"),
	"shares":preload("shares.gd"),"haulage":preload("haulage.gd"),"tools":preload("tools.gd"),
	"figures":preload("figures.gd"),"made":preload("made.gd"),"stock":preload("stock.gd"),
	"houses":preload("houses.gd"),"output":preload("output.gd"),"army":preload("army.gd"),
	"fleet":preload("fleet_list.gd"),"charter":preload("charter.gd"),"options":preload("options.gd"),
	"saves":preload("saves_page.gd"),"ask":preload("ask.gd"),"rival":preload("rival_page.gd"),
	"arrival":preload("arrival.gd"),"letter":preload("letter.gd"),"sell":preload("sell.gd"),
	"new":preload("fresh.gd"),"route":preload("route.gd"),
	"treasury":preload("treasury.gd"),"artifact":preload("artifact.gd"),"research":preload("research.gd"),
}
# Only one of these at a time: another click elsewhere moves it.
const LONE:=["ground","way","raze","attack","ask"]
const PAD:=Vector2(8,12)
const BUTTONS:=[["map","toggle/map","Map"],["eagle","toggle/menu","Main menu"],
	["sites","sites","Building sites"],["letter","toggle/mail","Messages"]]
const LEDGE=preload("../art/ledge.png")
const FIRST_SOCKET:=Vector2(121.5,52.5)
const PITCH:=51.

class Pane extends RefCounted:
	var key:=""
	var page
	var at:=Vector2.ZERO
	var box:=Rect2()

var game
var sim
var front:=Front.new()
# From the back to the front.
var panes:=[]
# Where each sort of window was left.
var places:={}
var held:Pane
var grip:=Vector2.ZERO

func fit(view:Vector2,stretch:float) -> void:
	# Draw each pixel of the art on whole pixels of the screen, as long as
	# that changes the size of the interface by less than a fifth.
	var whole:=maxf(1.,roundf(stretch))
	var ratio:=whole/stretch if stretch>0. else 1.
	if ratio<.8 or ratio>1.22:
		ratio=1.
		whole=stretch
	grain=whole
	scale=Vector2(ratio,ratio)
	size=(view/ratio).round()

func here(point:Vector2) -> Vector2:
	return point/scale.x

# A place on the island in the coordinates of the interface.
func spot(cell:int) -> Vector2:
	return here(game.screen(preload("../view/lens.gd").pos(cell)))

func find(key:String) -> Pane:
	for pane in panes:
		if pane.key==key:return pane
	return null

func has(key:String) -> bool:
	return find(key)!=null

func page_of(key:String):
	var pane:=find(key)
	return pane.page if pane else null

func key_of(sort:String) -> String:
	for pane in panes:
		if pane.key.get_slice("/",0)==sort:return pane.key
	return ""

func has_sort(sort:String) -> bool:
	return key_of(sort)!=""

# The building whose window lies on top, or -1.
func building() -> int:
	return top().page.cell if top() and top().key.begins_with("house/") else -1

func top() -> Pane:
	return panes.back() if panes else null

func halted() -> bool:
	return panes.any(func(pane):return pane.page.halts())

func open(key:String,near:=Vector2.INF):
	var sort:=key.get_slice("/",0)
	assert(PAGES.has(sort),"No window "+key)
	var known:=find(key)
	if known:
		lift(known)
		return known.page
	var page=PAGES[sort].new()
	page.game=game
	page.key=key
	page.begin(Array(key.split("/")))
	if page.gone():return null
	if sort in LONE:close_sort(sort)
	var pane:=Pane.new()
	pane.key=key
	pane.page=page
	var span:=outer(page.size(self)+2*PAD)
	if near.is_finite():
		# Beside what was clicked, so it stays in view.
		var x:=near.x+54. if near.x+54.+span.x<size.x else near.x-54.-span.x
		pane.at=Vector2(x,near.y-span.y*.4)
	elif places.has(sort):pane.at=places[sort]
	else:pane.at=(size-span)*.5-Vector2(0,30)
	pane.box=Rect2(pane.at,span)
	panes.append(pane)
	return page

# Another window in the place of this one.
func swap(from:String,to:String) -> void:
	var pane:=find(from)
	if not pane:return
	var at:=pane.at
	close(from)
	if open(to):find(to).at=at

func lift(pane:Pane) -> void:
	panes.erase(pane)
	panes.append(pane)

func close(key:String) -> void:
	var pane:=find(key)
	if not pane:return
	places[key.get_slice("/",0)]=pane.at
	panes.erase(pane)
	if held==pane:held=null

func close_sort(sort:String) -> void:
	for pane in panes.duplicate():
		if pane.key.get_slice("/",0)==sort:close(pane.key)

func close_all() -> void:
	panes.clear()
	held=null

func toggle(key:String) -> void:
	if has(key):close(key)
	else:open(key)

# A press on a frame picks its window up; one on a button only lifts it.
func grab(point:Vector2) -> void:
	var i:=hits_at(point)
	if i<0 or not hits[i][3]:return
	var pane:=find(hits[i][3])
	if not pane:return
	lift(pane)
	if hits[i][1]=="frame":
		held=pane
		grip=point-pane.at

func drag(point:Vector2) -> bool:
	if not held:return false
	held.at=point-grip
	return true

func drop() -> void:
	if held:places[held.key.get_slice("/",0)]=held.at
	held=null

# The window under a point, for its buttons, the wheel and a right click.
func under(point:Vector2) -> Pane:
	var i:=hits_at(point)
	return find(hits[i][3]) if i>=0 and hits[i][3] else null

func _draw() -> void:
	hits.clear()
	owner_key=""
	if not game:return
	pointer=here(game.pointer_position())
	if game.hidden_ui:return
	sim=game.shown()
	if game.front:
		if not (has("new") or has("route")):front.draw(self)
	else:
		PointCursor.draw(self)
		if game.names:Labels.draw(self,game.names>1)
		ledge()
		banner()
		line()
	for pane in panes.duplicate():
		if pane.page.gone():close(pane.key)
		else:paint(pane)
	hints()

func paint(pane:Pane) -> void:
	owner_key=pane.key
	var content:Vector2=pane.page.size(self)
	var span:=outer(content+2*PAD)
	var most:=(size-span-Vector2(4,4)).max(Vector2(4,8))
	pane.at=pane.at.clamp(Vector2(4,8),most).round()
	pane.box=Rect2(pane.at,span)
	register(pane.box,"frame")
	frame(pane.box)
	register(nameplate(pane.page.title(),pane.box.get_center().x,pane.at.y-6),"frame")
	small_button(Rect2(pane.box.end.x-RIM+2,pane.at.y+2,20,20),"cross","close/"+pane.key,"Close")
	pane.page.box=Rect2((pane.at+(span-content)*.5+Vector2(0,2)).round(),content)
	pane.page.draw(self)
	owner_key=""

func ledge_at() -> Vector2:
	return Vector2(roundf((size.x-LEDGE.get_width())*.5),size.y-LEDGE.get_height()+3)

func ledge() -> void:
	var at:=ledge_at()
	register(Rect2(at+Vector2(6,18),Vector2(384,74)),"block")
	draw_texture(LEDGE,at)
	for i in BUTTONS.size():
		var row:Array=BUTTONS[i]
		var middle:=at+FIRST_SOCKET+Vector2(PITCH*i,0)
		var hot:=register(Rect2(middle-Vector2(21,21),Vector2(42,42)),row[1],row[2])
		var active:bool=game.sites if row[1]=="sites" else has(row[1].trim_prefix("toggle/"))
		if active or hot:draw_circle(middle,17,RED if active else Color("5b3b22"))
		mark(row[0],middle,true)
	var unread:int=game.unread()
	if unread:
		var seal:=at+FIRST_SOCKET+Vector2(PITCH*3+15,-14)
		draw_circle(seal,10,INK)
		draw_circle(seal,9,RED)
		centered(str(mini(unread,99)),Rect2(seal-Vector2(10,9),Vector2(20,18)),13,CREAM)

# A tablet at the top says when the island is not simply running.
func banner() -> void:
	var words:=""
	var command:=""
	var hint:=""
	if game.watching:
		words="Gullhaven"
		command="visit"
		hint="Return to your island"
	elif game.close_up:
		words="Observation"
		command="watch"
		hint="Back to the island"
	elif not game.speed:
		words="Paused"
		command="pause"
		hint="Go on"
	if words:register(nameplate(words,size.x*.5,10,16),command,hint)

# One quiet line, for an order that cannot be carried out.
func line() -> void:
	if game.message_left<=0 or not game.message:return
	var width:=ceilf(length_of(game.message,16))+28.
	var box:=Rect2(roundf((size.x-width)*.5),ledge_at().y-26,width,28)
	draw_rect(box,INK)
	draw_rect(box.grow(-1),Color("5b3b22"))
	draw_rect(box.grow(-2),Color("2c1b10"))
	centered(game.message,box,16,CREAM,normal)

func hints() -> void:
	if held or game.dragging:return
	var i:=hits_at(pointer)
	if i>=0:label(hits[i][2],pointer)
	elif not game.front:
		var ship:String=game.ship_hint
		if ship:label(ship,pointer)
