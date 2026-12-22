extends RefCounted

const Plans=preload("../core/blueprints.gd")
const Book=Plans.Book
const Mark=preload("../view/site_mark.gd")
const ROWS:=4
const COLS:=2
var ceiling:=0
var mountain:=false
var limitation:=""
var tab:=0
var offset:=0
var shelves:={}
var choices:=[]
var reasons:={}
var scroll:=0.

# A hover and a click must agree even while a worker is on the site.
static func offer(sim,cell:int) -> Dictionary:
	# Any mine stands on any mountain point, as in Settlers II.
	var seam:bool=sim.veins.has(cell)
	var probe:String="mine" if seam else "well"
	var why:String=sim.can_build(cell,probe,false).trim_prefix("Only a flag fits · ")
	return {"mountain":seam,"probe":probe,"reason":why,"ceiling":sim.capacity(cell) if not why else 0,
		"flag":sim.flag_issue(cell).is_empty()}

func open(game,cell:int) -> void:
	game.chosen_plot=cell
	game.suggested=cell
	game.modal="site"
	game.message_left=0.
	var sim=game.sim
	var site:=offer(sim,cell)
	mountain=site.mountain
	var probe:String=site.probe
	limitation=site.reason
	ceiling=site.ceiling
	tab=1 if ceiling else 0
	offset=0
	scroll=0.
	shelves.clear()
	for size in range(1,ceiling+1):shelves[size]=[]
	for category in Book.GROUPS.values():
		for kind in category:
			if (kind in sim.Geology.MINES)!=mountain:continue
			if kind in Book.CIVIC and Book.CIVIC[kind].shore!=sim.s.culture:continue
			var size:=Plans.size_of(kind)
			if size<=ceiling:shelves[size].append(kind)

func inspect(game) -> void:
	reasons.clear()
	for kind in shelves[tab]:
		reasons[kind]=game.sim.can_build(game.chosen_plot,kind,game.auto_road)
	# Keep the original grouping within both halves of the list.
	choices=shelves[tab].filter(func(kind):return reasons[kind]=="")
	choices.append_array(shelves[tab].filter(func(kind):return reasons[kind]!=""))

func last() -> int:
	return maxi(0,ceili(choices.size()/float(COLS))-ROWS)

func move(by:int) -> void:
	offset=clampi(offset+by,0,last())

func pan(delta:float) -> void:
	scroll+=delta
	if absf(scroll)>=1.:
		move(int(scroll))
		scroll-=int(scroll)

func action(game,command:String,arg:String) -> void:
	if game.modal not in ["site","catalogue"]:return
	match command:
		"sitesize":
			if not shelves.has(int(arg)):return
			tab=int(arg)
			game.modal="catalogue"
			offset=0
			scroll=0.
			inspect(game)
		"siterow":
			if game.modal=="catalogue":move(int(arg))
		"siteroad":
			if not game.sim.s.roads.has(game.chosen_plot):return
			game.selected=game.chosen_plot
			game.chosen_plot=-1
			game.suggested=-1
			game.modal=""
		"siteback":game.modal="site"

func draw(on) -> void:
	var game=on.game
	if game.modal=="catalogue":
		catalogue(on)
		return
	var road:bool=on.sim.s.roads.has(game.chosen_plot)
	var why:String=on.sim.flag_issue(game.chosen_plot)
	var title:String="Road" if road else (Plans.SIZES[ceiling]+" building plot" if ceiling else ("Site" if why else "Flag site"))
	if mountain and not road:title="Mountain ground"
	var box:=Rect2(on.size/2-Vector2(272,124),Vector2(544,248))
	var p:=box.position
	on.window(box,title)
	var caption:="A flag splits this road into two staffed sections." if road else ("Choose a road stop or preview a building." if ceiling else limitation)
	on.write(why if why and (road or ceiling) else caption,p.x+25,p.y+95,16,on.FAINT)
	if not why:card(on,p+Vector2(24,118),0,"Place flag","plotflag",true,242 if road or ceiling else 496)
	var action:=p+Vector2(24 if why else 278,118)
	var width:=496 if why else 242
	if road:card(on,action,-1,"Inspect road","siteroad",false,width)
	elif ceiling:card(on,action,Mark.MINE if mountain else ceiling,"Mine" if mountain else "Buildings","sitesize/1",false,width)
	elif why:on.centered(why,Rect2(action,Vector2(width,90)),17,on.GOLD)

