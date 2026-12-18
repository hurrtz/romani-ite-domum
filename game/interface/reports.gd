extends RefCounted

const Lens=preload("../view/lens.gd")

const Log=preload("../core/reports.gd")
const G=preload("../core/grid.gd")
const Pen=preload("../view/brush.gd")
const Book=Log.Book
const FILTERS:=["All","Town","Land","Council","Watch","Workshops"]
const ICONS:={"Town":"board","Land":"ore","Council":"treaty","Watch":"shield"}
const PAGE:=7

var filter:="All"
var page:=0

func rows(town) -> Array:
	var s:Dictionary=town.s
	if filter=="Workshops":
		var shops:=[]
		for cell in s.sites:
			var b:Dictionary=s.sites[cell]
			if b.ready and not b.closing and b.kind in Book.RECIPES:
				var row:=Log.summary(b)
				row.cell=cell
				shops.append(row)
		shops.sort_custom(func(a,b):return a.percent<b.percent or (a.percent==b.percent and a.cell<b.cell))
		return shops
	var events:Array=s.get("reports",[])
	return events if filter=="All" else events.filter(func(e):return e.topic==filter)

func handle(game, action:String,arg:String) -> void:
	if game.watching:return
	match action:
		"reports":
			filter=arg if arg in FILTERS else "All"
			page=0
			game.modal="reports"
		"reportpage":
			if game.modal=="reports":page=maxi(0,int(arg))
		"locate":
			var cell:=int(arg)
			if game.modal!="reports" or not rows(game.sim).any(func(item):return item.cell==cell):return
			game.reset_tools()
			game.modal=""
			game.center=Lens.pos(cell)
			game.magnification=maxf(1.5,game.magnification)
			if game.sim.s.sites.has(cell):game.selected=cell
			else:game.suggested=cell

func draw(on) -> void:
	var box:=Rect2(on.size/2-Vector2(458,348),Vector2(916,696))
	var x:=box.position.x
	var y:=box.position.y
	var town=on.sim
	var s:Dictionary=town.s
	var list:=rows(town)
	var shops:=filter=="Workshops"
	var pages:=maxi(1,ceili(float(list.size())/PAGE))
	page=clampi(page,0,pages-1)
	on.window(box,"Island reports")
	on.button(Rect2(x+651,y+16,195,36),"Island ledger","ledger",false,"Stock and trade","board",15)
	for i in FILTERS.size():
		var item:String=FILTERS[i]
		on.button(Rect2(x+24+i*139,y+75,132 if i<5 else 173,39),item,"reports/"+item,filter==item)
	var hint:="Newest first    ·    Choose a report to visit its location"
	if shops:hint="Working time over the last minute   ·   Main cause of downtime in gold   ·   Choose a workshop to inspect it"
	on.write(hint,x+28,y+144,15,on.FAINT)
	if not list:
		on.centered("No workshops yet" if shops else "No reports yet",Rect2(x+20,y+274,876,84),21,on.IVORY,on.display)
	for i in range(page*PAGE,mini(list.size(),(page+1)*PAGE)):
		var entry:Dictionary=list[i]
		var cell:int=entry.cell
		var area:=Rect2(x+24,y+159+(i%PAGE)*63,868,58)
		var hot:bool=on.register(area,"locate/%d"%cell,"Visit this plot")
		on.plate(area,on.JADE if hot else on.OCEAN)
		var origin:=area.position
		if shops:
			var b:Dictionary=s.sites[cell]
			Pen.miniature(on,b.kind,s.culture,Rect2(origin+Vector2(4,3),Vector2(64,51)))
			on.write(Book.NAMES[b.kind],origin.x+81,origin.y+23,17,on.IVORY,on.heavy)
			var status:String=town.status(cell)
			while on.length_of(status,14)>299:status=status.left(-2)+"…"
			on.write(status,origin.x+81,origin.y+44,14,on.FAINT)
			on.progress_bar(Rect2(origin+Vector2(389,26),Vector2(114,8)),maxi(0,entry.percent)*.01)
			on.write("%d%%"%entry.percent if entry.time else "—",origin.x+518,origin.y+35,17,on.MINT,on.heavy)
			on.write(entry.delay,origin.x+594,origin.y+24,15,on.GOLD,on.heavy)
			on.write("Last %d s"%entry.time,origin.x+594,origin.y+45,14,on.FAINT)
		else:
			Pen.icon(on,ICONS[entry.topic],origin+Vector2(32,29),30)
			on.write(entry.topic,origin.x+65,origin.y+24,15,on.GOLD,on.heavy)
			on.write(on.elapsed(entry.tick),origin.x+65,origin.y+45,14,on.FAINT)
			var text:String=entry.message
			while on.length_of(text,16)>555:text=text.left(-2)+"…"
			on.write(text,origin.x+190,origin.y+35,16,on.IVORY)
		on.write("Visit  ›",origin.x+784,origin.y+35,16,on.GOLD,on.heavy)
	if page>0:on.button(Rect2(x+25,y+627,150,41),"Previous","reportpage/%d"%(page-1))
	on.centered("Page %d of %d"%[page+1,pages],Rect2(x+300,y+626,316,41),16,on.FAINT)
	if page+1<pages:on.button(Rect2(x+741,y+627,150,41),"Next","reportpage/%d"%(page+1))
