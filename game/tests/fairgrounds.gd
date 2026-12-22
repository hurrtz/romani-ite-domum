extends RefCounted

const Partner=preload("partner.gd")
const Shift=preload("shift.gd")
const G=Partner.G

# Choose sites on a real road network. Focus these scenarios on
# supplying and staffing finished buildings. The long village run also
# constructs the pavilion from a standing start.
static func pavilion(sim, side:=0) -> int:
	for distance in range(1,8):
		for site in G.near(G.HOME,distance):
			if sim.can_build(site,"pavilion",true,side)=="":
				assert(sim.build(site,"pavilion",true,side)=="")
				sim.s.sites[site].ready=true
				# A flat plot starts past levelling (Settlers II); a finished
				# building has no construction progress left.
				sim.s.sites[site].progress=0.
				return site
	assert(false,"No room for the fair")
	return -1

static func neighbours(sim, culture:=0, games:=true, side:=0) -> Dictionary:
	var pair:=Partner.meet(sim,culture)
	var guest: int=pair.place.id-Partner.Atlas.CULTURE
	assert(sim.Fair.invitation(sim.s,guest)!="")
	Partner.ally(sim,pair,"offer" if games else "battle")
	assert(sim.Fair.invitation(sim.s,guest).contains("trade"))
	var choice:="games" if games else "caravan"
	assert(Partner.Party.begin(sim,pair.cell,pair.post,choice,2)=="")
	Partner.add(sim,Partner.Party.supplies(sim.s))
	assert(Shift.until(sim,func():return not sim.s.mission and not sim.s.freight,4200))
	assert(sim.Fair.invitation(sim.s,guest)=="")
	pair.guest=guest
	pair.site=pavilion(sim,side)
	return pair
