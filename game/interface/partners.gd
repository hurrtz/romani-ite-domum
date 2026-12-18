extends RefCounted

const Atlas = preload("../core/landmarks.gd")
const Book = preload("../core/catalog.gd")
const Party = preload("../core/expedition.gd")
const Exchange = Party.Exchange
const Pen = preload("../view/brush.gd")

static func standing(on, p: Vector2, e: Dictionary) -> void:
	var box := Rect2(p+Vector2(24,118),Vector2(606,76))
	var hot: bool = on.register(box,"treasury","See this relic and its benefit")
	on.plate(box,on.JADE if hot else on.DEEP)
	Pen.relic(on,e.id,p+Vector2(61,157),57)
	var text := "Joined by agreement" if e.choice=="offer" else "United after battle"
	on.write(text,p.x+103,p.y+150,18,on.MINT,on.heavy)
	on.write(Atlas.RELICS[e.id]+"   ›",p.x+103,p.y+175,15,on.GOLD)
	on.draw_line(p+Vector2(352,134),p+Vector2(352,178),on.LINE)
	Pen.icon(on,"scales",p+Vector2(381,155),26)
	Pen.icon(on,"medal",p+Vector2(513,155),27)
	on.write(Book.numbered(e.get("trades",0),"trade"),p.x+401,p.y+162,15,on.IVORY)
	on.write(Book.numbered(e.get("medals",0),"win"),p.x+535,p.y+162,15,on.IVORY)

static func prepare(on, p: Vector2, state, e: Dictionary) -> void:
	var x := p.x
	var y := p.y
	var site: Dictionary = on.sim.s.sites[state.post]
	var origin: String = Book.NAMES[site.kind] + "   ·   "+Atlas.direction(state.post)
	on.write("From   "+origin,x+26,y+230,16,on.IVORY,on.heavy)
	if state.posts.size()>1:
		on.button(Rect2(x+441,y+203,185,36),"Next garrison","switchpost")
	var games: bool = state.approach=="games"
	on.button(Rect2(x+26,y+251,295,41),"Caravan","approach/caravan",not games,"Trade with this settlement","caravan")
	on.button(Rect2(x+331,y+251,295,41),"Friendly games","approach/games",games,"Enter a tug-of-war","games")
	if games:
		contest(on,p,state,e)
	else:
		trade(on,p,e)

static func goods(on, p: Vector2, loads: Dictionary) -> void:
	var column := 0
	for good in loads:
		var box := Rect2(p+Vector2(202*column,0),Vector2(194,40))
		var label := Book.quantity(good,loads[good])
		on.button(box,label,"stock/"+good,false,"Follow this supply",good,15)
		column+=1

static func trade(on, p: Vector2, e: Dictionary) -> void:
	var x := p.x
	var y := p.y
	var deal := Exchange.deal(e)
	var price := Exchange.payment(e,on.sim)
	var pay := Book.label(deal.bring)+" and %d shells" % price
	on.write(deal.name,x+28,y+326,19,on.GOLD,on.display)
	on.write("Earn   "+pay,x+310,y+326,16,on.MINT,on.heavy)
	goods(on,p+Vector2(26,341),Exchange.packs(e,false))
	on.centered("The mule brings the goods back to the post. Carriers take them home.",Rect2(x+10,y+389,634,31),15,on.FAINT)
	on.button(Rect2(x+155,y+431,344,46),"Send caravan","send",true,"Gather these supplies","caravan")

static func contest(on, p: Vector2, state, e: Dictionary) -> void:
	var x := p.x
	var y := p.y
	if state.people.size()<2:
		on.lines("A sentry must stay behind. Staff this post with two guards or choose another garrison.",x+32,y+346,561,17,on.IVORY,24)
		on.button(Rect2(x+156,y+420,342,46),"Inspect garrison","inspect/%d"%state.post,true)
		return
	var count: int = state.squad
	var power := Party.strength(on.sim.s,state.selected(),false)
	var hosts := Party.opponent(e,"games")
	on.write("Tug-of-war    %d vs %d" % [power,hosts],x+28,y+327,17,on.MINT if power>=hosts else on.ORANGE,on.heavy)
	on.button(Rect2(x+338,y+301,46,38),"−","squad/-1")
	on.centered("%d guard%s" % [count,"" if count==1 else "s"],Rect2(x+388,y+301,183,38),16)
	on.button(Rect2(x+580,y+301,46,38),"+","squad/1")
	goods(on,p+Vector2(26,348),Party.cost(e.id,"games",count))
	on.centered("Win three rounds for a medal and 2 XP per guard, up to Captain.",Rect2(x+16,y+392,622,32),15,on.IVORY)
	on.button(Rect2(x+155,y+431,344,46),"Review team","send",true,"Choose guards and see the odds","medal")
