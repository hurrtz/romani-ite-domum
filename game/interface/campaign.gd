extends RefCounted

const Story = preload("../core/lanterns.gd")
const Peoples = preload("../core/communities.gd")
const Chart = preload("route_map.gd")
const Paper = preload("../art/vellum.png")
const Pen = preload("../view/brush.gd")
const Gateway = preload("../view/gateway.gd")
const INK := Color("472728")
const OCHRE := Color("824121")
const LAST := 4
var chart := Chart.new()
var clock := 0.
var port := 0
var pilot := 0
var reply := false

func open(game, which := -1) -> void:
	if not game.front:
		return
	port = mini(game.journal.unlocked,LAST) if which<0 else clampi(which,0,LAST)
	pilot = game.welcome.current.get("culture",0)
	reply = false
	game.modal = "campaign"
	game.save_issue = ""

func handle(game, action: String, arg: String) -> void:
	if not game.front or game.modal!="campaign":
		return
	match action:
		"port":
			port = posmod(int(arg),Story.PORTS.size())
			reply = false
			game.save_issue = ""
		"pilot":
			if port==LAST:
				pilot = clampi(int(arg),0,Peoples.NAMES.size()-1)
		"reply":
			if game.journal.best(port):
				reply = not reply
		"setsail":
			game.begin_chapter(port,pilot)

func press(game, code: int) -> void:
	match code:
		KEY_LEFT,KEY_UP: handle(game,"port",str(port-1))
		KEY_RIGHT,KEY_DOWN,KEY_TAB: handle(game,"port",str(port+1))
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5: handle(game,"port",str(code-KEY_1))
		KEY_R: handle(game,"reply","")

static func letter(on, p: Vector2, text: String, signature: String) -> void:
	on.draw_texture_rect(Paper,Rect2(p,Vector2(584,196)),false)
	on.lines(text,p.x+48,p.y+50,488,17,INK,23)
	on.write("—   "+signature,p.x+42,p.y+158,17,OCHRE,on.display,on.R,491)

func draw(on) -> void:
	var game = on.game
	var journal = game.journal
	var box := Rect2(on.size/2-Vector2(626,411),Vector2(1252,822))
	var a := box.position
	var c: Dictionary = Story.PORTS[port]
	var open_port: bool = port<=journal.unlocked
	var key := Story.culture(port,pilot)
	var best: int = journal.best(port,key)
	var won: bool = journal.best(port)>0
	on.window(box,Story.NAME,"title")
	for i in Story.PORTS.size():
		var p := a+Vector2(845+i*49,33)
		var acquired: bool = journal.best(i)>0
		if on.register(Rect2(p-Vector2.ONE*22,Vector2.ONE*44),"port/%d"%i,Story.PORTS[i].keepsake):
			on.draw_circle(p,22,on.JADE)
		Chart.gift(on,i,p,43,Color.WHITE if acquired else Color("76929780"))
	on.write("%d of 5"%journal.times.size(),a.x+1084,a.y+41,18,on.GOLD,on.heavy)
	chart.draw(on,a+Vector2(26,80),port,pilot)
	on.centered("Select an island   ·   Browse with the arrow keys",Rect2(a+Vector2(29,687),Vector2(578,40)),16,on.FAINT,on.normal)
	var x := a.x+640
	var y := a.y
	var name: String = on.sim.island_name(c.seed)
	on.write("CHAPTER "+Story.ROMAN[port]+"     ·     "+name.to_upper(),x+10,y+101,15,on.GOLD,on.heavy)
	on.write(c.title,x+9,y+142,32,on.IVORY,on.display)
	var value: String = Peoples.NAMES[key]
	if best:
		value += "   ·   Best  "+on.elapsed(best)
	elif not open_port:
		value += "   ·   Locked"
	elif port==LAST:
		value += "   ·   Choose your community below"
	on.write(value,x+11,y+171,17,on.MINT if best else on.FAINT,on.heavy)
	Chart.gift(on,port,Vector2(x+493,y+120),100)
	on.centered(c.keepsake,Rect2(x+397,y+166,192,24),14,on.GOLD)
	letter(on,Vector2(x,y+192),c.ending if reply else c.letter,"From the pilots’ log" if reply else c.writer)
	if won:
		on.button(Rect2(x+11,y+395,155,33),"First letter" if reply else "Read the reply","reply",false,"Switch letters  ·  R","book",15)
		on.lines(c.arrival,x+183,y+409,392,15,on.FAINT,20)
	else:
		on.lines(c.arrival,x+12,y+411,557,17,on.IVORY,22)
	# The gate wins the chapter. The letter's requests stand below it.
	Gateway.icon(on,Vector2(x+31,y+491),52,won,clock)
	on.write("Find the old gate and bring it inside your border",x+64,y+498,17,on.IVORY,on.heavy)
	var pitch := 31 if port==LAST else 36
	for i in c.goals.size():
		var row: Array = c.goals[i]
		var at := Vector2(x+9,y+523+i*pitch)
		on.draw_line(at,at+Vector2(563,0),on.OCEAN)
		Pen.icon(on,row[3],at+Vector2(22,pitch*.5),27)
		on.write(row[2],at.x+55,at.y+pitch*.5+6,16,on.FAINT)
		on.write("× %d"%row[1] if row[0]!="charter" and row[1]>1 else "Request",at.x+435,at.y+pitch*.5+6,15,on.GOLD if row[0]!="charter" and row[1]>1 else on.FAINT,on.normal,on.R,116)
	if port==LAST:
		var pilots: int = Peoples.NAMES.size()
		var width := 568.0/pilots
		for i in pilots:
			var label: String = Peoples.NAMES[i]
			on.button(Rect2(x+9+i*width,y+622,width-6,41),label,"pilot/%d"%i,pilot==i,Peoples.DESCRIPTIONS[i],"",13)
		on.centered(Peoples.DESCRIPTIONS[pilot],Rect2(x+9,y+667,562,36),16,on.MINT,on.normal)
	var bottom := y+742
	on.draw_line(Vector2(a.x+26,bottom-12),Vector2(a.x+1226,bottom-12),on.LINE)
	on.button(Rect2(a.x+29,bottom+9,171,47),"Main menu","title")
	var note: String = game.save_issue if game.save_issue else journal.notice()
	var tip: String = game.welcome.notice(game) if open_port else "You can read all five letters before you sail."
	if journal.pending:
		on.button(Rect2(a.x+810,bottom+9,147,47),"Retry saving","retry")
	var space := 573 if journal.pending else 739
	if note:
		on.centered(note,Rect2(a.x+211,bottom,space,31),15,on.ORANGE,on.heavy)
	on.centered(tip,Rect2(a.x+211,bottom+(32 if note else 8),space,31 if note else 49),15,on.FAINT,on.normal)
	if open_port:
		on.button(Rect2(a.x+972,bottom+9,250,47),"Replay chapter" if won else "Set sail","setsail",true,game.welcome.notice(game))
	else:
		on.centered("Finish Chapter "+Story.ROMAN[port-1]+" first",Rect2(a.x+945,bottom+5,285,56),17,on.GOLD)
