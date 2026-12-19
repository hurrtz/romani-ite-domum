extends RefCounted

const Map = preload("cartography.gd")
const Sim = preload("../core/voyage.gd")
const Options = Sim.Options
const G = Sim.G
const Peoples = Sim.Communities
const Pen = preload("../view/brush.gd")
const OPENINGS := {
	"village":["home","Start with just the Hall and 20 residents. The charter guides your first builds."],
	"shore":["log","Start with just the Hall, 20 residents and fewer supplies."],
	"race":["medal","Race Gullhaven to light the coast. Each side starts with one Hall and 20 residents."]
}
const SETTINGS := {
	"landscape":["Landscape","Choose your coast and woodland."],
	"size":["Island size","Change the coastline and the number of plots."],
	"resources":["Resources","Choose the abundance of trees, outcrops and wildlife."],
	"supplies":["Starting stock","Change the goods in your Hall."]
}
var preview := Sim.new()
var clock := 0.0
var editing := false
var original := 0
var digits := ""
var trees := 0
var rocks := 0

# Preview an actual day-one island. This is separate from the running game,
# including its routes, inventory, wildlife, flags and fog of discovery.
func refresh(game) -> void:
	preview.begin_free(game.next_seed,game.next_mode,game.next_culture,game.next_options)
	var features: Array = preview.s.land.values()
	trees = features.count("tree")
	rocks = features.count("rock")

func open(game) -> void:
	var source: Dictionary = game.welcome.current if game.front else game.sim.s
	game.next_seed = 144 if source.is_empty() else randi_range(0,999999)
	game.next_mode = source.get("mode","village")
	game.next_culture = source.get("culture",0)
	game.next_options = source.get("options",G.Options.STANDARD).duplicate()
	editing = false
	clock = 0.0
	refresh(game)
	game.modal = "new"

func change(game, action: String, arg: String, index := 0) -> void:
	editing = false
	match action:
		"seed":
			if arg=="edit":
				editing = true
				original = game.next_seed
				digits = ""
				return
			game.next_seed = 144 if arg=="first" else randi_range(0,999999)
		"option":
			if arg=="landscape":
				Options.choose_coast(game.next_options,index)
			elif arg in SETTINGS:
				game.next_options[arg] = clampi(index,0,2)
		"mode":
			if arg in OPENINGS:
				game.next_mode = arg
		"culture":
			game.next_culture = clampi(int(arg),0,Peoples.NAMES.size()-1)
	refresh(game)

func enter(game, code: int) -> void:
	if not editing:
		return
	if code == KEY_ESCAPE:
		digits = ""
		editing = false
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_TAB]:
		editing = false
		return
	elif code in [KEY_BACKSPACE,KEY_DELETE]:
		digits = digits.left(-1)
	elif code >= KEY_0 and code <= KEY_9 and digits.length()<6:
		digits += str(code-KEY_0)
	elif code >= KEY_KP_0 and code <= KEY_KP_9 and digits.length()<6:
		digits += str(code-KEY_KP_0)
	else:
		return
	game.next_seed = original if digits.is_empty() else int(digits)
	refresh(game)

func conditions(on, x: float, y: float) -> void:
	var s: Dictionary = preview.s
	on.write("Opening",x,y+20,20,on.IVORY,on.display)
	var i := 0
	for key in OPENINGS:
		on.button(Rect2(x+208*i,y+37,200,50),Sim.MODES[key],"mode/"+key,key==s.mode,"",OPENINGS[key][0])
		i+=1
	on.write(OPENINGS[s.mode][1],x,y+115,16,on.FAINT)
	i=0
	for key in SETTINGS:
		var top := y+128+i*47
		on.write(SETTINGS[key][0],x,top+26,17,on.IVORY,on.heavy)
		var coast: bool = key=="landscape"
		var options: Array = G.Shores.NAMES if coast else Options.LABELS[key]
		var width := 480.0/options.size()
		for n in options.size():
			var command := "option/%s/%d"%[key,n]
			var hint: String = G.Shores.DESCRIPTIONS[n] if coast else SETTINGS[key][1]
			var rect := Rect2(x+144+n*width,top,width-7,40)
			on.button(rect,options[n],command,s.options.get(key,0)==n,hint,"",14 if coast else 16)
		i+=1
	var supplies := Rect2(x,y+318,616,76)
	on.plate(supplies,on.OCEAN)
	on.write("At the Hall",x+17,y+362,16,on.GOLD,on.heavy)
	var stock: Dictionary = s.sites[G.HOME].stock.duplicate()
	if stock.is_empty():
		on.write("Empty stores. Woodcutters and foresters build for free.",x+146,y+362,16,on.IVORY)
	i=0
	for good in stock:
		var left := x+152+i*78
		Pen.icon(on,good,Vector2(left,y+356),34)
		on.write(str(stock[good]),left+21,y+363,18,on.IVORY,on.heavy)
		on.register(Rect2(left-18,y+333,68,46),"block",Sim.Book.GOODS[good])
		i+=1

