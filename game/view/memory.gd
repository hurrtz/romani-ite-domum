extends RefCounted

# What the player knows of the other towns. In sight it is as it stands now.
# Out of sight the buildings, flags, roads and border stones stay as they
# were last seen, until somebody of the player's looks there again. It lives
# only as long as the game is open: a saved island does not contain it.
const Lens=preload("lens.gd")
const G=preload("../core/grid.gd")
const Construction=preload("construction.gd")
const Pen=preload("brush.gd")

var sites:={}     # cell: {"kind","facing","ready","culture","seat",...}
var flags:={}     # cell: {"culture","seat"}
var ground:={}    # cell: the two bytes of roads.gd
var links:={}     # key of the link: its byte
var stones:={}    # Vector2i(cell,side): {"culture","seat"}
var ferries:={}   # both ends: line
var version:=0    # roads and stones: goes up when any of them has changed
var _player
var _key:=[]
var _rims:={}

func clear() -> void:
	for list in [sites,flags,ground,links,stones,ferries,_rims]:list.clear()
	_key=[]
	version+=1

static func key_of(player) -> Array:
	var key:=[player.sight_revision,player.revealed]
	for town in player.rivals:key.append_array([town.s.seat,town.revision])
	return key

func refresh(player,paths) -> void:
	if player!=_player:
		clear()
		_player=player
	var key:=key_of(player)
	if key==_key:return
	_key=key
	var known_sites:={}
	var known_flags:={}
	var known_ground:={}
	var known_links:={}
	var known_stones:={}
	var known_ferries:={}
	for town in player.rivals:
		var s:Dictionary=town.s
		var name:={"culture":s.culture,"seat":s.seat}
		for cell in s.sites:
			if player.sees(cell) and not s.sites[cell].closing and not s.sites[cell].has("taken"):known_sites[cell]=look(town,cell)
		for cell in town.sections.flags:
			if player.sees(cell):known_flags[cell]=name
		for cell in s.roads:
			if player.sees(cell):known_ground[cell]=paths.plot(s,cell)
		for link in town.sections.walking:
			if player.sees(link/G.COUNT) and player.sees(link%G.COUNT):known_links[link]=paths.code(s,link)
		for edge in rim(town):
			if player.sees(edge.x) or player.sees(edge.x+G.FAN[edge.y]):known_stones[edge]=name
		for index in town.sections.ferries:
			var line:Array=town.sections.lines[index]
			if line.any(player.sees):known_ferries[Vector2i(line[0],line[-1])]=line
	for list in [[sites,known_sites],[flags,known_flags],[ground,known_ground]]:
		for cell in list[0]:
			if not player.sees(cell):list[1][cell]=list[0][cell]
	for link in links:
		if not player.sees(link/G.COUNT) or not player.sees(link%G.COUNT):known_links[link]=links[link]
	for edge in stones:
		if not player.sees(edge.x) and not player.sees(edge.x+G.FAN[edge.y]):known_stones[edge]=stones[edge]
	for ends in ferries:
		if not ferries[ends].any(player.sees):known_ferries[ends]=ferries[ends]
	sites=known_sites
	flags=known_flags
	if ground!=known_ground or links!=known_links or stones!=known_stones or ferries!=known_ferries:version+=1
	ground=known_ground
	links=known_links
	stones=known_stones
	ferries=known_ferries

# As much of a building as can be made out from afar.
static func look(town,cell:int) -> Dictionary:
	var b:Dictionary=town.s.sites[cell]
	var seen:={"kind":b.kind,"facing":b.facing,"ready":b.ready,"culture":Pen.style(town.s,b),"owner":town.s.culture,"seat":town.s.seat}
	if b.has("beds"):seen.manned=town.on_watch(cell)>0
	if b.get("ruined",false):seen.ruined=true
	if not b.ready:seen.work=Construction.plan(town,cell,0.)
	return seen

# The sides of its fields where the land of a town ends.
func rim(town) -> Array:
	var last:Dictionary=_rims.get(town.s.seat,{})
	if last and is_same(last.land,town.territory) and last.size==town.territory.size():return last.edges
	var edges:=border(town)
	_rims[town.s.seat]={"land":town.territory,"size":town.territory.size(),"edges":edges}
	return edges

static func border(town) -> Array:
	var edges:=[]
	for n in town.territory:
		for i in G.FAN.size():
			var far:int=n+G.FAN[i]
			if not town.territory.has(far) and town.s.land.has(far):edges.append(Vector2i(n,i))
	return edges
