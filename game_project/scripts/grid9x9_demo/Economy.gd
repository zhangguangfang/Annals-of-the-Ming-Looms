extends RefCounted

signal prioritized(job: Dictionary)
signal cancelled(job: Dictionary)

const Plan := preload("res://scripts/grid9x9_demo/BatchPlan.gd")
const BASE := {"grain":3,"cotton":2,"ramie":2,"silkworm":5,"raw_silk":6,"plant_dye":3,"gold_thread":4}
var game
var entries := {}
var previous := {}
var demand := {}
var supply := {}
var pressure := {}
var orders: Array[String] = []
var era_stats: Array[Dictionary] = []


func _init(host) -> void:
	game = host
	for i in 3:
		era_stats.append({
			"delivered": 0,
			"court_delivered": 0,
			"civilian_sold": 0,
			"cancelled": 0,
			"revenue": 0,
			"profit": 0,
			"best_quality": 0,
			"quality_sum": 0,
			"thrift": 0,
			"waste": 0,
			"luxury_sold": 0,
			"audit_note": "待交单",
		})


func post(category: String, amount: float) -> void:
	game.silver += amount
	entries[category] = float(entries.get(category, 0)) + amount


func bought(items: Dictionary) -> void:
	for key in items:
		demand[key] = int(demand.get(key, 0)) + int(items[key])


func produced(key: String, qty: int = 1) -> void:
	supply[key] = int(supply.get(key, 0)) + qty


func price(key: String) -> int:
	var base := int(game.ERAS[game.era_index].grain_price) if key == "grain" else int(BASE[key])
	return maxi(1, base + roundi(float(pressure.get(key, 0)) * base))


func close_season() -> void:
	previous = entries
	entries = {}
	for key in BASE:
		var diff := float(demand.get(key, 0)) - float(supply.get(key, 0)) * 0.5
		pressure[key] = clampf(float(pressure.get(key, 0)) * 0.5 + diff * 0.07, -0.30, 0.50)
	demand.clear()
	supply.clear()


func civilian_multiplier() -> float:
	var mult := float(game.masters.civilian_revenue_multiplier()) if game.masters != null else 1.0
	if game.active_landmarks.has("garden"):
		mult *= game.Landmarks.SALE_MULT
	return mult


func revenue(job: Dictionary) -> int:
	var mult := 1.0
	if job.result.is_court:
		mult = game._exam_court_payout_mult()
		if game.unlocked_abilities.has("libu_praise"):
			mult += 0.20
	else:
		mult = civilian_multiplier()
	return roundi(job.result.payout * mult)


func quote(result: Dictionary) -> Dictionary:
	var plan := Plan.quote(result, game.fabric_stock, game.inv)
	plan.result = result
	plan.cost = plan.fee + plan.dye_fee
	for key in plan.buy:
		plan.cost += int(plan.buy[key]) * price(key)
	# Compare the same pattern from scratch at today's replacement prices.
	var outside := Plan.quote(result, [], {})
	var full := int(outside.fee) + int(outside.dye_fee)
	for key in outside.buy:
		full += int(outside.buy[key]) * price(key)
	plan.full_cost = full
	plan.estimated = revenue(plan) - plan.cost
	plan.work = 0.0
	for stage in plan.stages:
		plan.work += stage.qty * stage.seconds
	plan.done = 0.0
	return plan


func limit(job: Dictionary) -> float:
	if not job.result.is_court:
		return float(job.get("order", job.result.order).remaining)
	var left := float(game.ERAS[game.era_index].duration) - float(game.era_elapsed)
	return left if job.result.is_fabric_order or job.result.order.get("debug_order", false) else minf(left, game.court_remaining)


