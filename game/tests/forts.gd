extends RefCounted

# Two towns with a fort each, one right before the other, for the checks of
# attacks.
const Town=preload("../core/voyage.gd")
const G=Town.G
const Watch=Town.Garrison

static func begin(culture:=0):
	var town:=Town.new()
	town.begin_free(144,"battle",culture,Town.Options.STANDARD,[{"level":0,"culture":2}])
	return town

# One manned fort each, ours beside theirs, and no road to either.
static func post(town,near:int,away:int,number:int,first:=0) -> int:
	var best:=-1
	for n in town.open_land:
		if town.can_build(n,"fort",false)!="":continue
		if best<0 or G.hops(n,near)-(G.hops(n,away))*.1<G.hops(best,near)-(G.hops(best,away))*.1:best=n
	assert(best>=0)
	var flag:=G.SIDE
	town.put(best,"fort",true,true,flag)
	town.s.roads[best+flag]=true
	town.s.markers[best+flag]=true
	town.s.sites[best].secured=true
	town.s.sites[best].fixed=true
	town.s.sites[best].beds=number
	for i in number:town.s.guards[first+i].station=best
	town.reindex()
	return best

static func setup(ours:int,theirs:int,culture:=0) -> Array:
	var town=begin(culture)
	var enemy=town.rivals[0]
	enemy.s.regroup=1000000
	var there:=post(enemy,G.HOME,enemy.s.home,theirs)
	town.update_borders()
	var here:=post(town,there,G.HOME,ours)
	town.s.command=Watch.Command.START.duplicate()
	town.s.command.attack=5
	town.update_borders()
	town.advance()
	# Both know the ground already.
	for t in [town,enemy]:
		for n in t.s.land:t.s.sight[n]=Town.Vision.HERE
	return [town,enemy,here,there]
