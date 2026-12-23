extends "page.gd"

# A new island: where it lies, what it holds and who settles it.
const Map:=preload("cartography.gd")
const Sim:=preload("../core/voyage.gd")
const Options:=Sim.Options
const Peoples:=Sim.Communities
const OPENINGS:={
	"village":"The Hall is well stocked and the charter names the first goals.",
	"shore":"The Hall starts with fewer goods.",
	"race":"Gullhaven settles a coast of its own. Light the headland first, or take its Hall.",
}
const ROWS:=[["landscape","Landscape"],["size","Size"],["resources","Resources"],["supplies","Stores"]]
const RIGHT:=488.
const WIDE:=472.
var paper:=Map.new()
var preview:=Sim.new()
var clock:=0.
var typing:=false
var digits:=""

func begin(_words:Array) -> void:
	var last:Dictionary=game.hud.front.current
	game.next_seed=144 if last.is_empty() else randi_range(0,999999)
	game.next_mode=last.get("mode","village")
	game.next_culture=last.get("culture",0)
	game.next_options=last.get("options",Options.STANDARD).duplicate()
	refresh()

func gone() -> bool:
	return not game.front

# The very island that will be settled.
func refresh() -> void:
	preview.begin_free(game.next_seed,game.next_mode,game.next_culture,game.next_options)

func title() -> String:
	return "New island"

func size(_on) -> Vector2:
	return Vector2(RIGHT+WIDE,560)

func draw(on) -> void:
	var s:Dictionary=preview.s
	var sheet:=Rect2(box.position,Map.PIXELS)
	on.field(sheet.grow(3))
	paper.paper(on,sheet,s,Vector2.INF,true)
	paper.boundary(on,sheet,preview)
	on.write("Island",at(2,0).x,at(0,304).y,16,on.INK,on.heavy)
	var plate:=area(60,284,110,30)
	var hot:bool=on.register(plate,".type","Type a number with up to six digits")
	on.field(plate,typing,hot)
	var number:=digits if typing else str(s.seed)
	on.centered(number+("_" if typing and int(Time.get_ticks_msec()/400.)%2 else ""),plate,16,on.INK)
	on.button(area(178,284,130,30),"Another one",".roll")
	on.write(preview.town_name(),at(320,0).x,at(0,304).y,17,on.INK,on.display,on.R,144)
	on.write("Beginning",at(RIGHT,0).x,at(0,14).y,15,on.DIM,on.heavy)
	var i:=0
	for key in OPENINGS:
		on.button(area(RIGHT+i*158,20,156,30),Sim.MODES[key],".mode/"+key,s.mode==key,OPENINGS[key])
		i+=1
	i=0
	for row in ROWS:
		var y:=66.+i*56
		on.write(row[1],at(RIGHT,0).x,at(0,y+12).y,15,on.DIM,on.heavy)
		var coast:bool=row[0]=="landscape"
		var names:Array=G.Shores.NAMES if coast else Options.LABELS[row[0]]
		var step:=(WIDE+2)/names.size()
		for n in names.size():
			on.button(area(RIGHT+n*step,y+18,step-2,30),names[n],".option/%s/%d"%[row[0],n],s.options.get(row[0],0)==n,G.Shores.DESCRIPTIONS[n] if coast else "",true,14)
		i+=1
	var pitch:=(RIGHT+WIDE+6)/Peoples.NAMES.size()
	for people in Peoples.NAMES.size():
		var card:=area(people*pitch,328,pitch-6,144)
		var chosen:bool=people==s.culture
		on.raised(card,chosen,on.register(card,".people/%d"%people,Peoples.DESCRIPTIONS[people]))
		Pen.miniature(on,"hall",people,Rect2(card.position+Vector2(14,10),Vector2(card.size.x-28,84)))
		on.centered(Peoples.NAMES[people],Rect2(card.position+Vector2(0,94),Vector2(card.size.x,22)),17,on.CREAM if chosen else on.INK,on.display)
		on.centered(Peoples.HERITAGE[people].replace(" • ",", "),Rect2(card.position+Vector2(0,116),Vector2(card.size.x,20)),14,on.CREAM if chosen else on.DIM,on.normal)
	on.planned(area(0,478,box.size.x,28))
	if game.save_issue:on.write(game.save_issue,at(170,0).x,at(0,540).y,14,on.WARN)
	on.button(area(0,518,150,36),"Back","close/"+key)
	on.button(area(box.size.x-190,518,190,36),"Set sail","begin",true,"",true,18)

func act(words:Array) -> void:
	if words[0]==".type":
		typing=true
		digits=""
		return
	typing=false
	match words[0]:
		".roll":game.next_seed=randi_range(0,999999)
		".mode":game.next_mode=words[1]
		".people":
			if int(words[1]) in range(Peoples.NAMES.size()):game.next_culture=int(words[1])
		".option":
			if words[1]=="landscape":Options.choose_coast(game.next_options,int(words[2]))
			else:game.next_options[words[1]]=clampi(int(words[2]),0,2)
	refresh()

# → whether the key belonged to the number.
func press(code:int) -> bool:
	if not typing:return false
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_ESCAPE]:
		typing=false
		if digits and code!=KEY_ESCAPE:
			game.next_seed=int(digits)
			refresh()
	elif code in [KEY_BACKSPACE,KEY_DELETE]:digits=digits.left(-1)
	elif digits.length()<6 and code in range(KEY_0,KEY_9+1):digits+=str(code-KEY_0)
	elif digits.length()<6 and code in range(KEY_KP_0,KEY_KP_9+1):digits+=str(code-KEY_KP_0)
	return true
