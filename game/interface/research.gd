extends "page.gd"

# The tree of a people: what it can find out, what that needs and what the
# scholar is at. A click on an option begins it. The academy of an opponent
# shows how far that town has come.
const Invasion:=preload("../core/invasion.gd")
const Research:=preload("../core/research.gd")
const Atlas:=preload("../core/lanterns.gd")
const W:=178.
const ROW:=46.
const STEP:=13.
const TOP:=50.
const LEAST:=640.
const PANEL:=152.
const NUMBERS:=["First","Second","Third","Fourth","Fifth","Sixth","Seventh","Eighth","Ninth","Tenth"]
enum State {SHUT,WAITS,OPEN,NOW,MADE}
var picked:=""
# Which people's branch stands in the last column. The town's own at first; a
# captured academy teaches that of its builders.
var branch:=Research.OWN

func town():
	return Invasion.target(sim.rivals,cell) if cell>=0 else sim

func foreign() -> bool:
	return cell>=0

func gone() -> bool:
	return town()==null or not Research.on(town().s) or foreign() and not sim.sees(cell)

func title() -> String:
	return Invasion.name_of(town().s) if foreign() else "Research"

# The branches of single peoples this town can look into.
func branches() -> Array:
	return Research.columns(town().s).filter(func(c):return c>=Research.OWN)

# What everybody shares, and one people's branch.
func columns() -> Array:
	if branch not in branches():branch=Research.OWN
	return range(Research.OWN)+[branch]

func size(_on) -> Vector2:
	return Vector2(maxf(LEAST,columns().size()*W-10),TOP+Research.BRANCH*ROW+16+PANEL)

static func depth(id:String) -> int:
	var after:Array=Research.PAGES[id].get("after",[])
	return 1+depth(after[0]) if after else 0

func state(id:String) -> State:
	var s:Dictionary=town().s
	if id in s.research.made:return State.MADE
	if Research.subject(s)==id:return State.NOW
	if not Research.offered(s,id):return State.SHUT
	return State.WAITS if Research.lacking(s,id) else State.OPEN

func draw(on) -> void:
	var list:=columns()
	var left:=roundf((box.size.x-list.size()*W+10)*.5)
	var hot:=""
	for i in list.size():hot=column(on,list[i],left+i*W)+hot
	panel(on,hot if hot else picked if picked else usual())

# What the panel tells about while the pointer rests elsewhere.
func usual() -> String:
	var s:Dictionary=town().s
	if Research.subject(s):return Research.subject(s)
	var ready:=Research.choices(s)
	if ready:return ready[0]
	return Research.tree(s.culture).reduce(func(all,ids):return all+ids,[])[0]

func heading(c:int,ids:Array) -> String:
	var s:Dictionary=town().s
	var open:=mini(Research.opened(s,c),ids.size())
	if open:return "%d of %d discovered"%[ids.filter(func(id):return id in s.research.made).size(),ids.size()]
	if c>=Research.FOREIGN:return "No academy left"
	return "Opens with a gate" if c==Research.OWN else "Opens in chapter "+Atlas.ROMAN[c]

# → the option under the pointer.
func column(on,c:int,x:float) -> String:
	var s:Dictionary=town().s
	var ids:=Research.column(s.culture,c)
	var shut:=Research.opened(s,c)==0
	var hot:=""
	if c>=Research.OWN:
		on.field(area(x-6,-4,W+2,TOP+8+Research.BRANCH*ROW))
		if branches().size()>1:
			on.small_button(area(x,23,20,20),"left",".branch/-1","The branch of another people")
			on.small_button(area(x+W-30,23,20,20),"right",".branch/1","The branch of another people")
	on.centered(Research.title(s.culture,c),area(x,0,W-10,24),17,on.LOW if shut else on.INK,on.display)
	on.centered(heading(c,ids),area(x,22,W-10,20),14,on.LOW if shut else on.DIM)
	for n in ids.size():
		var id:String=ids[n]
		var how:=state(id)
		var step:=depth(id)*STEP
		var row:=area(x+step,TOP+n*ROW,W-10-step,38)
		var ink:Color=on.LOW if how<=State.WAITS else on.INK
		# What another subject has to offer first stands in the words below.
		for other in Research.PAGES[id].get("after",[]).filter(func(one):return one in ids):
			var from:=area(x+depth(other)*STEP+6,TOP+ids.find(other)*ROW+38,2,0).position
			on.draw_rect(Rect2(from,Vector2(2,row.get_center().y-from.y+1)),ink)
			on.draw_rect(Rect2(from.x,row.get_center().y-1,row.position.x-from.x,2),ink)
		var over:bool=on.register(row,".study/"+id)
		if over:hot=id
		on.raised(row,how==State.NOW,over and how==State.OPEN and not foreign())
		var tint:Color={State.SHUT:on.LOW,State.WAITS:on.LOW,State.OPEN:on.INK,State.NOW:on.CREAM,State.MADE:on.GOOD}[how]
		var words:String=Research.PAGES[id].name
		if how==State.NOW:
			on.centered(words,Rect2(row.position+Vector2(0,1),Vector2(row.size.x,24)),16,tint,on.heavy)
			on.gauge(Rect2(row.position+Vector2(12,25),Vector2(row.size.x-24,9)),Research.done(s,id),on.GOOD)
			continue
		on.centered(words,row,16,tint,on.normal if how<=State.WAITS else on.heavy)
		if how==State.MADE:
			on.draw_polyline(PackedVector2Array([row.end+Vector2(-23,-20),row.end+Vector2(-18,-14),row.end+Vector2(-9,-26)]),on.GOOD,3.)
		elif Research.done(s,id)>0.:on.gauge(Rect2(row.position+Vector2(12,29),Vector2(row.size.x-24,6)),Research.done(s,id),on.LOW)
	return hot

