extends RefCounted

const Communities = preload("../core/communities.gd")
const Book = preload("../core/catalog.gd")
const Plans = preload("../core/blueprints.gd")
const Crew = preload("../core/crews.gd")
const Brigade = preload("../view/brigade.gd")
const Workers = preload("../view/workers.gd")
const Workshop = preload("../view/workshop.gd")
const Harvest = preload("../view/harvest.gd")
const Hands = preload("../art/hands.gd")

const TRADES := {
	"store":"Storekeeper","saddler":"Saddler","curer":"Salt curer","forester":"Forester",
	"hunter":"Hunter","lodge":"Woodcutter","quarry":"Stonecutter","farm":"Farmer","oven":"Baker",
	"pier":"Fisher","fold":"Shepherd","well":"Water carrier","ranch":"Cattle keeper","stable":"Mule keeper",
	"kiln":"Charcoal burner","mine":"Iron miner","pan":"Gold washer","mint":"Coiner","apiary":"Beekeeper",
	"pantry":"Fish smoker","claypit":"Clay digger","potter":"Potter","saltern":"Salt raker",
	"dairy":"Dairy farmer","cheese":"Cheesemaker","orchard":"Apple grower","press":"Cider maker"
}
const OUTDOORS := {"farm":7,"fold":4,"lodge":6,"forester":21,"hunter":15,"store":15,"quarry":10,"pier":1}
const FAMILIES := [
	["Vero","Silva","Corvi","Lupo","Leone","Fior","Prata","Bruni","Nola","Forte","Galli","Salva"],
	["Kouyaté","Ba","Dabo","Sané","Sakho","Kourouma","Dieng","Samba","Sène","Sidibé","Faye","Kaba"],
	["Rime","Ness","Strand","Holt","Ash","Kirk","Vik","Skall","Nyby","Isle","Fjell","Dal"],
	["Cai","Lu","Xie","Zheng","Ye","Qian","Xia","Xue","Song","Fan","Peng","Huang"]
]

static func available(b: Dictionary) -> bool:
	return not b.is_empty() and not b.closing and (not b.ready or TRADES.has(b.kind) or Crew.JOBS.has(b.kind))

static func slots(kind: String, team: int) -> int:
	return Crew.size_of(kind) if team==Workers.SHOP else Plans.crew(kind)

static func seat(kind: String, i: int) -> int:
	return Brigade.seat(Plans.crew(kind),i)

static func cast(kind: String, i: int, team: int) -> int:
	if team!=Workers.SHOP:
		return Brigade.CAST[seat(kind,i)]
	if i:
		return Workshop.Colleagues.ROLES[kind][i-1]
	if kind in Harvest.JOBS:
		return Harvest.ROLES[Harvest.JOBS.find(kind)]
	return Workshop.ROLE.get(kind,OUTDOORS.get(kind,-1))

static func job(kind: String, i: int, team: int) -> String:
	if team!=Workers.SHOP:
		return Brigade.TRADES[seat(kind,i)]
	return Crew.JOBS[kind][i] if Crew.JOBS.has(kind) else TRADES[kind]

# Assign the name to the post. Saving or changing the drawing order must
# leave it unchanged. Keep both roofers distinct and use local name order.
static func name_for(s: Dictionary, cell: int, i: int, team: int) -> String:
	var kind: String = s.sites[cell].kind
	var group: int = Hands.NAME_GROUP[cast(kind,i,team)]
	var n: int = hash([s.seed,cell,kind,team==Workers.SHOP])
	var given: String = Communities.GIVEN[s.culture][2*((n+5*i)%6)+group]
	var family: String = FAMILIES[s.culture][(floori(n/6.0)+i*5)%12]
	return family+" "+given if s.culture==3 else given+" "+family

static func returning(s: Dictionary, cell: int) -> Dictionary:
	for team in s.get("returning",[]):
		if team.route.back()==cell and team.kind==s.sites[cell].kind:
			return team
	return {}

static func identify(s: Dictionary, who: Vector3i) -> int:
	var b: Dictionary = s.sites.get(who.x,{})
	if b.is_empty() or b.closing:
		return -1
	if who.z==Workers.RETURN:
		if not b.ready or returning(s,who.x).is_empty():
			return -1
	elif not available(b) or b.ready!=(who.z==Workers.SHOP):
		return -1
	for i in slots(b.kind,who.z):
		if cast(b.kind,i,who.z)==who.y:
			return i
	return -1
