extends "page.gd"

# One figure of the town over time (RttR iwStatistics). When two towns
# share the coast both lines run in one chart.
const Annals:=preload("../core/annals.gd")
const OURS:=Color("96301f")
const THEIRS:=Color("1f5a86")
const MARKS:=[[3,5,"min"],[4,15,"min"],[4,1,"h"],[4,4,"h"]]
const SIGNS:=["map","houses","sandal","goods","helmet","coin","hourglass","attack"]
static var figure:=Annals.LAND
static var span:=0

func title() -> String:
	return "Statistics"

func size(_on) -> Vector2:
	return Vector2(400,330)

static func number(value:int,of:int) -> String:
	return "%d %%"%value if of==Annals.WORK else str(value)

# A round number at or above the highest value, easy to halve.
static func ceiling(high:int) -> int:
	if high<=4:return 4
	var unit:=int(pow(10,floori(log(high)/log(10.))))
	for step in [1,2,4,6,8,10]:
		if step*unit>=high:return step*unit
	return high

static func past(ago:int) -> String:
	var minutes:=roundi(ago*Annals.Calendar.REAL_SECONDS/Annals.Calendar.HZ/60.)
	if ago==0:return "Now"
	if minutes<1:return "Less than a minute ago"
	if minutes<60:return "%d min ago"%minutes
	return "%d h ago"%(minutes/60) if minutes%60==0 else "%d h %d min ago"%[minutes/60,minutes%60]

func towns() -> Array:
	if not game.sim.rival:return [[sim,sim.town_name(),OURS]]
	return [[game.sim,game.sim.town_name(),OURS],[game.sim.rival,game.sim.rival.town_name(),THEIRS]]

func draw(on) -> void:
	var sides:=towns()
	var length:int=Annals.KEPT*Annals.step(span)
	var series:=sides.map(func(side):return Annals.line(side[0],span))
	on.write(Annals.NAMES[figure],at(2,0).x,at(0,15).y,17,on.INK,on.heavy)
	var x:=box.size.x-2
	if sides.size()>1:
		for i in [1,0]:
			x-=on.length_of(sides[i][1],14)
			on.write(sides[i][1],at(x,0).x,at(0,15).y,14,on.INK)
			on.draw_rect(area(x-15,8,10,4),sides[i][2])
			x-=26
	else:on.write(number(series[0].back()[1][figure],figure),at(0,0).x,at(0,15).y,17,on.RED,on.heavy,on.R,x)
	var plot:=area(44,28,348,164)
	on.field(plot.grow(4))
	var top:=100
	if figure!=Annals.WORK:top=ceiling(series.map(func(points):return points.map(func(p):return p[1][figure]).max()).max())
	for i in 3:
		var y:=roundf(plot.end.y-plot.size.y*i/2.)
		on.draw_rect(Rect2(plot.position.x,y,plot.size.x,1),on.LOW)
		on.write(number(top*i/2,figure),at(0,0).x,y+5,13,on.DIM,on.normal,on.R,36)
	for i in MARKS[span][0]+1:
		var spot:=roundf(plot.end.x-plot.size.x*i/MARKS[span][0])
		on.write("now" if i==0 else "%d %s"%[i*MARKS[span][1],MARKS[span][2]],spot-30-(14 if i==0 else 0),plot.end.y+20,13,on.DIM,on.normal,on.C,60)
	var spot_of:=func(p) -> Vector2:return Vector2(plot.end.x-plot.size.x*p[0]/length,plot.end.y-plot.size.y*p[1][figure]/top)
	for i in range(sides.size()-1,-1,-1):
		var way:=PackedVector2Array(series[i].map(spot_of))
		if way.size()>1:on.draw_polyline(way,sides[i][2],2.)
		on.draw_circle(way[-1],3.5,sides[i][2])
	for i in SIGNS.size():
		var where:=at(i*50.+2,224)
		if SIGNS[i]=="coin":on.good_token(where,"coin",".figure/%d"%i,Annals.NAMES[i],figure==i)
		else:on.token(where,SIGNS[i],".figure/%d"%i,Annals.NAMES[i],figure==i)
	for i in Annals.SPANS.size():on.button(area(i*101.,box.size.y-30,97,28),Annals.SPANS[i],".span/%d"%i,span==i)
	if not plot.has_point(on.pointer):return
	# The entry nearest to the pointer, told for both towns.
	var points:Array=series[0]
	var near:=0
	for i in points.size():
		if absf(spot_of.call(points[i]).x-on.pointer.x)<absf(spot_of.call(points[near]).x-on.pointer.x):near=i
	var here:Vector2=spot_of.call(points[near])
	on.draw_rect(Rect2(roundf(here.x),plot.position.y,1,plot.size.y),on.INK)
	var words:=past(points[near][0])
	for i in sides.size():
		if near>=series[i].size():continue
		var p:Array=series[i][near]
		on.draw_circle(spot_of.call(p),4,sides[i][2])
		words+="\n"+(sides[i][1]+"  " if sides.size()>1 else "")+number(p[1][figure],figure)
	on.register(plot,"block",words)

func act(words:Array) -> void:
	match words[0]:
		".figure":figure=clampi(int(words[1]),0,Annals.NAMES.size()-1)
		".span":span=clampi(int(words[1]),0,Annals.SPANS.size()-1)