func panel(on,id:String) -> void:
	var s:Dictionary=town().s
	var how:=state(id)
	var page:Dictionary=Research.PAGES[id]
	var y:=box.size.y-PANEL
	var wide:=box.size.x-32
	on.field(area(0,y,box.size.x,PANEL))
	on.write(page.name,at(16,0).x,at(0,y+28).y,19,on.INK,on.display)
	on.write(rank(id,how),at(16,0).x,at(0,y+28).y,15,on.GOOD if how==State.MADE else on.DIM,on.normal,on.R,wide)
	var low:float=on.lines(page.deed,at(16,0).x,at(0,y+54).y,wide,16,on.INK)-box.position.y
	on.write(ties(id,how),at(16,0).x,at(0,low).y,15,on.DIM)
	if how!=State.MADE:goods(on,id,how,y+110)
	on.write(outlook(how,id),at(16,0).x,at(0,y+141).y,15,on.WARN if warns(how) else on.DIM)

func rank(id:String,how:State) -> String:
	var made:Array=town().s.research.made
	if how==State.MADE:return NUMBERS[made.find(id)]+" discovery on this island" if made.find(id)<NUMBERS.size() else "Discovered"
	if how==State.SHUT:return "Not open yet"
	return NUMBERS[made.size()]+" discovery on this island" if made.size()<NUMBERS.size() else ""

static func names(ids:Array) -> String:
	return ", ".join(ids.map(func(id):return Research.PAGES[id].name))

func ties(id:String,how:State) -> String:
	var words:=[]
	if how!=State.MADE and Research.PAGES[id].has("after"):words.append("Needs %s."%names(Research.PAGES[id].after))
	var next:=[]
	for c in Research.columns(town().s):next.append_array(Research.column(town().s.culture,c).filter(func(other):return id in Research.PAGES[other].get("after",[])))
	if next:words.append("Leads to %s."%names(next))
	return " ".join(words)

# What it takes, and of the present study how much is there or used up.
func goods(on,id:String,how:State,y:float) -> void:
	var s:Dictionary=town().s
	var bill:=Research.bill(s,id)
	var here:=academy()
	var used:={}
	for i in Research.paid(s,id):used[Research.load_at(s,id,i)]=used.get(Research.load_at(s,id,i),0)+1
	var x:=32.
	for good in bill:
		on.good(good,at(x,y))
		on.register(area(x-14,y-12,84,26),"block",Book.GOODS[good])
		var have:int=used.get(good,0)
		if how==State.NOW and here>=0 and not foreign():have=mini(bill[good],have+town().amount(here,good))
		var words:="%d / %d"%[have,bill[good]] if how==State.NOW or have else str(bill[good])
		on.write(words,at(x+20,0).x,at(0,y+6).y,16,on.GOOD if have==bill[good] else on.INK,on.heavy)
		x+=108.

func academy() -> int:
	return school(Research.subject(town().s))

# → an academy that teaches this, or any for a subject everybody knows.
func school(id:String) -> int:
	var s:Dictionary=town().s
	var people:=Research.school(id) if id else -1
	var doors:Array=s.sites.keys().filter(func(n):
		var b:Dictionary=s.sites[n]
		return b.kind==Research.KIND and not b.closing and (people in [-1,s.culture] or b.get("origin",s.culture)==people))
	doors.sort()
	return doors[0] if doors else -1

func warns(how:State) -> bool:
	return not foreign() and how>=State.OPEN and how!=State.MADE and academy()<0

static func minutes(ticks:float) -> int:
	return maxi(1,ceili(ticks/Research.MINUTE))

# Who studies and how long it takes.
func outlook(how:State,id:="") -> String:
	var s:Dictionary=town().s
	var all:=minutes(Research.ticks(s))
	if foreign():return ""
	if how==State.MADE:return "It holds on this island for good."
	if how==State.SHUT:return "Only an academy built by its people teaches it." if foreign_branch(id) else "The campaign opens it, for every island after that."
	if warns(how):return "Nobody studies yet. Build an academy."
	if how==State.WAITS:return "It takes %d minutes."%all
	if how==State.OPEN:return "Click to begin. It takes %d minutes and %d loads."%[all,Research.loads(s)]
	var left:=minutes(Research.ticks(s)*(1.-Research.done(s,Research.subject(s))))
	var words:="%s studies here. "%scholar() if scholar() else ""
	return words+"About %d of %d minutes to go. The next discovery takes %d minutes and %d loads."%[left,all,all+2,Research.loads(s)+1]

func scholar() -> String:
	var here:=academy()
	if here<0 or not sim.Assignments.ready(sim.s.sites[here]):return ""
	return sim.Assignments.Residents.name_of(sim.s,sim.s.sites[here].crew[0])

func foreign_branch(id:String) -> bool:
	return id!="" and Research.school(id) not in [-1,town().s.culture]

func act(words:Array) -> void:
	if words[0]==".branch":
		var list:=branches()
		branch=list[posmod(list.find(branch)+int(words[1]),list.size())]
		picked=""
	if words[0]!=".study":return
	picked=words[1]
	if not foreign() and state(picked)==State.OPEN:game.act("study/"+picked)
