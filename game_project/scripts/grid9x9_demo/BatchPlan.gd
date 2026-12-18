extends RefCounted

const Market := preload("res://scripts/grid9x9_demo/CivilianMarketEngine.gd")
const Fabric := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const MODES := ["按制生产", "精工细作", "昼夜赶工"]
const QUALITY := [0.0, 6.0, -5.0]
const HOURS := [1.0, 1.4, 0.65]
const PRICES := {"cotton": 2, "ramie": 2, "raw_silk": 6, "plant_dye": 3, "gold_thread": 4}


static func count_exact(stock: Array, spec: Dictionary) -> int:
	var normalized := Fabric.normalize(spec)
	var qty := 0
	for rec in stock:
		if rec.spec == normalized:
			qty += int(rec.qty)
	return qty


# One lot of yarn or dye supplies up to three pieces. Finished cloth,
# badges and extra gold thread are counted individually.
static func quote(result: Dictionary, stock: Array, inv: Dictionary) -> Dictionary:
	var sel: Dictionary = result.selection
	var spec: Dictionary = sel.fabric_spec
	var mode := int(result.mode)
	var qty := Market.total_batch_count(result.order)
	var ready := mini(qty, count_exact(stock, spec))
	var weave := qty - ready
	var lots := ceili(weave / 3.0)
	var brocade: bool = spec.weave == "jin"
	var yarn := "raw_silk" if spec.material == "silk" else String(spec.material)
	var need := {yarn: lots * (2 if brocade else 1)}
	if spec.dye != "plain":
		need["plant_dye"] = lots
	var badge := String(sel.badge_inv_key)
	var badges := 0 if badge.is_empty() else mini(qty, int(inv.get(badge, 0)))
	var sew := 0 if badge.is_empty() else qty - badges
	if not badge.is_empty():
		need[badge] = badges
		var skeins := ceili(sew / 3.0)
		need["raw_silk"] = int(need.get("raw_silk", 0)) + skeins
		need["plant_dye"] = int(need.get("plant_dye", 0)) + skeins
	need["gold_thread"] = (qty if sel.gold else 0) + (lots if brocade else 0) + (sew if badge == "gold_badge" else 0)
	var take := {}
	var buy := {}
	var fee := ceili(qty / 3.0) if mode == 2 else 0
	var cost := fee
	for key in need:
		var n := mini(int(need[key]), int(inv.get(key, 0)))
		if n > 0:
			take[key] = n
		var shortfall := int(need[key]) - n
		if shortfall > 0:
			buy[key] = shortfall
			cost += shortfall * int(PRICES[key])
	# 按开单时的色价核算，现有库存、素布和补子用染料不加价。
	var markup := int(result.order.get("_dye_market",{}).get(spec.dye,0))
	var dye_fee := mini(lots,int(buy.get("plant_dye",0))) * markup if spec.dye != "plain" else 0
	cost += dye_fee
	var stages := []
	if weave > 0:
		stages.append({"shop": "jacquard_loom" if brocade else "loom", "qty": weave, "seconds": (3.0 if brocade else 2.0) * HOURS[mode]})
	if not result.is_fabric_order:
		stages.append({"shop": "embroidery_tailor", "qty": qty, "seconds": (2.0 + float(sew) / qty) * HOURS[mode]})
	if stages.is_empty():
		stages.append({"shop": "office", "qty": qty, "seconds": 0.25})
	return {"qty": qty, "ready": ready, "weave": weave, "sew": sew, "take": take, "buy": buy,
		"fee": fee, "dye_fee": dye_fee, "cost": cost, "stages": stages, "elapsed": 0.0}