func island(on, x: float, y: float) -> void:
	var s: Dictionary = preview.s
	var water := Rect2(x,y,534,305)
	on.plate(water.grow(2),on.LINE,3)
	# Compare coastlines without granting either village extra sight.
	on.sample.paper(on,water,s,Vector2.INF,true)
	on.sample.boundary(on,water,preview)
	Pen.icon(on,"home",Map.pos(water,G.HOME,G.Options.scale_of(s)),26)
	Map.compass(on,water.position+Vector2(38,51),.8)
	var width: float = on.length_of(preview.town_name(),20,on.display)
	on.plate(Rect2(x+69,y+8,width+26,35),Color("0d2b32d8"))
	on.write(preview.town_name(),x+82,y+32,20,on.IVORY,on.display)
	var figures := [[str(s.land.size())+" plots","chart"],[str(trees)+" trees","sapling"],[str(rocks)+" rocks","stone"],[str(s.wildlife.size())+" animals","tracks"]]
	for i in 4:
		var left := x+9+i*132
		Pen.icon(on,figures[i][1],Vector2(left+13,y+329),23)
		on.write(figures[i][0],left+33,y+334,15,on.IVORY,on.heavy)
	var field := Rect2(x,y+350,202,44)
	var hot: bool = on.register(field,"seed/edit","Click and type up to six digits. Press Esc to undo.")
	on.plate(field,on.GOLD if editing or hot else on.LINE)
	on.plate(field.grow(-1),on.INK)
	on.write("Seed",x+15,y+378,16,on.FAINT,on.heavy)
	var number := str(s.seed) if not editing else (digits if digits else "0–999999")
	on.write(number,x+77,y+378,17,on.GOLD if editing else on.IVORY,on.heavy)
	if editing and int(clock*2)%2==0:
		var cx: float = x+79+on.length_of(number,17,on.heavy)
		on.draw_rect(Rect2(cx,y+362,2,21),on.GOLD)
	on.button(Rect2(x+212,y+350,157,44),"Random seed","seed/random")
	on.button(Rect2(x+379,y+350,155,44),"Alder Bay","seed/first",false,"Return to seed 144 and keep your settings.")

func culture(on, i: int, box: Rect2) -> void:
	# Five cards share the row: positions scale with the card's width.
	var at := box.position
	var w := box.size.x
	var selected: bool = i==preview.s.culture
	var hot: bool = on.register(box,"culture/%d"%i)
	on.plate(box,on.GOLD if selected else (on.BRASS if hot else on.LINE))
	on.plate(box.grow(-2),on.JADE if selected or hot else on.OCEAN)
	on.plate(Rect2(at+Vector2(6,6),Vector2(w-12,91)),on.DEEP)
	Pen.miniature(on,"hall",i,Rect2(at+Vector2(10,8),Vector2(86,86)))
	Pen.mover(on,Pen.FLAGS,i,int(clock*7+i)%8,at+Vector2(w-34,88),1.6)
	var wave := Pen.Pose.GREET if hot else Pen.Pose.IDLE
	Pen.person(on,i,0,0,wave,int(clock*7+i)%8,at+Vector2(w*.5,90),1.8)
	Pen.person(on,i,1,1,Pen.Pose.IDLE,int(clock*4+i)%8,at+Vector2(w*.5+38,90),1.8)
	on.centered(Peoples.NAMES[i],Rect2(at+Vector2(2,102),Vector2(w-4,27)),19,on.GOLD if selected else on.IVORY,on.display)
	on.centered(Peoples.HERITAGE[i],Rect2(at+Vector2(2,131),Vector2(w-4,21)),14,on.FAINT)
	on.lines(Peoples.DESCRIPTIONS[i],at.x+14,at.y+172,w-28,14,on.IVORY,18)

func draw(on) -> void:
	var game=on.game
	var box := Rect2((on.size*.5-Vector2(616,419)).round(),Vector2(1232,838))
	var x := box.position.x
	var y := box.position.y
	on.window(box,"Free play","menu")
	conditions(on,x+28,y+83)
	island(on,x+670,y+83)
	on.write("Choose your people",x+28,y+522,21,on.IVORY,on.display)
	on.write("Specialties work 25% faster. Every trade is available to every community.",x+282,y+521,16,on.FAINT)
	var peoples: int = Peoples.NAMES.size()
	var pitch := 1184.0/peoples
	for i in peoples:
		culture(on,i,Rect2(x+28+pitch*i,y+541,pitch-8,213))
	on.button(Rect2(x+28,y+773,186,46),"Back","menu")
	var notice: String = game.welcome.notice(game)
	on.centered(notice if game.save_issue=="" else game.save_issue,Rect2(x+226,y+771,686,50),15,on.FAINT if game.save_issue=="" else on.ORANGE,on.normal)
	on.button(Rect2(x+925,y+773,279,46),"Set sail","begin",true)
