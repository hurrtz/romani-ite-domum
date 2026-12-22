extends RefCounted

# The statistics of Settlers II. One page draws a single figure of the town
# over time, the other what its workshops made. When two towns share the
# coast, both lines run in one chart.
const Annals = preload("../core/annals.gd")
const Pen = preload("../view/brush.gd")
const OURS := Color("c98500")
const THEIRS := Color("3987e5")
# Marks along the time axis, and the unit they count in.
const MARKS := [[3,5,"min"],[4,15,"min"],[4,1,"h"],[4,4,"h"]]
static var page := "town"
static var figure := Annals.LAND
static var span := 0

static func handle(game, action: String, arg: String) -> void:
	if action=="statistics":
		if arg in ["town","goods"]:page = arg
		game.modal = "statistics"
		game.message_left = 0.0
	elif game.modal!="statistics":return
	elif action=="figure":figure = clampi(int(arg),0,Annals.NAMES.size()-1)
	elif action=="span":span = clampi(int(arg),0,Annals.SPANS.size()-1)

static func number(value: int, of: int) -> String:
	return "%d %%"%value if of==Annals.WORK else str(value)

# A round number at or above the highest value, easy to halve.
static func ceiling(high: int) -> int:
	if high<=4:return 4
	var unit := int(pow(10,floori(log(high)/log(10.0))))
	for step in [1,2,4,6,8,10]:
		if step*unit>=high:return step*unit
	return high

static func past(ago: int) -> String:
	var minutes := roundi(ago*Annals.Calendar.REAL_SECONDS/Annals.Calendar.HZ/60.0)
	if ago==0:return "Now"
	if minutes<1:return "Less than a minute ago"
	if minutes<60:return "%d min ago"%minutes
	return "%d h ago"%(minutes/60) if minutes%60==0 else "%d h %d min ago"%[minutes/60,minutes%60]

static func towns(on) -> Array:
	var game = on.game
	if not game.sim.rival:return [[on.sim,on.sim.town_name(),OURS]]
	return [[game.sim,game.sim.town_name(),OURS],[game.sim.rival,game.sim.rival.town_name(),THEIRS]]

static func draw(on) -> void:
	var box := Rect2(on.size/2-Vector2(470,322),Vector2(940,644))
	on.window(box,"Statistics")
	var x := box.position.x
	var y := box.position.y
	on.button(Rect2(x+636,y+18,112,34),"Town","statistics/town",page=="town","The town from the first day to now","",15)
	on.button(Rect2(x+756,y+18,112,34),"Goods made","statistics/goods",page=="goods","What the workshops and the land gave","",15)
	if page=="town":town_page(on,x,y)
	else:goods_page(on,x,y)
	for i in Annals.SPANS.size():
		on.button(Rect2(x+286+i*104,box.end.y-56,98,36),Annals.SPANS[i],"span/%d"%i,i==span,"The last "+Annals.SPANS[i].replace(" min"," minutes").replace("1 h","hour").replace(" h"," hours"),"",15)
	on.write("At normal speed",box.end.x-226,box.end.y-32,14,on.FAINT,on.normal,on.R,200)

static func axis(on, plot: Rect2, top: int, of: int) -> void:
	for i in 3:
		var at := roundf(plot.end.y-plot.size.y*i/2.0)
		on.draw_line(Vector2(plot.position.x,at),Vector2(plot.end.x,at),on.LINE if i==0 else Color(on.LINE,.45))
		on.write(number(top*i/2,of),plot.position.x-89,at+5,14,on.FAINT,on.normal,on.R,80)
	var marks: Array = MARKS[span]
	for i in marks[0]+1:
		var at := roundf(plot.end.x-plot.size.x*i/marks[0])
		on.draw_line(Vector2(at,plot.end.y),Vector2(at,plot.end.y+5),on.LINE)
		on.write("Now" if i==0 else "%d %s"%[i*marks[1],marks[2]],at-40,plot.end.y+23,14,on.FAINT,on.normal,on.C,80)