# Event simulation. At each stage boundary the first eligible order in each
# workshop takes all its staffed machines, exactly as in _work_batch.
func forecast(extra: Dictionary = {}) -> Array:
	var jobs: Array = game.production_queue.duplicate()
	if not extra.is_empty():
		jobs.append(extra)
	var rates := {}
	var rows := []
	for job in jobs:
		var pure := 0.0
		var work := []
		for stage in job.stages:
			var shop: String = stage.shop
			if not rates.has(shop):
				rates[shop] = game._shop_rate(shop)
			var seconds := float(stage.qty * stage.seconds) - (float(job.elapsed) if work.is_empty() else 0.0)
			work.append({"shop":shop, "left":seconds})
			pure += seconds / rates[shop] if rates[shop] > 0 else INF
		rows.append({"work":work, "eta":INF, "pure":pure, "due":limit(job)})
	var clock := 0.0
	while true:
		var busy := {}
		var step := INF
		for row in rows:
			if row.work.is_empty():
				continue
			var task: Dictionary = row.work[0]
			if busy.has(task.shop) or rates[task.shop] <= 0:
				continue
			busy[task.shop] = row
			step = minf(step, task.left / rates[task.shop])
		if busy.is_empty():
			break
		clock += step
		for shop in busy:
			var row: Dictionary = busy[shop]
			var task: Dictionary = row.work[0]
			task.left -= step * rates[shop]
			if task.left <= 0.00001:
				row.work.pop_front()
				if row.work.is_empty():
					row.eta = clock
	return rows


func timing(row: Dictionary) -> String:
	if is_inf(row.eta):
		return "停工 · " + game._shop_name(row.work[0].shop) + "缺岗或未建"
	var slack := float(row.due) - float(row.eta)
	return "含排队约 %d 秒（等候 %d 秒） · %s %d 秒" % [
		ceili(row.eta), ceili(maxf(0, row.eta - row.pure)), "预计提前" if slack >= 0 else "预计延期", ceili(absf(slack))]


func record(job: Dictionary, amount: int, status: String) -> void:
	var era_idx := clampi(int(game.era_index), 0, era_stats.size() - 1)
	var era_short := String(game.ERAS[era_idx].get("short", "永乐")) if game.ERAS.size() > era_idx else "永乐"
	var stat: Dictionary = era_stats[era_idx]
	var net := amount - int(job.cost)
	var audit_tag := ""
	if status == "已交付":
		var result: Dictionary = job.get("result", {})
		var sel: Dictionary = result.get("selection", {})
		var is_court := bool(result.get("is_court", false))
		var qual := roundi(float(result.get("quality", 0.0)))
		var fabric := String(sel.get("fabric", ""))
		var fspec: Dictionary = sel.get("fabric_spec", {})
		var is_gold := bool(sel.get("gold", false)) or bool(sel.get("gold_thread", false))
		var is_brocade := fabric == "gold_brocade" or String(fspec.get("weave", "")) == "jin"
		stat["delivered"] = int(stat["delivered"]) + 1
		if is_court:
			stat["court_delivered"] = int(stat["court_delivered"]) + 1
		else:
			stat["civilian_sold"] = int(stat["civilian_sold"]) + 1
			if amount >= 45:
				stat["luxury_sold"] = int(stat["luxury_sold"]) + 1
		stat["revenue"] = int(stat["revenue"]) + amount
		stat["profit"] = int(stat["profit"]) + net
		stat["best_quality"] = maxi(int(stat["best_quality"]), qual)
		stat["quality_sum"] = int(stat["quality_sum"]) + qual
		var costly := is_gold or is_brocade or (not is_court and fabric == "robe_fabric")
		if era_idx == 1:
			if costly:
				stat["waste"] = int(stat["waste"]) + 1
				stat["audit_note"] = "贵料第 %d 单，御史提醒" % int(stat["waste"])
				audit_tag = "〔贵料〕"
			elif qual >= 75:
				stat["thrift"] = int(stat["thrift"]) + 1
				stat["audit_note"] = "节材优作（已记 %d 单）" % int(stat["thrift"])
				audit_tag = "〔节材优作〕"
			else:
				stat["audit_note"] = "品质不足 75，未计节材"
		elif costly:
			stat["waste"] = int(stat["waste"]) + 1
			audit_tag = "〔贵料〕"
		elif qual >= 75:
			stat["thrift"] = int(stat["thrift"]) + 1
	elif status == "撤单":
		stat["cancelled"] = int(stat["cancelled"]) + 1
		stat["profit"] = int(stat["profit"]) + net
	era_stats[era_idx] = stat
	var tag_suffix := ("  " + audit_tag) if not audit_tag.is_empty() else ""
	orders.push_front("[%s] 第%d季  %s  ·  %s%s    预计 %+d 两    实际 %+d 两" % [
		era_short, game.season_count, job.order.title, status, tag_suffix, job.estimated, net])
	if orders.size() > 50:
		orders.pop_back()


