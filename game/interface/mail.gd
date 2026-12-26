extends "page.gd"

# The post: one message at a time, the newest first (RttR iwPostWindow).
const MARKS:={"Town":"houses","Land":"survey","Council":"door","Watch":"helmet"}
var index:=0

func title() -> String:
	return "Messages"

func list() -> Array:
	return game.sim.s.get("reports",[])

func size(_on) -> Vector2:
	return Vector2(320,204)

static func moment(sim_now,tick:int) -> String:
	var minutes:=floori((sim_now.s.tick-tick)*preload("../core/calendar.gd").REAL_SECONDS/sim_now.HZ/60.)
	return "just now" if minutes<1 else "%d min ago"%minutes if minutes<60 else "%d h ago"%(minutes/60)

func draw(on) -> void:
	var letters:=list()
	var story:bool=game.sim.s.has("campaign")
	if not letters:
		on.centered("No messages",area(0,20,320,100),17,on.DIM,on.normal)
	else:
		index=clampi(index,0,letters.size()-1)
		var entry:Dictionary=letters[index]
		game.read(entry)
		on.field(area(0,0,320,150))
		var b:Dictionary=game.sim.s.sites.get(entry.cell,{})
		if b:on.thumb(b.kind,b.get("origin",game.sim.s.culture),at(160,38))
		else:on.mark(MARKS[entry.topic],at(160,38))
		on.lines(entry.message,at(16,0).x,at(0,86).y,288,17,on.INK,21.,on.C)
		on.write(moment(game.sim,entry.tick),at(10,0).x,at(0,18).y,13,on.DIM)
	var y:=164.
	if story:on.token(at(232 if letters else 140,y-3),"tablet","open/letter","The letter")
	if not letters:return
	var last:=letters.size()-1
	on.small_button(area(0,y,34,34),"first",".show/0","Newest",index>0)
	on.small_button(area(38,y,34,34),"left",".show/%d"%(index-1),"Newer",index>0)
	on.centered("%d / %d"%[index+1,letters.size()],area(74,y,64,34),15,on.INK,on.normal)
	on.small_button(area(140,y,34,34),"right",".show/%d"%(index+1),"Older",index<last)
	on.small_button(area(178,y,34,34),"last",".show/%d"%last,"Oldest",index<last)
	on.token(at(274,y-3),"hand","go/%d"%letters[index].cell,"Go there")
	on.small_button(area(294,4,22,22),"cross",".drop","Throw away")

func act(words:Array) -> void:
	match words[0]:
		".show":index=int(words[1])
		".drop":
			var letters:=list()
			if letters:letters.remove_at(index)
			if letters.is_empty():game.sim.s.erase("reports")