static func town_page(on, x: float, y: float) -> void:
	var rows := towns(on)
	var range: int = Annals.KEPT*Annals.step(span)
	var series := rows.map(func(row):return Annals.line(row[0],span))
	for i in Annals.NAMES.size():
		var area := Rect2(x+24,y+80+i*61,246,55)
		var hot: bool = on.register(area,"figure/%d"%i,"Show over time")
		on.plate(area,on.BRASS if i==figure else on.LINE,4)
		on.plate(area.grow(-1),Color("884e28") if i==figure else (on.JADE if hot else on.OCEAN),3)
		on.write(Annals.NAMES[i],area.position.x+13,area.position.y+22,15,on.IVORY,on.heavy)
		var now: PackedInt32Array = series[0].back()[1]
		on.write(number(now[i],i),area.position.x+13,area.position.y+44,16,on.GOLD,on.heavy)
		if rows.size()>1:
			on.write("%s  %s"%[rows[1][1],number(series[1].back()[1][i],i)],area.end.x-162,area.position.y+44,14,on.FAINT,on.normal,on.R,150)
		else:
			var gain: int = now[i]-series[0].front()[1][i]
			on.write("no change" if gain==0 else "%+d"%gain,area.end.x-162,area.position.y+44,14,on.FAINT,on.normal,on.R,150)
	on.write(Annals.NAMES[figure],x+300,y+101,20,on.IVORY,on.display)
	var plot := Rect2(x+350,y+136,548,376)
	var top := 100
	if figure!=Annals.WORK:
		top = ceiling(series.map(func(points):return points.map(func(p):return p[1][figure]).max()).max())
	axis(on,plot,top,figure)
	if rows.size()>1:
		var at: float = plot.end.x
		for i in [1,0]:
			at -= on.length_of(rows[i][1],15,on.normal)
			on.write(rows[i][1],at,y+101,15,on.IVORY)
			on.draw_line(Vector2(at-24,y+96),Vector2(at-8,y+96),rows[i][2],3)
			at -= 46
	var spot := func(p) -> Vector2:return Vector2(plot.end.x-plot.size.x*p[0]/range,plot.end.y-plot.size.y*p[1][figure]/top)
	for i in range_down(rows.size()):
		var way := PackedVector2Array(series[i].map(spot))
		if way.size()>1:on.draw_polyline(way,rows[i][2],2.0,true)
		on.draw_circle(way[-1],6,on.DEEP)
		on.draw_circle(way[-1],4,rows[i][2])
	if not plot.grow(8).has_point(on.pointer):return
	# The entry nearest to the pointer, told for both towns.
	var points: Array = series[0]
	var near: int = 0
	for i in points.size():
		if absf(spot.call(points[i]).x-on.pointer.x)<absf(spot.call(points[near]).x-on.pointer.x):near = i
	var here: Vector2 = spot.call(points[near])
	on.draw_line(Vector2(here.x,plot.position.y),Vector2(here.x,plot.end.y),on.FAINT)
	var words := past(points[near][0])
	for i in rows.size():
		if near>=series[i].size():continue
		var p: Array = series[i][near]
		on.draw_circle(spot.call(p),6,on.DEEP)
		on.draw_circle(spot.call(p),4,rows[i][2])
		words += "   ·   "+(rows[i][1]+"  " if rows.size()>1 else "")+number(p[1][figure],figure)
	on.register(plot.grow(8),"block",words)

static func range_down(n: int) -> Array:
	return range(n-1,-1,-1)

# Every good has a scale of its own, with its highest column named.
static func goods_page(on, x: float, y: float) -> void:
	var points := Annals.line(on.sim,span)
	var steps: int = Annals.KEPT+1
	for i in Annals.MADE.size():
		var good: Array = Annals.MADE[i]
		var area := Rect2(x+24+(i%5)*179,y+80+(i/5)*164,172,156)
		on.plate(area,on.OCEAN,4)
		Pen.icon(on,good[1],area.position+Vector2(22,22),28)
		on.write(good[0],area.position.x+42,area.position.y+27,15,on.IVORY,on.heavy)
		var key: int = Annals.NAMES.size()+i
		on.write(str(points.back()[1][key]-points.front()[1][key]),area.end.x-72,area.position.y+27,16,on.GOLD,on.heavy,on.R,60)
		var plot := Rect2(area.position+Vector2(10,58),Vector2(155,84))
		var made := []
		for k in range(1,points.size()):made.append(points[k][1][key]-points[k-1][1][key])
		var high: int = made.max() if made else 0
		on.write("Peak %d"%high if high else "None",area.position.x+12,area.position.y+50,13,on.FAINT)
		on.draw_line(Vector2(plot.position.x,plot.end.y),plot.end,on.LINE)
		var words: String = good[0]
		for k in made.size():
			var left := plot.position.x+5*(steps-made.size()+k)
			var column := Rect2(left,plot.end.y-roundf(plot.size.y*made[k]/maxi(1,high)),3,0)
			column.size.y = plot.end.y-column.position.y
			var hot: bool = Rect2(left-1,area.position.y+34,5,area.size.y-34).has_point(on.pointer)
			if made[k]:on.draw_rect(column,on.IVORY if hot else OURS)
			if hot:words = "%d made   ·   %s"%[made[k],"up to now" if k==made.size()-1 else past(points[k+1][0]).to_lower()]
		on.register(area,"block",words)
	var note := Rect2(x+24+4*179,y+80+2*164,172,156)
	on.lines("The gold number counts the time shown. A column stands for %s."%["30 seconds","2 minutes","8 minutes","32 minutes"][span],note.position.x+10,note.position.y+28,154,14,on.FAINT,19)
