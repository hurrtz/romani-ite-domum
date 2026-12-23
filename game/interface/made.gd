extends "page.gd"

# What the workshops and the land gave (RttR iwMerchandiseStatistics).
# Every good has a scale of its own.
const Annals:=preload("../core/annals.gd")
const Figures:=preload("figures.gd")
const TILE:=Vector2(110,84)
static var span:=0

func title() -> String:
	return "Production"

func size(_on) -> Vector2:
	return Vector2(5*TILE.x-4,3*TILE.y+34)

func draw(on) -> void:
	var points:=Annals.line(sim,span)
	var steps:int=Annals.KEPT+1
	for i in Annals.MADE.size():
		var good:Array=Annals.MADE[i]
		var spot:=area(i%5*TILE.x,floori(i/5.)*TILE.y,TILE.x-4,TILE.y-4)
		on.field(spot)
		on.good(good[1],spot.position+Vector2(17,17),on.grain<1.5)
		var key:int=Annals.NAMES.size()+i
		on.write(str(points.back()[1][key]-points.front()[1][key]),spot.position.x+40,spot.position.y+22,16,on.INK,on.heavy,on.R,58)
		var plot:=Rect2(spot.position+Vector2(6,34),Vector2(93,40))
		on.draw_rect(Rect2(plot.position.x,plot.end.y,plot.size.x,1),on.LOW)
		var made:=[]
		for k in range(1,points.size()):made.append(points[k][1][key]-points[k-1][1][key])
		var high:int=made.max() if made else 0
		var words:String=good[0]
		for k in made.size():
			var left:=plot.position.x+3*(steps-made.size()+k)
			var hot:bool=Rect2(left,spot.position.y,3,spot.size.y).has_point(on.pointer)
			var tall:=roundf(plot.size.y*made[k]/maxi(1,high))
			if made[k]:on.draw_rect(Rect2(left,plot.end.y-tall,2,tall),on.INK if hot else on.RED)
			if hot:words="%s  %d\n%s"%[good[0],made[k],"Up to now" if k==made.size()-1 else Figures.past(points[k+1][0])]
		on.register(spot,"block",words)
	for i in Annals.SPANS.size():on.button(area(i*101.+72,box.size.y-28,97,28),Annals.SPANS[i],".span/%d"%i,span==i)

func act(words:Array) -> void:
	if words[0]==".span":span=clampi(int(words[1]),0,Annals.SPANS.size()-1)
