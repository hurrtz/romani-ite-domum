extends RefCounted

const LABELS := {
	"spade":"Spade","hammer":"Hammer","mallet":"Mallet","block":"Pulley",
	"chisel":"Chisel","axe":"Axe","saw":"Saw","pick":"Pickaxe",
	"sickle":"Sickle","shears":"Shears","hoe":"Hoe","bow":"Bow",
	"rod":"Fishing rod","pan":"Pan","ladle":"Ladle","knife":"Knife",
	"peel":"Bread peel","crook":"Crook","shuttle":"Shuttle","pail":"Pail",
	"book":"Ledger","quill":"Quill","basket":"Basket","hook":"Cargo hook",
	"rake":"Rake","sieve":"Sieve","tongs":"Tongs","bellows":"Bellows",
	"file":"File","plane":"Hand plane","awl":"Awl","spindle":"Spindle",
	"paddle":"Paddle","shield":"Shield","bugle":"Horn","pipes":"Blowpipe",
	"shovel":"Sand shovel","slice":"Clay knife","sledge":"Sledgehammer",
	"die":"Coin die","pestle":"Pestle",
	"cleaver":"Cleaver"
}

const WOODEN := ["mallet","block","rod","ladle","peel","crook","shuttle","rake","spindle","paddle","pestle"]

static func shop(kit:String) -> String:
	return "toolwright" if kit in WOODEN else "smith"

static func cargo(kit:String) -> String:
	return "kit/"+kit

static func valid_delivery(good:Variant,src:Variant,dst:Variant) -> bool:
	if not good is String or not good.begins_with("kit/") or dst not in ["hall","store","harbour"]:return false
	var kit:String=good.trim_prefix("kit/")
	return LABELS.has(kit) and shop(kit)==src

# On the road it also counts as the Hall's, once its smithy is in other hands
# (charter.gd, cede).
static func valid_load(good:Variant,src:Variant,dst:Variant) -> bool:
	if not good is String:return false
	return valid_delivery(good,src,dst) or src=="hall" and valid_delivery(good,shop(good.trim_prefix("kit/")),dst)

# A tool may be on the bench, waiting beside the door or moving through
# several flags. A booked load still counts as stock until the first lift.
static func progress(s:Dictionary,kit:String) -> String:
	var good:=cargo(kit)
	for q in s.freight.values():
		if q.good==good:return "On the road" if q.aboard else "Awaiting pickup"
	for b in s.sites.values():
		if b.get("making")==kit:return "In production"
		if b.stock.get(good,0)>0:return "Awaiting pickup"
	return ""