func card(on,p:Vector2,size:int,title:String,action_id:String,primary:bool,w:=242) -> void:
	var rect:=Rect2(p,Vector2(w,101))
	var hot:bool=on.register(rect,action_id)
	on.plate(rect,on.GOLD if primary or hot else on.LINE)
	on.plate(rect.grow(-1),on.JADE if hot else (Color("844825") if primary else on.OCEAN))
	var at:=rect.get_center()
	if size<0:on.Pen.icon(on,"road",at-Vector2(0,16),42)
	else:Mark.draw(on,at-Vector2(0,16),size,1.,true)
	on.centered(title,Rect2(p+Vector2(0,57),Vector2(w,34)),18,on.IVORY,on.heavy)

func catalogue(on) -> void:
	var p:Vector2=on.size/2-Vector2(405,325)
	on.window(Rect2(p,Vector2(810,650)),"Mountain ground   ·   Mines" if mountain else Plans.SIZES[ceiling]+" plot   ·   Buildings")
	var game=on.game
	on.button(Rect2(p+Vector2(549,15),Vector2(186,36)),"Auto road "+("on" if game.auto_road else "off"),"auto",game.auto_road)
	for i in ceiling:
		var w:=762./ceiling
		var cell:=Rect2(p+Vector2(24+i*w,77),Vector2(w-5,49))
		on.button(cell,"Mine" if mountain else Plans.SIZES[i+1],"sitesize/"+str(i+1),tab==i+1)
		Mark.draw(on,cell.position+Vector2(30,25),Mark.MINE if mountain else i+1,1.,true)
	var list:=choices
	for i in ROWS*COLS:
		var at:=offset*COLS+i
		if at>=list.size():break
		var pos:=p+Vector2(24+(i%COLS)*358,141+floori(i/float(COLS))*106)
		row(on,Rect2(pos,Vector2(350,98)),list[at])
	if last()>0:
		var x:=p.x+747
		if offset:arrow(on,Vector2(x,p.y+141),-1)
		if offset<last():arrow(on,Vector2(x,p.y+516),1)
		var track:=Rect2(x+16,p.y+194,7,310)
		var h:=track.size.y*ROWS/(last()+ROWS)
		on.plate(track,on.INK,2)
		on.plate(Rect2(track.position+Vector2(0,(310-h)*offset/last()),Vector2(7,h)),on.BRASS,2)
	on.button(Rect2(p+Vector2(24,577),Vector2(166,49)),"‹   Site actions","siteback")
	on.centered("%d–%d of %d   ·   Choose a building to preview"%[offset*2+1,mini(list.size(),(offset+ROWS)*2),list.size()],Rect2(p+Vector2(190,576),Vector2(412,50)),15,on.FAINT)
	if not on.sim.flag_issue(game.chosen_plot):on.button(Rect2(p+Vector2(602,577),Vector2(184,49)),"Place flag","plotflag",false,"Make this plot a road endpoint","pennant")

func arrow(on,p:Vector2,step:int) -> void:
	var box:=Rect2(p,Vector2(39,41))
	on.button(box,"","siterow/"+str(step),false,"Scroll up" if step<0 else "Scroll down")
	var tip:=box.get_center()+Vector2(0,4*step)
	for sign in [-1,1]:on.draw_line(tip,tip+Vector2(sign*8,-7*step),on.GOLD,3.)

func row(on,box:Rect2,kind:String) -> void:
	var reason:String=reasons[kind]
	var available:=reason.is_empty()
	var hot:bool=on.register(box,"atplot/"+kind,reason if reason else Book.DESCRIPTIONS[kind])
	on.plate(box,on.GOLD if hot else on.LINE)
	on.plate(box.grow(-1),on.JADE if hot else (on.OCEAN if available else on.DEEP))
	var p:=box.position
	on.Pen.miniature(on,kind,on.sim.s.culture,Rect2(p+Vector2(5,4),Vector2(91,88)))
	var x:=p.x+106
	var pt:=18
	while pt>13 and on.length_of(Book.NAMES[kind],pt,on.heavy)>235:pt-=1
	on.write(Book.NAMES[kind],x,p.y+32,pt,on.IVORY if available else on.FAINT,on.heavy)
	if not available:
		on.lines(reason,x,p.y+54,229,14,on.ORANGE,18)
		return
	if Book.COST[kind].is_empty():on.write("Free",x,p.y+71,16,on.MINT,on.heavy)
	for good in Book.COST[kind]:
		var count:int=Book.COST[kind][good]
		on.Pen.icon(on,good,Vector2(x+12,p.y+65),25)
		on.write(str(count),x+29,p.y+71,15,on.GOLD if on.totals[good]>=count else on.ORANGE,on.heavy)
		x+=56
