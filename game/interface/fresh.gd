extends "page.gd"

# A new island: where it lies, what it holds and who settles it.
const Map:=preload("cartography.gd")
const Sim:=preload("../core/voyage.gd")
const Options:=Sim.Options
const Peoples:=Sim.Communities
const Mettle:=preload("../core/mettle.gd")
const Advanced:=preload("advanced.gd")
const Treasury:=preload("treasury.gd")
const Frontier=Sim.Frontier
const OPENINGS:={
	"battle":"Settle one island with up to four opponents. Defend your Hall and take theirs.",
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
var choosing:=false
var advanced:=false
var seats:=[]
var typing:=false
var digits:=""

# Their crafts, and what their soldiers are like where that counts.
func about(people:int) -> String:
	return Peoples.DESCRIPTIONS[people]+("" if Mettle.alike(preview.s) else "\n"+Mettle.portrait(people))

# How much of its tree the campaign has opened for this people.
func studies(people:int) -> String:
	if Options.pick(game.next_options,"research"):return "No research"
	return "Research: %d of %d"%[Sim.Research.counted(game.treasury.options(people),people),Sim.Research.size(people)]

func begin(_words:Array) -> void:
	var last:Dictionary=game.hud.front.current
	game.next_seed=144 if last.is_empty() else randi_range(0,999999)
	game.next_mode=last.get("mode","village")
	game.next_culture=last.get("culture",0)
	game.next_options=last.get("options",Options.STANDARD).duplicate()
	game.next_options.erase("opponents")
	# Seasons matter unless the player has decided against them.
	if not game.next_options.has("severity"):game.next_options.seasons=true
	seats=last.get("lineup",[]).duplicate(true)
	var count:=maxi(1,seats.size())
	while seats.size()<4:seats.append(Frontier.DEFAULT[0].duplicate())
	game.next_opponents=seats.slice(0,count)
	refresh()

func gone() -> bool:
	return not game.front

# The very island that will be settled.
func refresh() -> void:
	var options:Dictionary=game.next_options.duplicate()
	if game.next_mode=="battle":options.opponents=game.next_opponents.size()
	preview.start_at_hall(game.next_seed,game.next_culture,options,game.next_mode=="shore")
	preview.s.mode=game.next_mode

func title() -> String:
	return "Advanced settings" if advanced else "Opponents" if choosing else "New island"

func size(_on) -> Vector2:
	return Vector2(RIGHT+WIDE,560)

func draw(on) -> void:
	if advanced:
		Advanced.draw(self,on)
		on.button(area(0,518,150,36),"Back",".island")
		on.button(area(160,518,190,36),"Usual settings",".usual",false,"Set all nine back",Options.changed(game.next_options)>0)
		onward(on)
		return
	if choosing:
		opponents(on)
		return
	var s:Dictionary=preview.s
	var sheet:=Rect2(box.position,Map.PIXELS)
	on.field(sheet.grow(3))
	paper.paper(on,sheet,s,Vector2.INF,true)
	paper.boundary(on,sheet,preview)
	if s.mode=="battle":
		var camps:Array=[G.HOME]+s.camps
		for seat in camps.size():
			var p:=Map.pos(sheet,camps[seat],Options.scale_of(s))
			on.draw_circle(p,6,on.INK)
			on.draw_circle(p,4,Color(Frontier.COLOURS[seat]))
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
		on.button(area(RIGHT+i*118.5,20,116.5,30),Sim.MODES[key],".mode/"+key,s.mode==key,OPENINGS[key],true,14)
		i+=1
	i=0
	for row in ROWS:
		var y:=66.+i*64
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
		on.raised(card,chosen,on.register(card,".people/%d"%people,about(people)))
		Pen.miniature(on,"hall",people,Rect2(card.position+Vector2(14,5),Vector2(card.size.x-28,76)))
		on.centered(Peoples.NAMES[people],Rect2(card.position+Vector2(0,81),Vector2(card.size.x,22)),17,on.CREAM if chosen else on.INK,on.display)
		on.centered(Peoples.HERITAGE[people].replace(" • ",", "),Rect2(card.position+Vector2(0,101),Vector2(card.size.x,20)),14,on.CREAM if chosen else on.DIM,on.normal)
		on.centered(studies(people),Rect2(card.position+Vector2(0,120),Vector2(card.size.x,20)),14,on.CREAM if chosen else on.DIM,on.normal)
	on.planned(area(0,478,box.size.x,28))
	if game.save_issue:on.lines(game.save_issue,at(456,0).x,at(0,518).y,304,14,on.WARN)
	on.button(area(0,518,150,36),"Back","close/"+key)
	var changed:=Options.changed(game.next_options)
	on.button(area(160,518,190,36),"Advanced settings",".advanced",false,"First season, map, mines, soldiers and more"+(". %d changed"%changed if changed else ""))
	if changed:on.centered("%d changed"%changed,area(356,518,90,36),15,on.DIM,on.heavy)
	if not game.save_issue:Treasury.shelf(on,game,area(500,518,232,36))
	onward(on)

# In a Land battle the opponents are chosen before the island is settled.
func onward(on) -> void:
	if preview.s.mode=="battle":on.button(area(box.size.x-190,518,190,36),"Opponents",".setup",true,"",true,18)
	else:on.button(area(box.size.x-190,518,190,36),"Set sail","begin",true,"",true,18)

func opponents(on) -> void:
	var count:int=game.next_opponents.size()
	on.write("Opponents",at(0,0).x,at(0,26).y,20,on.INK,on.heavy)
	for i in 4:on.button(area(112+i*46,0,42,36),str(i+1),".count/%d"%(i+1),count==i+1)
	on.write("You lead "+Peoples.NAMES[game.next_culture],at(320,0).x,at(0,26).y,19,on.INK,on.display,on.R,636)
	on.write("Defend your Hall and capture every opposing Hall on the island.",at(0,0).x,at(0,63).y,18,on.INK)
	on.write("Civilization",at(72,0).x,at(0,95).y,16,on.DIM,on.heavy)
	on.write("Difficulty",at(700,0).x,at(0,95).y,16,on.DIM,on.heavy)
	for i in count:
		var y:=103+i*80
		var order:Dictionary=seats[i]
		var colour:=Color(Frontier.COLOURS[i+1])
		on.field(area(0,y,60,67))
		if order.culture>=0:Pen.miniature(on,"hall",order.culture,area(4,y+3,52,48))
		else:on.centered("?",area(0,y,60,52),30,on.INK,on.display)
		on.draw_rect(area(4,y+55,52,8),on.INK)
		on.draw_rect(area(5,y+56,50,6),colour)
		for j in 6:
			var c:=j-1
			var label:String=Peoples.NAMES[c] if c>=0 else "Random"
			var hint:String=about(c) if c>=0 else "Draw a remaining civilization when you set sail."
			on.button(area(72+j*102,y+11,100,44),label,".nation/%d/%d"%[i,c],order.culture==c,hint,true,14)
		for level in 3:
			on.button(area(700+level*87,y+11,85,44),Frontier.LEVELS[level],".level/%d/%d"%[i,level],order.level==level,"",true,16)
	on.write("Hard opponents fortify sooner and send larger armies. All towns start with the same stores.",at(0,0).x,at(0,453).y,16,on.INK)
	on.planned(area(0,478,box.size.x,28))
	on.button(area(0,518,150,36),"Back",".island")
	if game.save_issue:on.write(game.save_issue,at(170,0).x,at(0,540).y,14,on.WARN)
	on.button(area(box.size.x-190,518,190,36),"Set sail","begin",true,"",true,18)

func act(words:Array) -> void:
	if words[0]==".type":
		typing=true
		digits=""
		return
	typing=false
	match words[0]:
		".setup":
			choosing=true
			advanced=false
			return
		".island":
			choosing=false
			advanced=false
		".advanced":
			advanced=true
			return
		".advance":
			if words.size()==3 and Options.USUAL.has(words[1]) and int(words[2]) in range(Options.CHOICES[words[1]].size()):
				Options.choose(game.next_options,words[1],int(words[2]))
		".usual":
			for key in Options.USUAL:Options.choose(game.next_options,key,Options.USUAL[key])
		".count":
			game.next_opponents=seats.slice(0,clampi(int(words[1]),1,4))
			return
		".nation",".level":
			var i:=int(words[1])
			var value:=int(words[2])
			if i in range(game.next_opponents.size()):
				if words[0]==".nation" and value in range(-1,Peoples.NAMES.size()):seats[i].culture=value
				if words[0]==".level" and value in range(3):seats[i].level=value
			return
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