func era_avg_quality(idx: int) -> int:
	var stat: Dictionary = era_stats[clampi(idx, 0, era_stats.size() - 1)]
	var cnt := int(stat.get("delivered", 0))
	return roundi(float(stat.get("quality_sum", 0)) / float(cnt)) if cnt > 0 else 0


func has_founding_workshops() -> Dictionary:
	var found := {"farm": false, "mill": false, "loom": false, "tailor": false}
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin != cell or rec.has("construction_remaining"):
			continue
		var bid := String(rec.get("id", ""))
		if bid in ["grain_field", "wheat_field", "ramie_field", "cotton_field", "silkworm_house", "mulberry_field"]:
			found["farm"] = true
		elif bid == "mill":
			found["mill"] = true
		elif bid in ["loom", "jacquard_loom"]:
			found["loom"] = true
		elif bid == "embroidery_tailor":
			found["tailor"] = true
	return found


func prioritize(job: Dictionary) -> void:
	if not game.production_queue.has(job):
		return
	game.production_queue.erase(job)
	game.production_queue.push_front(job)
	prioritized.emit(job)


func returns_for(job: Dictionary) -> Dictionary:
	var ratio := 0.8 * clampf(1.0 - (job.done + job.elapsed) / job.work, 0.0, 1.0)
	var items: Dictionary = job.take.duplicate()
	for key in job.buy:
		items[key] = int(items.get(key, 0)) + int(job.buy[key])
	for key in items.keys():
		items[key] = floori(items[key] * ratio)
		if items[key] == 0:
			items.erase(key)
	return {"items":items, "cloth":floori(job.ready * ratio)}


func cancel(job: Dictionary) -> void:
	if not game.production_queue.has(job):
		return
	if bool(job.get("tutorial", false)):
		game.production_queue.erase(job)
		cancelled.emit(job)
		return
	var refund := returns_for(job)
	game.production_queue.erase(job)
	for key in refund.items:
		game.inv[key] += refund.items[key]
	if refund.cloth > 0:
		var sel: Dictionary = job.result.selection
		game._add_fabric_stock(sel.fabric_spec, refund.cloth, job.stock_quality, sel.fabric)
	var fine := 0
	if not job.result.is_court:
		game.civilian_orders.erase(job.order)
		fine = ceili(float(job.order.get("penalty_silver", 10)) * 0.5)
		post("解约赔付", -fine)
		game._refresh_civilian_orders()
	record(job, -fine, "撤单")
	cancelled.emit(job)


func grain_forecast() -> Dictionary:
	# Project at current staffing and speed. Carry fractional production
	# progress and raw grain forward instead of assuming a full first season.
	var farms := []
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin != cell or not rec.get("active",false) or rec.id not in ["grain_field","wheat_field","mill"]:
			continue
		farms.append({"mill":rec.id == "mill","progress":rec.progress,
			"rate":game._shop_speed(rec.id, game._has_water_bonus(cell), cell),
			"cycle":game.building_specs_by_id[rec.id].cycle})
	var raw := int(game.inv.raw_grain)
	var food := float(game.grain)
	var need := float(game._season_grain_need())
	var first := 0.0
	for season in range(1, 13):
		var dt := float(game.SEASON_SECONDS) - (float(game.season_timer) if season == 1 else 0.0)
		var mills := 0
		for farm in farms:
			farm.progress += farm.rate * dt
			var cycles := floori(farm.progress / farm.cycle)
			farm.progress -= cycles * farm.cycle
			if farm.mill:
				mills += cycles
			else:
				raw += cycles * 2
		var ground := mini(mills, floori(raw / 2.0))
		food += ground * game._mill_output()
		raw -= ground * 2
		food -= need
		if season == 1:
			first = food
		if food < 0:
			return {"short":season,"first":first}
	return {"short":0,"first":first}
